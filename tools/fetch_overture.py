import pyarrow.fs as fs,pyarrow.parquet as pq,sys,math,json,os,concurrent.futures as cf,shapely,urllib.parse
P=urllib.parse.urlparse(os.environ['HTTPS_PROXY'])
kw=dict(scheme=P.scheme,host=P.hostname,port=P.port)
if P.username: kw.update(username=P.username,password=P.password)
S=fs.S3FileSystem(anonymous=True,region='us-west-2',proxy_options=kw)
theme,typ,cols=sys.argv[1],sys.argv[2],sys.argv[3].split(',')
M=[]
for l in open('maps.txt'):
    n,la,lo,r=l.split();la,lo,r=map(float,(la,lo,r));d=r/111320;e=d/math.cos(math.radians(la));M.append((n,lo-e,la-d,lo+e,la+d))
base=f'overturemaps-us-west-2/release/2026-12-16.0/theme={theme}/type={typ}'
files=[f for f in S.get_file_info(fs.FileSelector(base)) if f.path.endswith('.parquet')]
print(len(files),'files',flush=True)
def scan(f):
    pf=pq.ParquetFile(S.open_input_file(f.path));md=pf.metadata;names=[md.schema.column(i).path for i in range(md.num_columns)]
    ix={k:names.index('bbox.'+k) for k in('xmin','xmax','ymin','ymax')};hits=[]
    for g in range(md.num_row_groups):
        rg=md.row_group(g);s={k:rg.column(i).statistics for k,i in ix.items()}
        for m in M:
            if s['xmin'].min<=m[3] and s['xmax'].max>=m[1] and s['ymin'].min<=m[4] and s['ymax'].max>=m[2]: hits.append((g,m))
    return f.path,hits
H=[]
with cf.ThreadPoolExecutor(32) as ex:
    for p,h in ex.map(scan,files):
        for g,m in h:H.append((p,g,m))
print(len(H),'row groups',flush=True)
rg={}
for p,g,m in H: rg.setdefault((p,g),[]).append(m)
out={m[0]:[] for m in M}
def rd(k):
    p,g=k;t=pq.ParquetFile(S.open_input_file(p)).read_row_group(g,columns=['id','bbox','geometry']+cols);r=[]
    b=t['bbox'].combine_chunks();X={c:b.field(c).to_numpy(zero_copy_only=False) for c in('xmin','xmax','ymin','ymax')}
    for m in rg[k]:
        mask=(X['xmin']<=m[3])&(X['xmax']>=m[1])&(X['ymin']<=m[4])&(X['ymax']>=m[2])
        if mask.any():
            import numpy as np
            for o in t.take(np.nonzero(mask)[0]).to_pylist():
                o['geometry']=json.loads(shapely.to_geojson(shapely.from_wkb(o['geometry'])));o.pop('bbox');r.append((m[0],o))
    return r
with cf.ThreadPoolExecutor(6) as ex:
    for r in ex.map(rd,list(rg)):
        for n,o in r: out[n].append(o)
for n,v in out.items(): json.dump(v,open(f'ov/{n}.{typ}.json','w'),default=str);print(n,len(v))
