// Driving with friends. Every player sends a small picture of themselves about twelve times a second.
// The same picture travels over one of three roads: the room of a shared page, a direct link between
// browsers (Trystero, WebRTC), or a channel between tabs of one browser, which is used for testing.
import {Car,CarView,model} from './car.js';
import {CARS,VEH,EXTRA,MAPS,car as spec} from './data.js';
import {clamp,wrap,damp,store} from './util.js';
import {load as vehicle} from './traffic.js';
import {at} from './route.js';

const APP='malik-zain-555/car-game',MAX=10,ABC='ABCDEFGHJKMNPQRSTUVWXYZ23456789';
export const QUICK=['Salam!','Race me','Follow me','Wait for me','Nice one!','Police!','Sorry!','Well driven'];
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'})[c]);
const num=(v,a,b,d=0)=>Number.isFinite(v)?clamp(v,a,b):d;
const text=(v,n)=>String(v??'').replace(/[\u0000-\u001f\u007f\u200b-\u200f\u2028-\u202e\u2066-\u2069]/g,'').trim().slice(0,n);
const newCode=()=>[...crypto.getRandomValues(new Uint32Array(6))].map(v=>ABC[v%ABC.length]).join('');
const r2=v=>Math.round(v*100)/100,r3=v=>Math.round(v*1000)/1000;

// ---- the three roads. Each one gives {send,close} and calls on.data(id,obj) and on.left(id) ----
async function viaPage(name,on){
 const room=await claude.use('room');
 if(!room)throw new Error('This page cannot connect players for you. Sign in, or play from the GitHub Pages address.');
 const R=await room.join(name.toLowerCase());
 R.onPeers(ch=>{for(const p of ch.peers)if(!p.sameTab&&p.kind==='viewer'&&ch.updated.concat(ch.joined).includes(p))on.data(p.peer,p.presence);for(const p of ch.left)on.left(p.peer)},e=>on.lost(e.message));
 return{send:o=>R.presence(o).catch(()=>{}),close:()=>R.leave().catch(()=>{})};
}
async function viaDirect(name,on,secret){
 const{joinRoom}=await import('../vendor/trystero.js');
 const R=joinRoom({appId:APP,identity:'none',password:secret,maxUsers:MAX,relayConfig:{redundancy:6,warnOnRelayFailure:false}},name);
 const A=R.makeAction('s');
 A.onMessage((d,{peerId})=>on.data(peerId,d));
 R.onPeerJoin(()=>on.hello(),{replay:true});R.onPeerLeave(({peerId})=>on.left(peerId));
 R.onError(e=>{if(e.code==='room-full')on.full();else if(e.code==='relay-failed')on.lost('The meeting servers did not answer. Check the internet connection.');else if(e.code==='peer-connect-failed')on.note('One player could not be reached. Their network blocks direct links.')});
 let busy=false;
 return{send:o=>{if(busy)return;busy=true;A.send(o).catch(()=>{}).finally(()=>busy=false)},close:()=>R.leave().catch(()=>{})};
}
async function viaTabs(name,on){
 const c=new BroadcastChannel('chakkar-'+name),id=newCode();
 c.onmessage=({data:[from,o]})=>o?on.data(from,o):on.left(from);
 return{send:o=>c.postMessage([id,o]),close:()=>{c.postMessage([id,null]);c.close()}};
}

class Friend{
 constructor(N,id){this.N=N;this.nid=id;this.name='Driver';this.level=1;this.map='';this.seen=0;this.seq=-1;this.car=null;this.tag=null}
 profile(p){
  if(!p||typeof p!=='object')return;
  this.name=text(p.n,16)||'Driver';this.level=num(p.l,1,999,1)|0;this.key=MAPS.some(m=>m.id===p.m)?p.m:'';
  this.map=(MAPS.find(m=>m.id===this.key)||{}).of||this.key;this.hero=text(p.h,32);
  const cid=text(p.c,40),col=/^#[0-9a-f]{6}$/i.test(p.k)?p.k:null;
  if(cid!==this.cid){this.cid=cid;this.col=col;this.drop();this.stale=true}
  else if(col!==this.col){this.col=col;this.view?.setColor(col)}
 }
 async build(){
  if(this.making||!this.cid||!this.N.G.W)return;this.making=true;this.stale=false;const G=this.N.G,W=G.W,cid=this.cid;
  try{const M=EXTRA.some(c=>c.id===cid)?await vehicle(cid):await model(VEH.some(c=>c.id===cid)?cid:CARS[0].id,true);
   if(G.W!==W||this.gone||cid!==this.cid)return;
   this.drop();const c=this.car=new Car(cid,M);c.nid=this.nid;c.friend=this;this.view=new CarView(M,{color:this.col||spec(cid)?.col,hq:false});G.scene.add(this.view.g);this.fresh=true}
  catch(e){console.warn('friend car',e.message)}finally{this.making=false}
 }
 state(s,now){if(!Array.isArray(s)||s.length<16)return;const g=(i,a,b)=>num(s[i],a,b);
  this.s={x:g(0,-6000,6000),y:g(1,-200,3000),z:g(2,-6000,6000),yaw:g(3,-1e4,1e4),vx:g(4,-140,140),vz:g(5,-140,140),w:g(6,-9,9),steer:g(7,-1,1),rpm:g(8,0,12000),thr:g(9,0,1),fl:g(10,0,255)|0,gp:g(11,-1.5,1.5),gr:g(12,-3.2,3.2),skid:g(13,0,1),stars:g(14,0,5)|0,dmg:g(15,0,1)};
  const f=s[16];this.f=Array.isArray(f)?{x:num(f[0],-6000,6000),y:num(f[1],-200,3000),z:num(f[2],-6000,6000),yaw:num(f[3],-1e4,1e4),clip:num(f[4],0,34)|0,v:num(f[5],0,9),tilt:num(f[6],0,1.6)}:null;
  const r=s[17];this.race=Array.isArray(r)?{id:text(r[0],60),prog:num(r[1],-1e3,1e6),fin:num(r[2],0,1e5),lap:num(r[3],0,99)}:null;if(this.race?.fin)this.done=this.race;this.at=now}
 update(dt,now){const G=this.N.G,s=this.s;const here=G.W&&this.map&&this.map===G.def.id&&s;
  if(!here){if(this.car)this.drop();this.off();return false}
  if(!this.car||this.stale){this.build();if(!this.car)return false}
  const c=this.car,age=Math.min(.45,(now-this.at)/1000+.05),px=s.x+s.vx*age,pz=s.z+s.vz*age,d=Math.hypot(px-c.x,pz-c.z);
  if(this.fresh||d>14){c.reset(px,s.y,pz,s.yaw);this.fresh=false}
  const k=1-Math.exp(-9*dt);c.vx=s.vx;c.vz=s.vz;c.w=s.w;c.x+=s.vx*dt+(px-c.x-s.vx*dt)*k;c.z+=s.vz*dt+(pz-c.z-s.vz*dt)*k;c.y=damp(c.y,s.y,14,dt);c.yaw+=s.w*dt+wrap(s.yaw+s.w*age-c.yaw)*k;
  c.steer=damp(c.steer,s.steer,12,dt);c.rpm=damp(c.rpm,s.rpm,10,dt);c.thr=s.thr;c.gp=damp(c.gp,s.gp,12,dt);c.gr=damp(c.gr,s.gr,12,dt);
  const F=s.fl;c.brk=!!(F&1);c.hb=F&2?1:0;c.nitOn=!!(F&4);c.siren=!!(F&8);c.air=!!(F&16);c.empty=!!(F&32);c.horn=!!(F&64);
  c.v=c.vx*Math.sin(c.yaw)+c.vz*Math.cos(c.yaw);c.wv=c.v;c.skidF=s.skid;c.surf=G.W.surface(c.x,c.z,SF).k;c.dmg=s.dmg;c.hit=0;c.kerb=0;c.scr=0;c.land=0;c.shifted=0;
  this.view.sync(c,c.empty?0:G.env.night,G.t,dt);
  const f=this.f,L=G.people?.extra;if(f&&L){const w=this.walker??={hw:.3};if(!L.includes(w)){L.push(w);w.x=f.x;w.z=f.z;w.y=f.y;w.yaw=f.yaw;w.id=/^(fe)?male_[a-z0-9_]+$/.test(this.hero)?this.hero:G.save.hero;G.people.crowd.load([w.id])}
   w.x=damp(w.x,f.x+Math.sin(f.yaw)*f.v*age,10,dt);w.z=damp(w.z,f.z+Math.cos(f.yaw)*f.v*age,10,dt);w.y=damp(w.y,f.y,12,dt);w.yaw+=wrap(f.yaw-w.yaw)*k;w.clip=f.clip;w.rate=f.clip===1||f.clip===2?Math.max(.5,f.v/(f.clip===2?2.9:1)):1;w.tilt=f.tilt;w.ta=w.yaw}else this.off();
  return true}
 off(){const L=this.N.G.people?.extra,i=this.walker&&L?L.indexOf(this.walker):-1;if(i>=0)L.splice(i,1)}
 drop(){this.view?.dispose();this.view=null;this.car=null}
 dispose(){this.gone=true;this.off();this.drop();this.tag?.remove();this.N.G.snd.drop('n'+this.nid)}
}
const SF={};

export class Net{
 constructor(G){this.G=G;this.F=new Map();this.cars=[];this.on=false;this.out=[];this.n=0;this.next=0;this.log=[];this.status='';
  const q=new URLSearchParams(location.search);this.local=q.get('net')==='tabs';this.link=text(q.get('room'),6).toUpperCase();this.page=typeof window.claude?.use==='function';
  setInterval(()=>{if(this.on&&performance.now()-this.sent>900)this.push()},1000);addEventListener('pagehide',()=>this.road?.close());
  document.querySelector('#menu').addEventListener('keydown',e=>{if(e.key==='Enter'&&e.target.id==='code')this.join(e.target.value)})}
 get name(){return this.G.save.nick||'Driver'}
 // ---- getting together ----
 async open(kind,code,part=1){
  await this.leave(true);const go=this.go=Symbol();this.kind=kind;this.code=code;this.part=part;this.status='Connecting';this.refresh();
  const name=kind==='open'?`open-${this.G.def?.id||'lahore'}-${part}`:'f-'+code,ok=()=>this.go===go;
  const on={data:(id,o)=>ok()&&this.hear(id,o),left:id=>ok()&&this.left(id),hello:()=>{this.fresh=0;this.next=0},note:t=>ok()&&this.say('',t),lost:t=>{if(ok()){this.status=t;this.refresh()}},full:()=>{if(!ok())return;if(kind==='open'&&part<6)this.open(kind,code,part+1);else if(!this.F.size){this.leave();this.status=`That room already has ${MAX} players.`;this.refresh()}}};
  try{const road=await(this.local?viaTabs:this.page?viaPage:viaDirect)(name,on,code);if(!ok())return road.close();this.road=road;this.on=true;this.status='';this.fresh=0;this.push()}
  catch(e){if(ok()){this.go=null;this.kind=null;this.status=e.message||'Could not connect'}}
  this.refresh()}
 join(v){const c=text(v,12).toUpperCase().replace(/[^A-Z0-9]/g,'');if(c.length!==6){this.status='A room code has 6 letters and numbers.';this.refresh();return}return this.open('room',c)}
 async leave(quiet){this.go=null;const r=this.road;this.road=null;this.on=false;this.kind=null;for(const f of this.F.values())f.dispose();this.F.clear();this.cars=[];this.out=[];this.inv=null;if(!quiet){this.status='';this.refresh()}await r?.close()}
 left(id){const f=this.F.get(id);if(!f)return;this.F.delete(id);f.dispose();this.say('',`${f.name} left`);this.refresh()}
 // the open street belongs to one map, so changing the map changes the street
 map(id){for(const f of this.F.values()){f.drop();f.walker=null}this.cars=[];this.fresh=0;if(this.kind==='open'&&this.on)this.open('open')}
 // ---- sending ----
 event(k,d){this.out.push([++this.n,k,d,performance.now()]);this.next=0}
 push(){const G=this.G,now=performance.now();this.sent=now;if(!this.road)return;const o={};
  if(!(now-this.fresh<2500)){this.fresh=now;const c=G.car?.id||G.save.car;o.p={n:this.name,l:G.play.level||1,m:G.W?G.key0:'',h:G.foot?.id||G.save.hero||'',c,k:G.view?.paint?'#'+G.view.paint.color.getHexString():null}}
  if(G.W&&G.car){const c=G.car,f=G.foot,r=G.run;const fl=(c.brk?1:0)|(c.hb?2:0)|(c.nitOn?4:0)|(c.siren?8:0)|(c.air?16:0)|(f?32:0)|(G.keys.horn&&!f?64:0),still=G.mode==='pause';
   o.s=[r2(c.x),r2(c.y),r2(c.z),r3(wrap(c.yaw)),still?0:r2(c.vx),still?0:r2(c.vz),still?0:r3(c.w),r3(c.steer),Math.round(c.rpm),r2(c.thr),fl,r3(c.gp),r3(c.gr),r2(clamp(c.skidF||0,0,1)),G.play.stars||0,r2(clamp(c.dmg||0,0,1)),f?[r2(f.x),r2(f.y),r2(f.z),r3(wrap(f.yaw)),f.clip|0,r2(f.v||0),r2(f.tilt||0)]:0,r&&r.ev.route?[r.ev.id,Math.round(r.prog||0),this.fin||0,r.lap]:0]}
  this.out=this.out.filter(e=>now-e[3]<4000).slice(-6);o.m=this.out.map(e=>e.slice(0,3));o.q=this.n;this.road.send(o)}
 // ---- hearing: everything here was written by someone else's browser ----
 hear(id,o){if(!o||typeof o!=='object')return;const now=performance.now();let f=this.F.get(id);
  if(!f){if(this.F.size>=MAX+4)return;f=new Friend(this,id);this.F.set(id,f);f.seq=num(o.q,0,1e9);this.fresh=0}
  f.seen=now;if(o.p){const first=!f.cid,m=f.key;f.profile(o.p);if(first){this.say('',`${f.name} is here`);this.G.snd.beep?.(true)}if(first||m!==f.key)this.refresh()}
  f.state(o.s,now);if(Array.isArray(o.m))for(const m of o.m.slice(0,6)){if(!Array.isArray(m)||!(m[0]>f.seq))continue;f.seq=m[0];this.told(f,m[1],m[2])}}
 told(f,k,d){const G=this.G;if(k==='say'){const t=text(d,90);if(t){this.say(f.name,t);G.snd.beep?.(false)}}
  else if(k==='race'&&G.W&&f.map===G.def.id&&d&&typeof d==='object'){const ev=G.events.find(e=>e.id===d.id),w=num(d.w,0,14);if(ev&&ev.route&&w>1&&!G.run){this.inv={ev,by:f.name,end:performance.now()+w*1000};this.say(f.name,`started "${ev.title}"`)}}
  else if(k==='in'&&G.run&&d===G.run.ev.id&&G.run.state==='count'){this.together();this.say('',`${f.name} is in the race`)}}
 say(who,t){this.log.push({who,t,at:performance.now()});if(this.log.length>6)this.log.shift();this.paint()}
 paint(){const e=document.querySelector('#chatlog');e.textContent='';for(const l of this.log){const d=document.createElement('div');if(l.who){const b=document.createElement('b');b.textContent=l.who+' ';d.append(b)}d.append(l.t);e.append(d)}}
 // ---- racing together ----
 get near(){return this.cars.length}
 // called when this player starts a race. Friends get ten seconds to say yes.
 raceStart(run){this.fin=0;for(const f of this.F.values())f.done=null;if(!this.on||!this.near||!run.ev.route||this.joining)return;run.t=-11;this.event('race',{id:run.ev.id,w:10.5});this.G.ui.flash('Waiting for friends','The race starts in 10 seconds')}
 async accept(){const v=this.inv,G=this.G;if(!v)return false;this.inv=null;if(performance.now()>v.end-700)return false;this.joining=true;try{await G.startEvent(v.ev)}finally{this.joining=false}
  if(!G.run)return true;G.run.t=-Math.max(.6,(v.end-performance.now())/1000);this.event('in',v.ev.id);this.together();return true}
 // people race people: the computer drivers go home and everyone gets a place on the grid
 together(){const G=this.G,R=G.run?.ev.route;if(!R)return;for(const r of G.rivals){r.view.dispose();G.snd.drop(r.key)}G.rivals=[];G.run.friends=true;
  if(this.joining){const k=1+[...this.F.values()].filter(f=>f.race?.id===G.run.ev.id).length,s=R.loop?R.len-6-Math.floor(k/2)*8:Math.max(1,4-Math.floor(k/2)*8+16),q=at(R,s),o=q.w*.2*(k%2?-1:1),c=G.car;c.reset(q.x-q.dz*o,q.y+.1,q.z+q.dx*o,Math.atan2(q.dx,q.dz));G.camInit=true}}
 racers(){const r=this.G.run;return r?.friends?[...this.F.values()].map(f=>f.done?.id===r.ev.id?{f,...f.done}:f.race?.id===r.ev.id?{f,...f.race}:null).filter(Boolean):[]}
 // ---- every frame ----
 update(dt){if(!this.on)return;const now=performance.now(),G=this.G;if(now>=this.next){this.next=now+80;this.push()}
  for(const f of[...this.F.values()])if(now-f.seen>9000)this.left(f.nid);
  this.cars=[];for(const f of this.F.values())if(f.update(dt,now)&&f.car)this.cars.push(f.car);
  if(this.inv&&now>this.inv.end)this.inv=null;if(this.log.length&&now-this.log[0].at>9000){this.log.shift();this.paint()}this.tags()}
 // names over the cars
 tags(){const G=this.G,box=document.querySelector('#tags'),V=G.cam.position.clone();for(const f of this.F.values()){const c=f.car;let e=f.tag;if(!c||G.mode!=='play'){if(e)e.style.display='none';continue}
   const p=f.f&&f.walker?f.walker:c,h=p===c?c.M.half[1]*2+.5:2.2,d=Math.hypot(p.x-G.cam.position.x,p.z-G.cam.position.z);V.set(p.x,p.y+h,p.z).project(G.cam);const show=V.z<1&&Math.abs(V.x)<1.05&&Math.abs(V.y)<1.05&&d<260;if(!e){if(!show)continue;e=f.tag=document.createElement('span');box.append(e)}
   e.style.display=show?'':'none';if(!show)continue;const t=`${f.name}${f.s.stars?' '+'★'.repeat(f.s.stars):''}${d>40?`  ${Math.round(d)} m`:''}`;if(e.textContent!==t)e.textContent=t;e.style.opacity=clamp(1.3-d/260,.35,1);e.style.transform=`translate(${((V.x+1)/2*innerWidth).toFixed(1)}px,${((1-V.y)/2*innerHeight).toFixed(1)}px) translate(-50%,-100%)`}}
 // ---- talking ----
 chatKey(){const G=this.G;if(!this.on){G.ui.flash('You are driving alone','Open Friends in the menu to play together');return}
  const b=document.querySelector('#chatbox');if(!b.hidden)return this.shut();b.hidden=false;G.keys={};if(document.pointerLockElement)document.exitPointerLock();
  b.innerHTML=`<input maxlength="90" autocomplete="off" aria-label="Message to your friends" placeholder="Type, or press 1 to 8">${QUICK.map((q,i)=>`<button>${i+1} ${esc(q)}</button>`).join('')}`;
  const i=b.querySelector('input');b.onclick=e=>{const q=e.target.closest('button');if(q)this.talk(QUICK[[...b.querySelectorAll('button')].indexOf(q)])};
  i.onkeydown=e=>{e.stopPropagation();if(e.key==='Enter')this.talk(i.value);else if(e.key==='Escape')this.shut();else if(!i.value&&/^[1-8]$/.test(e.key)){e.preventDefault();this.talk(QUICK[e.key-1])}};setTimeout(()=>i.focus(),0)}
 shut(){const b=document.querySelector('#chatbox');b.hidden=true;b.innerHTML=''}
 talk(t){t=text(t,90);this.shut();if(!t)return;this.event('say',t);this.say('You',t)}
 // ---- the Friends page of the menu ----
 refresh(){const G=this.G;if(G.ui.page==='online'&&document.activeElement?.tagName!=='INPUT')G.ui.show('online')}
 html(){const G=this.G,st=this.status?`<p class="note">${esc(this.status)}</p>`:'';
  const nick=`<label for="nick">Your name</label><input id="nick" data-set="nick" maxlength="16" autocomplete="off" value="${esc(this.name)}">`;
  if(!this.kind)return`<div class="jobs"><section><h2>You</h2>${nick}${st}</section><section><h2>Friends only</h2><p>Make a room and send your friends the code. Up to ${MAX} players.</p><button class="go" data-act="netMake">Make a room</button><label for="code">Or join with a code</label><div class="cj"><input id="code" maxlength="6" autocomplete="off" autocapitalize="characters" placeholder="6 letters" value="${esc(this.link)}"><button data-act="netJoin">Join</button></div></section><section><h2>Open street</h2><p>${G.W?`Drive with anyone who is in ${esc(G.def.name)} right now.`:'Pick a map first, then come back to meet anyone who is driving there.'}</p><button data-act="netOpen" ${G.W?'':'disabled'}>Join the open street</button>${this.page||this.local?'':'<p class="small">Browsers link up directly, so the people in your room can see your internet address. Use a private room if that matters to you.</p>'}</section></div>`;
  const L=[...this.F.values()];return`<div class="jobs"><section><h2>${this.kind==='open'?'Open street':'Your room'}</h2>${this.kind==='room'?`<b class="code">${esc(this.code)}</b><p>Friends type this code on their own Friends page.</p>${this.page||this.local?'':'<button data-act="netCopy">Copy invite link</button>'}`:`<p>Anyone in ${esc(G.def?.name||'')} can meet you here.</p>`}<button data-act="netLeave">Leave</button>${st}</section><section><h2>Here now</h2>${L.length?L.map(f=>{const m=MAPS.find(x=>x.id===f.key);return`<div class="fr"><b>${esc(f.name)}</b><span>Level ${f.level}, ${m?esc(m.name):'in the menu'}</span>${m&&f.key!==G.key0?`<button data-act="netGo" data-v="${m.id}">Go there</button>`:m&&G.W?`<button data-act="netTo" data-v="${esc(f.nid)}">Drive next to them</button>`:''}</div>`}).join(''):`<p>${this.on?'Nobody else yet. Finding each other can take up to half a minute.':'Connecting.'}</p>`}</section><section><h2>Together</h2><p>Start any race with friends near and they get ten seconds to join. Press Y to talk. Crash, chase and jump as you like.</p>${nick}</section></div>`}
 // next to a friend, on a clear bit of road
 goTo(id){const G=this.G,f=this.F.get(id);if(!f?.car||G.run)return;const m=f.car,q=G.W.spot(m.x-Math.sin(m.yaw)*12,m.z-Math.cos(m.yaw)*12,4,4);if(G.foot)G.play.enterOwn();G.car.reset(q.x,q.y+.1,q.z,q.yaw);G.camInit=true;G.resume()}
 copy(){const u=new URL(location.href);u.search='?room='+this.code;u.hash='';const done=()=>{this.status='Link copied';this.refresh()};navigator.clipboard?.writeText(u.href).then(done,()=>{this.status=u.href;this.refresh()})??(this.status=u.href,this.refresh())}
 make(){return this.open('room',newCode())}
}
// buttons on the page call these through the game
export function attach(G){const N=G.net=new Net(G);G.netPage=()=>N.html();G.netMake=()=>N.make();G.netJoin=()=>N.join(document.querySelector('#code').value);G.netOpen=()=>N.open('open');G.netLeave=()=>N.leave();G.netCopy=()=>N.copy();G.netGo=id=>G.start(id);G.netTo=id=>N.goTo(id);return N}
