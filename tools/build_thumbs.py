import json,os
os.makedirs('assets/maps/thumbs',exist_ok=True)
for f in os.listdir('assets/maps'):
    if not f.endswith('.json') or 'terrain' in f: continue
    D=json.load(open('assets/maps/'+f));R=D['R'];C=D['classes']
    def un(a):
        o=[];x=z=0
        for i in range(0,len(a),2):
            x+=a[i];z+=a[i+1];o.append((x/10/R*100,z/10/R*100))
        return o
    from shapely.geometry import LineString
    rk={'motorway':0,'trunk':0,'viaduct':0,'primary':1,'secondary':2,'tertiary':3,'residential':4,'unclassified':4}
    r=[]
    for q in D['roads']:
        k=rk.get(C[q[0]],9)
        if k>(4 if D['id'] in('hunza',) else 3):continue
        p=un(q[6]);p=list(LineString(p).simplify(.4).coords)
        if all(abs(b)>64 for a,b in p):continue
        r.append([k,[round(v,1) for c in p for v in c]])
    w=[[round(v,1) for c in LineString(un(q[0])).simplify(.5).coords for v in c] for q in D['water']]
    r.sort(key=lambda a:-a[0]);json.dump(dict(r=r,w=[a for a in w if len(a)>6]),open(f"assets/maps/thumbs/{D['id']}.json",'w'),separators=(',',':'))
