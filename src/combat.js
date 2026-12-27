// On foot: walking, running, dodging, punching, weapons, health, food, and what everybody else does about it.
import * as T from 'three';import {CL} from './people.js';import {clamp,damp,lerp,smooth,wrap} from './util.js';
// r reach or range, gap seconds between shots, sp spread, L barrel length, ap price of one box of rounds
export const WEAPONS={
 fist:{n:'Fists',dmg:12,r:1.35},
 bat:{n:'Cricket bat',price:900,dmg:32,r:1.8,hold:'bat',d:'Slow, long and very convincing'},
 knife:{n:'Knife',price:700,dmg:38,r:1.45,hold:'knife',d:'Fast and quiet'},
 pistol:{n:'Pistol',price:3500,ammo:24,ap:300,gun:1,dmg:27,gap:.24,mag:12,sp:.01,r:75,hold:'pistol',L:.16,snd:'pistol',rel:'rel_pistol',d:'12 rounds, accurate'},
 smg:{n:'Submachine gun',price:9000,ammo:60,ap:500,gun:1,auto:1,long:1,dmg:15,gap:.085,mag:30,sp:.03,r:60,hold:'smg',L:.31,snd:'smg',rel:'rel_smg',d:'30 rounds, keeps firing'},
 shotgun:{n:'Shotgun',price:7000,ammo:16,ap:450,gun:1,long:1,dmg:13,pel:8,gap:.95,mag:6,sp:.055,r:32,hold:'shotgun',L:.68,snd:'shotgun',rel:'rel_shotgun',d:'Six shells, unfriendly up close'},
 rifle:{n:'Rifle',price:16000,ammo:60,ap:700,gun:1,auto:1,long:1,dmg:30,gap:.12,mag:30,sp:.014,r:130,hold:'rifle',L:.67,snd:'rifle',rel:'rel_rifle',d:'30 rounds, long range'}};
export const ORDER=['fist','bat','knife','pistol','smg','shotgun','rifle'];
// hp given back, st stamina, how it is held, and the price
export const FOOD={
 chai:{n:'Doodh patti chai',price:60,hp:15,st:.5,off:0,hold:'cup'},water:{n:'Cold drink',price:90,hp:12,st:.7,hold:'bottle'},energy:{n:'Energy drink',price:220,hp:10,st:1,boost:20,hold:'can'},
 samosa:{n:'Samosa',price:50,hp:18,off:'samosa'},bun:{n:'Bun kebab',price:150,hp:40,off:'bun'},roll:{n:'Paratha roll',price:250,hp:65,off:'roll'},biryani:{n:'Chicken biryani',price:400,hp:100,off:'roll',now:1}};
const V=new T.Vector3(),M=new T.Matrix4(),S={},rnd=(a,b)=>a+Math.random()*(b-a),pickOf=a=>a[Math.random()*a.length|0];
export const fem=id=>/female/.test(id);
export class Combat{
 constructor(P){this.P=P;this.G=P.G;this.reset()}
 reset(){this.w='fist';this.mag={};this.cd=0;this.rel=0;this.items=[];this.tr=[];this.hp=100;this.stam=1;this.hitT=-99;this.dead=0;this.hot=0;this.tok=new Set();this.tk=0;this.bst=0;this.lines?.removeFromParent();this.lines=null}
 get guns(){return this.G.save.guns??={}}
 get bag(){return this.G.save.bag??={}}
 get arm(){return this.G.save.arm||0} set arm(v){this.G.save.arm=v}
 owns(k){return k==='fist'||this.guns[k]!==undefined}
 get wp(){return WEAPONS[this.w]}
 pick(k){if(!this.owns(k)||k===this.w||this.G.foot?.act?.busy)return;this.w=k;this.rel=0;const f=this.G.foot;if(f)f.hold=WEAPONS[k].hold||null;this.G.snd.hit('switch',{g:.5});this.G.ui.flash(WEAPONS[k].n)}
 cycle(d){const L=ORDER.filter(k=>this.owns(k));this.pick(L[(L.indexOf(this.w)+d+L.length)%L.length])}
 give(k,n){const w=WEAPONS[k];if(w.gun){const had=this.guns[k]!==undefined;this.guns[k]=(this.guns[k]||0)+(n??w.ammo);if(!had)this.mag[k]=w.mag}else this.guns[k]=1;this.G.persist()}
 ammo(){const w=this.wp;return w.gun?[this.mag[this.w]??(this.mag[this.w]=Math.min(w.mag,this.guns[this.w])),this.guns[this.w]]:null}
 // ---- people the game places by hand: gangs, officers, shopkeepers, story characters ----
 add(o){const G=this.G,W=G.W,P=G.people;const p={v:0,vx:0,vy:0,vz:0,tilt:0,ta:0,ph:Math.random()*5,clip:0,rate:1,st:'ai',keep:1,hp:60,yaw:0,t:0,s:0,sp:1,...o};p.y=W.surface(p.x,p.z,S).y;if(!P.crowd.has(p.id)){p.hide=1;P.crowd.load([p.id]).then(()=>p.hide=0)}P.L.push(p);return p}
 drop(p){p.gone2=1;const L=this.G.people?.L,i=L?L.indexOf(p):-1;if(i>=0)L.splice(i,1)}
 // back to being an ordinary passer-by
 calm(p){if(p.keep&&!p.civ){p.ai={m:'stand'};return}p.ai=null;p.st='flee';p.t=.2;p.hold=p.off=null}
 // ---- sight and bullets ----
 clear(ax,az,bx,bz){const W=this.G.W,ex=bx-ax,ez=bz-az,n=Math.max(1,Math.ceil(Math.hypot(ex,ez)/9));for(let i=0;i<=n;i++)for(const w of W.wgrid.at(ax+ex*i/n,az+ez*i/n)){if(w[4]!==undefined||w[0]===w[2]&&w[1]===w[3])continue;const dx=w[2]-w[0],dz=w[3]-w[1],q=ex*dz-ez*dx;if(Math.abs(q)<1e-6)continue;const u=((w[0]-ax)*dz-(w[1]-az)*dx)/q,v=((w[0]-ax)*ez-(w[1]-az)*ex)/q;if(u>0&&u<1&&v>=0&&v<=1)return false}return true}
 vehicles(){const G=this.G;return[...G.traffic.cars,...G.cops.map(r=>r.car),...G.rivals.map(r=>r.car),...(G.car?[G.car]:[]),...(this.P.parked?[this.P.parked.car]:[]),...(this.P.props3||[])]}
 ray(ox,oy,oz,dx,dy,dz,max,from){const G=this.G,W=G.W;let b={t:max,k:null};let pg=9;for(let s=0;s<=max;s+=4){if(s>b.t+4)break;const x=ox+dx*s,z=oz+dz*s,y=oy+dy*s;for(const w of W.wgrid.at(x,z)){const wx=w[2]-w[0],wz=w[3]-w[1],q=dx*wz-dz*wx;if(Math.abs(q)<1e-6)continue;const u=((w[0]-ox)*wz-(w[1]-oz)*wx)/q,v=((w[0]-ox)*dz-(w[1]-oz)*dx)/q;if(u>0&&u<b.t&&v>=0&&v<=1){if(w[4]!==undefined&&oy+dy*u>w[4])continue;b={t:u,k:'wall'}}}
   const gy=W.surface(x,z,S).y,g=y-gy;if(g<0&&s<=b.t+4){const t=s-4*(-g)/(pg-g||1);if(t<b.t)b={t:Math.max(0,t),k:'ground'};break}pg=g}
  const man=(p,me)=>{const px=p.x-ox,pz=p.z-oz,h=Math.hypot(dx,dz)||1,t=(px*dx+pz*dz)/(h*h);if(t<0||t>b.t)return;const e=Math.hypot(px-dx*t,pz-dz*t),y=oy+dy*t-p.y;if(e<.34&&y>0&&y<1.86)b={t:t-.2,k:me?'me':'man',o:p,head:y>1.5&&e<.2}};
  for(const p of G.people.L)if(p!==from&&!p.dead&&!p.hide&&!(p.st==='down'))man(p);if(from!==G.foot&&G.foot&&G.foot.st!=='down')man(G.foot,1);
  for(const c of this.vehicles()){const px=c.x-ox,pz=c.z-oz;if(px*px+pz*pz>(max+6)**2)continue;const s=Math.sin(c.yaw),k=Math.cos(c.yaw),lo=-(px*k-pz*s),fo=-(px*s+pz*k),ld=dx*k-dz*s,fd=dx*s+dz*k,h=c.M?c.M.half[1]:1.4;let a=0,z=b.t;for(const[o,d,lo2,hi]of[[lo,ld,-c.hw,c.hw],[fo,fd,-c.hl,c.hl],[oy-c.y,dy,.15,h]]){if(Math.abs(d)<1e-6){if(o<lo2||o>hi){a=1e9;break}continue}let t0=(lo2-o)/d,t1=(hi-o)/d;if(t0>t1)[t0,t1]=[t1,t0];a=Math.max(a,t0);z=Math.min(z,t1)}if(a<=z&&a<b.t&&a>.2)b={t:a,k:'car',o:c}}
  return b}
 tracer(a,b){if(!this.lines){const g=new T.BufferGeometry();g.setAttribute('position',new T.BufferAttribute(new Float32Array(24*6),3));this.lines=new T.LineSegments(g,new T.LineBasicMaterial({color:'#ffe3a0',transparent:true,opacity:.7,blending:T.AdditiveBlending,depthWrite:false}));this.lines.frustumCulled=false;this.G.scene.add(this.lines);this.ln=0}const p=this.lines.geometry.attributes.position,i=this.ln=(this.ln+1)%24;const k=Math.random()*.4+.1;p.setXYZ(i*2,lerp(a.x,b.x,k),lerp(a.y,b.y,k),lerp(a.z,b.z,k));p.setXYZ(i*2+1,b.x,b.y,b.z);p.needsUpdate=true;this.tr.push([i,.05])}
 // one trigger pull. o: who, from: muzzle, d: direction
 shoot(o,w,mx,my,mz,ox,oy,oz,dx,dy,dz,k=1){const G=this.G,at=o===G.foot?undefined:[o.x,o.z];G.snd.hit(w.snd,{g:at?.9:.75,at});if(!at)G.snd.hit('casing',{g:.25,delay:.35});if(w.snd==='shotgun')G.snd.hit('pump',{g:.4,at,delay:.42});for(let i=0;i<2;i++)G.fx.add(mx+dx*.1*i,my+dy*.1*i,mz+dz*.1*i,dx*2,dy*2,dz*2,.05,.5,.2,6,3.4,1,.9);
  for(let i=0;i<(w.pel||1);i++){const s=w.sp*k,a=dx+(Math.random()-.5)*s*2,b=dy+(Math.random()-.5)*s*2,c=dz+(Math.random()-.5)*s*2,l=Math.hypot(a,b,c),r=this.ray(ox,oy,oz,a/l,b/l,c/l,w.r,o);const h={x:ox+a/l*r.t,y:oy+b/l*r.t,z:oz+c/l*r.t};if(i<3)this.tracer({x:mx,y:my,z:mz},h);this.impact(r,h,w,o,i)}
  if(o===G.foot)this.noise(o.x,o.z)}
 impact(r,h,w,o,i=0){const G=this.G,at=[h.x,h.z];if(o===G.foot&&r.k&&this.P.town.smash(h.x,h.z,w.dmg))return;if(r.k==='wall'||r.k==='ground'){G.fx.dust(h.x,h.y,h.z,0,0,[.62,.58,.52]);if(i<2){G.fx.chips(h.x,h.y,h.z,0,0,3,['#8a8578','#6b665c'],.04);G.snd.hit(Math.random()<.25?'ric':'imp_con',{at,g:.5})}}
  else if(r.k==='man')this.hurt(r.o,w.dmg*(r.head?2.6:1),o,'gun',r.head);else if(r.k==='me')this.hurtMe(w.dmg*.35,'gun',o);
  else if(r.k==='car'){G.fx.sparks(h.x,h.y,h.z,0,0,4);if(i<2)G.snd.hit(Math.random()<.3?'imp_glass':'imp_met',{at,g:.6});this.dentCar(r.o,w.dmg,o)}}
 dentCar(c,d,o){const G=this.G;if(c.lamp)return;const own=o===G.foot||o===G.car;if(c.dmg!==undefined||c.id){c.dmg=(c.dmg||0)+d*.0032}else{c.shot=(c.shot||0)+d;if(!c.fled){c.fled=1;c.max*=1.7}if(c.M.bike&&!c.fell&&c.shot>20){c.free=6;this.P.unseat(c)}if(c.shot>260&&!c.burnt)this.explode(c)}if(own)this.P.crime('vandal',d/20,c)}
 explode(c){const G=this.G;c.burnt=1;c.free=1e9;c.col?.set('#0b0b0c');this.blast(c.x,c.y,c.z);if(c.rd)this.P.unseat(c)}
 blast(x,y,z){const G=this.G;G.snd.hit('boom',{at:[x,z],g:1.3});G.fx.boom(x,y,z);for(let i=0;i<30;i++)G.fx.fire(x+rnd(-1.6,1.6),y+rnd(.3,2.4),z+rnd(-1.6,1.6));G.fx.chips(x,y+1,z,0,0,30,['#15171a','#dfeaf2','#5a2f16'],.13);const m=G.me,d=Math.hypot(m.x-x,m.z-z);G.shake=Math.max(G.shake,clamp(1.3-d/30,0,1));if(d<8)this.hurtMe((8-d)*13,'blast');for(const p of[...G.people.L]){const q=Math.hypot(p.x-x,p.z-z);if(q<8)this.hurt(p,(8-q)*22,G.me,'blast')}G.people.scare(x,z,60)}
 // ---- the player gets hurt ----
 hurtMe(d,kind,from){const G=this.G,f=G.foot;if(this.dead||G.run||G.cine.on||G.play.scene||G.mode!=='play'&&!G.testing)return;const mel=kind==='punch'||kind==='blade';if(f&&(f.inv>0||f.scene)){return}d*=(+G.save.diff||.9)*(G.play.job?.def?.easy||1);
  if(mel&&f&&f.guard&&from&&Math.abs(wrap(Math.atan2(from.x-f.x,from.z-f.z)-f.yaw))<1.3){d*=.2;G.snd.hit('body',{g:.35});from.stun=Math.max(from.stun||0,.35)}
  if(kind==='gun'||kind==='blast'){const a=Math.min(this.arm,d*.75);this.arm-=a;d-=a;if(!f)d*=.4}this.hp-=d;this.hitT=G.t;G.hurtT=Math.min(1,(G.hurtT||0)+.25+d*.02);if(from&&from.x!==undefined)this.hd=Math.atan2(from.x-G.me.x,from.z-G.me.z);if(d>3)G.snd.hit(fem(this.look().id)?'pain_female':'pain_male',{g:.7});
  if(f&&f.st==='walk'&&d>4&&kind!=='gun'){f.act={t:.28,busy:0};f.clip=d>12?CL.hith:CL.hit;f.re=1;f.rate=1.2;if(from){f.vx=Math.sin(from.yaw||0)*2;f.vz=Math.cos(from.yaw||0)*2}}if(this.hp<=0)this.wasted(kind)}
 wasted(){const G=this.G,P=this.P;this.hp=0;this.dead=1;this.wt=4;if(!G.foot)P.exit(1);const f=G.foot;if(f){f.st='down';f.t=99;f.dead=1;f.clip=CL.die;f.re=1;f.rate=1}const fee=Math.min(G.save.cash,600);G.earn(-fee);G.ui.big('You are down',`Hospital bill: Rs ${fee.toLocaleString('en-US')}`,1);G.snd.lose();P.job?.finish(false,'You were taken to hospital')}
 async revive(){const G=this.G,P=this.P,f=G.foot;this.dead=0;this.hp=100;this.stam=1;P.clear();for(const p of G.people.L)if(p.ai&&(p.ai.tg==='me'||p.team==='cop'))p.team==='cop'?this.drop(p):this.calm(p);const h=P.town?.near('hospital',G.me)||G.home(G.W);if(f){Object.assign(f,{x:h.x+Math.sin(h.yaw||0)*2,z:h.z+Math.cos(h.yaw||0)*2,y:(h.y||0)+.3,vx:0,vz:0,vy:0,st:'walk',dead:0,t:0,act:null,clip:0,yaw:h.yaw||0});G.fy=f.yaw;G.camInit=true}await P.call(1)}
 // ---- somebody else gets hurt ----
 hurt(p,d,from,kind,head){const G=this.G;if(p.god||p.dead)return;const mine=from===G.foot||from===G.car&&G.car;p.hp=(p.hp??rnd(45,75))-d;const at=[p.x,p.z],a=from?Math.atan2(p.x-from.x,p.z-from.z):0,sx=fem(p.id)?'female':'male';
  if(kind==='gun'||kind==='blade'){for(let i=0;i<5;i++)G.fx.add(p.x,p.y+(head?1.62:1.2),p.z,Math.sin(a)*2+rnd(-.6,.6),rnd(.2,1.2),Math.cos(a)*2+rnd(-.6,.6),.35,.09,.26,.22,.012,.012,.75,6);G.snd.hit('imp_body',{at,g:.7})}else if(kind!=='blast')G.snd.hit(kind==='bat'?'bathit':d>20?'kick':'punch',{at,g:.9});
  p.vx=Math.sin(a)*clamp(d*.09,.6,4);p.vz=Math.cos(a)*clamp(d*.09,.6,4);
  if(p.hp<=0){p.dead=1;p.st='down';p.t=p.team||p.keep?45:35;p.vy=1;p.clip=CL.die;p.re=1;p.rate=1.3;p.fast=1;G.snd.hit('die_'+sx,{at,g:.8});G.snd.fx('bodyfall_1',{at,g:.7,delay:.5});if(p.hold&&WEAPONS[p.hold]&&Math.random()<.8)this.items.push({k:p.hold,w:p.hold,x:p.x+rnd(-.6,.6),z:p.z+rnd(-.6,.6),y:p.y+.08,r:rnd(0,6)});p.hold=p.off=null;if(p.cash!==0)this.items.push({k:'cash',n:p.cash||Math.round(rnd(40,260)/10)*10,x:p.x+rnd(-.5,.5),z:p.z+rnd(-.5,.5),y:p.y+.12,r:rnd(0,6)});p.ondead?.(p);if(mine){this.P.kills=(this.P.kills||0)+1;if(p.team!=='gang')this.P.crime(p.team==='cop'?'copkill':'murder',1,p)}return}
  if(p.team==='gang'&&Math.random()<.4)G.voice.shout('goon',kind==='gun'?'He shot me!':'Is that all you have?',p,8);G.snd.hit('pain_'+sx,{at,g:.6});if(kind!=='gun'&&(d>30||p.combo>=3&&Math.random()<.5||kind==='kick')){p.st='down';p.t=rnd(2.6,4);p.clip=CL.knock;p.re=1;p.rate=1.1;p.fast=1;p.combo=0}else{p.stun=kind==='gun'?.25:.42;p.clip=head||Math.random()<.5?CL.hith:CL.hit;p.re=1;p.rate=1;p.fast=1;p.combo=(p.combo||0)+1}
  if(mine){if(p.team!=='gang')this.P.crime(p.team==='cop'?'cop':kind==='gun'?'shooting':'assault',1,p);this.react(p,kind)}else if(p.ai&&p.ai.m!=='follow'&&from?.x!==undefined&&p.team!==from.team&&p.team)p.ai.tg=from}
 react(p,kind){if(p.team==='cop'||p.team==='gang'){if(p.ai&&['stand','talk','sit'].includes(p.ai.m))this.rage(p);return}if(p.ai?.fixed||p.god)return;p.br??=Math.random()*(fem(p.id)?.75:1);if(kind!=='gun'&&p.br>.42){this.rage(p,1);this.G.snd.hit('shout_'+(fem(p.id)?'female':'male'),{at:[p.x,p.z],g:.8})}else this.run(p,kind==='gun'?14:9)}
 rage(p,civ){if(p.team==='gang'&&p.ai?.m==='stand')this.G.voice.shout('goon','There he is! Get him!',p,9);p.civ=civ;p.ai={m:p.hold&&WEAPONS[p.hold]?.gun?'gun':'fight',tg:'me',cd:rnd(.3,1),end:civ?this.G.t+28:0,side:Math.random()<.5?1:-1}}
 run(p,t=8){const m=this.G.me;p.ai=null;p.st='flee';p.t=t+Math.random()*4;p.yaw=Math.atan2(p.x-m.x,p.z-m.z)+rnd(-.5,.5);p.hold=p.off=null;if(Math.random()<.5)this.G.snd.hit(fem(p.id)?'scream_female':'gasp_male',{at:[p.x,p.z],g:.8})}
 // gunshots and fights: people near react in their own way
 noise(x,z){const G=this.G;if(this.nt>G.t)return;this.nt=G.t+1.2;{const q=G.people.L.find(p=>!p.keep&&!p.dead&&Math.hypot(p.x-x,p.z-z)<30);if(q)G.voice.shout(...(fem(q.id)?['woman','Help! Somebody help!']:['man','Run!']),q,7)}for(const p of G.people.L){if(p.keep||p.dead||p.st==='down'||p.ai?.m==='phone')continue;const d=Math.hypot(p.x-x,p.z-z);if(d>42)continue;if(d<13&&Math.random()<.3)p.ai={m:'cower',t:rnd(5,9)},p.st='ai';else if(!p.ai||p.ai.m!=='cower')this.run(p,9)}this.P.crime('gunfire',1)}
 runOver(p,sp,mine){if(p.god)return;const d=sp*4.2-8;p.hp=(p.hp??60)-d;if(p.hp<=0&&!p.dead){p.dead=1;p.t=35;this.G.snd.hit('die_'+(fem(p.id)?'female':'male'),{at:[p.x,p.z],g:.7});p.ondead?.(p);if(mine&&p.team!=='gang')this.P.crime(p.team==='cop'?'copkill':'murder',1,p);return}if(mine&&p.team!=='gang')this.P.crime(p.team==='cop'?'cop':'ped',1,p);if(p.team==='gang'&&p.ai?.m==='stand')this.rage(p)}
 // ---- food ----
 use(k){const G=this.G,f=G.foot;if(!f||f.act?.busy||f.st!=='walk'||f.scene)return;const st=G.play.job?.step?.eat;k??=this.bag[st===1?'bun':st]>0?(st===1?'bun':st):Object.keys(FOOD).filter(q=>this.bag[q]>0).sort((a,b)=>this.hp<70?FOOD[b].hp-FOOD[a].hp:0)[0];if(!FOOD[k]||!(this.bag[k]>0)){G.ui.flash('Your bag is empty','Buy food at a dhaba or a store');return}this.bag[k]--;G.persist();this.eat(k)}
 eat(k){const f=this.G.foot,q=FOOD[k];if(!f)return;const dr=!q.off;f.act={t:dr?3.6:2.7,busy:1,food:q,k};f.clip=dr?CL.drink:CL.eat;f.from=dr?2.4:0;f.re=1;f.rate=dr?1.9:.52;f.hold=dr?q.hold:null;f.off=q.off||null;dr?this.G.snd.hit('clink',{g:.4,delay:.5}):this.G.snd.fx('eat_1',{g:.7,delay:.8});if(!dr)this.G.snd.fx('eat_2',{g:.6,delay:1.7})}
 ate(q){const G=this.G;this.hp=Math.min(100,this.hp+q.hp);this.stam=Math.min(1,this.stam+(q.st||.15));if(q.boost)this.bst=q.boost;G.ui.flash(q.n,`+${q.hp} health`);if(G.play.job)G.play.job.ate=(G.play.job.ate||0)+1}
 // what the player wears
 look(){const s=this.G.save,w=s.wd||{};return{id:s.hero||'male_adult_08',dye:w.dye||null,hat:w.hat||null,eye:w.eye||null}}
 dress(){const f=this.G.foot;if(f)Object.assign(f,this.look());const r=this.G.car?.rd;if(r)Object.assign(r,this.look())}
 // ---- the player on foot, every frame ----
 walk(dt,inp){const G=this.G,f=G.foot,W=G.W,w=this.wp;f.inv=Math.max(0,(f.inv||0)-dt);this.cd-=dt;this.hot-=dt;this.bst-=dt;let run=false;
  if(this.dead){this.wt-=dt;if(this.wt<=0){this.wt=99;this.revive()}}
  if(f.st==='down'){f.t-=dt;f.x+=f.vx*dt;f.z+=f.vz*dt;const k=f.gr?1-Math.min(1,4*dt):1;f.vx*=k;f.vz*=k;f.v=0;if(f.t<1.5&&!f.dead&&f.clip!==CL.getup){f.clip=CL.getup;f.rate=1.05}if(f.t<=0&&!f.dead){f.st='walk';f.clip=0}}
  else if(f.st==='roll'){f.t-=dt;const v=f.t>.35?6.2:2.4;f.x+=Math.sin(f.yaw)*v*dt;f.z+=Math.cos(f.yaw)*v*dt;f.v=v;if(f.t<=0){f.st='walk';f.clip=0}}
  else if(f.scene){f.v=0;f.vx=f.vz=0}
  else{const mx=-inp.steer,mz=inp.thr-inp.brk,l=Math.min(1,Math.hypot(mx,mz)),busy=f.act?.busy;const gun=w.gun&&!busy,aim=gun&&(inp.aim||this.hot>0),guard=!w.gun&&inp.aim&&!busy;f.aim=aim;f.guard=guard;
   run=inp.nit&&l>.1&&!aim&&!guard&&!busy;if(run&&this.bst<=0){this.stam=Math.max(0,this.stam-dt/11);if(this.stam<=0)this.tired=1}else this.stam=Math.min(1,this.stam+dt/(l>.1?9:5));if(this.stam>.25)this.tired=0;
   if(f.act){f.act.t-=dt;if(f.act.food){if(f.act.t<=0){this.ate(f.act.food);f.act=null;f.off=null;f.from=0;f.hold=w.hold||null;f.clip=0}}else{const a=f.act;if(a.hit&&!a.done&&a.t<=a.hit){a.done=1;this.land(a)}if(a.t<=0){f.act=null}}}
   const V0=l*(run?this.tired?3.8:5.9:aim?1.7:guard?1.5:2.1)*(busy?.25:1);f.v=damp(f.v,f.act&&!f.act.food?0:V0,10,dt);
   if(aim||guard){f.yaw+=wrap(G.fy-f.yaw)*Math.min(1,dt*16);const a=G.fy+Math.atan2(-mx,mz);f.vx=Math.sin(a)*f.v;f.vz=Math.cos(a)*f.v}else{if(l>.1&&!(f.act&&!f.act.food)){const ty=G.fy+Math.atan2(-mx,mz);f.yaw+=wrap(ty-f.yaw)*Math.min(1,dt*11)}if(f.act?.lunge)f.v=Math.max(f.v,f.act.t>f.act.hit?f.act.lunge:0);f.vx=Math.sin(f.yaw)*f.v;f.vz=Math.cos(f.yaw)*f.v}
   f.x+=f.vx*dt;f.z+=f.vz*dt;
   if(!f.act){const long=w.long;if(this.rel>0){f.clip=CL.reload;f.rate=1}else if(aim){f.clip=f.v>.4?(long?CL.riflewalk:CL.aimwalk):this.cd>-.25&&!long&&this.hot>0?CL.shoot:(long?CL.rifle:CL.aim);f.rate=1}else if(guard){f.clip=CL.guard;f.rate=1}else{f.clip=f.v<.3?0:f.v<3?1:2;f.rate=f.clip===1?f.v/1.05:f.clip===2?f.v/2.9:1}if(!f.gr&&f.vy>0||f.jmp>G.t){f.clip=CL.jump;f.rate=1}}
   if(l>.1&&!G.orb.t&&!aim&&!guard)G.fy+=wrap(f.yaw-G.fy)*dt*(Math.abs(mx)>.3?.9:1.6);
   if(this.rel>0){this.rel-=dt;if(this.rel<=0){const n=Math.min(w.mag-(this.mag[this.w]||0),this.guns[this.w]);this.mag[this.w]=(this.mag[this.w]||0)+n;this.guns[this.w]-=n;G.persist()}}
   if(inp.fire)this.attack(!this.fl,inp);this.fl=inp.fire;
   if(inp.hb&&f.gr&&!busy&&!f.act){f.vy=4.6;f.gr=false;f.jmp=G.t+.7;f.re=1;f.clip=CL.jump}}
  f.vy-=12.5*dt;f.y+=f.vy*dt;const s=W.surface(f.x,f.z,S);const g=s.y-(s.k===2?.55:0);if(f.y<=g){if(f.vy<-9)this.hurtMe((-f.vy-8)*7,'fall');if(f.vy<-6)G.snd.fx('land_1',{g:.5});f.y=damp(f.y,g,30,dt);if(f.y<g-.1)f.y=g;f.vy=0;f.gr=true}else if(f.y>g+.05&&f.vy<0&&f.gr&&f.y-g<.3)f.y=damp(f.y,g,20,dt);
  G.people?.push(f);const m=W.R-3;f.x=clamp(f.x,-m,m);f.z=clamp(f.z,-m,m);f.surf=s.k;f.road=s.road;
  if(f.gr&&f.v>.4&&f.st==='walk'){this.stp=(this.stp||0)+f.v*dt;const d=f.v>3?1.35:.78;if(this.stp>d){this.stp=0;G.snd.step(s.k===1?1:0,f.v>3)}}
  // cars are solid, and hurt
  for(const c of this.vehicles()){const dx=f.x-c.x,dz=f.z-c.z;if(dx*dx+dz*dz>40)continue;const sy=Math.sin(c.yaw),cy=Math.cos(c.yaw);let u=dx*sy+dz*cy,v=dx*cy-dz*sy;const a=c.hl+.3-Math.abs(u),b=c.hw+.3-Math.abs(v);if(a<=0||b<=0||f.y>c.y+1.2)continue;const sp=Math.hypot(c.vx,c.vz);if(sp>4&&f.st!=='down'&&!(f.st==='roll'&&sp<14)){f.st='down';f.t=2.8;f.vx=c.vx*.6;f.vz=c.vz*.6;f.vy=2;f.clip=CL.die;f.re=1;f.rate=1.6;G.snd.fx('bodyfall_1',{g:.9});G.shake=.6;this.hurtMe(sp*2.6,'car')}if(a<b)u+=Math.sign(u)*a;else v+=Math.sign(v)*b;f.x=c.x+sy*u+cy*v;f.z=c.z+cy*u-sy*v}
  if(G.t-this.hitT>7&&this.hp<50&&!this.dead)this.hp=Math.min(50,this.hp+dt*4);
  for(let i=this.items.length-1;i>=0;i--){const q=this.items[i];if(q.fix)continue;q.life=(q.life||0)+dt;if(q.life>90)this.items.splice(i,1);else if(Math.hypot(q.x-f.x,q.z-f.z)<1.3&&!this.dead){this.items.splice(i,1);if(q.n){G.earn(q.n);G.snd.cash();G.ui.flash(`+Rs ${q.n}`)}else if(q.w){const wq=WEAPONS[q.w];if(!this.owns(q.w)||wq.gun){this.give(q.w,wq.gun?Math.round(wq.mag*.8):1);G.snd.hit('switch',{g:.6});G.ui.flash(wq.n,wq.gun?`+${Math.round(wq.mag*.8)} rounds`:'')}}}}}
 always(dt){if(this.lines){for(let i=this.tr.length-1;i>=0;i--){const q=this.tr[i];q[1]-=dt;if(q[1]<=0){const p=this.lines.geometry.attributes.position;p.setXYZ(q[0]*2,0,-99,0);p.setXYZ(q[0]*2+1,0,-99,0);p.needsUpdate=true;this.tr.splice(i,1)}}}
  const G=this.G;if(G.hurtT>0)G.hurtT=Math.max(0,G.hurtT-dt*.8);if(!G.foot&&G.t-this.hitT>7&&this.hp<50&&!this.dead)this.hp=Math.min(50,this.hp+dt*4);
  // only two people swing at a time, the rest wait their turn
  this.tk-=dt;if(this.tk<=0&&G.people){this.tk=.4;const m=G.me;this.tok=new Set(G.people.L.filter(p=>p.ai?.m==='fight'&&p.ai.tg==='me'&&p.st!=='down').sort((a,b)=>Math.hypot(a.x-m.x,a.z-m.z)-Math.hypot(b.x-m.x,b.z-m.z)).slice(0,2))}}
 dodge(inp){const G=this.G,f=G.foot;if(!f||f.st!=='walk'||!f.gr||this.stam<.12||f.act?.busy||f.scene)return;const mx=-inp.steer,mz=inp.thr-inp.brk;f.yaw=Math.hypot(mx,mz)>.1?G.fy+Math.atan2(-mx,mz):f.yaw+(f.guard||f.aim?Math.PI:0);f.st='roll';f.t=.86;f.inv=.62;f.clip=CL.roll;f.re=1;f.fast=1;f.rate=1.65;f.act=null;this.rel=0;this.stam-=.12;G.snd.hit('swing',{g:.35});this.dg=G.t}
 reload(){const w=this.wp;if(!w.gun||this.rel>0||(this.mag[this.w]??0)>=w.mag||!this.guns[this.w])return;this.rel=1.65;this.G.foot.re=1;this.G.snd.hit(w.rel,{g:.7})}
 near(f,r,yaw=f.yaw,cone=.2,all){let b=null,bd=r;for(const p of this.G.people.L){if(p.dead||p.hide||p.ai?.m==='follow'||p.st==='down'&&!all)continue;const dx=p.x-f.x,dz=p.z-f.z,d=Math.hypot(dx,dz);if(d>=bd||Math.abs(p.y-f.y)>1.8)continue;if((dx*Math.sin(yaw)+dz*Math.cos(yaw))/(d||1)<cone)continue;bd=d-(p.ai?.tg==='me'?.6:0);b=p}return b}
 attack(first){const G=this.G,f=G.foot,w=this.wp;if(f.st!=='walk'||f.act?.busy||this.dead||f.scene)return;
  if(w.gun){if(!first&&!w.auto||this.cd>0||this.rel>0)return;const m=this.ammo();if(m[0]<=0){if(first)G.snd.hit('dry',{g:.6});if(m[1]>0)this.reload();return}this.mag[this.w]--;this.cd=w.gap;this.hot=1.1;f.yaw=G.fy;f.re=!w.long;const C=G.cam,d=C.getWorldDirection(V);let dx=d.x,dy=d.y,dz=d.z;const o=C.position;
   // a little help when somebody is almost under the sight
   let best=null,bw=1;for(const p of G.people.L){if(p.dead||p.st==='down'||p.god||p.ai?.m==='follow')continue;const ex=p.x-o.x,ey=p.y+1.25-o.y,ez=p.z-o.z,l=Math.hypot(ex,ey,ez);if(l>w.r)continue;const an=Math.acos(clamp((ex*dx+ey*dy+ez*dz)/l,-1,1))/((G.ui.touch?.15:.03)+.55/l);if(an<bw){bw=an;best=[ex/l,ey/l,ez/l]}}if(best)[dx,dy,dz]=best;
   const s=Math.max(0,(f.x-o.x)*dx+(f.z-o.z)*dz)+.35;let mx=f.x+Math.sin(f.yaw)*.6,my=f.y+1.42,mz=f.z+Math.cos(f.yaw)*.6;if(f.D&&f.on&&f.hold){G.people.crowd.part(f,'R',M);V.set(0,.045,w.L).applyMatrix4(M);mx=V.x;my=V.y;mz=V.z}
   this.shoot(f,w,mx,my,mz,o.x+dx*s,o.y+dy*s,o.z+dz*s,dx,dy,dz,f.v>.5?1.6:1);G.fp-=w.long?.008:.014;G.fy+=(Math.random()-.5)*.012;G.shake=Math.min(1,G.shake+(w.pel?.35:.12));return}
  if(!first&&!(f.act&&f.act.t<.1)||f.act&&f.act.t>f.act.len*.42)return;this.co=G.t-(this.ct||-9)<1.1?(this.co+1)%4:0;this.ct=G.t;const t=this.near(f,w.r+1.6,G.keys.aim?G.fy:f.yaw,-.1);if(t)f.yaw=Math.atan2(t.x-f.x,t.z-f.z);
  const[c,len,hit,k]=w.hold?[CL.swing,.8,.44,1]:[[CL.jab,.5,.3,.8],[CL.cross,.58,.34,1],[CL.hook,.42,.22,1.1],[CL.cross,.62,.36,1.6]][this.co];f.clip=c;f.re=1;f.fast=1;f.rate=c===CL.swing?1.45:c===CL.hook?1.05:1.65;const d=t?Math.hypot(t.x-f.x,t.z-f.z):0;f.act={t:len,len,hit,k,lunge:d>w.r*.75?Math.min(7,(d-w.r*.6)/(len-hit)):0,big:this.co===3};G.snd.hit(w.hold==='bat'?'batswing':'swing',{g:.45,delay:.08})}
 land(a){const G=this.G,f=G.foot,w=this.wp,t=this.near(f,w.r+.45,f.yaw,.45);if(t){this.hurt(t,w.dmg*a.k*(this.bst>0?1.25:1),f,w.hold==='bat'?'bat':w.hold==='knife'?'blade':a.big?'kick':'punch');G.shake=Math.min(1,G.shake+.16);G.rum(.4,80);this.fightNoise();return}
  if(this.P.town.smash(f.x+Math.sin(f.yaw)*.9,f.z+Math.cos(f.yaw)*.9,w.dmg*1.6))return;
  for(const c of this.vehicles()){const x=f.x+Math.sin(f.yaw)*.9,z=f.z+Math.cos(f.yaw)*.9,dx=x-c.x,dz=z-c.z,s=Math.sin(c.yaw),k=Math.cos(c.yaw);if(Math.abs(dx*s+dz*k)<c.hl+.2&&Math.abs(dx*k-dz*s)<c.hw+.2){G.snd.fx(w.hold?'crash_light_2':'imp_met_1',{g:.7});if(w.hold==='bat')G.snd.hit('imp_glass',{g:.6});G.fx.chips(x,f.y+.9,z,0,0,w.hold?7:2,['#dfeaf2','#cfd8de'],.05);if(c.id)c.dmg=(c.dmg||0)+(w.hold==='bat'?.12:.02);c.wk=(c.wk||0)+(w.hold==='bat'?3:1);this.P.crime('vandal',.7,c);return}}}
 fightNoise(){const G=this.G,f=G.foot;if(this.fn>G.t)return;this.fn=G.t+2;for(const p of G.people.L){if(p.keep||p.ai||p.st!=='walk')continue;const d=Math.hypot(p.x-f.x,p.z-f.z);if(d<16){if(Math.random()<.45)this.run(p,6);else{p.idle=6;p.look=f}}}}
 // ---- everybody else ----
 go(p,x,z,v,dt){const d=Math.hypot(x-p.x,z-p.z);let ty=Math.atan2(x-p.x,z-p.z);if(p.sd2>0){p.sd2-=dt;ty+=p.sdd}p.yaw+=wrap(ty-p.yaw)*Math.min(1,dt*9);const ox=p.x,oz=p.z;p.v=v;p.x+=Math.sin(p.yaw)*v*dt;p.z+=Math.cos(p.yaw)*v*dt;this.G.people.push(p);if(Math.hypot(p.x-ox,p.z-oz)<v*dt*.5&&!(p.sd2>0)){p.sd2=rnd(.5,1.3);p.sdd=(Math.random()<.5?1:-1)*1.45}p.clip=v>2.4?2:1;p.rate=v>2.4?v/2.9:v/1.05;return d}
 face(p,q,dt,k=8){p.yaw+=wrap(Math.atan2(q.x-p.x,q.z-p.z)-p.yaw)*Math.min(1,dt*k)}
 brain(p,dt){const G=this.G,a=p.ai,me=G.me,P=this.P;if(p.stun>0){p.stun-=dt;p.x+=p.vx*dt;p.z+=p.vz*dt;p.vx*=1-Math.min(1,6*dt);p.vz*=1-Math.min(1,6*dt);G.people.push(p);return}p.fast=0;p.v=0;
  const T0=a.tg==='me'?me:a.tg,on=a.tg==='me';const d=T0?Math.hypot(T0.x-p.x,T0.z-p.z):0;
  switch(a.m){
  case'stand':{p.clip=a.clip??0;p.rate=1;const q=Math.hypot(me.x-p.x,me.z-p.z);if(a.look!==0&&q<7&&!a.clip)this.face(p,me,dt,3);else if(a.yaw!==undefined)p.yaw+=wrap(a.yaw-p.yaw)*Math.min(1,dt*3);if(p.team==='gang'&&a.watch&&q<a.watch&&!this.dead&&(G.foot||q<6)&&this.clear(p.x,p.z,me.x,me.z)){this.wake(p)}break}
  case'talk':p.clip=a.clip??CL.talk;p.rate=1;this.face(p,me,dt,6);a.t-=dt;if(a.t<=0)a.next?a.next(p):this.calm(p);break;
  case'phone':if(a.wait>0){a.wait-=dt;this.go(p,p.x+Math.sin(a.yaw)*5,p.z+Math.cos(a.yaw)*5,3.4,dt);break}p.clip=CL.phone;p.rate=1;p.hold='phone';a.t-=dt;if(a.t<=0){p.hold=null;a.done?.(p);this.calm(p)}break;
  case'cower':p.clip=CL.cower;p.rate=1;a.t-=dt;if(a.t<=0)this.run(p,5);break;
  case'up':p.clip=CL.up;p.rate=1;this.face(p,me,dt,4);a.t-=dt;if(a.t<=0)a.next?a.next(p):this.run(p,8);break;
  case'go':if(this.go(p,a.x,a.z,a.v||1.6,dt)<(a.r||1)){const n=a.next;p.ai={m:'stand'};n?.(p)}break;
  case'path':{const q=a.L[a.i];if(!q){p.ai={m:'stand'};a.next?.(p);break}if(this.go(p,q.x,q.z,a.v||1.5,dt)<1.6)a.i++;break}
  case'flee':{const q=Math.atan2(p.x-me.x,p.z-me.z);this.go(p,p.x+Math.sin(q+a.side*.35)*9,p.z+Math.cos(q+a.side*.35)*9,a.v||4.6,dt);break}
  case'follow':{if(!G.foot){const c=G.car,q=Math.hypot(c.x-p.x,c.z-p.z);if(a.in){p.x=c.x;p.z=c.z;p.hide=1;return}if(q<c.hl+2.2&&Math.hypot(c.vx,c.vz)<3){a.in=1;p.hide=1;if(!c.M.bike)G.snd.fx('car_door_close_1',{g:.6})}else this.go(p,c.x,c.z,q>6?5:2.6,dt);break}if(a.in){a.in=0;p.hide=0;p.x=G.foot.x+1.2;p.z=G.foot.z+.6}const h=this.G.people.L.find(e=>e.ai?.tg==='me'&&!e.dead&&e.st!=='down'&&e.team==='gang'&&Math.hypot(e.x-p.x,e.z-p.z)<(p.hold?30:9));if(h&&a.fights!==0){this.fight(p,h,dt,Math.hypot(h.x-p.x,h.z-p.z));break}const q=Math.hypot(me.x-p.x,me.z-p.z);if(q>2.6)this.go(p,me.x,me.z,q>6?5.4:q>3.6?3.4:1.8,dt);else{p.clip=0;p.rate=1;this.face(p,me,dt,3)}break}
  case'cop':P.law.officer(p,dt);break;
  case'gun':case'fight':{if(on&&this.dead||T0?.dead||a.end&&G.t>a.end||p.civ&&d>32){this.calm(p);break}if(d>(a.leash||90)){this.calm(p);break}this.fight(p,T0,dt,d);break}}}
 wake(p){const G=this.G;for(const q of G.people.L)if(q.team==='gang'&&q.grp===p.grp&&!q.dead&&(q.ai?.m==='stand'||q.ai?.m==='talk')&&!q.ai.fixed)this.rage(q);G.snd.hit('shout_male',{at:[p.x,p.z],g:1})}
 fight(p,t,dt,d){const G=this.G,a=p.ai,me=t===G.me,w=WEAPONS[p.hold]||WEAPONS.fist,acc=p.acc||1;const car=me&&!G.foot;a.cd=(a.cd||0)-dt;
  if(w.gun){a.los=(a.lt=(a.lt||0)-dt)<=0?(a.lt=.35,this.clear(p.x,p.z,t.x,t.z)):a.los;const far=w.pel?11:20;if(d>far||!a.los){if(a.side2>0){a.side2-=dt}this.go(p,t.x,t.z,4.6,dt);a.br=.35;return}
   if(a.mv>0){a.mv-=dt;const s=a.side||1;p.yaw+=wrap(Math.atan2(t.x-p.x,t.z-p.z)-p.yaw)*Math.min(1,dt*8);const v=1.7,q=p.yaw+s*1.57;p.x+=Math.sin(q)*v*dt;p.z+=Math.cos(q)*v*dt;G.people.push(p);p.clip=w.long?CL.riflewalk:CL.aimwalk;p.rate=1}else{this.face(p,t,dt,10);p.clip=w.long?CL.rifle:CL.aim;p.rate=1}
   a.br=(a.br??.8)-dt;if(a.br<=0&&a.cd<=0){a.n=(a.n??(w.auto?5:3))-1;a.cd=w.gap*(w.auto?1.3:2.4);const sp=Math.hypot(t.vx||0,t.vz||0),hit=clamp(.7-d*.017-sp*.05,.07,.62)*acc*(me&&G.foot?.inv>0?0:1);const ok=Math.random()<hit,ay=Math.atan2(t.x-p.x,t.z-p.z),mx=p.x+Math.sin(p.yaw)*.75,mz=p.z+Math.cos(p.yaw)*.75,my=p.y+1.42;const off=ok?0:rnd(.05,.14)*(Math.random()<.5?1:-1),ty=(t.y||0)+(car?.7:1.2),l=Math.hypot(t.x-mx,ty-my,t.z-mz),dx=Math.sin(ay+off),dz=Math.cos(ay+off),h=Math.hypot(t.x-mx,t.z-mz)/l;this.shoot(p,{...w,sp:.008,dmg:w.dmg*(me?.85:1)},mx,my,mz,mx,my,mz,dx*h,(ty-my)/l+(ok?0:rnd(-.02,.05)),dz*h);if(!w.long){p.clip=CL.shoot;p.re=1}if(a.n<=0){a.n=undefined;a.br=rnd(.9,2.1);a.mv=Math.random()<.6?rnd(.5,1.4):0;a.side=Math.random()<.5?1:-1}}return}
  if(a.wind>0){a.wind-=dt;if(!a.done&&a.wind<=a.at){a.done=1;const q=Math.hypot(t.x-p.x,t.z-p.z);if(q<w.r+.35&&!car){me?this.hurtMe(w.dmg*(p.str||.7),p.hold==='knife'?'blade':'punch',p):this.hurt(t,w.dmg*(p.str||.7),p,p.hold==='bat'?'bat':'punch');if(me)G.snd.hit(p.hold==='bat'?'bathit':'punch',{g:.8})}}return}
  const turn=!me||this.tok.has(p);if(d>w.r*(turn?.95:2.2)||car){if(car&&d<3){p.clip=CL.angry;p.rate=1;this.face(p,t,dt)}else this.go(p,t.x,t.z,d>5?5:3.2,dt);return}
  this.face(p,t,dt,10);if(turn&&a.cd<=0){const b=p.hold?[CL.swing,.8,.36,1.45]:pickOf([[CL.jab,.5,.2,1.6],[CL.cross,.6,.24,1.6],[CL.hook,.44,.2,1]]);p.clip=b[0];p.re=1;p.rate=b[3];p.fast=1;a.wind=b[1];a.at=b[2];a.done=0;a.cd=rnd(.8,1.9)/(p.sp2||1);G.snd.hit('swing',{at:[p.x,p.z],g:.4})}else{p.clip=CL.guard;p.rate=1;if(!turn){const q=p.yaw+(a.side||1)*1.57;p.x+=Math.sin(q)*.8*dt;p.z+=Math.cos(q)*.8*dt;G.people.push(p)}}}
}
