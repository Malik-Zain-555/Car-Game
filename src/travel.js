// One connected country: the roads out of each city lead onto a motorway, and the motorway leads to the next city.
import * as T from 'three';import {ROADS,NAME,UR} from './highway.js';import {MAPS} from './data.js';import {store,clamp} from './util.js';
// where each road leaves its city, in metres from the middle of the map (x east, z south)
const OUT={'m2-north':{chakwal:[.15,-1],islamabad:[-.7,1]},'m2-south':{chakwal:[-1,-.05],lahore:[-.6,-1]},m3:{faisalabad:[1,-.5],lahore:[-1,.5]},m5:{karachi:[.7,-1],faisalabad:[-.7,1]},kkh:{islamabad:[1,-.5],hunza:[-1,.6]}};
export const CITY=['chakwal','lahore','islamabad','faisalabad','karachi','hunza'];
// the story moves from city to city, one act at a time
export const ACT_CITY=['chakwal','lahore','islamabad','faisalabad','lahore','karachi'];
export const connected=d=>d&&(CITY.includes(d.id)||!!d.hw);
// first road to take from a to b
export function next(a,b){const seen={[a]:null},Q=[a];while(Q.length){const c=Q.shift();if(c===b){let k=b,r=null;while(seen[k]){r=seen[k];k=r.from}return r}for(const r of ROADS)for(const[x,y]of[[r.a,r.b],[r.b,r.a]])if(x===c&&!(y in seen)){seen[y]={r,from:c,to:y};Q.push(y)}}return null}
const sign=(a,b,c)=>{const k=document.createElement('canvas');k.width=1024;k.height=384;const q=k.getContext('2d');q.fillStyle='#0d6a3f';q.fillRect(0,0,1024,384);q.strokeStyle='#fff';q.lineWidth=10;q.strokeRect(14,14,996,356);q.fillStyle='#fff';q.textBaseline='middle';q.font='700 118px "Saira Condensed",sans-serif';q.fillText(a,56,130);q.textAlign='right';q.font='700 104px "Noto Nastaliq Urdu","Noto Naskh Arabic",Tahoma,sans-serif';q.fillText(b,968,130);q.textAlign='left';q.font='600 78px "Saira Condensed",sans-serif';q.fillText(c,56,286);const t=new T.CanvasTexture(k);t.colorSpace=T.SRGBColorSpace;t.anisotropy=8;return t};
export class Travel{
 constructor(G){this.G=G;this.gates=[];this.from=null}
 begin(){const G=this.G,W=G.W,d=G.def;this.gates=[];this.g=new T.Group();G.scene.add(this.g);if(!connected(d))return;
  if(d.hw)for(const e of W.D.ends)this.gates.push(this.gate(e.x-e.dx*46,e.z,e.dx,0,e.to,e.to,d.hw));
  else for(const r of ROADS){const o=OUT[r.id]?.[d.id];if(!o)continue;const l=Math.hypot(...o),q=this.edge(o[0]/l,o[1]/l);if(q)this.gates.push(this.gate(q.x,q.z,q.dx,q.dz,r.id,r.a===d.id?r.b:r.a,r,q))}
  store.set('where',d.id)}
 // the biggest road that crosses the rim of the map in this direction
 edge(ox,oz){const W=this.G.W,L=W.R*.9;let b=null,bs=-1e9;for(const e of W.driv){if(e.rank>3||e.w<6)continue;for(let s=0;s<=e.len;s+=Math.max(5,e.len/6)){const q=W.along(e,Math.min(s,e.len-.1),{}),m=Math.max(Math.abs(q.x),Math.abs(q.z));if(m<L*.86||m>L+12)continue;const l=Math.hypot(q.x,q.z),dot=(q.x*ox+q.z*oz)/l;let out=q.dx*q.x/l+q.dz*q.z/l;if(Math.abs(out)<.35||e.ow&&out<0)continue;const k=dot*2.2-e.rank*.16+m/L*.5;if(dot>.25&&k>bs){bs=k;const f=out<0?-1:1;b={x:q.x,z:q.z,dx:q.dx*f,dz:q.dz*f,e}}}}return b}
 gate(x,z,dx,dz,map,city,r,q){const G=this.G,W=G.W,y=W.surface(x,z,{}).y,yaw=Math.atan2(dx,dz),wd=G.def.hw?(r.one?14:44):(q.e.w+(q.e.ow?14:4)),h={x,z,y,dx,dz,yaw,map,city,r,wd,name:NAME[city]};
  const pm=new T.MeshStandardMaterial({color:'#aeb4b8',metalness:.5,roughness:.5}),add=(g,m,a,b,c)=>{const k=new T.Mesh(g,m);k.position.set(a,b,c);k.castShadow=true;n.add(k)},n=new T.Group();n.position.set(x,y,z);n.rotation.y=yaw+Math.PI;for(const s of[-1,1])add(new T.BoxGeometry(.4,8.4,.4),pm,s*wd/2,4.2,0);add(new T.BoxGeometry(wd,.5,.5),pm,0,8.2,0);
  const t=sign(h.name,UR[city],`${r.n}, ${r.km} km`);add(new T.PlaneGeometry(9,3.4),new T.MeshStandardMaterial({map:t,emissiveMap:t,emissive:'#fff',emissiveIntensity:.22,roughness:.6}),0,7.4,.32);this.g.add(n);return h}
 end(){this.g?.traverse(o=>{o.geometry?.dispose();o.material?.map?.dispose();o.material?.dispose?.()});this.g?.removeFromParent();this.g=null;this.gates=[]}
 // the gate that starts the way to a city, however far it is
 way(city){const d=this.G.def;if(d.hw)return this.gates.find(g=>g.city===city)||this.gates.find(g=>next(g.city,city))||null;const n=next(d.id,city);return n&&this.gates.find(g=>g.r===n.r)||null}
 blips(){return this.gates.map(g=>[g.x,g.z,'#3fd08a','➜'])}
 update(){const G=this.G,c=G.car;if(G.foot||G.run||G.busy||this.busy)return;for(const g of this.gates){const dx=c.x-g.x,dz=c.z-g.z,f=dx*g.dx+dz*g.dz,l=Math.abs(dx*g.dz-dz*g.dx);if(l<g.wd/2+7&&f>-3&&f<44&&(c.vx*g.dx+c.vz*g.dz>1.5)){if(G.play.job&&!G.play.job.def.road){if(!(this.wt>G.t)){this.wt=G.t+6;G.ui.flash('Finish the mission first','or press X to give it up');}return}if(G.net?.link){if(!(this.wt>G.t)){this.wt=G.t+6;G.ui.flash('Stay in this city','while friends are here')}return}this.go(g);return true}}}
 // carries the car, its speed, its damage and the clock across
 async go(g,o={}){const G=this.G;if(this.busy)return;this.busy=1;const c=G.car,d=G.def,k={id:c.id,stolen:G.stolen,dmg:c.dmg,nit:c.nit,col:G.view?.col,sp:Math.min(34,Math.hypot(c.vx,c.vz)),hour:G.env.hour,stars:0},from=d.hw?(g.city===d.hw.a?'a':'b'):d.id;
  document.body.classList.add('road');G.snd.any?.('whoosh',1);await G.start(g.map,{hour:k.hour,road:o.bus?`Bus to ${g.name}`:`${g.r.n}, to ${NAME[g.city]}`});this.busy=0;document.body.classList.remove('road');if(!G.W)return;
  if(k.stolen){await G.swapCar(k.id);G.stolen=true}if(o.bus){const h=G.home(G.W);G.car.reset(h.x,h.y+.1,h.z,h.yaw);G.camInit=true;G.ui.big(G.def.name,'You have arrived');if(G.play.cargo)G.play.haulWay();return}const a=this.gates.find(q=>d.hw?q.r===d.hw:q.city!==g.city)||this.gates[0];if(a)this.arrive(a,o.bus?0:Math.max(12,k.sp));G.car.dmg=k.dmg||0;G.car.nit=k.nit;G.ui.big(G.def.hw?G.def.name:G.def.name,G.def.hw?`${NAME[g.city]} ${g.r.km} km`:'Welcome');store.set('where',G.def.id);if(G.def.hw)G.voice.once('road','chacha','The road to Lahore is long. Fill the tank and do not race the buses.');else G.voice.once('city','bilal','New city, new problems. I like it.');if(G.play.cargo)G.play.haulWay()}
 stops(){const d=this.G.def;if(!CITY.includes(d.id))return[];return CITY.filter(c=>c!==d.id).map(c=>{let at=d.id,km=0,n=0;while(at!==c&&n++<6){const r=next(at,c);km+=r.r.km;at=r.to}return[c,NAME[c],Math.round((300+km*1.6)/50)*50]})}
 async bus(id){const G=this.G,n=next(G.def.id,id);if(!n)return;await this.go({map:id,city:id,r:n.r,name:NAME[id]},{bus:1})}
 arrive(a,sp){const G=this.G,W=G.W,c=G.car;let x=a.x-a.dx*34,z=a.z-a.dz*34,best=null,bd=1e9;for(let o=-26;o<=26;o+=2){const px=x+a.dz*o,pz=z-a.dx*o,r=W.road(px,pz);if(!r||r.s>-1.4)continue;const q=W.along(r.e,r.e.cum[r.i]+.1),f=-(q.dx*a.dx+q.dz*a.dz);if(r.e.ow&&f<.5||Math.abs(f)<.5)continue;const side=o*(G.def.left?-1:1),k=Math.abs(o)+(side<0?0:3);if(k<bd){bd=k;best={x:px,z:pz,yaw:Math.atan2(q.dx*Math.sign(f),q.dz*Math.sign(f))}}}
  best??={x,z,yaw:a.yaw+Math.PI};c.reset(best.x,W.surface(best.x,best.z,{}).y+.1,best.z,best.yaw);c.vx=Math.sin(best.yaw)*sp;c.vz=Math.cos(best.yaw)*sp;G.camInit=true;G.traffic?.clearNear(c.x,c.z,40)}
}
