// The law: somebody has to see a crime and make the call before the police know about it, and then they have to drive over.
import {CL} from './people.js';import {clamp,wrap} from './util.js';import {fem,WEAPONS} from './combat.js';import {dailyAdd} from './jobs.js';
export const HEAT=[18,55,120,220,340];
// [heat, what the police write down, how far away it is noticed]
const CRIME={hit:[5,'Reckless driving',45],ped:[22,'Hit and run',50],smash:[1.4,'Vandalism',28],vandal:[2,'Vandalism',30],steal:[20,'Vehicle theft',38],cop:[30,'Assaulting an officer',90],copkill:[150,'Murder of an officer',140],lamp:[4,'Vandalism',35],assault:[14,'Assault',26],shooting:[45,'Shooting',85],gunfire:[16,'Firing a weapon',75],murder:[75,'Murder',60],mug:[20,'Mugging',30],robbery:[48,'Armed robbery',60],bank:[125,'Bank robbery',200]};
export class Law{
 constructor(P){this.P=P;this.G=P.G;this.reset()}
 reset(){this.calls=[];this.list=[];this.ct=0;this.units=0;this.dt=0}
 // ---- a crime happens ----
 crime(k,o=1,v){const G=this.G,P=this.P,q=CRIME[k];if(G.run||!G.W||G.guest||!q||P.C?.dead||P.quiet)return;const heat=q[0]*(o||1),m=G.me;
  // an officer who sees it needs no phone call
  const cop=k==='copkill'||k==='cop'||G.people?.L.some(p=>p.team==='cop'&&!p.dead&&Math.hypot(p.x-m.x,p.z-m.z)<70)||G.cops.some(r=>r.see&&Math.hypot(r.car.x-m.x,r.car.z-m.z)<110);if(cop)return this.book(q[1],heat);
  const open=this.calls.find(c=>!c.dead);if(open){open.heat+=heat;if(!open.why.includes(q[1]))open.why.unshift(q[1]);return}
  // the person it happened to can call too, if they are still able to
  let b=null,bd=q[2];for(const p of G.people?.L||[]){if(p.dead||p.st==='down'||p.keep&&!p.shop||p.team||p.hide||p.ai&&!['cower','up','stand'].includes(p.ai.m))continue;const d=Math.hypot(p.x-m.x,p.z-m.z)*(p===v?.5:1);if(d<bd&&(d<9||P.C.clear(p.x,p.z,m.x,m.z))){bd=d;b=p}}
  if(!b){if(heat>10&&!(this.ns>G.t)){this.ns=G.t+12;G.ui.flash('Nobody saw that')}return}
  if(q[0]<3&&!P.stars){this.petty=(this.petty||0)+heat;if(this.petty<HEAT[0])return;this.petty=0}
  const c={p:b,heat:heat<HEAT[0]&&q[0]>3?Math.max(heat,HEAT[0]*.6):heat,why:[q[1]],x:m.x,z:m.z};this.calls.push(c);b.st='ai';b.v0=b.keep;b.ai={m:'phone',wait:b.shop?0:2+Math.random()*2.5,yaw:Math.atan2(b.x-m.x,b.z-m.z),t:6+Math.random()*5,done:()=>{c.dead=1;this.book(c.why[0],c.heat+.01,c);}};b.wit=c;if(!(this.wf>G.t)){this.wf=G.t+20;G.ui.say('',`Somebody saw that and is calling the police.`)}}
 book(why,heat,c){const P=this.P,G=this.G;if(!this.list.includes(why))this.list.unshift(why);this.list.length=Math.min(4,this.list.length);P.heat+=heat;let s=0;while(s<5&&P.heat>=HEAT[s])s++;if(s>P.stars)P.setStars(s,why);if(c)P.last={x:c.x,z:c.z}}
 // ---- every frame ----
 update(dt){const G=this.G,P=this.P,m=G.me;for(let i=this.calls.length-1;i>=0;i--){const c=this.calls[i],p=c.p;if(c.dead||p.dead||p.st==='down'||p.ai?.m!=='phone'){if(!c.dead)G.ui.flash('The call was cut off');if(p.hold==='phone')p.hold=null;p.wit=null;this.calls.splice(i,1)}}
  if(!P.stars){if(!G.run)P.heat=Math.max(0,P.heat-dt*.9);P.flyOff(dt);for(const r of G.cops)if(r.out)r.out=0;if(!G.run&&G.cops.length)this.leave();return}
  // cars are sent one at a time from outside the neighbourhood
  const want=G.run?0:Math.min(G.env.qn==='low'?3:5,P.stars);this.ct-=dt;if(G.cops.length<want&&this.ct<=0&&!this.busy){this.busy=true;const block=P.stars>=3&&G.cops.length>1&&Math.hypot(m.vx,m.vz)>14&&Math.random()<.4;G.addCop(block?260:240+Math.random()*90,block).then(()=>{this.ct=G.cops.length<2?6:9;this.units++}).finally(()=>this.busy=false);this.ct=5}
  let seen=false,near=1e9;this.k=(this.k||0)+1;for(const r of G.cops){const d=Math.hypot(r.car.x-m.x,r.car.z-m.z);r.d2=d;if(!r.out)near=Math.min(near,d);if(this.k%6===0)r.see=P.sight(r.car,m);if(r.see&&d<120)seen=true;this.crew(r,d,dt)}
  let hands=0;for(const p of G.people.L)if(p.team==='cop'&&!p.dead){const d=Math.hypot(p.x-m.x,p.z-m.z);if(d<55&&(this.k%6||P.C.clear(p.x,p.z,m.x,m.z)))seen=true;if(p.grab>0)hands=1}
  if(P.stars>=4){P.fly(dt);if(Math.hypot(P.heli.x-m.x,P.heli.z-m.z)<75)seen=true}else P.flyOff(dt);
  if(seen)this.met=1;const far=near>150&&!this.met;if(seen){P.cool=0;P.last={x:m.x,z:m.z}}else if(!far||P.last&&Math.hypot(P.last.x-m.x,P.last.z-m.z)>110)P.cool+=dt;const need=6+P.stars*3.5;P.need=need;G.ui.stars(P.stars,P.cool>0?clamp(P.cool/need,0,1):0);if(P.cool>need){const p=P.stars*500;G.earn(p);P.xp(P.stars*250);P.clear(`+Rs ${p.toLocaleString('en-US')}`);return}
  const slow=Math.hypot(m.vx,m.vz)<(G.foot?6:3.2);P.bt=hands||!G.foot&&slow&&near<7.5?(P.bt||0)+dt*(G.foot?1.5:1):Math.max(0,(P.bt||0)-dt*1.5);if(P.bt>3)P.busted()}
 // officers get out when the player is on foot or has stopped close by
 crew(r,d,dt){const G=this.G,m=G.me,sp=Math.hypot(r.car.vx,r.car.vz),slow=Math.hypot(m.vx,m.vz)<5;if(r.out){r.hold=1;r.men=r.men.filter(p=>!p.gone2&&!p.dead);const back=!G.foot&&Math.hypot(m.vx,m.vz)>9&&d>30||d>85;if(back||!r.men.length&&d>45){for(const p of r.men)if(p.ai)p.ai.back=r;r.bk=(r.bk||0)+dt;if(r.bk>3.5||!r.men.length){r.men.forEach(p=>this.P.C.drop(p));r.out=0;r.hold=0;r.bk=0;r.nx=G.t+4}}return}
  if(!slow||d>26||r.nx>G.t||G.run)return;if(sp>4){r.brake=1;return}r.brake=0;r.out=1;r.men=[];r.hold=1;const n=this.P.stars>=2?2:1,c=r.car,ids=G.def.id==='london'||G.def.id==='paris'||G.def.id==='newyork'?['police_male_03','police_male_01']:['police_male_01','police_male_03'];for(let i=0;i<n;i++){const s=i?-1:1;const p=this.P.C.add({id:this.P.stars>=4?'police_male_02':ids[i],x:c.x+Math.cos(c.yaw)*s*(c.hw+.7),z:c.z-Math.sin(c.yaw)*s*(c.hw+.7),yaw:c.yaw,team:'cop',hp:this.P.stars>=4?110:80,cash:0,acc:.85,ai:{m:'cop',cd:.6},car:r});r.men.push(p)}G.snd.fx('car_door_open_1',{at:[c.x,c.z],g:.8});G.snd.hit('radio',{at:[c.x,c.z],g:.6});G.snd.hit('shout_male',{at:[c.x,c.z],g:.8,delay:.6});if(!(this.sh>G.t)){this.sh=G.t+15;G.ui.say('Police',this.P.stars>2?(this.P.C.w!=='fist'?'Drop the weapon! On the ground!':'On the ground, now!'):['Stop right there!','Hands where I can see them!','You, stop!'][Math.random()*3|0])}}
 officer(p,dt){const G=this.G,P=this.P,C=P.C,a=p.ai,m=G.me,d=Math.hypot(m.x-p.x,m.z-p.z);p.grab=0;if(a.back){const c=a.back.car;C.go(p,c.x,c.z,5,dt);p.hold=null;return}if(!P.stars){if(this.away)C.go(p,p.x+Math.sin(p.yaw)*5,p.z+Math.cos(p.yaw)*5,1.6,dt);else{p.clip=0;p.rate=1}return}
  const guns=P.stars>=3,fig=P.stars===2;if(guns){p.hold=P.stars>=4?'smg':'pistol';a.tg='me';C.fight(p,m,dt,d);return}
  if(!G.foot){if(d>3)C.go(p,m.x,m.z,4.6,dt);else{p.clip=CL.aim;p.hold='pistol';p.rate=1;C.face(p,m,dt)}return}
  if(p.hp<80&&(p.mad??=1)||fig&&G.t-(C.ct||-99)<4){p.hold='baton';p.str=.9;a.tg='me';C.tok.add(p);C.fight(p,m,dt,d);return}p.hold=null;
  // hands on: stand still with an officer next to you and you are under arrest
  if(d>1.35)C.go(p,m.x,m.z,d>3?5.2:3,dt);else{C.face(p,m,dt);p.clip=CL.interact;p.rate=.8;if(G.foot.st!=='roll'&&!C.dead)p.grab=1}}
 // the chase is over: officers walk to their cars and drive off
 leave(){const G=this.G;if(this.lv>G.t)return;this.lv=G.t+1;for(let i=G.cops.length-1;i>=0;i--){const r=G.cops[i],d=Math.hypot(r.car.x-G.me.x,r.car.z-G.me.z);if(d>60){r.view.dispose();G.snd.drop(r.key);G.cops.splice(i,1)}else r.car.siren=false}}
}
