// The story and the jobs. A job is a list of steps; the same story works in every city because places are picked from its own streets.
import {clamp,store,fmtTime} from './util.js';import {car as spec} from './data.js';
export const STORY=[
{t:'A favour for Chacha',by:'Chacha Rafiq',pay:1500,s:[{go:[180,420],say:'My flask is at the workshop and my hands are shaking. Fetch it, beta.'},{wait:3,say:'Hold still, they are loading it.'},{go:[250,600],time:75,say:'Now to the stall, before the chai goes cold!'}]},
{t:'Wrong car, right price',by:'Sana',pay:2500,s:[{steal:1,say:'A client wants one of these. Find it in traffic and borrow it.'},{go:[300,700],care:1,say:'Bring it to me in one piece. Scratches cost money.'},{lose:1,say:'Not with the police behind you!'}]},
{t:'Loud and clear',by:'Bilal',pay:2200,s:[{go:[120,320],say:'The market owes me a favour. Meet me there.'},{smash:14,time:80,say:'They want insurance money. Knock over 14 things on the pavement.'},{lose:1,say:'That went well. Now disappear.'}]},
{t:'Do not slow down',by:'Hamza',pay:3000,s:[{go:[150,350],say:'I fitted something under your seat. Come here and do not panic.'},{hold:70,secs:35,say:'Stay above 70 km/h until I cut the wire!'},{go:[150,400],say:'It was a kitchen timer. Come and collect your money.'}]},
{t:'Shopping list',by:'Ayesha',pay:3000,s:[{get:6,time:110,say:'Six parcels, all over town. Grab them before the others do.'},{go:[250,600],time:60,say:'Bring them to the back door.'}]},
{t:'The getaway',by:'Usman',pay:4500,s:[{go:[200,500],say:'Park by the jeweller and keep the engine running.'},{ride:'Usman',say:'He is coming out. Stay there!'},{stars:3,say:'Go go go!'},{lose:1,say:'Lose every one of them.'},{go:[300,800],say:'Drop him at the safe house.'}]},
{t:'Show them how',by:'Zara',pay:3800,s:[{go:[150,400],say:'My followers do not believe you can drive.'},{skill:9000,time:90,say:'9,000 skill points in 90 seconds. Drift, jump, scare someone.'}]},
{t:'Night shift',by:'Doctor Sana',pay:4200,s:[{go:[200,450],say:'The ambulance broke down. I need you.'},{ride:'The patient',say:'Easy, help her in.'},{go:[700,1500],time:100,care:1,say:'To the hospital. Quickly, but gently!'}]},
{t:'Heavy metal',by:'Bilal',pay:5000,s:[{steal:'big',say:'I need something big. A truck, a bus, a jeep.'},{smash:22,time:90,say:'Clear the whole street. 22 things.'},{stars:3,say:'Oh. They noticed.'},{lose:1,say:'Hide that thing!'}]},
{t:'Across the city',by:'Hamza',pay:5200,s:[{go:[900,2000],time:110,say:'The buyer leaves in under two minutes.'},{wait:4,say:'Counting the money...'},{stars:2,say:'It was a trap!'},{lose:1,say:'Shake them off.'},{go:[400,900],say:'Good. Come home.'}]},
{t:'Five stars',by:'Zara',pay:8000,s:[{go:[150,350],say:'They say nobody survives five stars here.'},{stars:5,say:'Prove them wrong.'},{survive:75,say:'Stay free for 75 seconds.'},{lose:1,say:'Now vanish.'}]},
{t:'King of the road',by:'Chacha Rafiq',pay:15000,s:[{go:[250,600],say:'One last run, and the whole city is watching.'},{skill:15000,time:110,say:'Warm them up: 15,000 points.'},{hold:110,secs:25,say:'Now hold 110 km/h for 25 seconds.'},{stars:4,say:'And of course, they called the police.'},{lose:1,say:'One more time. Lose them.'},{go:[500,1200],say:'Come and have your chai, champion.'}]}];
const DAILY=[['drift','Drift for {n} points',[4000,8000]],['near','Near misses: {n}',[12,25]],['smash','Knock over {n} things',[40,80]],['win','Win {n} races',[1,2]],['job','Finish {n} jobs or fares',[2,4]],['air','Spend {n} seconds in the air',[6,12]],['lose','Escape the police {n} times',[2,3]],['km','Drive {n} km',[12,25]],['cup','Find {n} golden cups',[4,8]]];
export function daily(){const d=new Date(),k=d.getFullYear()*400+d.getMonth()*32+d.getDate();let s=store.get('daily',null);if(!s||s.k!==k){let r=k;const R=()=>(r=(r*1103515245+12345)&0x7fffffff)/0x7fffffff;const p=DAILY.map((x,i)=>i).sort(()=>R()-.5).slice(0,3);s={k,l:p.map(i=>({id:DAILY[i][0],n:DAILY[i][2][R()*2|0],v:0}))};store.set('daily',s)}return s.l.map(q=>({...q,text:DAILY.find(x=>x[0]===q.id)[1].replace('{n}',q.n.toLocaleString('en-US')),pay:3000}))}
export function dailyAdd(G,id,n){const s=store.get('daily',null);if(!s)return;const q=s.l.find(x=>x.id===id);if(!q||q.v>=q.n)return;q.v=Math.min(q.n,q.v+n);store.set('daily',s);if(q.v>=q.n){G.earn(3000);G.snd.win();G.ui.flash('Daily challenge done','+Rs 3,000')}}
// ---- one running job ----
export class Job{
 constructor(P,def){Object.assign(this,{P,G:P.G,def,i:-1,t:0,dead:false,hits:0});this.next()}
 get step(){return this.def.s[this.i]}
 // a street between a and b metres away
 place(a,b){const G=this.G,m=G.me,W=G.W;for(let k=0;k<30;k++){const r=a+Math.random()*(Math.min(b,W.R*1.3)-a),t=Math.random()*6.283,x=m.x+Math.sin(t)*r,z=m.z+Math.cos(t)*r;if(Math.abs(x)>W.R*.92||Math.abs(z)>W.R*.92)continue;const s=W.spot(x,z,5,5);if(Math.hypot(s.x-m.x,s.z-m.z)>a*.7)return s}return W.spot(-m.x*.4,-m.z*.4,5,5)}
 next(){this.i++;this.t=0;this.at=null;this.n=0;this.low=0;this.pick=null;const s=this.step,G=this.G;G.gpsT=null;G.gpsR=null;if(!s)return this.finish(true);
  if(s.go){this.at=s.at||this.place(...s.go);G.gps(this.at)}
  if(s.stars)this.P.setStars(s.stars);
  if(s.steal){const own=G.car?.id;const L=Object.keys(G.traffic.fl).filter(k=>k!==own&&(s.steal!=='big'||['truck','bus','toyota-land-cruiser','mercedes-gclass','toyota-hilux'].includes(k)));this.want=s.steal==='big'?L:[L[Math.random()*L.length|0]];if(!this.want[0]){this.next();return}}
  if(s.get){this.pick=Array.from({length:s.get},()=>this.place(80,520));this.aim()}
  if(s.skill)this.n0=this.P.sk.total;
  if(s.ride){const m=G.car,a=m.yaw+1.6;this.pas={id:G.people?.ids[Math.random()*(G.people?.ids.length||1)|0],x:m.x+Math.sin(a)*13,z:m.z+Math.cos(a)*13,y:m.y,yaw:a+Math.PI,clip:2,ph:0};G.people?.extra.push(this.pas)}
  G.ui.say(this.def.by,s.say);G.snd.ding()}
 aim(){const m=this.G.me;let b=null,d=1e9;for(const p of this.pick){const q=Math.hypot(p.x-m.x,p.z-m.z);if(q<d){d=q;b=p}}this.at=b;this.G.gps(b)}
 left(){const s=this.step;return s?.time?Math.max(0,s.time-this.t):null}
 text(){const s=this.step;if(!s)return'';if(s.go)return'Drive to the marker';if(s.wait)return`Wait here: ${Math.ceil(s.wait-this.n)} s`;if(s.steal)return`Take a ${this.want.length>1?'truck, bus or jeep':spec(this.want[0])?.name||this.want[0]}`;if(s.lose)return'Lose the police';if(s.smash)return`Knocked over: ${this.n} of ${s.smash}`;if(s.hold)return`Stay above ${s.hold} km/h: ${Math.max(0,Math.ceil(s.secs-this.n))} s`;if(s.get)return`Parcels: ${s.get-this.pick.length} of ${s.get}`;if(s.skill)return`Skill points: ${Math.min(s.skill,this.n|0).toLocaleString('en-US')} of ${s.skill.toLocaleString('en-US')}`;if(s.ride)return`Wait for ${this.pas?.name||'your passenger'}`;if(s.survive)return`Stay free: ${Math.ceil(s.survive-this.t)} s`;return''}
 update(dt){if(this.dead)return;const G=this.G,m=G.me,s=this.step,P=this.P;this.t+=dt;if(s.time&&this.t>s.time)return this.finish(false,'Too late');const sp=Math.hypot(m.vx||0,m.vz||0);
  if(s.go){const d=Math.hypot(this.at.x-m.x,this.at.z-m.z);if(d<9&&sp<9&&!G.foot)this.next();else if(d<4&&G.foot)this.next();else if(s.care&&this.hits>=6)this.finish(false,'Too much damage')}
  else if(s.wait){if(sp<1.5)this.n+=dt;if(this.n>=s.wait)this.next()}
  else if(s.steal){if(!G.foot&&G.stolen&&this.want.includes(G.car.id))this.next()}
  else if(s.lose){if(!P.stars)this.next()}
  else if(s.smash){if(this.n>=s.smash)this.next()}
  else if(s.hold){if(sp*3.6>=s.hold){this.n+=dt;this.low=0;this.go=1}else if(this.go||this.t>14){this.low+=dt;if(this.low>4)return this.finish(false,'Too slow')}if(this.n>=s.secs)this.next()}
  else if(s.get){const k=this.pick.findIndex(p=>Math.hypot(p.x-m.x,p.z-m.z)<6);if(k>=0){this.pick.splice(k,1);G.snd.cash();if(!this.pick.length)return this.next();this.aim()}}
  else if(s.skill){this.n=P.sk.total-this.n0+P.sk.pot*P.sk.mult;if(this.n>=s.skill)this.next()}
  else if(s.ride){const p=this.pas,c=G.car,d=Math.hypot(c.x-p.x,c.z-p.z);p.yaw=Math.atan2(c.x-p.x,c.z-p.z);const v=sp<2?3.2:0;p.clip=v?2:0;p.x+=Math.sin(p.yaw)*v*dt;p.z+=Math.cos(p.yaw)*v*dt;p.y=G.W.surface(p.x,p.z,{}).y;if(d<c.hw+.9){this.unpas();G.snd.fx('car_door_close_1',{g:.8});this.next()}}
  else if(s.survive){if(this.t>=s.survive)this.next()}
  else if(s.stars)this.next()}
 unpas(){const L=this.G.people?.extra;if(L&&this.pas){const i=L.indexOf(this.pas);if(i>=0)L.splice(i,1)}this.pas=null}
 finish(ok,why=''){if(this.dead)return;this.dead=true;this.unpas();const G=this.G;G.gpsT=null;G.gpsR=null;this.P.job=null;if(ok){const pay=this.def.pay;G.earn(pay);G.snd.win();G.ui.big('Job done',`+Rs ${pay.toLocaleString('en-US')}`);this.P.xp(1200);dailyAdd(G,'job',1);this.def.done?.()}else{G.snd.lose();G.ui.big('Job failed',why);this.def.fail?.()}}
}
