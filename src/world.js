import * as T from 'three';import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js';
import {rng,Grid,clamp,lerp,smooth} from './util.js';import {landmarks} from './landmarks.js';
const RANK={motorway:0,trunk:0,primary:1,secondary:2,tertiary:3,residential:4,unclassified:4,living_street:5,service:6,track:6,pedestrian:7,viaduct:8};
const tl=new T.TextureLoader();
export const tex=(f,srgb=1,rep=1)=>{const t=tl.load('assets/tex/'+f+'.webp');t.wrapS=t.wrapT=rep?T.RepeatWrapping:T.ClampToEdgeWrapping;t.anisotropy=8;if(srgb)t.colorSpace=T.SRGBColorSpace;return t};
let shared=null;
// Textures every map uses; loaded once.
async function common(){
 if(shared)return shared;
 const im=await tl.loadAsync('assets/tex/walls.webp');const c=document.createElement('canvas');c.width=512;c.height=4096;const g=c.getContext('2d',{willReadFrequently:true});g.drawImage(im.image,0,0);
 const d=g.getImageData(0,0,512,4096).data;const wa=new T.DataArrayTexture(new Uint8Array(d.buffer),512,512,8);wa.colorSpace=T.SRGBColorSpace;wa.wrapS=wa.wrapT=T.RepeatWrapping;wa.generateMipmaps=true;wa.minFilter=T.LinearMipmapLinearFilter;wa.magFilter=T.LinearFilter;wa.anisotropy=4;wa.needsUpdate=true;
 return shared={walls:wa,asphalt:tex('asphalt'),asphaltN:tex('asphalt_n',0),worn:tex('asphalt2'),grass:tex('grass'),dirt:tex('dirt'),rock:tex('rock'),pave:tex('pave'),trees:tex('trees',1,0),palm:palmTexture(),glow:glowTexture()};
}
export function glowTexture(){const c=document.createElement('canvas');c.width=c.height=128;const g=c.getContext('2d');const r=g.createRadialGradient(64,64,0,64,64,64);r.addColorStop(0,'rgba(255,255,255,1)');r.addColorStop(.25,'rgba(255,255,255,.55)');r.addColorStop(.6,'rgba(255,255,255,.13)');r.addColorStop(1,'rgba(255,255,255,0)');g.fillStyle=r;g.fillRect(0,0,128,128);return new T.CanvasTexture(c)}
function palmTexture(){const c=document.createElement('canvas');c.width=512;c.height=512;const g=c.getContext('2d'),R=rng(5);
 g.lineCap='round';for(let y=512;y>150;y-=5){const t=(512-y)/362;g.strokeStyle=`hsl(32,22%,${26+R()*14}%)`;g.lineWidth=17-7*t;g.beginPath();g.moveTo(256+Math.sin(t*2)*10-4,y);g.lineTo(256+Math.sin(t*2)*10+4,y-2);g.stroke()}
 for(let i=0;i<30;i++){const a=-Math.PI*(i/29)*1.5+.75,len=150+R()*60,cx=265,cy=148;let px=cx,py=cy;const li=20+R()*20;for(let k=1;k<=26;k++){const t=k/26,x=cx+Math.cos(a)*len*t,y=cy+Math.sin(a)*len*t*.8+t*t*95;g.strokeStyle=`hsl(${78+R()*16},38%,${li}%)`;g.lineWidth=3;g.beginPath();g.moveTo(px,py);g.lineTo(x,y);g.stroke();const L=34*Math.sin(Math.min(1,t*1.15)*Math.PI*.85+.25);g.lineWidth=2.2;const d=Math.atan2(y-py,x-px);for(const s of[-1,1]){g.beginPath();g.moveTo(x,y);g.lineTo(x+Math.cos(d+s*.9)*L,y+Math.sin(d+s*.9)*L+8);g.stroke()}px=x;py=y}}
 const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;t.anisotropy=4;return t}

export async function loadWorld(def,scene,Q,onProgress=()=>{}){
 const [S,D]=await Promise.all([common(),fetch(`assets/maps/${def.id}.json`).then(r=>{if(!r.ok)throw Error('map '+r.status);return r.json()})]);onProgress(.3);
 const W=new World(def,D,S,scene,Q);if(D.terrain){const b=await fetch(`assets/maps/${def.id}.terrain.json`).then(r=>r.json());const s=atob(b.b64),u=new Uint8Array(s.length);for(let i=0;i<s.length;i++)u[i]=s.charCodeAt(i);W.setTerrain(new Int16Array(u.buffer))}
 const steps=['roads','ground','buildings','street','trees','props'];for(let i=0;i<steps.length;i++){if(steps[i]==='street')W.late();W[steps[i]]();onProgress(.3+.7*(i+1)/steps.length);await new Promise(r=>setTimeout(r))}
 return W}

const undelta=(a)=>{const o=new Float32Array(a.length);let x=0,z=0;for(let i=0;i<a.length;i+=2){x+=a[i];z+=a[i+1];o[i]=x/10;o[i+1]=z/10}return o};
const clockwise=p=>{let s=0;const n=p.length;for(let i=0;i<n;i+=2){const j=(i+2)%n;s+=p[i]*p[j+1]-p[j]*p[i+1]}if(s>=0)return p;const o=new Float32Array(n);for(let i=0;i<n;i+=2){o[i]=p[n-2-i];o[i+1]=p[n-1-i]}return o};
// Growing typed geometry builder
class Geo{constructor(at={}){this.p=[];this.n=[];this.u=[];this.i=[];this.x=at.x?[]:null}
 v(x,y,z,nx,ny,nz,u,w,ex){this.p.push(x,y,z);this.n.push(nx,ny,nz);this.u.push(u,w);if(this.x)this.x.push(...ex);return this.p.length/3-1}
 quad(a,b,c,d){this.i.push(a,b,c,a,c,d)}
 build(name){const g=new T.BufferGeometry();g.setAttribute('position',new T.BufferAttribute(new Float32Array(this.p),3));g.setAttribute('normal',new T.BufferAttribute(new Int8Array(this.n.map(v=>Math.round(v*127))),3,true));g.setAttribute('uv',new T.BufferAttribute(new Float32Array(this.u),2));if(this.x)g.setAttribute(name,new T.BufferAttribute(new Float32Array(this.x),this.x.length/(this.p.length/3)));g.setIndex(new T.BufferAttribute(this.p.length/3>65535?new Uint32Array(this.i):new Uint16Array(this.i),1));return g}}

export class World{
 constructor(def,D,S,scene,Q){this.def=def;this.D=D;this.S=S;this.Q=Q;this.R=D.R;this.root=new T.Group();scene.add(this.root);this.U={night:{value:0},wet:{value:0},time:{value:0}};this.disp=[];
  this.edges=[];this.nodes=[];this.rgrid=new Grid(20);this.wgrid=new Grid(14);this.walls=[];this.lamps=[];this.R0=rng(def.id);
  const N=[];for(const r of D.roads){const cls=D.classes[r[0]],p=undelta(r[6]);const e={i:this.edges.length,cls,rank:RANK[cls],w:r[1],name:D.names[r[2]],ow:!!(r[3]&1),br:!!(r[3]&2),drive:!!(r[3]&4),a:r[4],b:r[5],p,h:r[7]?Float32Array.from(r[7],v=>v/20):null,n:p.length/2};
   e.cum=new Float32Array(e.n);for(let i=1;i<e.n;i++)e.cum[i]=e.cum[i-1]+Math.hypot(p[i*2]-p[i*2-2],p[i*2+1]-p[i*2-1]);e.len=e.cum[e.n-1];
   if(cls!=='viaduct'){for(const[k,j]of[[e.a,0],[e.b,e.n-1]]){const n=N[k]||(N[k]={i:k,x:p[j*2],z:p[j*2+1],y:e.h?e.h[j]:0,e:[]});n.e.push(e)}
    for(let i=0;i<e.n-1;i++){const x0=p[i*2],z0=p[i*2+1],x1=p[i*2+2],z1=p[i*2+3],m=e.w/2+3;this.rgrid.add(Math.min(x0,x1)-m,Math.min(z0,z1)-m,Math.max(x0,x1)+m,Math.max(z0,z1)+m,[e,i])}}
   this.edges.push(e)}
  this.nodes=N;this.driv=this.edges.filter(e=>e.drive);
 }
 setTerrain(a){const t=this.D.terrain;this.t=t;this.H=new Float32Array(t.n*t.n);for(let i=0;i<this.H.length;i++)this.H[i]=a[i]/8;this.F=new Float32Array(t.fn*t.fn);for(let i=0;i<this.F.length;i++)this.F[i]=a[this.H.length+i]/3;this.st=2*t.ext/(t.n-1);
  // cut the hillside back wherever a road runs through it
  const n=t.n,st=this.st,o={};for(const e of this.edges){if(!e.h)continue;const m=e.w/2+st*1.25;for(let s=0;s<=e.len;s+=st*.7){const q=this.along(e,s,o),i0=Math.ceil((q.x-m+t.ext)/st),i1=Math.floor((q.x+m+t.ext)/st),j0=Math.ceil((q.z-m+t.ext)/st),j1=Math.floor((q.z+m+t.ext)/st);for(let j=Math.max(0,j0);j<=Math.min(n-1,j1);j++)for(let i=Math.max(0,i0);i<=Math.min(n-1,i1);i++)if(Math.hypot(i*st-t.ext-q.x,j*st-t.ext-q.z)<m&&!e.br)this.H[j*n+i]=Math.min(this.H[j*n+i],q.y-.22)}}}
 land(x,z){if(!this.H)return 0;const t=this.t,u=clamp((x+t.ext)/this.st,0,t.n-1.001),v=clamp((z+t.ext)/this.st,0,t.n-1.001),i=u|0,j=v|0,a=u-i,b=v-j,H=this.H,n=t.n,h00=H[j*n+i],h10=H[j*n+i+1],h01=H[j*n+n+i],h11=H[j*n+n+i+1];
  return a+b<1?h00+(h10-h00)*a+(h01-h00)*b:h11+(h01-h11)*(1-a)+(h10-h11)*(1-b)}
 // nearest road under a point: {e,i,t,d(signed, + = left of travel),y} or null
 road(x,z,skip){let best=null,bs=1e9;for(const[e,i]of this.rgrid.at(x,z)){if(skip&&skip(e))continue;const p=e.p,x0=p[i*2],z0=p[i*2+1],dx=p[i*2+2]-x0,dz=p[i*2+3]-z0,l2=dx*dx+dz*dz||1e-6,t=clamp(((x-x0)*dx+(z-z0)*dz)/l2,0,1),ex=x-x0-dx*t,ez=z-z0-dz*t,d=Math.hypot(ex,ez),s=d-e.w/2;if(s<bs){bs=s;best={e,i,t,d:(ex*dz-ez*dx)>0?d:-d,s}}}
  if(best){const h=best.e.h;best.y=h?lerp(h[best.i],h[best.i+1],best.t):0}return best}
 inRoad(x,z,m,skip){for(const[e,i]of this.rgrid.at(x,z)){if(skip(e))continue;const p=e.p,x0=p[i*2],z0=p[i*2+1],dx=p[i*2+2]-x0,dz=p[i*2+3]-z0,l2=dx*dx+dz*dz||1e-6,t=clamp(((x-x0)*dx+(z-z0)*dz)/l2,0,1);if(Math.hypot(x-x0-dx*t,z-z0-dz*t)<e.w/2+m)return true}return false}
 // driving surface: height and what it is made of
 surface(x,z,out){const r=this.road(x,z);if(r&&r.s<.6){out.y=r.y+.05;out.k=0;out.road=r;return out}const g=this.land(x,z);
  if(this.H){if(r&&r.s<9){const f=smooth(.6,9,r.s);out.y=lerp(r.y,Math.max(g,g),f)+.02}else out.y=g}else out.y=0;
  out.road=r;out.k=this.mask(x,z,0)>.5&&!(r&&r.e.br)?2:this.mask(x,z,1)>.5||this.def.base!=='paved'?1:0;return out}
 mask(x,z,c){const m=this.mk;if(!m)return 0;const s=m.s,i=Math.floor((x+m.e)/(2*m.e)*s),j=Math.floor((z+m.e)/(2*m.e)*s);return i<0||j<0||i>=s||j>=s?0:m.d[(j*s+i)*4+c]/255}
 along(e,s,out={}){s=clamp(s,0,e.len);let i=0;const c=e.cum;if(e.n>12){let lo=0,hi=e.n-1;while(hi-lo>1){const m=(lo+hi)>>1;if(c[m]<=s)lo=m;else hi=m}i=lo}else while(i<e.n-2&&c[i+1]<s)i++;const t=(s-c[i])/((c[i+1]-c[i])||1),p=e.p;out.x=lerp(p[i*2],p[i*2+2],t);out.z=lerp(p[i*2+1],p[i*2+3],t);out.y=e.h?lerp(e.h[i],e.h[i+1],t):0;const dx=p[i*2+2]-p[i*2],dz=p[i*2+3]-p[i*2+1],l=Math.hypot(dx,dz)||1;out.dx=dx/l;out.dz=dz/l;return out}
 mesh(g,m,o={}){const k=new T.Mesh(g,m);k.receiveShadow=o.recv??true;k.castShadow=!!o.cast;k.matrixAutoUpdate=false;this.root.add(k);this.disp.push(g);return k}

 roads(){
  const C=400,ch=new Map();const G=(x,z,k)=>{const q=k+Math.floor(x/C)+','+Math.floor(z/C);let g=ch.get(q);if(!g)ch.set(q,g=new Geo({x:1}));return g};
  const off=(e,i)=>{const p=e.p,n=e.n;let ax=0,az=0;if(i>0){const l=Math.hypot(p[i*2]-p[i*2-2],p[i*2+1]-p[i*2-1])||1;ax+=(p[i*2]-p[i*2-2])/l;az+=(p[i*2+1]-p[i*2-1])/l}if(i<n-1){const l=Math.hypot(p[i*2+2]-p[i*2],p[i*2+3]-p[i*2+1])||1;ax+=(p[i*2+2]-p[i*2])/l;az+=(p[i*2+3]-p[i*2+1])/l}const l=Math.hypot(ax,az)||1;ax/=l;az/=l;let m=1;if(i>0&&i<n-1){const dx=p[i*2+2]-p[i*2],dz=p[i*2+3]-p[i*2+1],k=Math.hypot(dx,dz)||1;m=Math.min(1.6,1/Math.max(.4,(dx*ax+dz*az)/k))}return[az*m,-ax*m,ax,az]}; // left normal
  const pk=this.def.pk,flat=!this.H;const yellow=this.def.id==='newyork'||pk;
  for(const e of this.edges){const p=e.p,hw=e.w/2,ped=e.rank===7,via=e.rank===8;const N=[];for(let i=0;i<e.n;i++)N.push(off(e,i));e.nrm=N;
   const g=G(p[0],p[1],via?'v':ped?'p':'a');const Y=i=>via?9:(e.h?e.h[i]:0)+(ped?.035:.05);const w=e.rank>=5||e.rank===4&&e.w<5.6?1:0;
   let a=-1,b=-1;for(let i=0;i<e.n;i++){const x=p[i*2],z=p[i*2+1],y=Y(i),c=g.v(x+N[i][0]*hw,y,z+N[i][1]*hw,0,1,0,0,e.cum[i],[w]),d=g.v(x-N[i][0]*hw,y,z-N[i][1]*hw,0,1,0,1,e.cum[i],[w]);if(i)g.quad(a,b,d,c);a=c;b=d}
   if(!via)for(const i of[0,e.n-1]){const x=p[i*2],z=p[i*2+1],y=Y(i),c=g.v(x,y,z,0,1,0,.5,0,[w]);let q=-1;for(let k=0;k<=10;k++){const t=k/10*Math.PI*2,v=g.v(x+Math.cos(t)*hw,y,z+Math.sin(t)*hw,0,1,0,.5,0,[w]);if(k)g.i.push(c,v,q);q=v}}
   if(via)this.viaduct(e,G);
   if(ped||via)continue;
   if(e.br&&flat)this.deck(e,G(p[0],p[1],'c'));
   const line=[],cont=o=>{const s=o.a===e.a||o.b===e.a?e.a:o.a===e.b||o.b===e.b?e.b:-1;return s>=0&&this.nodes[s].e.length<=2},skip=o=>o===e||o.rank===7||cont(o);
   const mk=(o,wd,dash,gap,col)=>{const m=G(p[0],p[1],'m');for(let s=.2;s<e.len-.2;s+=dash+gap){const s1=Math.min(e.len,s+dash),q=this.along(e,s),r=this.along(e,s1),bx=q.x+q.dz*o,bz=q.z-q.dx*o,cx=r.x+r.dz*o,cz=r.z-r.dx*o;if(s1-s<.6||this.inRoad((bx+cx)/2,(bz+cz)/2,.25,skip)||this.inRoad(bx,bz,.1,skip)||this.inRoad(cx,cz,.1,skip))continue;const y=.066,k=wd/2;const A=m.v(bx+q.dz*k,q.y+y,bz-q.dx*k,0,1,0,0,0,[col]),B=m.v(cx+r.dz*k,r.y+y,cz-r.dx*k,0,1,0,0,1,[col]),Cc=m.v(cx-r.dz*k,r.y+y,cz+r.dx*k,0,1,0,1,1,[col]),Dd=m.v(bx-q.dz*k,q.y+y,bz+q.dx*k,0,1,0,1,0,[col]);m.quad(A,Dd,Cc,B)}};
   const step=flat?6:4;
   if(e.w>=6.8&&e.len>5){if(e.ow){const L=Math.max(1,Math.round(e.w/3.5));for(let k=1;k<L;k++)mk(-hw+e.w*k/L,.14,3,5,0)}else if(e.rank<=2&&yellow){mk(.14,.11,step,0,1);mk(-.14,.11,step,0,1)}else mk(0,.13,3,4,0);
    if(!e.ow&&e.w>=11)for(const s of[-1,1])mk(s*hw/2,.13,3,5,0);
    if(e.rank<=3||!flat){mk(hw-.35,.13,step,0,pk&&e.ow?1:0);mk(-hw+.35,.13,step,0,0)}}
   // raised pavement on city streets
   if(flat&&e.w>=5&&e.rank<=5&&!e.br){const m=G(p[0],p[1],'s'),sw=e.rank<=2?3:2,y=.13;for(const s of[-1,1]){let pa=null;const seg=3.5,n=Math.max(1,Math.ceil(e.len/seg));for(let k=0;k<=n;k++){const q=this.along(e,e.len*k/n);const j=Math.min(e.n-1,Math.max(0,e.cum.findIndex(c=>c>=e.len*k/n-.01)));const on=Math.abs(e.cum[j]-e.len*k/n)<.02&&j>0&&j<e.n-1?N[j]:[q.dz,-q.dx];const x=q.x+on[0]*s*hw,z=q.z+on[1]*s*hw,x2=q.x+on[0]*s*(hw+sw),z2=q.z+on[1]*s*(hw+sw);const bad=this.inRoad(x,z,.15,o=>o===e||cont(o))||this.inRoad(x2,z2,.1,o=>o===e||cont(o))||this.inRoad((x+x2)/2,(z+z2)/2,.2,o=>o===e||cont(o));
      if(bad){pa=null;continue}const u=e.len*k/n;const c0=m.v(x,.02,z,-on[0]*s,0,-on[1]*s,0,u,[1]),c1=m.v(x,y,z,-on[0]*s,0,-on[1]*s,.15,u,[1]),t0=m.v(x,y,z,0,1,0,.15,u,[0]),t1=m.v(x2,y,z2,0,1,0,sw,u,[0]),b0=m.v(x2,-.1,z2,on[0]*s,0,on[1]*s,sw+.2,u,[0]);
      if(pa){if(s>0){m.quad(pa[0],c0,c1,pa[1]);m.quad(pa[2],t0,t1,pa[3]);m.quad(pa[3],t1,b0,pa[4])}else{m.quad(pa[1],c1,c0,pa[0]);m.quad(pa[3],t1,t0,pa[2]);m.quad(pa[4],b0,t1,pa[3])}}pa=[c0,c1,t0,t1,b0]}}}
   // guard rail on mountain roads
   if(!flat&&e.w>=7)this.rail(e,G(p[0],p[1],'g'))
  }
  // zebra crossings where big streets meet
  if(flat)for(const n of this.nodes){if(!n)continue;const E=n.e.filter(e=>e.rank<=4);if(E.length<3)continue;for(const e of E){if(e.w<8||e.len<22)continue;const at=e.a===n.i;const o=Math.max(...E.filter(q=>q!==e).map(q=>q.w/2))+2.6;if(o>e.len/2)continue;const q=this.along(e,at?o:e.len-o);if(this.inRoad(q.x,q.z,1,k=>k===e))continue;const m=G(n.x,n.z,'m');for(let k=-e.w/2+.6;k<e.w/2-.3;k+=1.1){const cx=q.x+q.dz*k,cz=q.z-q.dx*k,l=1.5,w=.28;const P=(a,b)=>m.v(cx+q.dx*a+q.dz*b,.067,cz+q.dz*a-q.dx*b,0,1,0,0,0,[0]);m.quad(P(-l,w),P(-l,-w),P(l,-w),P(l,w))}}}
  const U=this.U,S=this.S;
  const am=new T.MeshStandardMaterial({map:S.asphalt,normalMap:S.asphaltN,normalScale:new T.Vector2(.5,.5),roughness:.95});
  am.onBeforeCompile=s=>{s.uniforms.wet=U.wet;s.uniforms.worn={value:S.worn};s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute float wr;varying float vWr;varying vec3 vP;').replace('#include <uv_vertex>','#include <uv_vertex>\nvWr=wr;vP=position;vMapUv=position.xz*.2;vNormalMapUv=vMapUv;');
   s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nuniform float wet;uniform sampler2D worn;varying float vWr;varying vec3 vP;'+NOISE).replace('#include <map_fragment>',`vec3 A=texture2D(map,vMapUv).rgb,B=texture2D(worn,vMapUv*.5).rgb;float n=vn(vP.xz*.05)*.6+vn(vP.xz*.31)*.4;float k=clamp(vWr*.75+smoothstep(.45,.75,n)*.55,0.,1.)*.5;vec3 c=mix(A,B*.8,k);c*=.62+.5*vn(vP.xz*.013+7.);float pud=smoothstep(.52,.7,vn(vP.xz*.11+3.))*wet;c*=1.-wet*.45;diffuseColor.rgb=mix(vec3(dot(c,vec3(.33))),c,.35)*1.75+.018;`)
   .replace('#include <roughnessmap_fragment>','float roughnessFactor=mix(roughness,mix(.42,.04,pud),wet);').replace('#include <normal_fragment_maps>','#include <normal_fragment_maps>\nnormal=normalize(mix(normal,normalize(vNormal),clamp(wet*.6+pud,0.,1.)));')};
  const mm=new T.MeshStandardMaterial({color:'#fff',roughness:.7,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2});
  mm.onBeforeCompile=s=>{s.uniforms.wet=U.wet;s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute float wr;varying float vWr;varying vec3 vP;').replace('#include <begin_vertex>','#include <begin_vertex>\nvWr=wr;vP=position;');s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying float vWr;varying vec3 vP;uniform float wet;'+NOISE).replace('#include <map_fragment>','float w=vn(vP.xz*3.)*.5+vn(vP.xz*.4)*.5;diffuseColor.rgb=mix(mix(vec3(.72),vec3(.75,.5,.07),vWr),vec3(.13),smoothstep(.5,.85,w)*.75)*(1.-wet*.3);')};
  const sm=new T.MeshStandardMaterial({map:S.pave,roughness:.92});sm.onBeforeCompile=s=>{s.uniforms.wet=U.wet;s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute float wr;varying float vWr;varying vec2 vS;varying vec3 vP;').replace('#include <uv_vertex>','#include <uv_vertex>\nvWr=wr;vS=uv;vP=position;vMapUv=position.xz*.35;');
   s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying float vWr;varying vec2 vS;varying vec3 vP;uniform float wet;'+NOISE).replace('#include <map_fragment>',`vec3 c=texture2D(map,vMapUv).rgb*${pk?'vec3(1.05,.98,.88)':'vec3(1.02)'};vec2 q=vS*vec2(1.6,1.6);vec2 f=abs(fract(q)-.5);float j=smoothstep(.46,.49,max(f.x,f.y))*(1.-smoothstep(.1,.5,max(fwidth(q.x),fwidth(q.y))));c*=1.-j*.35;c*=.75+.4*vn(vP.xz*.2);${pk?'if(vS.x<.3)c=mix(c,mod(floor(vS.y/1.2),2.)<1.?vec3(.62,.5,.06):vec3(.05),.75);':'if(vS.x<.3)c*=1.15;'}diffuseColor.rgb=c*(1.-wet*.35);`).replace('#include <roughnessmap_fragment>','float roughnessFactor=mix(roughness,.35,wet);')};
  const pm=sm.clone();pm.onBeforeCompile=s=>{s.uniforms.wet=U.wet;s.vertexShader=s.vertexShader.replace('#include <uv_vertex>','#include <uv_vertex>\nvMapUv=position.xz*.3;')};
  const cm=new T.MeshStandardMaterial({map:S.pave,color:'#b9b6ae',roughness:.9}),gm=new T.MeshStandardMaterial({color:'#c9ced2',metalness:.7,roughness:.45,side:T.DoubleSide});
  for(const[k,g]of ch){if(!g.i.length)continue;const m=this.mesh(g.build('wr'),{a:am,v:am,m:mm,s:sm,p:pm,c:cm,g:gm}[k[0]],{cast:k[0]==='c'||k[0]==='v'||k[0]==='g'});if(k[0]==='m')m.renderOrder=1}
 }
 box(g,x,y,z,ux,uz,l,w,h){const a=[];for(const[i,j]of[[-1,-1],[1,-1],[1,1],[-1,1]])a.push([x+ux*i*l/2+uz*j*w/2,z+uz*i*l/2-ux*j*w/2]);for(let k=0;k<4;k++){const p=a[k],q=a[(k+1)%4],nx=(q[1]-p[1]),nz=-(q[0]-p[0]),L=Math.hypot(nx,nz)||1;const s=-1;g.quad(g.v(p[0],y,p[1],s*nx/L,0,s*nz/L,0,0,[0]),g.v(q[0],y,q[1],s*nx/L,0,s*nz/L,L,0,[0]),g.v(q[0],y+h,q[1],s*nx/L,0,s*nz/L,L,h,[0]),g.v(p[0],y+h,p[1],s*nx/L,0,s*nz/L,0,h,[0]))}const t=a.map(p=>g.v(p[0],y+h,p[1],0,1,0,p[0],p[1],[0]));g.quad(t[0],t[1],t[2],t[3]);const b=a.map(p=>g.v(p[0],y,p[1],0,-1,0,p[0],p[1],[0]));g.quad(b[0],b[3],b[2],b[1])}
 viaduct(e,G){const p=e.p,g=G(p[0],p[1],'c');for(let i=0;i<e.n-1;i++){const dx=p[i*2+2]-p[i*2],dz=p[i*2+3]-p[i*2+1],l=Math.hypot(dx,dz);if(l<.1)continue;const mx=(p[i*2]+p[i*2+2])/2,mz=(p[i*2+1]+p[i*2+3])/2;this.box(g,mx,7.6,mz,dx/l,dz/l,l+.4,e.w,1.38);for(const s of[-1,1])this.box(g,mx+dz/l*s*e.w/2,8.6,mz-dx/l*s*e.w/2,dx/l,dz/l,l+.4,.25,1.5)}
  for(let s=10;s<e.len;s+=32){const q=this.along(e,s);if(this.inRoad(q.x,q.z,1,()=>false))continue;this.box(g,q.x,-.2,q.z,q.dx,q.dz,2,2.6,7.9);this.wallBox(q.x,q.z,q.dx,q.dz,2,2.6)}}
 wallBox(x,z,ux,uz,l,w){const a=[];for(const[i,j]of[[-1,-1],[1,-1],[1,1],[-1,1]])a.push([x+ux*i*l/2+uz*j*w/2,z+uz*i*l/2-ux*j*w/2]);for(let k=0;k<4;k++)this.wall(a[k][0],a[k][1],a[(k+1)%4][0],a[(k+1)%4][1])}
 wall(x0,z0,x1,z1){const w=[x0,z0,x1,z1];this.walls.push(w);this.wgrid.add(Math.min(x0,x1)-2,Math.min(z0,z1)-2,Math.max(x0,x1)+2,Math.max(z0,z1)+2,w)}
 deck(e,g){const p=e.p;for(let i=0;i<e.n-1;i++){const dx=p[i*2+2]-p[i*2],dz=p[i*2+3]-p[i*2+1],l=Math.hypot(dx,dz);if(l<.3)continue;const mx=(p[i*2]+p[i*2+2])/2,mz=(p[i*2+1]+p[i*2+3])/2,ux=dx/l,uz=dz/l;if(this.wet(mx,mz)){this.box(g,mx,-1.3,mz,ux,uz,l+.3,e.w+1.6,1.25);
    for(let s=-l/2;s<l/2;s+=4){const n=Math.min(4,l/2-s),c=s+n/2;for(const k of[-1,1]){const x=mx+ux*c+uz*k*(e.w/2+.6),z=mz+uz*c-ux*k*(e.w/2+.6);if(this.inRoad(x,z,.2,o=>o===e))continue;this.box(g,x,-.05,z,ux,uz,n+.05,.3,1.05);this.wall(x-ux*n/2,z-uz*n/2,x+ux*n/2,z+uz*n/2)}}}}}
 rail(e,g){for(let s=2;s<e.len-4;s+=4){const q=this.along(e,s),r=this.along(e,s+4);for(const k of[-1,1]){const o=k*(e.w/2+1.1),x=q.x+q.dz*o,z=q.z-q.dx*o,x1=r.x+r.dz*o,z1=r.z-r.dx*o,ox=q.x+q.dz*o*3.4,oz=q.z-q.dx*o*3.4;if(q.y-this.land(ox,oz)<3.2||this.inRoad(x,z,.5,c=>c===e)||this.inRoad(x1,z1,.5,c=>c===e))continue;const Y=[.45,.78];g.quad(g.v(x,q.y+Y[0],z,q.dz*-k,0,q.dx*k,0,0,[0]),g.v(x1,r.y+Y[0],z1,q.dz*-k,0,q.dx*k,1,0,[0]),g.v(x1,r.y+Y[1],z1,q.dz*-k,0,q.dx*k,1,1,[0]),g.v(x,q.y+Y[1],z,q.dz*-k,0,q.dx*k,0,1,[0]));this.box(g,x,q.y-.6,z,q.dx,q.dz,.12,.12,1.4);this.wall(x,z,x1,z1)}}}
 wet(x,z){return this.mask(x,z,0)>.3||this.waterNear?.(x,z)}

 paintMask(){const s=this.Q.mask||2048,e=this.R+(this.H?240:700);const c=document.createElement('canvas');c.width=c.height=s;const g=c.getContext('2d',{willReadFrequently:true});g.fillStyle=this.def.base==='grass'?'#00b000':'#000';g.fillRect(0,0,s,s);const k=s/(2*e),fill=(L,col)=>{g.fillStyle=col;for(const poly of L){g.beginPath();for(const r of poly){const p=undelta(r);for(let i=0;i<p.length;i+=2)i?g.lineTo((p[i]+e)*k,(p[i+1]+e)*k):g.moveTo((p[i]+e)*k,(p[i+1]+e)*k);g.closePath()}g.fill('evenodd')}};
  g.globalCompositeOperation='lighter';fill(this.D.plaza,'#0000ff');g.globalCompositeOperation='source-over';fill(this.D.green,'#00ff00');fill(this.D.water,'#ff0000');
  this.mk={s,e,d:g.getImageData(0,0,s,s).data};const t=new T.CanvasTexture(c);t.flipY=false;t.anisotropy=4;this.maskT=t;return t}
 ground(){
  const S=this.S,U=this.U,b=this.def.base;let g;const e=this.mk.e;
  const mat=new T.MeshStandardMaterial({roughness:1,polygonOffset:true,polygonOffsetFactor:1,polygonOffsetUnits:6});
  const cut=!this.H;
  const baseC={dirt:'mix(dt*vec3(1.25,1.12,.95),pv*vec3(1.,.93,.82),smoothstep(.35,.65,n2)*.8)',sand:'mix(dt*vec3(2.,1.75,1.4),pv*vec3(1.15,1.03,.85),smoothstep(.45,.6,n2)*.7)',paved:'pv*mix(.8,1.02,n2)',grass:'mix(gr,dt,smoothstep(.55,.8,n2)*.6)',mountain:'mt'}[b];
  mat.onBeforeCompile=s=>{Object.assign(s.uniforms,{wet:U.wet,time:U.time,tg:{value:S.grass},td:{value:S.dirt},tr:{value:S.rock},tp:{value:S.pave},tm:{value:this.maskT}});
   s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vP;varying vec3 vN;').replace('#include <begin_vertex>','#include <begin_vertex>\nvP=position;vN=normal;');
   s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vP;varying vec3 vN;uniform float wet,time;uniform sampler2D tg,td,tr,tp,tm;float isW=0.;'+NOISE).replace('#include <map_fragment>',`vec2 w=vP.xz;vec4 M=texture2D(tm,(w+${e.toFixed(1)})/${(2*e).toFixed(1)});if(abs(w.x)>${e.toFixed(1)}||abs(w.y)>${e.toFixed(1)})M=vec4(${b==='grass'?'0.,.7,0.,1.':'0.,0.,0.,1.'});
    ${cut?'if(M.r>.5)discard;':''}float n1=vn(w*.09),n2=vn(w*.021+9.)*.7+vn(w*.17)*.3;float D=length(vViewPosition);float fr=smoothstep(60.,260.,D);
    vec3 gr=mix(texture2D(tg,w*.23).rgb,texture2D(tg,w*.041).rgb,.35+.4*fr)*vec3(.74,.9,.6)*mix(.75,1.25,n1);vec3 dt=mix(texture2D(td,w*.19).rgb,texture2D(td,w*.031).rgb,.35+.4*fr)*mix(.8,1.2,n1);vec3 pv=mix(texture2D(tp,w*.12).rgb,texture2D(tp,w*.02).rgb,.4)*mix(.72,1.,n1);
    ${b==='mountain'||this.H?`vec3 N=normalize(vN);vec3 rk=mix(texture2D(tr,w*.05).rgb,texture2D(tr,vec2(w.x+w.y,vP.y*1.6)*.03).rgb,.55)*vec3(1.05,.97,.88);rk*=.8+.5*vn(w*.008);float alt=vP.y+${(this.D.terrain?.base||0).toFixed(1)}+(vn(w*.004)-.5)*500.;float sl=1.-N.y;`:''}
    ${b==='mountain'?`vec3 ter=mix(gr*vec3(1.05,1.,.75),dt*vec3(1.1,1.,.85),smoothstep(.35,.62,n2));vec3 mt=mix(ter,mix(dt*vec3(1.05,1.,.92),rk*1.15,.5+.4*n1),smoothstep(.06,.24,sl));mt=mix(mt,mix(rk,dt,.35),smoothstep(2650.,3100.,alt));mt=mix(mt,vec3(.86,.9,.96),smoothstep(3900.,4500.,alt)*smoothstep(.75,.35,sl));`:''}
    vec3 c=${baseC};${b==='grass'?'c=mix(c,mix(gr*vec3(.62,.72,.6),rk*.7,smoothstep(.3,.6,sl)),smoothstep(.1,.2,sl));':''}c=mix(c,gr${b==='sand'?'*vec3(1.1,1.12,.9)':''},smoothstep(.35,.65,M.g)*${b==='grass'?'.6':'.95'});c=mix(c,pv*1.1,smoothstep(.4,.6,M.b)*(1.-M.g));
    ${cut?'':'isW=smoothstep(.4,.6,M.r);c=mix(c,vec3(.10,.19,.2),isW);'}diffuseColor.rgb=c*(1.-wet*.35);`)
    .replace('#include <roughnessmap_fragment>','float roughnessFactor=mix(mix(.96,.6,wet),.12,isW);').replace('#include <normal_fragment_maps>','if(isW>.0){vec2 q=vP.xz;normal=normalize(normal+isW*.12*vec3(vn(q*.9+time)-.5,0.,vn(q*.9-time+4.)-.5));}')};
  if(this.H){const t=this.t,n=t.n,st=this.st,B=48;const N=(i,j)=>{const H=this.H,a=H[j*n+Math.max(0,i-1)],b=H[j*n+Math.min(n-1,i+1)],c=H[Math.max(0,j-1)*n+i],d=H[Math.min(n-1,j+1)*n+i];const x=(a-b)/(2*st),z=(c-d)/(2*st),l=Math.hypot(x,1,z);return[x/l,1/l,z/l]};
   for(let bj=0;bj<n-1;bj+=B)for(let bi=0;bi<n-1;bi+=B){const q=new Geo();const w=Math.min(B,n-1-bi),h=Math.min(B,n-1-bj);for(let j=0;j<=h;j++)for(let i=0;i<=w;i++)q.v(-t.ext+(bi+i)*st,this.H[(bj+j)*n+bi+i],-t.ext+(bj+j)*st,...N(bi+i,bj+j),0,0);const r=w+1;for(let j=0;j<h;j++)for(let i=0;i<w;i++){const a=j*r+i;q.i.push(a,a+r,a+1,a+1,a+r,a+r+1)}this.mesh(q.build(),mat)}
   // distant real mountains
   const f=new Geo(),m=t.fn,s2=2*t.fext/(m-1);const Hh=(i,j)=>{const x=-t.fext+i*s2,z=-t.fext+j*s2;return this.F[j*m+i]-(Math.max(Math.abs(x),Math.abs(z))<t.ext+s2*.2?90:4)};for(let j=0;j<m;j++)for(let i=0;i<m;i++){const x=(Hh(Math.max(0,i-1),j)-Hh(Math.min(m-1,i+1),j))/(2*s2),z=(Hh(i,Math.max(0,j-1))-Hh(i,Math.min(m-1,j+1)))/(2*s2),l=Math.hypot(x,1,z);f.v(-t.fext+i*s2,Hh(i,j),-t.fext+j*s2,x/l,1/l,z/l,0,0)}for(let j=0;j<m-1;j++)for(let i=0;i<m-1;i++){const a=j*m+i;f.i.push(a,a+m,a+1,a+1,a+m,a+m+1)}this.mesh(f.build(),mat)}
  else{const E=9000;g=new T.PlaneGeometry(2*E,2*E,60,60);g.rotateX(-Math.PI/2);this.mesh(g,mat);
   if(this.D.water.length){const w=new T.PlaneGeometry(2*E,2*E);w.rotateX(-Math.PI/2);w.translate(0,-1.7,0);const wm=new T.MeshStandardMaterial({color:'#24403f',roughness:.07,metalness:.05,polygonOffset:true,polygonOffsetFactor:8,polygonOffsetUnits:200});wm.onBeforeCompile=s=>{s.uniforms.time=U.time;s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vP;').replace('#include <begin_vertex>','#include <begin_vertex>\nvP=position;');s.fragmentShader=s.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vP;uniform float time;'+NOISE).replace('#include <normal_fragment_maps>','{vec2 q=vP.xz;float f=1./(1.+length(vViewPosition)*.006);vec2 d=vec2(vn(q*.35+time*.5)+vn(q*1.3-time*.8)*.5-.75,vn(q*.35-time*.4+31.)+vn(q*1.3+time*.7+11.)*.5-.75);normal=normalize(normal+(viewMatrix*vec4(d.x,0.,d.y,0.)).xyz*.11*f);}')};this.mesh(w,wm);
    const bk=new Geo();for(const poly of this.D.water)for(const r of poly){const p=undelta(r),n=p.length/2;for(let i=0;i<n;i++){const j=(i+1)%n,x0=p[i*2],z0=p[i*2+1],x1=p[j*2],z1=p[j*2+1],l=Math.hypot(x1-x0,z1-z0)||1,nx=(z1-z0)/l,nz=-(x1-x0)/l;bk.quad(bk.v(x0,0,z0,nx,0,nz,0,0),bk.v(x1,0,z1,nx,0,nz,l*.2,0),bk.v(x1,-2.4,z1,nx,0,nz,l*.2,.5),bk.v(x0,-2.4,z0,nx,0,nz,0,.5))}}this.mesh(bk.build(),new T.MeshStandardMaterial({map:S.pave,color:'#8d877b',roughness:.9,side:T.DoubleSide}))}}
 }

 buildings(){
  const C=260,ch=new Map(),R=rng(this.def.id+'b'),d=this.def;this.tanks=[];this.acs=[];const LM=landmarks(this);this.lm=LM;
  const kill=LM.clear||[];
  for(const b of this.D.buildings){const h=b[0]/10,t=b[1],p=clockwise(undelta(b[2])),n=p.length/2;let cx=0,cz=0;for(let i=0;i<n;i++){cx+=p[i*2];cz+=p[i*2+1]}cx/=n;cz/=n;if(kill.some(k=>Math.hypot(cx-k[0],cz-k[1])<k[2]))continue;
   let y=0;if(this.H){y=1e9;let mx=-1e9;for(let i=0;i<n;i++){const q=this.land(p[i*2],p[i*2+1]);y=Math.min(y,q);mx=Math.max(mx,q)}b.top=mx}
   const q=Math.floor(cx/C)+','+Math.floor(cz/C);let g=ch.get(q);if(!g)ch.set(q,g=new Geo({x:1}));
   const seed=R(),glass=h>55?R()<.45+(d.glass||0):h>22?R()<(d.glass||.08)*.8:R()<(d.glass||.05)*.25;const big=n>2&&h>6;
   const style=glass?10+Math.floor(R()*4):d.walls[Math.floor(R()*d.walls.length)];const pal=Math.floor(R()*d.pal.length);const top=y+h+(this.H?Math.min(4,(b.top-y)*.6):0);
   const shop=t===3||t===1&&R()<.6||this.H&&R()<.75?0:1;const ex=[style+pal*.01+.001,seed,top-y,shop];
   let u=0;for(let i=0;i<n;i++){const j=(i+1)%n,x0=p[i*2],z0=p[i*2+1],x1=p[j*2],z1=p[j*2+1],l=Math.hypot(x1-x0,z1-z0);if(l<.05)continue;const nx=(z1-z0)/l,nz=-(x1-x0)/l;const s=1; // outlines run clockwise seen from above
     g.quad(g.v(x0,y-(this.H?2:0),z0,s*nx,0,s*nz,0,this.H?-2:0,ex),g.v(x0,top,z0,s*nx,0,s*nz,0,top-y,ex),g.v(x1,top,z1,s*nx,0,s*nz,l,top-y,ex),g.v(x1,y-(this.H?2:0),z1,s*nx,0,s*nz,l,this.H?-2:0,ex));u+=l;this.wall(x0,z0,x1,z1)}
   const pts=[];for(let i=0;i<n;i++)pts.push(new T.Vector2(p[i*2],p[i*2+1]));let area=0;for(let i=0;i<n;i++){const a=pts[i],c=pts[(i+1)%n];area+=a.x*c.y-c.x*a.y}area=Math.abs(area)/2;
   const pitched=(d.id==='london'||this.H&&d.id==='hunza')&&n===4&&h<16&&area<260;const base=g.p.length/3;
   if(pitched){const rh=2.4;const L1=pts[0].distanceTo(pts[1]),L2=pts[1].distanceTo(pts[2]);const o=L1>=L2?0:1;const A=pts[o],B=pts[o+1],Cc=pts[(o+2)%4],Dd=pts[(o+3)%4];const m1=[(A.x+Dd.x)/2,(A.y+Dd.y)/2],m2=[(B.x+Cc.x)/2,(B.y+Cc.y)/2];const rx=[20.001+pal*.01,seed,h,0];
     for(const[a,c,e1,e2]of[[A,B,m2,m1],[Cc,Dd,m1,m2]]){const dx=c.x-a.x,dz=c.y-a.y,l=Math.hypot(dx,dz)||1;const w=Math.hypot(e2[0]-a.x,e2[1]-a.y);const k=Math.hypot(rh,w);const nx=-(-dz/l)*rh/k*-1,nz=-(dx/l)*rh/k*-1;const mx=(a.x+c.x)/2-(m1[0]+m2[0])/2,mz=(a.y+c.y)/2-(m1[1]+m2[1])/2,ml=Math.hypot(mx,mz)||1;const NX=mx/ml*rh/k,NZ=mz/ml*rh/k,NY=w/k;const q0=g.v(a.x,top,a.y,NX,NY,NZ,0,0,rx),q1=g.v(c.x,top,c.y,NX,NY,NZ,l,0,rx),q2=g.v(e1[0],top+rh,e1[1],NX,NY,NZ,l,w,rx),q3=g.v(e2[0],top+rh,e2[1],NX,NY,NZ,0,w,rx);g.quad(q0,q3,q2,q1)}
     for(const[a,c,m]of[[B,Cc,m2],[Dd,A,m1]]){const l=Math.hypot(c.x-a.x,c.y-a.y)||1,nx=(c.y-a.y)/l,nz=-(c.x-a.x)/l;const ey=[style<10?style+pal*.01+.001:.001,seed,h,0];g.i.push(g.v(a.x,top,a.y,nx,0,nz,0,-1,ey),g.v(m[0],top+rh,m[1],nx,0,nz,l/2,-1,ey),g.v(c.x,top,c.y,nx,0,nz,l,-1,ey))}}
   else{for(let i=0;i<n;i++)g.v(p[i*2],top,p[i*2+1],0,1,0,0,0,ex);for(const f of T.ShapeUtils.triangulateShape(pts,[])){const[a,c,e]=f;const cr=(pts[c].x-pts[a].x)*(pts[e].y-pts[a].y)-(pts[c].y-pts[a].y)*(pts[e].x-pts[a].x);cr<0?g.i.push(base+a,base+c,base+e):g.i.push(base+a,base+e,base+c)}
     if(area>40&&h<60){if(d.pk||d.id==='dubai'){if(R()<.6)this.tanks.push(cx,top,cz,R())}if(R()<.55)this.acs.push(cx+(R()-.5)*3,top,cz+(R()-.5)*3,R());if(area>500)for(let k=0;k<3;k++)this.acs.push(cx+(R()-.5)*8,top,cz+(R()-.5)*8,R())}
     // stair head / plant room breaks up flat roofs
     if(area>70&&R()<.55){const w=2.6+R()*2,l=3+R()*2,hh=2.4+R();const a=Math.atan2(p[3]-p[1],p[2]-p[0]);const ux=Math.cos(a),uz=Math.sin(a);const c4=[[-l,-w],[l,-w],[l,w],[-l,w]].map(([i,j])=>[cx+(ux*i-uz*j)/2,cz+(uz*i+ux*j)/2]);const e2=[ex[0],seed,hh,0];if(area>w*l*3){for(let k=0;k<4;k++){const A=c4[k],B=c4[(k+1)%4],L=Math.hypot(B[0]-A[0],B[1]-A[1]),nx=(B[1]-A[1])/L,nz=-(B[0]-A[0])/L;g.i.push(...(()=>{const v0=g.v(A[0],top,A[1],nx,0,nz,0,-1,e2),v1=g.v(A[0],top+hh,A[1],nx,0,nz,0,-1,e2),v2=g.v(B[0],top+hh,B[1],nx,0,nz,L,-1,e2),v3=g.v(B[0],top,B[1],nx,0,nz,L,-1,e2);return[v0,v1,v2,v0,v2,v3]})())}const v=c4.map(c=>g.v(c[0],top+hh,c[1],0,1,0,0,0,e2));g.quad(v[0],v[3],v[2],v[1])}}}
  }
  const m=this.bmat=buildingMaterial(this);for(const g of ch.values())if(g.i.length){const k=this.mesh(g.build('bd'),m,{cast:true});k.geometry.computeBoundingSphere()}
  if(LM.group){this.root.add(LM.group);LM.group.traverse(o=>{if(o.isMesh){o.castShadow=o.receiveShadow=true;this.disp.push(o.geometry)}})}
 }
 inst(geo,mat,arr,fn,o={}){if(!arr.length)return null;const n=arr.length,m=new T.InstancedMesh(geo,mat,n);const d=new T.Object3D();for(let i=0;i<n;i++){d.position.set(0,0,0);d.rotation.set(0,0,0);d.scale.set(1,1,1);fn(d,arr[i],i,m);d.updateMatrix();m.setMatrixAt(i,d.matrix)}m.castShadow=!!o.cast;m.receiveShadow=!o.noRecv;m.computeBoundingSphere();this.root.add(m);this.disp.push(geo);return m}
 // splits a list into map tiles so each tile can be culled
 tiled(arr,size,fn){const t=new Map();for(const a of arr){const k=Math.floor(a.x/size)+','+Math.floor(a.z/size);let q=t.get(k);if(!q)t.set(k,q=[]);q.push(a)}for(const q of t.values())fn(q)}

 street(){const L=[],R=rng(this.def.id+'l');const pk=this.def.pk;
  for(const e of this.edges){if(e.rank>5||e.rank===5||(this.H&&this.def.id==='hunza'&&e.rank>3))continue;if(e.rank>=4&&e.w<6)continue;const gap=e.rank<=2?34:46;let k=0;for(let s=gap*.35;s<e.len;s+=gap,k++){const q=this.along(e,s),side=e.ow?1:(k%2?1:-1),o=side*(e.w/2+(e.rank<=2?.9:.7)),x=q.x+q.dz*o,z=q.z-q.dx*o;if(this.inRoad(x,z,.4,c=>c===e)||Math.abs(x)>this.R||Math.abs(z)>this.R)continue;L.push({x,z,y:this.H?q.y:0,a:Math.atan2(-q.dz*side,q.dx*side),big:e.rank<=3})}}
  this.lamps=L;const pole=(()=>{const a=new T.CylinderGeometry(.055,.1,7.6,6);a.translate(0,3.8,0);const b=new T.BoxGeometry(.07,.07,2);b.translate(0,7.55,.95);const c=new T.BoxGeometry(.26,.1,.7);c.translate(0,7.5,2);return mergeGeometries([a,b,c])})();const head=new T.BoxGeometry(.2,.04,.56);head.translate(0,7.44,2);
  const pm=new T.MeshStandardMaterial({color:pk?'#7d827f':'#3c4043',roughness:.5,metalness:.6});this.lampM=new T.MeshBasicMaterial({color:'#000'});this.poolM=new T.MeshBasicMaterial({map:this.S.glow,color:'#ffcf96',transparent:true,opacity:0,blending:T.AdditiveBlending,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-4,polygonOffsetUnits:-8,fog:true});const pool=new T.PlaneGeometry(1,1);pool.rotateX(-Math.PI/2);this.pools=[];
  const set=(d,l)=>{d.position.set(l.x,l.y,l.z);d.rotation.y=Math.atan2(l.a!==undefined?Math.cos(l.a+Math.PI/2):0,0)};
  // lamp arm must reach over the road: local +z -> towards the road centre
  const face=(d,l)=>{d.position.set(l.x,l.y,l.z);d.rotation.y=l.r};for(const l of L){const r=this.road(l.x,l.z);if(r){const c=this.along(r.e,r.e.cum[r.i]+r.t*(r.e.cum[r.i+1]-r.e.cum[r.i]));l.r=Math.atan2(c.x-l.x,c.z-l.z);l.lx=l.x+Math.sin(l.r)*2;l.lz=l.z+Math.cos(l.r)*2}else{l.r=0;l.lx=l.x;l.lz=l.z}}
  this.tiled(L,420,q=>{this.inst(pole,pm,q,face,{cast:true});this.inst(head,this.lampM,q,face,{noRecv:true});const m=this.inst(pool,this.poolM,q,(d,l)=>{d.position.set(l.lx,l.y+.09,l.lz);d.scale.set(19,1,19)},{noRecv:true});if(m){m.renderOrder=2;m.visible=false;this.pools.push(m)}});
  // electricity poles and hanging wires, a Pakistani street signature
  if(pk&&!this.H){const P=[],wire=[];for(const e of this.edges){if(e.rank!==4&&e.rank!==3||e.len<40)continue;if(R()<.35)continue;let last=null;for(let s=6;s<e.len;s+=27){const q=this.along(e,s),o=-(e.w/2+.9),x=q.x+q.dz*o,z=q.z-q.dx*o;if(this.inRoad(x,z,.5,c=>c===e)){last=null;continue}P.push({x,z,y:0,a:Math.atan2(q.dx,q.dz)});if(last)for(const k of[-.7,0,.7]){for(let i=0;i<4;i++){const f=t=>[lerp(last.x,x,t)+q.dz*k,8.3-Math.sin(t*Math.PI)*.7,lerp(last.z,z,t)-q.dx*k];wire.push(...f(i/4),...f((i+1)/4))}}last={x,z}}}
   const a=new T.CylinderGeometry(.1,.15,9,6);a.translate(0,4.5,0);const b=new T.BoxGeometry(1.7,.1,.1);b.translate(0,8.3,0);const pg=mergeGeometries([a,b]),mt=new T.MeshStandardMaterial({color:'#8f8b82',roughness:.9});this.tiled(P,420,q=>this.inst(pg,mt,q,(d,l)=>{d.position.set(l.x,0,l.z);d.rotation.y=l.a},{cast:true}));
   if(wire.length){const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(wire,3));const l=new T.LineSegments(g,new T.LineBasicMaterial({color:'#15171a',transparent:true,opacity:.75}));this.root.add(l);this.disp.push(g)}}
 }
 trees(){const L=[],R=rng(this.def.id+'t'),d=this.def,ok=(x,z,m)=>!this.inRoad(x,z,m,()=>false)&&Math.abs(x)<this.R&&Math.abs(z)<this.R;
  const kind=()=>{const r=R();return r<d.palm?2:r<d.palm+(d.fir||0)?1:0};const add=(x,z,k)=>L.push({x,z,y:this.H?this.land(x,z)-.2:0,k:k??kind(),s:.75+R()*.6,a:R()*6.3});
  const T0=this.D.trees,cap=this.Q.trees;const keep=Math.min(1,cap/(T0.length/2+1));for(let i=0;i<T0.length;i+=2)if(R()<keep){const x=T0[i]/10,z=T0[i+1]/10;if(ok(x,z,-.5))add(x,z)}
  // parks and avenues
  for(let i=0,n=0;i<60000&&n<cap*.55&&L.length<cap*1.2;i++){const x=(R()*2-1)*this.R,z=(R()*2-1)*this.R;if(this.mask(x,z,1)<.6||(d.base==='grass'&&R()<.25&&!(this.H&&this.land(x,z)>60))||!ok(x,z,2.5)||this.inside(x,z))continue;add(x,z);n++}
  if(L.length<cap)for(const e of this.edges){if(e.rank<1||e.rank>4||e.w<6||this.H&&d.id==='hunza'&&e.rank>4)continue;if(R()>(d.pk?.55:.35))continue;for(let s=8;s<e.len&&L.length<cap*1.3;s+=11+R()*9)for(const k of[-1,1]){const q=this.along(e,s),o=k*(e.w/2+(this.H?4+R()*7:1.7)),x=q.x+q.dz*o,z=q.z-q.dx*o;if(R()<.35||!ok(x,z,.8)||this.inside(x,z,1))continue;add(x,z)}}
  // Hunza: slender poplars and orchards between the fields
  if(d.id==='hunza')for(const l of L)l.pop=1;
  const cross=(w,h,u0,u1)=>{const g=new Geo();for(let k=0;k<3;k++){const a=k*Math.PI/3,c=Math.cos(a)*w/2,s=Math.sin(a)*w/2;g.quad(g.v(-c,0,-s,-c*.1,.9,-s*.1,u0,0),g.v(c,0,s,c*.1,.9,s*.1,u1,0),g.v(c,h,s,c*.1,1,s*.1,u1,1),g.v(-c,h,-s,-c*.1,1,-s*.1,u0,1))}return g.build()};
  const mk=(map)=>{const m=new T.MeshStandardMaterial({map,alphaTest:.42,side:T.DoubleSide,roughness:1,color:'#d8e0c4'});m.onBeforeCompile=s=>{s.uniforms.time=this.U.time;s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nuniform float time;').replace('#include <begin_vertex>','vec3 transformed=position;float sw=uv.y*uv.y*.16;transformed.x+=sin(time*1.3+instanceMatrix[3].x)*sw;transformed.z+=cos(time*1.1+instanceMatrix[3].z)*sw;');s.fragmentShader=s.fragmentShader.replace('#include <normal_fragment_begin>','vec3 normal=normalize(vNormal);vec3 nonPerturbedNormal=normal;').replace('#include <alphatest_fragment>','diffuseColor.a*=1.+max(0.,length(fwidth(vMapUv*512.))*.12);\n#include <alphatest_fragment>')};return m};
  const mt=mk(this.S.trees),mp=mk(this.S.palm);const V=[[cross(8.6,9.4,0,.25),mt],[cross(8,13,.5,.75),mt],[cross(7,9,0,1),mp],[cross(9,9,.25,.5),mt]];
  for(const l of L)if(l.k===0&&R()<.5)l.k=3;
  this.tiled(L,300,q=>{for(let k=0;k<4;k++){const a=q.filter(t=>t.k===k);if(a.length)this.inst(V[k][0],V[k][1],a,(o,t,i,m)=>{o.position.set(t.x,t.y,t.z);o.rotation.y=t.a;const p=t.pop&&R()<.7;o.scale.set(t.s*(p?.42:1),t.s*(p?1.5:1),t.s*(p?.42:1));const c=.75+R()*.4;m.setColorAt(i,new T.Color(c*(.9+R()*.2),c,c*.85))},{cast:this.Q.treeShadow})}});this.ntrees=L.length}
 inside(x,z,m=0){let c=false;for(const w of this.wgrid.at(x,z)){const dx=w[2]-w[0],dz=w[3]-w[1],l=dx*dx+dz*dz||1,t=clamp(((x-w[0])*dx+(z-w[1])*dz)/l,0,1);if(Math.hypot(x-w[0]-dx*t,z-w[1]-dz*t)<2+m)return true}return c}
 props(){const cyl=new T.CylinderGeometry(.62,.62,1.5,10);cyl.translate(0,1.35,0);const lid=new T.CylinderGeometry(.25,.6,.22,10);lid.translate(0,2.2,0);const st=new T.BoxGeometry(1,.6,1);st.translate(0,.3,0);const tk=mergeGeometries([cyl,lid,st]);const A=[],B=[];for(let i=0;i<this.tanks.length;i+=4)A.push({x:this.tanks[i],y:this.tanks[i+1],z:this.tanks[i+2],r:this.tanks[i+3]});for(let i=0;i<this.acs.length;i+=4)B.push({x:this.acs[i],y:this.acs[i+1],z:this.acs[i+2],r:this.acs[i+3]});
  const cs=['#1f4f8f','#e8e8e4','#15171a','#2a63a8'].map(c=>new T.Color(c)),w=new T.MeshStandardMaterial({roughness:.6});this.tiled(A,500,q=>this.inst(tk,w,q,(d,t,i,m)=>{d.position.set(t.x,t.y,t.z);m.setColorAt(i,cs[t.r*4|0])}));const ac=new T.BoxGeometry(1.6,1,1);ac.translate(0,.5,0);const am=new T.MeshStandardMaterial({color:'#a9acab',roughness:.7});this.tiled(B,500,q=>this.inst(ac,am,q,(d,t)=>{d.position.set(t.x,t.y,t.z);d.rotation.y=t.r*6;const s=.7+t.r*.8;d.scale.set(s,s,s)}));
 }
 night(n){this.U.night.value=n;const on=smooth(.25,.6,n);this.lampM.color.setRGB(9*on,6.2*on,3.2*on);this.poolM.opacity=.34*on;for(const p of this.pools)p.visible=on>.01;this.lm?.night?.(on)}
 late(){this.lm?.late?.()}
 update(dt,t){this.U.time.value=t;this.lm?.tick?.(t)}
 // closest drivable spot, facing along the road
 spot(x,z,max=4,minW=5){let b=null,bd=1e9;const o={};for(const e of this.driv){if(e.rank>max||e.w<minW||e.len<8)continue;for(let i=0;i<e.n-1;i++){const p=e.p,dx=p[i*2+2]-p[i*2],dz=p[i*2+3]-p[i*2+1],l2=dx*dx+dz*dz||1e-6,t=clamp(((x-p[i*2])*dx+(z-p[i*2+1])*dz)/l2,0,1),d=Math.hypot(x-p[i*2]-dx*t,z-p[i*2+1]-dz*t);if(d<bd){bd=d;b={e,s:e.cum[i]+t*(e.cum[i+1]-e.cum[i])}}}}
  if(!b&&max<9)return this.spot(x,z,9,0);const q=this.along(b.e,b.s,o);return{x:q.x,y:q.y,z:q.z,yaw:Math.atan2(q.dx,q.dz),e:b.e,s:b.s}}
 dispose(){this.root.removeFromParent();for(const g of this.disp)g.dispose();this.root.traverse(o=>{if(o.isInstancedMesh)o.dispose();if(o.material&&o.material!==this.S)(Array.isArray(o.material)?o.material:[o.material]).forEach(m=>m.dispose())});this.maskT?.dispose();this.signT?.dispose()}
}
{const g=World.prototype.roads;World.prototype.roads=function(){this.paintMask();g.call(this)}}
export const NOISE=`
float h2(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
`;
// Shop signs in the city's own words, one name per row.
const SIGNS={pk:['Bismillah Bakery','Al-Madina Traders','Punjab Karahi','Chai Dhaba','Rehman Cloth House','Shaheen Mobile','Data Sweets','Biryani Centre','Khan Medical Store','City Book Depot','Royal Tailors','Bilal Autos','Fresh Juice Corner','Noor Jewellers','Pak Electronics','Lassi House'],
dubai:['Marina Café','Gulf Pharmacy','Al Noor Sweets','Desert Rose','Oasis Market','Creek Tailoring','Falcon Travel','Shawarma House','Palm Optics','Karak Tea','Souk Gold','Date House','Pearl Salon','Emerald Café','Corniche Books','Skyline Exchange'],
london:['The Red Lion','Thames Books','Fish & Chips','Corner Café','Westminster Tailors','Victoria News','Kings Pharmacy','The Crown','Tea Rooms','Bridge Street Bakery','Barber & Son','Off Licence','Sandwich Bar','Old Post Office','Florist','Dry Cleaners'],
paris:['Boulangerie','Café de la Place','Pharmacie','Librairie','Bistro du Coin','Fromagerie','Pâtisserie','Tabac','Fleuriste','Brasserie','La Petite Table','Chocolatier','Coiffeur','Épicerie','Cave à Vins','Crêperie'],
newyork:['Deli & Grocery','Pizza by the Slice','Bagels','Diner','Liquors','Broadway Shoes','Pharmacy','Nail Salon','Hot Dogs','Uptown Records','Corner Market','Coffee','Laundromat','Barber Shop','Steak House','Souvenirs'],
tokyo:['ラーメン','居酒屋','カラオケ','寿司','薬局','喫茶店','焼肉','本屋','うどん','床屋','花屋','定食','酒場','質屋','文具','たこ焼き']};
function signTexture(d){const c=document.createElement('canvas');c.width=512;c.height=1024;const g=c.getContext('2d');const w=SIGNS[d.pk?'pk':d.id]||SIGNS.london,calm=d.id==='london'||d.id==='paris';const bg=calm?['#1d2f2a','#2b2320','#1e2a44','#4a1f22','#e7dfcd','#28352c','#111','#5b4630']:['#0e6b3a','#b3201f','#f0b21c','#123f8c','#f3efe4','#1a1a1a','#0b6f86','#8a1f55'];
 for(let i=0;i<16;i++){const b=bg[(i*5+3)%8],lt=b==='#e7dfcd'||b==='#f3efe4'||b==='#f0b21c';g.fillStyle=b;g.fillRect(0,i*64,512,64);g.fillStyle=lt?'#b3201f':calm?'#d9c9a0':'#fff6dd';g.textAlign='center';g.textBaseline='middle';g.font=`${calm?'600':'700'} 40px ${calm?'Georgia,serif':'"Saira Condensed","Noto Sans JP",Arial,sans-serif'}`;g.fillText(w[i],256,i*64+34,470);g.globalAlpha=.35;g.fillRect(8,i*64+4,496,2);g.fillRect(8,i*64+58,496,2);g.globalAlpha=1}
 const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;t.anisotropy=8;return t}
// Facades: photographed wall textures with windows, shutters, shop fronts and lit rooms computed per building.
function buildingMaterial(W){const d=W.def,m=new T.MeshStandardMaterial({roughness:.9});const pal=d.pal.map(c=>{const k=new T.Color(c);return new T.Vector3(k.r,k.g,k.b)});while(pal.length<10)pal.push(pal[pal.length%d.pal.length]);
 m.onBeforeCompile=s=>{Object.assign(s.uniforms,{night:W.U.night,wet:W.U.wet,walls:{value:W.S.walls},signs:{value:W.signT=signTexture(d)},pal:{value:pal}});
  s.vertexShader=s.vertexShader.replace('#include <common>','#include <common>\nattribute vec4 bd;varying vec4 vB;varying vec2 vF;varying vec3 vP;varying float vUp;').replace('#include <begin_vertex>','#include <begin_vertex>\nvB=bd;vF=uv;vP=position;vUp=normal.y;');
  s.fragmentShader=s.fragmentShader.replace('#include <common>',`#include <common>
varying vec4 vB;varying vec2 vF;varying vec3 vP;varying float vUp;uniform float night,wet;uniform mediump sampler2DArray walls;uniform sampler2D signs;uniform vec3 pal[10];float gR=.9,gM=0.;vec3 gE=vec3(0.);${NOISE}
float bx(float v,float a,float b,float w){return smoothstep(a-w,a+w,v)-smoothstep(b-w,b+w,v);}`)
  .replace('#include <map_fragment>',`{float st=floor(vB.x);int pi=int(floor(fract(vB.x)*100.));vec3 tint=pal[pi];float sd=vB.y,H=vB.z;vec3 c;
  if(st>19.5){float t=fract(vF.y*2.8);vec3 b=${d.id==='hunza'?'vec3(.42,.38,.33)':'mix(vec3(.23,.2,.19),vec3(.36,.2,.15),sd)'};c=b*(.75+.4*t)*(.8+.4*vn(vP.xz*2.));}
  else if(vUp>.5){c=texture(walls,vec3(vP.xz*.12,6.)).rgb*mix(vec3(.75),tint,.4)*(.65+.5*vn(vP.xz*.35+sd*40.));}
  else{bool gl=st>9.5;float fw=max(fwidth(vF.x),1e-4),fh=max(fwidth(vF.y),1e-4);float lay=gl?6.:st;c=texture(walls,vec3(vF*vec2(.3)+sd*7.,lay)).rgb;float lum=dot(c,vec3(.33));c=mix(c,vec3(lum),st==3.||st==4.||st==7.?.25:.75);c=c*tint*(st==3.||st==4.||st==7.?1.9:1.65);
   c*=.82+.3*vn(vec2(vF.x*.6+sd*90.,vF.y*.08));c*=1.-.3*smoothstep(1.6,0.,vF.y)-.22*vn(vec2(vF.x*1.7+sd*50.,vF.y*.25))*smoothstep(H-5.,H,vF.y);
   float fl=gl?3.7:mix(3.05,3.6,fract(sd*7.3));float g0=vB.w>.5?3.7:.4;float y=vF.y-g0;float ws=gl?mix(1.4,2.2,fract(sd*3.7)):mix(2.3,3.9,fract(sd*13.7));
   if(vF.y>-.5&&y>0.&&vF.y<H-.45){vec2 id=vec2(floor(vF.x/ws),floor(y/fl));vec2 f=vec2(fract(vF.x/ws),fract(y/fl));float r=h2(id+floor(sd*977.)),r2=h2(id*1.7+floor(sd*533.)+3.);
    float hw=gl?.47:mix(.2,.34,fract(sd*5.1)),lo=gl?.05:mix(.2,.34,fract(sd*9.7)),hi=gl?.95:mix(.72,.86,fract(sd*2.9));float ax=fw/ws,ay=fh/fl;float fade=1.-smoothstep(.35,1.1,max(ax,ay));
    float wn=bx(f.x,.5-hw,.5+hw,ax*.6+.004)*bx(f.y,lo,hi,ay*.6+.004);float fr=bx(f.x,.5-hw-.03,.5+hw+.03,ax*.6+.004)*bx(f.y,lo-.03,hi+.03,ay*.6+.004)-wn;float mul=gl?0.:bx(f.x,.49,.51,ax+.002)*wn;
    float has=gl?1.:step(.1,r2);wn*=has;fr*=has;float avg=(hw*2.)*(hi-lo)*.9;wn=mix(avg,wn,fade);
    c*=1.-.28*bx(f.y,lo-.075,lo-.03,ay+.004)*(gl?0.:1.)*fade;c=mix(c,vec3(${d.pk?'.5,.47,.42':'.78,.77,.74'})*mix(1.,.4,step(.6,fract(sd*31.))),clamp(fr+mul,0.,1.)*fade*.85);
    vec3 gc=gl?mix(vec3(.05,.1,.13),st<11.?vec3(.09,.14,.17):st<12.?vec3(.05,.12,.12):st<13.?vec3(.12,.12,.11):vec3(.04,.07,.13),.8):vec3(.045,.055,.065);float cur=step(.45,r)*(gl?.25:.8);gc=mix(gc,vec3(.33,.3,.26)*mix(.6,1.1,r2),cur*step(mix(.3,.75,r2),f.y)*.6*fade);
    c=mix(c,gc,wn);gR=mix(.9,gl?.09:.16,wn);gM=gl?wn*.55:0.;
    float lit=step(1.-mix(.12,.5,fract(sd*17.))*(gl?1.1:1.),r)*wn;vec3 lc=mix(vec3(1.,.62,.28),r2>.7?vec3(.75,.88,1.):vec3(1.,.78,.48),r2);gE+=lc*lit*night*(.35+.9*r2)*(.55+.45*smoothstep(0.,1.,f.y));
    if(${d.pk?'true':'false'}&&!gl){float ac=bx(f.x,.5+hw+.05,.5+hw+.2,ax+.003)*bx(f.y,.12,.3,ay+.003)*step(.72,r2)*fade;c=mix(c,vec3(.6)*(.7+.3*step(.5,fract(f.y*30.))),ac);}
   }else if(vB.w>.5&&vF.y>-.5&&vF.y<3.7){float sw=mix(3.2,5.,fract(sd*11.3));float id=floor(vF.x/sw),fx=fract(vF.x/sw);float r=h2(vec2(id,floor(sd*733.))),r2=h2(vec2(id+9.,floor(sd*331.)));float in1=bx(fx,.05,.95,fw/sw+.004);float op=in1*bx(vF.y,.12,2.75,fh+.01);float shut=step(${d.pk?'.55':'.86'},r);
    vec3 sh=mix(vec3(.3,.34,.36),${d.pk?'mix(vec3(.12,.25,.38),vec3(.38,.3,.12),r2)':'vec3(.35)'},.6)*(.7+.35*smoothstep(.2,.8,fract(vF.y*7.))*(1.-smoothstep(.2,.6,fh*7.)));float shelf=smoothstep(.0,.35,fract(vF.y*1.6))*(.55+.45*vn(vec2(vF.x*7.,floor(vF.y*1.6)*9.)))*(1.-smoothstep(.08,.3,fw));vec3 gl2=mix(vec3(.045,.05,.055),vec3(.24,.19,.13),shelf*.6*smoothstep(2.6,.6,vF.y));
    c=mix(c,mix(gl2,sh,shut),op);gR=mix(gR,mix(.12,.6,shut),op);gE+=vec3(1.,.8,.55)*op*(1.-shut)*night*.6*(.45+.55*shelf);
    float sg=in1*bx(vF.y,2.85,3.55,fh+.01)*step(${d.pk?'.12':'.35'},r2);vec2 su=vec2(1.-(fx-.05)/.9,1.-(floor(r2*15.99)+1.-clamp((vF.y-2.85)/.7,.02,.98))/16.);vec3 sc=texture2D(signs,su).rgb;c=mix(c,sc,sg);gE+=sc*sg*night*1.1;}
   c*=1.-.35*bx(vF.y,H-.42,H-.3,fh+.02);
  }diffuseColor.rgb=c*(1.-wet*.15);}`)
  .replace('#include <roughnessmap_fragment>','float roughnessFactor=gR;').replace('#include <metalnessmap_fragment>','float metalnessFactor=gM;').replace('#include <emissivemap_fragment>','totalEmissiveRadiance+=gE;')};return m}
