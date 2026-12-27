// People on foot. Every character is skinned on the graphics card from a small texture of poses, so a crowd costs one draw call per outfit.
import * as T from 'three';import {clamp,damp,wrap,rng} from './util.js';
export const CAST={pk:['male_adult_15','female_adult_06','male_adult_12','female_adult_10','male_adult_17','female_adult_16','male_adult_09'],dubai:['male_adult_19','female_adult_10','business_male_01','female_adult_05','male_adult_15'],world:['male_adult_03','female_adult_02','business_male_01','female_adult_08','male_adult_04','female_adult_05','male_adult_08','male_adult_09']};
export const HEROES=[['male_adult_03','Casual'],['male_adult_15','Shalwar kameez'],['female_adult_05','Denim'],['female_adult_06','Shalwar and scarf'],['business_male_01','Suit'],['female_adult_02','City'],['male_adult_08','Street']];
const tl=new T.TextureLoader();const cache=new Map();
const DEF=`attribute vec4 aB,aW,iQ,iA;attribute vec3 iP;uniform highp sampler2D tB;
vec4 bt(int b,int r,int f){return texelFetch(tB,ivec2(b*3+r,f),0);}
void sk(int f,inout vec3 p,inout vec3 n){vec4 a=vec4(0.),b=a,c=a;for(int i=0;i<4;i++){float w=aW[i];if(w<.004)continue;int j=int(aB[i]+.5);a+=bt(j,0,f)*w;b+=bt(j,1,f)*w;c+=bt(j,2,f)*w;}vec4 q=vec4(p,1.);p=vec3(dot(a,q),dot(b,q),dot(c,q));n=vec3(dot(a.xyz,n),dot(b.xyz,n),dot(c.xyz,n));}
vec3 qr(vec4 q,vec3 v){return v+2.*cross(q.xyz,cross(q.xyz,v)+q.w*v);}`;
const POS=`vec3 p0=position,n0=vec3(0.,1.,0.),p1=position,n1=n0;
#ifdef PN
n0=n1=normal;
#endif
sk(int(iA.x),p0,n0);sk(int(iA.y),p1,n1);vec3 pp=qr(iQ,mix(p0,p1,iA.z))+iP,nn=qr(iQ,normalize(mix(n0,n1,iA.z)));`;
async function load(id){if(cache.has(id))return cache.get(id);const p=(async()=>{const[b,map]=await Promise.all([fetch(`assets/people/${id}.bin`).then(r=>{if(!r.ok)throw Error(id);return r.arrayBuffer()}),tl.loadAsync(`assets/people/${id}.webp`)]);map.colorSpace=T.SRGBColorSpace;map.flipY=false;map.anisotropy=4;const n=new DataView(b).getUint32(0,true),h=JSON.parse(new TextDecoder().decode(new Uint8Array(b,4,n))),o=4+n;
 const nf=h.frames.reduce((a,c)=>a+c,0),src=new Int16Array(b,o+h.f[0],h.f[1]),F=new Float32Array(h.nb*3*nf*4);for(let i=0;i<src.length;i++)F[i]=src[i]/8192;const tB=new T.DataTexture(F,h.nb*3,nf,T.RGBAFormat,T.FloatType);tB.needsUpdate=true;
 const lods=h.lods.map(l=>{const g=new T.InstancedBufferGeometry(),A=(a,k,nm)=>new T.BufferAttribute(a,k,nm);const P=new Int16Array(b,o+l.p[0],l.p[1]),fp=new Float32Array(P.length);for(let i=0;i<P.length;i++)fp[i]=P[i]/10000;g.setAttribute('position',A(fp,3));g.setAttribute('normal',A(new Int8Array(b,o+l.nr[0],l.nr[1]),4,true));g.setAttribute('uv',A(new Uint16Array(b,o+l.uv[0],l.uv[1]),2,true));g.setAttribute('aB',A(new Uint8Array(b,o+l.j[0],l.j[1]),4));g.setAttribute('aW',A(new Uint8Array(b,o+l.w[0],l.w[1]),4,true));g.setIndex(A(new Uint16Array(b,o+l.i[0],l.i[1]),1));return g});
 return{id,h,map,tB,lods,at:[0,h.frames[0],h.frames[0]+h.frames[1]]}})();cache.set(id,p);p.catch(()=>cache.delete(id));return p}
const CAP=40;
export class Crowd{
 constructor(scene){this.scene=scene;this.c=new Map();this.g=new T.Group();scene.add(this.g)}
 async load(ids){await Promise.all(ids.map(async id=>{if(this.c.has(id))return;const D=await load(id).catch(e=>{console.warn('person',e.message)});if(!D||this.c.has(id)||this.dead)return;const patch=(m,d)=>{m.onBeforeCompile=s=>{s.uniforms.tB={value:D.tB};s.vertexShader=(d?'':'#define PN\n')+s.vertexShader.replace('#include <common>','#include <common>\n'+DEF).replace(d?'#include <begin_vertex>':'#include <beginnormal_vertex>',POS+(d?'vec3 transformed=pp;':'vec3 objectNormal=nn;'));if(!d)s.vertexShader=s.vertexShader.replace('#include <begin_vertex>','vec3 transformed=pp;');
    // a little light passes through skin and cloth edges
    if(!d)s.fragmentShader=s.fragmentShader.replace('#include <emissivemap_fragment>','#include <emissivemap_fragment>\nfloat rimS=pow(1.-max(dot(normal,normalize(vViewPosition)),0.),3.);totalEmissiveRadiance+=diffuseColor.rgb*vec3(.32,.17,.11)*rimS*.5;')};return m};
   const mat=patch(new T.MeshStandardMaterial({map:D.map,alphaTest:.5,roughness:.82,side:T.DoubleSide})),dm=patch(new T.MeshDepthMaterial({depthPacking:T.RGBADepthPacking,map:D.map,alphaTest:.5}),1);
   const ms=D.lods.map((g0,l)=>{const g=new T.InstancedBufferGeometry();g.index=g0.index;for(const k in g0.attributes)g.setAttribute(k,g0.attributes[k]);for(const[k,n]of[['iP',3],['iQ',4],['iA',4]]){const a=new T.InstancedBufferAttribute(new Float32Array(CAP*n),n);a.setUsage(T.DynamicDrawUsage);g.setAttribute(k,a)}g.instanceCount=0;const m=new T.Mesh(g,mat);m.customDepthMaterial=dm;m.castShadow=l===0;m.receiveShadow=true;m.frustumCulled=false;m.visible=false;this.g.add(m);return m});this.c.set(id,{D,ms,mat,dm})}))}
 has(id){return this.c.has(id)}
 // a: {id,x,y,z,yaw,tilt,ta,clip 0 idle 1 walk 2 run,ph phase seconds}
 draw(list,cam,dt){for(const[id,C]of this.c){let n0=0,n1=0;const D=C.D;for(const a of list){if((this.c.has(a.id)?a.id:this.any())!==id||a.hide)continue;const dx=a.x-cam.x,dz=a.z-cam.z,d2=dx*dx+dz*dz;if(d2>16900)continue;const l=d2<260?0:1;if((l?n1:n0)>=CAP)continue;const k=l?n1++:n0++,g=C.ms[l].geometry.attributes;
    if(a.clip!==a.pc){a.pf=a.lf||0;a.mx=0;a.pc=a.clip;a.ph=0}a.ph=(a.ph||0)+dt*(a.rate??1);a.mx=Math.min(1,(a.mx??1)+dt*6);const nf=D.h.frames[a.clip],t=(a.ph/D.h.dur[a.clip]%1+1)%1*nf,f0=t|0;let A=D.at[a.clip]+f0,B=D.at[a.clip]+(f0+1)%nf,m=t-f0;a.lf=A;if(a.mx<1){A=a.pf;B=a.lf;m=a.mx}
    g.iP.setXYZ(k,a.x,a.y,a.z);const hy=a.yaw/2,sy=Math.sin(hy),cy=Math.cos(hy);if(a.tilt){const h=a.tilt/2,s=Math.sin(h),c=Math.cos(h),ax=Math.cos(a.ta),az=-Math.sin(a.ta);g.iQ.setXYZW(k,s*ax*cy-s*az*sy,c*sy,s*az*cy+s*ax*sy,c*cy)}else g.iQ.setXYZW(k,0,sy,0,cy);g.iA.setXYZW(k,A,B,m,0)}
   [n0,n1].forEach((n,l)=>{const m=C.ms[l];m.visible=n>0;m.geometry.instanceCount=n;if(n)for(const k of['iP','iQ','iA'])m.geometry.attributes[k].needsUpdate=true})}}
 any(){return this.c.keys().next().value}
 dispose(){this.dead=1;this.g.removeFromParent();for(const C of this.c.values()){C.ms.forEach(m=>m.geometry.dispose());C.mat.dispose();C.dm.dispose()}this.c.clear()}
}
// Walkers who use the pavements, jump out of the way, get knocked down, get up and run from trouble.
export class People{
 constructor(W,scene,n){this.W=W;this.n=n;this.crowd=new Crowd(scene);this.L=[];this.extra=[];const d=W.def;this.ids=CAST[d.pk?'pk':d.id]||CAST[d.cast]||CAST.world;this.pool=W.edges.filter(e=>e.rank>=1&&e.rank<=6&&e.w>=4&&e.len>12&&!e.br)}
 async load(more=[]){await this.crowd.load([...new Set([...more,...this.ids.slice(0,this.n>30?7:this.n>15?5:3)])]);this.ids=this.ids.filter(i=>this.crowd.has(i))}
 off(e,s){return s*(e.w/2+(e.pv?e.sw*.55:1.1))}
 // only streets around the player are worth trying
 spawn(P,first){if(!this.nb||Math.hypot(P.x-this.nb.x,P.z-this.nb.z)>25){const S=new Set();for(let i=-6;i<=6;i++)for(let j=-6;j<=6;j++)for(const[e]of this.W.rgrid.at(P.x+i*20,P.z+j*20))if(e.rank>=1&&e.rank<=6&&e.w>=4&&e.len>12&&!e.br)S.add(e);this.nb={x:P.x,z:P.z,L:[...S]}}const N=this.nb.L;for(let k=0;k<10;k++){const e=N[Math.random()*N.length|0];if(!e)return;const s=Math.random()*e.len,q=this.W.along(e,s,{}),d=Math.hypot(q.x-P.x,q.z-P.z);if(d>125||d<(first?8:45))continue;const sd=Math.random()<.5?1:-1;this.L.push(this.make(e,s,sd));return true}}
 make(e,s,sd){const o=this.off(e,sd)+(Math.random()-.5)*.6,q=this.W.along(e,s,{}),dir=Math.random()<.5?1:-1;return{id:this.ids[Math.random()*this.ids.length|0],e,s,sd,o,dir,x:q.x+q.dz*o,z:q.z-q.dx*o,y:q.y,yaw:Math.atan2(q.dx*dir,q.dz*dir),v:0,sp:.9+Math.random()*.45,clip:0,ph:Math.random()*9,idle:Math.random()<.22?4+Math.random()*20:0,st:'walk',tilt:0,ta:0,vx:0,vy:0,vz:0,t:0}}
 near(x,z,r){let b=null,bd=r;for(const p of this.L){if(p.st==='down')continue;const d=Math.hypot(p.x-x,p.z-z);if(d<bd){bd=d;b=p}}return b}
 scare(x,z,r){for(const p of this.L)if(p.st==='walk'&&Math.hypot(p.x-x,p.z-z)<r){p.st='flee';p.t=5+Math.random()*5;p.yaw=Math.atan2(p.x-x,p.z-z)+(Math.random()-.5)*.8}}
 // cars: things that can hurt people. on(p,speed,car) is called when someone is knocked over
 update(dt,P,cars,cam,on){const W=this.W;if(this.ids.length&&this.L.length<this.n)for(let i=0;i<(P.first?this.n:1);i++)this.spawn(P,P.first);for(let i=this.L.length-1;i>=0;i--){const p=this.L[i],dx=p.x-P.x,dz=p.z-P.z,d2=dx*dx+dz*dz;if(d2>26000||p.gone&&d2>900){this.L.splice(i,1);continue}
   if(p.st!=='down')for(const c of cars){const rx=p.x-c.x,rz=p.z-c.z,r2=rx*rx+rz*rz;if(r2>900)continue;const sp=Math.hypot(c.vx,c.vz),s=Math.sin(c.yaw),k=Math.cos(c.yaw),f=rx*s+rz*k,l=rx*k-rz*s;if(Math.abs(f)<c.hl+.3&&Math.abs(l)<c.hw+.28&&Math.abs(p.y-c.y)<1.6){if(sp>3){p.st='down';p.t=5+Math.random()*3;p.vx=c.vx*.75+(Math.random()-.5)*2;p.vz=c.vz*.75+(Math.random()-.5)*2;p.vy=Math.min(6,1.6+sp*.16);p.ta=Math.atan2(c.vx,c.vz);p.tv=3+sp*.22;p.clip=2;p.rate=.5;on(p,sp,c);break}else{p.x+=(l>0?k:-k)*dt*2;p.z-=(l>0?s:-s)*dt*2}}
    // step aside when a car is about to arrive
    else if(sp>5&&f*Math.sign(c.vx*s+c.vz*k)>0&&Math.abs(l)<c.hw+1.1&&Math.abs(f)/sp<1.15&&p.st!=='dodge'){p.st='dodge';p.t=.85;p.yaw=c.yaw+(l>0?1:-1)*Math.PI/2;p.yelp=c===cars[0]}}
   if(p.st==='down'){p.t-=dt;if(p.tilt<1.5&&!p.up){p.tilt=Math.min(1.5,p.tilt+p.tv*dt)}p.vy-=12*dt;p.x+=p.vx*dt;p.z+=p.vz*dt;p.y+=p.vy*dt;const g=W.surface(p.x,p.z,S).y+(p.tilt>.8?.14:0);if(p.y<g){p.y=g;p.vy=p.vy<-3?-p.vy*.25:0;const f=Math.exp(-5*dt);p.vx*=f;p.vz*=f}this.push(p);if(p.t<1.3){p.up=1;p.clip=0;p.rate=1;p.tilt=Math.max(0,p.tilt-dt*1.3)}if(p.t<=0){p.st='flee';p.t=7;p.up=0;p.tilt=0;p.yaw=Math.atan2(p.x-P.x,p.z-P.z)}continue}
   if(p.st==='walk'){if(p.idle>0){p.idle-=dt;p.clip=0;p.v=0;p.rate=1}else{p.v=p.sp;p.clip=1;p.rate=p.sp/1.0;p.s+=p.dir*p.v*dt;if(p.s<0||p.s>p.e.len){const n=W.nodes[p.dir>0?p.e.b:p.e.a],c=n.e.filter(e=>e!==p.e&&e.rank<=6&&e.rank>=1&&e.w>=4&&!e.br);if(!c.length||Math.random()<.15){p.dir*=-1;p.s=clamp(p.s,0,p.e.len)}else{let b=null,bd=1e9,q={};for(const e of c)for(const sd of[-1,1]){const o=this.off(e,sd),st=e.a===n.i;W.along(e,st?1:e.len-1,q);const d=Math.hypot(q.x+q.dz*o-p.x,q.z-q.dx*o-p.z)*(.6+Math.random()*.8);if(d<bd){bd=d;b=[e,sd,st]}}p.e=b[0];p.sd=b[1];p.o=this.off(b[0],b[1])+(Math.random()-.5)*.6;p.dir=b[2]?1:-1;p.s=b[2]?.5:p.e.len-.5}}
     W.along(p.e,p.s+p.dir*1.2,S2);const tx=S2.x+S2.dz*p.o,tz=S2.z-S2.dx*p.o,ty=Math.atan2(tx-p.x,tz-p.z);p.yaw+=wrap(ty-p.yaw)*Math.min(1,dt*5);const far=Math.hypot(tx-p.x,tz-p.z);if(far>14){p.x=tx;p.z=tz}else if(far>3.5){p.v=2.6;p.clip=2;p.rate=.9}p.x+=Math.sin(p.yaw)*p.v*dt;p.z+=Math.cos(p.yaw)*p.v*dt}}
   else{p.t-=dt;p.v=p.st==='dodge'?4.4:3.6;p.clip=2;p.rate=p.v/2.9;const x=p.x,z=p.z;p.x+=Math.sin(p.yaw)*p.v*dt;p.z+=Math.cos(p.yaw)*p.v*dt;this.push(p);if(Math.hypot(p.x-x,p.z-z)<p.v*dt*.4)p.yaw+=dt*4;if(p.t<=0){p.st='walk';p.idle=p.idle>0?p.idle:1;const r=W.road(p.x,p.z);if(r&&r.s<12&&r.e.rank<=6&&r.e.rank>=1){p.e=r.e;p.s=r.e.cum[r.i]+r.t*(r.e.cum[r.i+1]-r.e.cum[r.i]);p.sd=r.d>0?1:-1;p.o=this.off(r.e,p.sd)}else p.gone=1}}
   p.y=damp(p.y,W.surface(p.x,p.z,S).y,12,dt)}
  this.crowd.draw(this.extra.length?[...this.extra,...this.L]:this.L,cam,dt)}
 push(p,r=.32){for(const w of this.W.wgrid.at(p.x,p.z)){if(w[4]!==undefined&&p.y>w[4]-.3)continue;const dx=w[2]-w[0],dz=w[3]-w[1],l=dx*dx+dz*dz||1e-6,t=clamp(((p.x-w[0])*dx+(p.z-w[1])*dz)/l,0,1),ex=p.x-w[0]-dx*t,ez=p.z-w[1]-dz*t,d=Math.hypot(ex,ez);if(d<r&&d>1e-5){p.x+=ex/d*(r-d);p.z+=ez/d*(r-d)}}}
 dispose(){this.crowd.dispose()}
}
const S={},S2={};
