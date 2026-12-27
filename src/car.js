import * as T from 'three';import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';import {MeshoptDecoder} from 'three/addons/libs/meshopt_decoder.module.js';
import {clamp,lerp,damp,wrap,smooth} from './util.js';import {car as spec} from './data.js';
const loader=new GLTFLoader().setMeshoptDecoder(MeshoptDecoder).register(p=>{p.textureLoader=new T.TextureLoader(p.options.manager);return{name:'plain-images'}});const cache=new Map();
export function model(id,lod){const k=id+(lod?'.lod':'');if(!cache.has(k))cache.set(k,loader.loadAsync(`assets/cars/${k}.glb`).then(g=>{const s=g.scene;s.updateMatrixWorld(true);const W=['wheel_fl','wheel_fr','wheel_rl','wheel_rr'].map(n=>s.getObjectByName(n));const b=new T.Box3().setFromObject(s.getObjectByName('body'));const wb=new T.Box3().setFromObject(W[0]);const ty=[0,0,0];
 return{scene:s,id,half:[Math.min(1.15,b.max.x),b.max.y,Math.max(b.max.z,-b.min.z)],zf:b.max.z,zr:b.min.z,wheels:W.map(w=>w.position.clone()),r:(wb.max.y-wb.min.y)/2}}).catch(e=>{cache.delete(k);throw e}));return cache.get(k)}
const glowT=(()=>{const c=document.createElement('canvas');c.width=c.height=64;const g=c.getContext('2d');const r=g.createRadialGradient(32,32,0,32,32,32);r.addColorStop(0,'rgba(255,255,255,1)');r.addColorStop(.18,'rgba(255,255,255,.7)');r.addColorStop(.5,'rgba(255,255,255,.14)');r.addColorStop(1,'rgba(255,255,255,0)');g.fillStyle=r;g.fillRect(0,0,64,64);return new T.CanvasTexture(c)})();
const beamT=(()=>{const c=document.createElement('canvas');c.width=128;c.height=256;const g=c.getContext('2d');const im=g.createImageData(128,256);for(let y=0;y<256;y++)for(let x=0;x<128;x++){const d=1-y/255,u=(x-64)/64,w=.16+d*.8;const a=Math.exp(-(u*u)/(w*w)*2.4)*Math.pow(1-d,1.3)*Math.min(1,d*7)*(1-Math.abs(u)**6);const i=(y*128+x)*4;im.data[i]=im.data[i+1]=im.data[i+2]=255;im.data[i+3]=a*255}g.putImageData(im,0,0);return new T.CanvasTexture(c)})();
export const beamMat=new T.MeshBasicMaterial({map:beamT,color:'#fff1d6',transparent:true,opacity:0,blending:T.AdditiveBlending,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-6,polygonOffsetUnits:-10});
const shadowT=(()=>{const c=document.createElement('canvas');c.width=64;c.height=128;const g=c.getContext('2d');g.filter='blur(7px)';g.fillStyle='#000';g.fillRect(14,14,36,100);return new T.CanvasTexture(c)})();
export const blobMat=new T.MeshBasicMaterial({map:shadowT,transparent:true,opacity:.75,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-5,polygonOffsetUnits:-6});
export function paintMat(col,hq=true,map=null){const m=hq?new T.MeshPhysicalMaterial({clearcoat:1,clearcoatRoughness:.04,metalness:.35,roughness:.38}):new T.MeshStandardMaterial({metalness:.3,roughness:.28});if(map){m.map=map;m.color.set('#fff')}if(col)m.color.set(col);return m}
// ---- visual car -------------------------------------------------------------
export class CarView{
 constructor(M,{color,hq=true,police=false}={}){this.M=M;this.g=new T.Group();this.g.rotation.order='YXZ';const s=M.scene.clone(true);this.root=new T.Group();this.root.add(s);this.g.add(this.root);this.wheels=['wheel_fl','wheel_fr','wheel_rl','wheel_rr'].map(n=>s.getObjectByName(n));
  this.tail=[];this.head=[];this.own=[];s.traverse(o=>{if(!o.isMesh)return;o.castShadow=true;o.receiveShadow=true;const n=o.material.name;if(n==='paint'){this.paint??=paintMat(M.id==='dodge-charger-police'?null:color,hq,color&&M.id!=='mitsubishi-lancer-evolution'?null:o.material.map);if(!color&&!o.material.map)this.paint.color.copy(o.material.color);o.material=this.paint}else if(n==='tail'){this.tailM??=o.material.clone();this.tailM.emissive=new T.Color('#ff1206');this.tailM.emissiveIntensity=0;o.material=this.tailM}else if(n==='head'){this.headM??=o.material.clone();this.headM.emissive=new T.Color('#fff2d8');this.headM.emissiveIntensity=0;o.material=this.headM}else if(n==='glass'){o.castShadow=false;o.renderOrder=3;o.material.envMapIntensity=1.6}});
  const[hw,h,hl]=M.half,y=h*.5;const spr=(c,x,z,sz)=>{const m=new T.SpriteMaterial({map:glowT,color:c,blending:T.AdditiveBlending,depthWrite:false,transparent:true});const p=new T.Sprite(m);p.position.set(x,z>0?y*.98:y*1.12,z);p.scale.setScalar(sz);this.root.add(p);return p};
  this.hs=[spr('#ffeccb',hw*.68,M.zf-.12,.9),spr('#ffeccb',-hw*.68,M.zf-.12,.9)];this.ts=[spr('#ff1a0a',hw*.7,M.zr+.06,.6),spr('#ff1a0a',-hw*.7,M.zr+.06,.6)];
  const bg=new T.PlaneGeometry(9,26);bg.rotateX(-Math.PI/2);bg.rotateY(Math.PI);bg.translate(0,0,M.zf+13);this.beam=new T.Mesh(bg,beamMat);this.beam.position.y=.1;this.beam.renderOrder=2;this.g.add(this.beam);
  const sg=new T.PlaneGeometry(hw*2.9,hl*2.5);sg.rotateX(-Math.PI/2);this.blob=new T.Mesh(sg,blobMat);this.blob.position.y=.04;this.blob.renderOrder=1;this.g.add(this.blob);
  if(police){const b=new T.Group();this.lb=[['#ff1a1a',.35],['#1a4dff',-.35]].map(([c,x])=>{const m=new T.Mesh(new T.BoxGeometry(.5,.13,.28),new T.MeshBasicMaterial({color:c}));m.position.set(x,h+.05,-.1);b.add(m);const p=spr(c,x,-.1,2.6);p.position.y=h+.15;m.userData={c:new T.Color(c),p};return m});if(M.id!=='dodge-charger-police'){}else b.visible=false;this.root.add(b)}
  this.spin=0}
 setColor(c){if(c)this.paint?.color.set(c)}
 sync(c,night,t,dt){const g=this.g;g.position.set(c.x,c.y,c.z);g.rotation.set(-c.gp,c.yaw,c.gr);const r=this.root;r.rotation.set(c.bp,0,c.br);r.position.y=c.by;
  this.spin+=c.wv/this.M.r*dt;for(let i=0;i<4;i++){const w=this.wheels[i];if(!w)continue;w.rotation.order='YXZ';w.rotation.y=i<2?c.steer:0;w.rotation.x=(i>1&&c.hb)?w.rotation.x:this.spin%6.2831853;const p=this.M.wheels[i];w.position.y=p.y-c.by-(p.x*Math.sin(c.br)-p.z*Math.sin(c.bp))*.9}
  const on=night>.35?1:0;const br=c.brk;this.hs.forEach(s=>{s.material.opacity=on*.85;s.visible=!!on});this.ts.forEach(s=>{const v=br?1:on*.42;s.material.opacity=v;s.visible=v>0;s.scale.setScalar(br?.95:.6)});if(this.tailM)this.tailM.emissiveIntensity=br?5:on*1.2;if(this.headM)this.headM.emissiveIntensity=on*3;this.beam.visible=!!on;this.blob.visible=!c.air;
  if(this.lb)for(const[i,m]of this.lb.entries()){const v=c.siren&&((t*5+i)%2<1)&&((t*20)%2<1.4);m.material.color.copy(m.userData.c).multiplyScalar(v?6:.3);m.userData.p.visible=!!v}}
 dispose(){this.g.removeFromParent();this.paint?.dispose();this.beam.geometry.dispose();this.blob.geometry.dispose()}
}
// ---- physics ----------------------------------------------------------------
const G=9.81,S0={},S1={};
export class Car{
 constructor(id,M,up=0){const s=this.s=spec(id)||{kw:210,kg:1700,top:240,gears:6,red:6200,d:'r',g:1.12,snd:['v8',.85]};this.id=id;this.M=M;const tune=1+up*.11;this.kw=s.kw*tune;this.mass=s.kg;this.grip=s.g*(1+up*.035);const wz=M.wheels;this.a=Math.abs(wz[0].z);this.b=Math.abs(wz[2].z);this.L=this.a+this.b;this.r=M.r;this.hw=Math.min(1.05,M.half[0]);this.hl=M.half[2];this.I=this.mass*(this.L*this.L*.27+.45);
  this.top=s.top/3.6*(1+up*.03);const g1=s.d==='a'?3.3:3.6,n=s.gears;this.ratios=[];for(let i=0;i<n;i++)this.ratios.push(Math.pow(g1,1-i/(n-1)));const wr=s.red*Math.PI/30;this.fin=wr*this.r/(this.top*1.04);this.drag=0;const P=this.kw*1000*.86;this.cd=Math.max(.25,(P/this.top-this.mass*G*.013)/(this.top*this.top));
  this.circ=[-1,0,1].map(k=>k*(this.hl-this.hw*.95));this.reset(0,0,0,0)}
 reset(x,y,z,yaw){Object.assign(this,{x,y,z,yaw,vx:0,vz:0,vy:0,w:0,steer:0,gear:1,rpm:900,thr:0,bk:0,hb:0,brk:false,bp:0,br:0,by:0,vbp:0,vbr:0,vby:0,gp:0,gr:0,wv:0,air:false,slip:0,v:0,vl:0,shift:0,ax:0,ay:0,hit:0,boost:0,nit:this.nit??1,stuck:0,surf:0,skidF:0});this.gy=undefined}
 step(dt,inp,W){
  const sy=Math.sin(this.yaw),cy=Math.cos(this.yaw);let vf=this.vx*sy+this.vz*cy,vl=this.vx*cy-this.vz*sy;const sp=Math.abs(vf),s=this.s;
  // steering: quicker at low speed, limited to what the tyres can use at high speed
  const mx=Math.min(.6,this.L*this.grip*G/Math.max(20,sp*sp)+.115)+Math.min(.3,Math.abs(Math.atan2(vl,Math.max(4,sp)))*.8);const tgt=clamp(inp.steer,-1,1)*mx;const rate=Math.sign(tgt)!==Math.sign(this.steer)||Math.abs(tgt)<Math.abs(this.steer)?7.5:lerp(4.2,2.1,smooth(5,45,sp));this.steer+=clamp(tgt-this.steer,-rate*dt,rate*dt);
  let thr=inp.thr,bk=inp.brk;const rev=this.gear===0;if(bk>.05&&thr<.05&&vf<.8&&!this.lockRev){this.gear=0}if(thr>.05&&rev&&vf>-1.5)this.gear=1;let drive=0;if(this.gear===0){const t=bk;bk=thr;thr=t}
  this.thr=thr;this.bk=bk;this.hb=inp.hb;this.brk=bk>.05&&(sp>.4||bk>.4)||!!inp.hb&&sp>1;
  // surface
  const sf=W.surface(this.x,this.z,S0);this.surf=sf.k;this.road=sf.road;const off=sf.k===0?1:s.off?.88:.7;const wet=1-.24*W.U.wet.value;const mu=this.grip*off*wet;
  // engine and gearbox
  this.nitOn=inp.nit&&this.nit>0&&thr>.2&&this.gear>0;if(this.nitOn)this.nit=Math.max(0,this.nit-dt/4.5);else this.nit=Math.min(1,this.nit+dt/22);
  const grr=this.gear===0?this.ratios[0]*1.05:this.ratios[this.gear-1];const wr=Math.abs(vf)/this.r*this.fin*grr*30/Math.PI;const fr=s.red;
  let target=Math.max(wr,850+thr*(sp<4?fr*.42:350));if(this.shift>0){this.shift-=dt}else if(this.gear>0){const slipping=this.skidF>.5&&sp<12;if(wr>fr*.965&&this.gear<s.gears&&!slipping){this.gear++;this.shift=.13;this.shifted=1}else if(this.gear>1&&Math.abs(vf)/this.r*this.fin*this.ratios[this.gear-2]*30/Math.PI<fr*(thr>.7?.8:.58)){this.gear--;this.shift=.09;this.shifted=-1}}
  this.rpm=damp(this.rpm,Math.min(fr*1.01,target),this.shift>0?26:16,dt);
  const x=clamp(this.rpm/fr,.12,1);const tq=.5+1.42*x-1.02*x*x;let F=0;if(thr>0&&this.shift<=0){const P=this.kw*1000*.86*Math.min(1,x*1.18)*tq/.93*(this.nitOn?1.45:1);F=thr*Math.min(P/Math.max(3,sp),this.mass*G*.95);if(this.gear===0){F=vf>-9?-F*.6:0}else if(sp>this.top*(this.nitOn?1.08:1.02))F=0}
  // weight on each axle
  const N=this.mass*G+2.0*sp*sp*(s.g>1.3?1.1:.35),tr=clamp(this.ax*.024,-.24,.24);const Nf=N*(this.b/this.L-tr),Nr=N*(this.a/this.L+tr);
  const fs=s.d==='f'?1:s.d==='r'?0:.4;let Ff=F*fs,Fr=F*(1-fs);const B=bk*this.mass*G*1.12*(vf>0?-1:1)*Math.min(1,sp/1.2);Ff+=B*.62;Fr+=B*.38;if(this.hb)Fr+=(vf>0?-1:1)*Nr*mu*.55*Math.min(1,sp/2);
  const mf=mu*Nf,mr=mu*Nr*(this.hb?.62:1.03);let sk=0;const tc=this.assist===0?1:.96;if(Math.abs(Ff)>mf*tc){sk=Math.max(sk,Math.abs(Ff)/mf-1);Ff=Math.sign(Ff)*mf*tc}if(Math.abs(Fr)>mr*tc){sk=Math.max(sk,Math.abs(Fr)/mr-1);Fr=Math.sign(Fr)*mr*tc}
  let Yf=0,Yr=0;if(!this.air){if(sp>2.2||Math.abs(vl)>2){const dn=Math.max(2.5,sp),sg=vf>=0?1:-1;const af=Math.atan2(vl+this.a*this.w,dn)-this.steer*sg,ar=Math.atan2(vl-this.b*this.w,dn);const C=1.42,Bf=8.5,Br=10;const lf=Math.sqrt(Math.max(.16,1-(Ff/mf)**2*.8)),lr=Math.sqrt(Math.max(this.hb?.12:.2,1-(Fr/mr)**2*.85));Yf=-mf*lf*Math.sin(C*Math.atan(Bf*af));Yr=-mr*lr*Math.sin(C*Math.atan(Br*ar));this.sa=ar;
    // light stability help so keyboard drivers can hold a slide
    const help=this.assist===0?.25:1;this.w-=this.w*help*(.9+(Math.abs(ar)>.22&&!this.hb?1.1:0))*dt;
    // stability control lets go while the driver is drifting on purpose
    if(this.hb&&sp>5)this.dr=.9;else if(Math.abs(ar)>.2&&thr>.6&&s.d!=='f'&&this.dr>0)this.dr=.5;else this.dr=Math.max(0,(this.dr||0)-dt);if(this.assist!==0){const wm=mu*G/Math.max(5,sp)*(this.dr>0?1.9:1.12);if(Math.abs(this.w)>wm)this.w=damp(this.w,Math.sign(this.w)*wm,this.dr>0?4:14,dt)}}
   else{const wt=vf*Math.tan(this.steer)/this.L;this.w=damp(this.w,wt,14,dt);vl=damp(vl,0,12,dt);this.sa=0}}
  else{Ff=Fr=0}
  const cs=Math.cos(this.steer),sn=Math.sin(this.steer);const rr=(this.mass*G*(sf.k===0?.013:sf.k===2?.3:s.off?.045:.085))*Math.min(1,sp/2)*Math.sign(vf);
  const Fx=Ff*cs-Yf*sn+Fr-this.cd*vf*sp-(this.air?0:rr+(thr<.05?this.mass*.35*Math.min(1,sp/3)*Math.sign(vf):0)),Fy=Yf*cs+Ff*sn+Yr;let ax=Fx/this.mass,ay=Fy/this.mass;
  // slope
  if(!this.air){ax-=G*Math.sin(this.gp)*(sp<.35&&thr<.05?0:1);}
  this.ax=damp(this.ax,ax,9,dt);this.ay=damp(this.ay,ay,9,dt);
  this.w+=(this.a*(Yf*cs+Ff*sn)-this.b*Yr)/this.I*dt;vf+=ax*dt;vl+=ay*dt;if(sp<.35&&thr<.05&&!this.air){vf*=1-Math.min(1,6*dt)}
  this.vx=vf*sy+vl*cy;this.vz=vf*cy-vl*sy;this.yaw=wrap(this.yaw+this.w*dt);this.x+=this.vx*dt;this.z+=this.vz*dt;this.v=vf;this.vl=vl;
  this.skidF=damp(this.skidF,this.air?0:Math.max(sk*(this.assist===0?1.2:.4)*smooth(26,8,sp),smooth(.1,.3,Math.abs(this.sa||0))*smooth(3,8,sp),bk>.85&&sp>12&&this.assist===0?.7:0),12,dt);this.wv=vf+(thr>.3&&sk>.05?sk*7*(this.gear===0?-1:1):0);
  // height, tilt and jumps
  const f=this.a,b=this.b,hy=(dx,dz)=>W.surface(this.x+dx,this.z+dz,S1).y;const hF=hy(sy*f,cy*f),hR=hy(-sy*b,-cy*b),hL=hy(cy*.75,-sy*.75),hQ=hy(-cy*.75,sy*.75);const gy=Math.max((hF+hR)/2,sf.y-.3),p=Math.atan2(hF-hR,this.L),rl=Math.atan2(hL-hQ,1.5);
  this.vy-=G*1.15*dt;let ny=this.y+this.vy*dt;if(ny<=gy){const imp=-this.vy;if(this.air&&imp>2.5){this.vby-=imp*.35;this.land=Math.min(1,imp/9)}ny=damp(this.y,gy,30,dt);if(ny<gy-.12)ny=gy-.12;this.vy=clamp((gy-(this.gy??gy))/dt,-14,14);this.air=false}else this.air=ny>gy+.14;this.y=ny;this.gy=gy;
  if(!this.air){this.gp=damp(this.gp,p,16,dt);this.gr=damp(this.gr,clamp(rl,-.5,.5),14,dt)}
  // body motion on the springs
  const sf2=s.off?1.5:s.g>1.3?.55:1;const spg=(v,x,t)=>v+((t-x)*150-v*15)*dt;this.vbp=spg(this.vbp,this.bp,clamp(-this.ax*.0062*sf2,-.06,.06));this.bp+=this.vbp*dt;this.vbr=spg(this.vbr,this.br,clamp(this.ay*.0068*sf2,-.09,.09));this.br+=this.vbr*dt;const bump=this.air?.07:(sf.k?Math.sin(this.x*2.1)*Math.sin(this.z*1.7)*.02*Math.min(1,sp/8):0);this.vby=spg(this.vby,this.by,bump);this.by=clamp(this.by+this.vby*dt,-.09,.12);
  this.collide(W)}
 collide(W){for(const o of this.circ){const sy=Math.sin(this.yaw),cy=Math.cos(this.yaw),r=this.hw*.95;let cx=this.x+sy*o,cz=this.z+cy*o;for(const w of W.wgrid.at(cx,cz)){const dx=w[2]-w[0],dz=w[3]-w[1],l=dx*dx+dz*dz||1e-6,t=clamp(((cx-w[0])*dx+(cz-w[1])*dz)/l,0,1),ex=cx-w[0]-dx*t,ez=cz-w[1]-dz*t,d=Math.hypot(ex,ez);if(d<r&&d>1e-5){const nx=ex/d,nz=ez/d,pn=r-d;this.x+=nx*pn;this.z+=nz*pn;cx+=nx*pn;cz+=nz*pn;this.impulse(sy*o-nx*r,cy*o-nz*r,nx,nz,.22,.28)}}}}
 // rigid impulse against an immovable surface
 impulse(rx,rz,nx,nz,e,fr){const vx=this.vx+this.w*rz,vz=this.vz-this.w*rx,vn=vx*nx+vz*nz;if(vn>=0)return;const cr=rz*nx-rx*nz,im=1/this.mass,ii=1/this.I,j=-(1+e)*vn/(im+cr*cr*ii);const tx=-nz,tz=nx,vt=vx*tx+vz*tz,ct=rz*tx-rx*tz,jt=clamp(-vt/(im+ct*ct*ii),-fr*j,fr*j);this.vx+=(nx*j+tx*jt)*im;this.vz+=(nz*j+tz*jt)*im;this.w+=(cr*j+ct*jt)*ii*.75;const p=-vn;if(p>1.2){this.hit=Math.max(this.hit,p);this.hx=this.x+rx;this.hz=this.z+rz}}
}
// two-body collisions
export function bump(A,B){const d2=(A.x-B.x)**2+(A.z-B.z)**2,R=A.hl+B.hl+.3;if(d2>R*R||Math.abs(A.y-B.y)>2.5)return false;let hit=false;const as=Math.sin(A.yaw),ac=Math.cos(A.yaw),bs=Math.sin(B.yaw),bc=Math.cos(B.yaw);for(const i of A.circ)for(const k of B.circ){const ax=as*i,az=ac*i,bx=bs*k,bz=bc*k;let dx=A.x+ax-B.x-bx,dz=A.z+az-B.z-bz;const r=A.hw*.95,q=B.hw*.95,d=Math.hypot(dx,dz);if(d>=r+q||d<1e-4)continue;dx/=d;dz/=d;const pn=r+q-d,ma=1/A.mass,mb=1/B.mass,s=ma+mb;A.x+=dx*pn*ma/s;A.z+=dz*pn*ma/s;B.x-=dx*pn*mb/s;B.z-=dz*pn*mb/s;const rax=ax-dx*r,raz=az-dz*r,rbx=bx+dx*q,rbz=bz+dz*q;const vx=A.vx+A.w*raz-B.vx-B.w*rbz,vz=A.vz-A.w*rax-B.vz+B.w*rbx,vn=vx*dx+vz*dz;if(vn>=0)continue;const ca=raz*dx-rax*dz,cb=rbz*dx-rbx*dz,j=-(1.25)*vn/(ma+mb+ca*ca/A.I+cb*cb/B.I);A.vx+=dx*j*ma;A.vz+=dz*j*ma;A.w+=ca*j/A.I*.8;B.vx-=dx*j*mb;B.vz-=dz*j*mb;B.w-=cb*j/B.I*.8;if(-vn>1){for(const c of[A,B]){c.hit=Math.max(c.hit||0,-vn);c.hx=A.x+rax;c.hz=A.z+raz}}hit=true}return hit}
