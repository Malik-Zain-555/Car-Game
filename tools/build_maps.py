"""Turns Overture Maps / OpenStreetMap extracts + public elevation tiles into the compact map files the game loads.
usage: build_maps.py <extract dir> <output dir> <map id>..."""
import json,math,sys,os,io,random,urllib.request,collections
import numpy as np
from shapely.geometry import shape,LineString,Polygon,box,Point
from shapely.strtree import STRtree
from shapely.ops import substring
SRC,OUT=sys.argv[1:3]
MAPS={ # lat, lon, half-size metres, options
'lahore':(31.5835,74.3130,1500,dict(floors=(2,5))),
'karachi':(24.8720,67.0330,1350,dict(floors=(2,7))),
'islamabad':(33.7220,73.0480,2200,dict(floors=(2,4),terrain=12,sig=5,area=60)),
'faisalabad':(31.4187,73.0791,1350,dict(floors=(2,4))),
'chakwal':(32.9310,72.8560,1900,dict(floors=(1,3))),
'hunza':(36.3160,74.6620,3000,dict(floors=(1,2),terrain=12,sig=2.5)),
'dubai':(25.1955,55.2730,1600,dict(floors=(3,14))),
'london':(51.5045,-0.1200,1400,dict(floors=(4,8))),
'paris':(48.8635,2.3000,1500,dict(floors=(6,7))),
'newyork':(40.7560,-73.9830,1400,dict(floors=(4,20))),
'tokyo':(35.6600,139.7420,1400,dict(floors=(3,10),viaduct=1)),
}
CLS=['motorway','trunk','primary','secondary','tertiary','residential','unclassified','living_street','service','track','pedestrian','viaduct']
WID=dict(motorway=14,trunk=13,primary=12,secondary=10,tertiary=8.5,residential=7,unclassified=7,living_street=5.5,service=5,track=5,unknown=5,pedestrian=6)
WID1=dict(motorway=12.5,trunk=11,primary=10,secondary=8,tertiary=6.5,residential=5.5,unclassified=5.5)
def name(o):
    n=o.get('names')
    if not n:return ''
    for r in n.get('rules') or []:
        if r.get('language')=='en' and r.get('variant')=='common':return r['value']
    for k,v in (n.get('common') or []) if isinstance(n.get('common'),list) else (n.get('common') or {}).items():
        if k=='en':return v
    p=n.get('primary') or ''
    return p if p.isascii() or sum(ord(c)<0x250 for c in p)>len(p)*.7 else ''
def tiles(la,lo,half,z):
    from PIL import Image
    n=2**z
    def px(lat,lon):
        s=math.sin(math.radians(lat));return ((lon+180)/360*n*256,(.5-math.log((1+s)/(1-s))/(4*math.pi))*n*256)
    d=half/111320;e=d/math.cos(math.radians(la));x0,y0=px(la+d,lo-e);x1,y1=px(la-d,lo+e)
    tx0,ty0,tx1,ty1=[int(v//256) for v in(x0,y0,x1,y1)]
    A=np.zeros(((ty1-ty0+1)*256,(tx1-tx0+1)*256))
    for ty in range(ty0,ty1+1):
        for tx in range(tx0,tx1+1):
            b=urllib.request.urlopen(f'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{tx}/{ty}.png').read()
            I=np.asarray(Image.open(io.BytesIO(b)).convert('RGB')).astype(float);A[(ty-ty0)*256:(ty-ty0+1)*256,(tx-tx0)*256:(tx-tx0+1)*256]=I[...,0]*256+I[...,1]+I[...,2]/256-32768
    return lambda lat,lon:(px(lat,lon)[0]-tx0*256,px(lat,lon)[1]-ty0*256),A
def build(m):
    la0,lo0,R,opt=MAPS[m];kx=111320*math.cos(math.radians(la0));ky=110950;rnd=random.Random(m)
    P=lambda c:((c[0]-lo0)*kx,-(c[1]-la0)*ky)
    L=lambda t:json.load(open(f'{SRC}/{m}.{t}.json'))
    def geom(g):
        t=g['type'];c=g['coordinates']
        if t=='LineString':return LineString([P(p) for p in c])
        if t=='Polygon':return Polygon([P(p) for p in c[0]],[[P(p) for p in h] for h in c[1:]])
        if t=='MultiPolygon':
            from shapely.geometry import MultiPolygon
            return MultiPolygon([Polygon([P(p) for p in q[0]],[[P(p) for p in h] for h in q[1:]]) for q in c])
        if t=='Point':return Point(P(c))
        return shape(g)
    B=box(-R,-R,R,R)
    # buildings
    blds=[]
    for b in L('building'):
        g=geom(b['geometry'])
        if g.geom_type=='MultiPolygon':g=max(g.geoms,key=lambda q:q.area)
        g=Polygon(g.exterior).simplify(.6)
        if not g.is_valid:g=g.buffer(0)
        if g.geom_type!='Polygon' or g.area<opt.get('area',22) or not B.contains(g):continue
        blds.append((g,b))
    # roads
    segs=[]
    for s in L('segment'):
        if s['subtype']!='road':continue
        c=s['class'];sub=s.get('subclass')
        if c not in WID or sub in('driveway','parking_aisle','sidewalk','crosswalk'):continue
        if sub=='alley' and m not in('lahore','faisalabad'):continue
        if c=='unknown':c='track'
        g=geom(s['geometry']);cuts={0.,1.}
        flags=[(f.get('values')or[],f.get('between')or[0,1]) for f in(s.get('road_flags')or[])]
        lev=[(f.get('value')or 0,f.get('between')or[0,1]) for f in(s.get('level_rules')or[])]
        ow=any(a.get('access_type')=='denied' and (a.get('when')or{}).get('heading')=='backward' and not (a.get('when')or{}).get('mode') for a in(s.get('access_restrictions')or[]))
        con={round(q['at'],9):q['connector_id'] for q in s['connectors']}
        for q in con:cuts.add(q)
        for v,bt in flags:
            if 'is_tunnel' in v or 'is_bridge' in v:cuts.update(bt)
        for v,bt in lev:cuts.update(bt)
        cuts=sorted(cuts)
        for a,b in zip(cuts,cuts[1:]):
            if b-a<1e-7:continue
            mid=(a+b)/2
            if any('is_tunnel' in v and bt[0]<=mid<=bt[1] for v,bt in flags):continue
            lv=max([v for v,bt in lev if bt[0]<=mid<=bt[1]] or [0])
            if lv<0:continue
            e=substring(g,a,b,normalized=True)
            if e.length<.05 or not B.contains(e.centroid):continue
            br=any('is_bridge' in v and bt[0]<=mid<=bt[1] for v,bt in flags)
            w=(WID1.get(c) if ow else None) or WID[c]
            if sub=='link':w=6.5
            if sub=='alley':w=4.5
            k=c
            if opt.get('viaduct') and c=='motorway':k='viaduct'
            segs.append(dict(g=e,c=k,w=w,ow=ow,n=name(s),br=br,a=con.get(round(a,9),s['id']+str(a)),b=con.get(round(b,9),s['id']+str(b)),lv=lv))
    # fit narrow streets between the real buildings, and drop buildings that sit on a carriageway
    T=STRtree([g for g,_ in blds]);kill=set()
    for s in segs:
        if s['c']=='viaduct':continue
        need=1.9 if s['w']<8 else s['w']/2
        for i in T.query(s['g'].buffer(need)):
            d=blds[i][0].distance(s['g'])
            if d<need:kill.add(int(i))
    keep=[b for i,b in enumerate(blds) if i not in kill];T=STRtree([g for g,_ in keep])
    for s in segs:
        if s['w']>=8 or s['c']=='viaduct':continue
        q=T.query(s['g'].buffer(s['w']/2+.3))
        if len(q):s['w']=max(3.8,min(s['w'],2*min(keep[i][0].distance(s['g']) for i in q)-.3))
    # graph: ids for connectors, keep the largest connected drivable part flagged
    ids={};nid=lambda k:ids.setdefault(k,len(ids))
    E=[]
    for s in segs:
        if s['c']=='viaduct':continue
        s['ia'],s['ib']=nid(s['a']),nid(s['b']);E.append(s)
    par=list(range(len(ids)))
    def f(i):
        while par[i]!=i:par[i]=par[par[i]];i=par[i]
        return i
    for s in E:
        if s['c']!='pedestrian':par[f(s['ia'])]=f(s['ib'])
    main=collections.Counter(f(s['ia']) for s in E if s['c']!='pedestrian').most_common(1)[0][0]
    # terrain
    H=None;out={}
    if opt.get('terrain'):
        from scipy.ndimage import gaussian_filter,map_coordinates
        from scipy.spatial import cKDTree
        px,A=tiles(la0,lo0,R+600,14);A0=A
        st=opt['terrain'];ext=R+240;n=int(2*ext/st)+1;xs=np.linspace(-ext,ext,n);X,Z=np.meshgrid(xs,xs)
        ll=lambda X,Z:(la0-Z/ky,lo0+X/kx)
        def samp(A,px,X,Z):
            la,lo=ll(X,Z);s=np.sin(np.radians(la));o=px(la0,lo0);z=2**ZM*256
            u=(lo+180)/360*z;v=(.5-np.log((1+s)/(1-s))/(4*math.pi))*z
            s0=math.sin(math.radians(la0));u0=(lo0+180)/360*z;v0=(.5-math.log((1+s0)/(1-s0))/(4*math.pi))*z
            return map_coordinates(A,[v-v0+o[1],u-u0+o[0]],order=1,mode='nearest')
        ZM=14;Hs=samp(gaussian_filter(A,opt['sig']),px,X,Z);base=float(Hs.min())
        def at(H,x,z):
            return map_coordinates(H,[(np.asarray(z)+ext)/(xs[1]-xs[0]),(np.asarray(x)+ext)/(xs[1]-xs[0])],order=1,mode='nearest')
        # resample roads, smooth heights along the network
        pts=[];pi={};nb=[]
        def add(k,x,z):
            if k in pi:return pi[k]
            pi[k]=len(pts);pts.append((x,z));nb.append([]);return pi[k]
        for i,s in enumerate(E):
            g=s['g'];k=max(1,int(g.length/12));q=[g.interpolate(j/k,normalized=True) for j in range(k+1)];s['g']=LineString([(p.x,p.y) for p in q]) if k>0 else g
            I=[add(('n',s['ia']),q[0].x,q[0].y)]+[add((i,j),q[j].x,q[j].y) for j in range(1,k)]+[add(('n',s['ib']),q[-1].x,q[-1].y)];s['pi']=I
            for a,b in zip(I,I[1:]):nb[a].append(b);nb[b].append(a)
        XY=np.array(pts);h0=at(Hs,XY[:,0],XY[:,1]);h=h0.copy()
        a=np.repeat(np.arange(len(nb)),[len(q) for q in nb]);b=np.array([j for q in nb for j in q]);cnt=np.maximum(1,np.bincount(a,minlength=len(nb)))
        for _ in range(140):h=.985*(.5*h+.5*np.bincount(a,h[b],minlength=len(nb))/cnt)+.015*h0
        # blend the ground to the road
        w=np.zeros(len(pts))
        for s in E:
            for i in s['pi']:w[i]=max(w[i],s['w'])
        dens=[];dh=[];dw=[]
        for s in E:
            for i,j in zip(s['pi'],s['pi'][1:]):
                for t in(0,.25,.5,.75):dens.append(XY[i]*(1-t)+XY[j]*t);dh.append(h[i]*(1-t)+h[j]*t);dw.append(s['w'])
        K=cKDTree(np.array(dens));d,ix=K.query(np.c_[X.ravel(),Z.ravel()],k=6);dh=np.array(dh)[ix];dw=np.array(dw)[ix]
        q=1/np.maximum(d,3)**3;rh=(dh*q).sum(1)/q.sum(1);near=d[:,0]-dw[:,0]/2
        t=np.clip((near-st*.95)/26,0,1);t=t*t*(3-2*t);low=np.where(near<st*1.1,np.minimum(rh,dh.min(1)),rh)
        Hn=(Hs.ravel()*t+(low-.35)*(1-t)).reshape(Hs.shape)
        for s in E:s['h']=[round(float(h[i]-base),2) for i in s['pi']]
        H=Hn-base
        ZM=11;half=26000;px2,A2=tiles(la0,lo0,half*1.02,11);n2=201;x2=np.linspace(-half,half,n2);X2,Z2=np.meshgrid(x2,x2);F=samp(gaussian_filter(A2,.7),px2,X2,Z2)-base
        out['terrain']=dict(n=n,ext=ext,fn=n2,fext=half,base=base)
        raw=np.concatenate([np.clip(H*8,-32000,32000).astype('<i2').ravel(),np.clip(F*3,-32000,32000).astype('<i2').ravel()]).tobytes();import base64;json.dump({'b64':base64.b64encode(raw).decode()},open(f'{OUT}/{m}.terrain.json','w'))
    names=[''];ni={'':0}
    def nm(x):
        if x not in ni:ni[x]=len(names);names.append(x)
        return ni[x]
    r1=lambda v:round(v*10)
    def line(c):
        o=[];px=pz=0
        for x,z in c:X_,Z_=r1(x),r1(z);o+=[X_-px,Z_-pz];px,pz=X_,Z_
        return o
    roads=[]
    for s in segs:
        g=s['g'] if H is not None and s['c']!='viaduct' else s['g'].simplify(.25)
        k=CLS.index(s['c']);v=s['c']=='viaduct'
        r=[k,round(s['w'],1),nm(s['n']),(1 if s['ow'] else 0)|(2 if s['br'] else 0)|(4 if not v and s['c']!='pedestrian' and f(s['ia'])==main else 0),-1 if v else s['ia'],-1 if v else s['ib'],line(g.coords)]
        if 'h' in s:r.append([round(h*20) for h in s['h']])
        roads.append(r)
    bl=[]
    for g,b in keep:
        k=b.get('subtype') or '';a=g.area;H_=b.get('height');fl=b.get('num_floors')
        if not H_:
            if fl:H_=fl*3.3
            else:
                lo,hi=opt['floors'];q=rnd.random();fl=lo+(hi-lo)*q**1.7*(1 if a>120 else .7)
                if a>900 and m in('karachi','dubai','tokyo','newyork') and k!='religious':fl*=1.5
                H_=max(1,round(fl))*3.2+rnd.random()*.8
        c=list(g.exterior.coords)[:-1]
        if Polygon(c).exterior.is_ccw:c=c[::-1]
        t={'residential':1,'commercial':2,'religious':3,'education':4,'medical':4,'industrial':5,'civic':6,'entertainment':2,'transportation':6}.get(k,0)
        e=[r1(max(2.6,H_)),t,line(c)]
        if name(b) or t==3:e.append(name(b) or '')
        bl.append(e)
    def polys(src,test):
        o=[]
        for u in src:
            k=test(u)
            if k is None:continue
            g=geom(u['geometry'])
            if g.geom_type=='LineString':
                if k!='w' or u['class'] in('drain','ditch','stream') and m!='hunza':continue
                g=g.buffer(dict(river=9,canal=7).get(u['class'],2.5))
            if g.geom_type not in('Polygon','MultiPolygon'):continue
            try:g=g.buffer(0).intersection(box(-R-900,-R-900,R+900,R+900)).simplify(1.2)
            except Exception:continue
            for q in getattr(g,'geoms',[g]):
                if q.geom_type=='Polygon' and q.area>30:o.append([line(q.exterior.coords[:-1])]+[line(h.coords[:-1]) for h in q.interiors if Polygon(h).area>60])
        return o
    W=L('water');U=L('land_use');G=L('land')
    water=polys(W,lambda u:'w' if u['class'] not in('swimming_pool','sea') or u['geometry']['type']!='Polygon' and u['class']=='sea' else None)
    GR={'grass','park','garden','cemetery','pitch','golf_course','recreation_ground','flowerbed','meadow','farmland','orchard','grassland','wood','forest','scrub','shrubbery','village_green','fairway','green','rough','nature_reserve','playground','track','dog_park','allotments','farm','greenfield'}
    green=polys(U+G,lambda u:'g' if u['class'] in GR else None)
    plaza=polys(U,lambda u:'p' if u['class'] in('pedestrian','plaza','square') else None)
    sand=polys(G+U,lambda u:'s' if u['class'] in('sand','beach','construction','brownfield','bare_rock','shingle') else None)
    trees=[]
    for u in G:
        g=geom(u['geometry'])
        if u['subtype']=='tree':
            q=[g] if g.geom_type=='Point' else [g.interpolate(d) for d in np.arange(0,g.length,9)]
            for p in q:
                if abs(p.x)<R and abs(p.y)<R:trees+=[r1(p.x),r1(p.y)]
    out.update(id=m,lat=la0,lon=lo0,R=R,names=names,classes=CLS,roads=roads,buildings=bl,water=water,green=green,plaza=plaza,sand=sand,trees=trees)
    s=json.dumps(out,separators=(',',':'),ensure_ascii=False);open(f'{OUT}/{m}.json','w').write(s)
    print(m,'roads',len(roads),'km',round(sum(s['g'].length for s in segs)/1000),'main',sum(1 for r in roads if r[3]&4),'bld',len(bl),'killed',len(kill),'water',len(water),'green',len(green),'trees',len(trees)//2,'KB',len(s)//1024,'terrain' if H is not None else '')
for m in sys.argv[3:]:build(m)
