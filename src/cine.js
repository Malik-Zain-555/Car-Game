// The film side of the game: fly-overs, dialogue angles, entry shots and the last turn around you when a job is done.
import {clamp,lerp,smooth} from './util.js';
const TMP={},ease=k=>k*k*(3-2*k);
export class Cine{
 constructor(G){this.G=G;this.on=null}
 get busy(){return!!this.on&&this.on.k!=='win'}
 stop(){if(this.on){this.on=null;this.G.camInit=true;this.G.env.cut=1}}
 // ---- one shot over the city, used while the hero tells the story so far ----
 city(i,secs){const G=this.G,W=G.W,m=G.me,L=W.lm?.labels||[],R=W.R*.86;const o={k:'city',t:0,d:secs+1};const l=i%2===0&&L.length?L[(i/2+(G.play.st||0))%L.length|0]:null;
  if(l){const a=Math.random()*6.283,r=l.r||105;o.at={x:l.x,z:l.z};o.f=k=>{const b=a+k*.5,x=l.x+Math.sin(b)*r,z=l.z+Math.cos(b)*r,g=this.gy(l.x,l.z);return[x,Math.max(g,this.gy(x,z))+lerp(34,21,k),z,l.x,g+14,l.z,46]}}
  else{let b=null,bs=-1e9;for(let n=0;n<400;n++){const e=W.driv[Math.random()*W.driv.length|0];if(e.len<70||e.br)continue;const q=W.along(e,e.len*.2,{}),d=Math.hypot(q.x-m.x,q.z-m.z);if(Math.abs(q.x)>R||Math.abs(q.z)>R)continue;const v=Math.min(e.len,190)*.4+e.w*4-Math.abs(d-90)*.6;if(v>bs){bs=v;b=e}}if(!b)return;const e=b,T=Math.min(e.len-24,150);o.at=W.along(e,e.len*.4,{});o.f=k=>{const s=8+T*.45*k,p=W.along(e,s,{}),q=W.along(e,Math.min(e.len-1,s+22+T*.3),{}),g=this.gy(p.x,p.z);return[p.x+p.dz*e.w*.2,g+lerp(3.2,8.5,k),p.z-p.dx*e.w*.2,q.x,this.gy(q.x,q.z)+3.4,q.z,50]}}
  this.on=o;G.env.cut=1}
 gy(x,z){return this.G.W.surface(x,z,TMP).y}
 // ---- a short look at somebody or something before it starts ----
 look(fn,secs,name,sub){const G=this.G,m=G.me,p=fn();if(!p||G.run)return;const a0=Math.atan2(m.x-p.x,m.z-p.z);let a=a0,r=8;for(const[da,q]of[[.4,9],[-.4,9],[.9,8],[-.9,8],[.1,6],[1.6,7],[-1.6,7],[3,7],[0,4]]){const x=p.x+Math.sin(a0+da)*q,z=p.z+Math.cos(a0+da)*q;if(!G.street.blocked(x,z,.4)&&G.play.C.clear(p.x,p.z,x,z)){a=a0+da;r=q;break}}
  let l={...p};this.on={k:'look',t:0,d:secs,slow:.3,f:k=>{const q=fn()||l;l={x:q.x,z:q.z,y:q.y};const b=a+k*.22,d=r*(1-k*.22),x=l.x+Math.sin(b)*d,z=l.z+Math.cos(b)*d;return[x,Math.max(this.gy(x,z)+.5,(l.y||0)+1.5),z,l.x,(l.y||0)+1.15,l.z,42]}};G.env.cut=1;if(name)G.ui.card(name,sub||'')}
 // ---- once around the player when a mission is done ----
 win(){const G=this.G,m=G.me;if(G.run||Math.hypot(m.vx||0,m.vz||0)>4||this.on)return;const a=(G.foot?.yaw??G.car.yaw)+.5,r=G.foot?2.7:G.car.hl*2.3,x=m.x+Math.sin(a)*r,z=m.z+Math.cos(a)*r;if(G.street.blocked(x,z,.4)||!G.play.C.clear(m.x,m.z,x,z))return;this.on={k:'win',t:0,d:2.7,slow:.45,f:k=>{const b=a+k*.8,X=m.x+Math.sin(b)*r,Z=m.z+Math.cos(b)*r;return[X,this.gy(X,Z)+lerp(.8,1.5,k),Z,m.x,(m.y||0)+(G.foot?1.35:.7),m.z,40]}};G.env.cut=1}
 // ---- two people talking: a new angle for every line ----
 talk(f,p,me,i,len,hard){const G=this.G,a=me?p:f,b=me?f:p,yw=Math.atan2(b.x-a.x,b.z-a.z),mx=(a.x+b.x)/2,mz=(a.z+b.z)/2,y=b.y||0;const ord=i===0?['wide','ots']:hard&&!me?['low','close','ots']:i%5===4?['wide','close','ots']:len>58||i%3===2?['close','ots']:['ots','close'];
  const mk=(k,sd)=>{const c=Math.cos,s=Math.sin;if(k==='wide'){const v=yw+Math.PI/2*sd;return{x:mx+s(v)*3.5,z:mz+c(v)*3.5,y:y+1.35,tx:mx,tz:mz,ty:y+1.22,fov:38,dx:s(yw)*.5,dz:c(yw)*.5}}if(k==='ots'){const q=sd;return{x:a.x-s(yw)*.75+c(yw)*.62*q,z:a.z-c(yw)*.75-s(yw)*.62*q,y:(a.y||0)+1.66,tx:b.x-c(yw)*.12*q,tz:b.z+s(yw)*.12*q,ty:y+1.5,fov:36,dx:s(yw)*.18,dz:c(yw)*.18}}
   const v=yw+Math.PI+(k==='low'?.42:.62)*sd,r=k==='low'?1.5:1.3;return{x:b.x+s(v)*r,z:b.z+c(v)*r,y:y+(k==='low'?1.02:1.58),tx:b.x+s(v+1.57)*.1*sd,tz:b.z+c(v+1.57)*.1*sd,ty:y+1.53,fov:k==='low'?38:32,dx:-s(v)*.14,dz:-c(v)*.14}};
  let q=null;const s0=this.side??=1;for(const k of ord){for(const sd of[s0,-s0]){const c=mk(k,sd);if(!G.street.blocked(c.x,c.z,.25)&&G.play.C.clear(b.x,b.z,c.x,c.z)){q=c;break}}if(q)break}q??=mk('ots',me?-1:1);q.t=0;q.g=this.gy(q.x,q.z)+.3;this.tk=q;G.env.cut=1}
 cam(dt,C){const o=this.on,G=this.G;if(o){o.t+=dt;if(o.t>=o.d&&o.k!=='city'){this.stop();return false}const[x,y,z,a,b,c,f]=o.f(ease(clamp(o.t/o.d,0,1)));C.position.set(x,y,z);C.lookAt(a,b,c);C.fov=f;C.updateProjectionMatrix();G.bl=0;G.camInit=false;return true}
  const q=this.tk;if(q&&G.foot?.scene){q.t+=dt;const k=smooth(0,9,q.t),w=G.t;C.position.set(q.x+q.dx*k+Math.sin(w*.9)*.012,Math.max(q.g,q.y+Math.sin(w*1.3)*.009),q.z+q.dz*k+Math.cos(w*.7)*.012);C.lookAt(q.tx,q.ty,q.tz);C.fov=q.fov;C.updateProjectionMatrix();G.bl=0;G.fv=50;G.ch=G.foot.y;G.camInit=false;return true}return false}
}
