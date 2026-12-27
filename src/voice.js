// Spoken Urdu. Lines sit in files of forty, one file is fetched when a mission needs it, and each line is cut out and played on demand.
import {CHAR} from './story.js';import {store} from './util.js';import {fem} from './combat.js';
const KEY={You:'me',Police:'cop',Man:'man',Woman:'woman'};for(const[k,c]of Object.entries(CHAR))KEY[c.n]=k;
export class Voice{
 constructor(G){this.G=G;this.ix=new Map();this.f={};this.d=new Map();fetch('assets/voice/index.json').then(r=>r.json()).then(L=>{for(const l of L){const a=this.ix.get(l[1]);a?a.push(l):this.ix.set(l[1],[l])}}).catch(()=>{})}
 find(who,t){const L=this.ix.get(t);if(!L)return null;const k=CHAR[who]||KEY[who]===undefined?who:KEY[who];return L.find(l=>l[0]===k)||L[0]}
 part(l){const f=l[0]==='me'&&l[8]&&fem(this.G.play.C.look().id);return[(f?'f':'v')+l[3],...(f?l.slice(7,10):l.slice(4,7))]}
 file(k){return this.f[k]??=fetch(`assets/voice/${k}.mp3`).then(r=>{if(!r.ok)throw Error(r.status);return r.arrayBuffer()}).catch(()=>{delete this.f[k];return null})}
 // fetch what a mission will say before it is said
 ready(def){const L=[];const S=a=>{for(const l of a||[])if(Array.isArray(l))L.push(l);else if(l&&typeof l==='object')L.push(...Object.values(l))};S(def.pre);S(def.intro);for(const s of def.s||[]){if(Array.isArray(s.say))Array.isArray(s.say[0])?S(s.say):L.push(s.say);else if(s.say)L.push([def.by,s.say])}for(const[w,t]of L){const l=this.find(w,t);if(l&&l[5])this.file(this.part(l)[0])}}
 async clip(l){const[k,o,n]=this.part(l),id=k+':'+o;let b=this.d.get(id);if(b)return b;const a=await this.file(k);if(!a||!n)return null;b=await this.G.snd.ctx.decodeAudioData(a.slice(o,o+n));if(this.d.size>60)this.d.delete(this.d.keys().next().value);this.d.set(id,b);return b}
 // starts a line and says how long it takes. o.at makes it come from a place on the street
 say(who,t,o={}){const G=this.G,S=G.snd,l=this.find(who,t);if(!l)return null;const p=this.part(l),v=+(G.save.voice??1),R={ur:l[2],secs:p[3]||0};if(!S.ok||!v||!p[2])return R;const n=o.at?0:++this.n||(this.n=1);if(!o.at)this.stop();
  this.clip(l).then(b=>{if(!b||!o.at&&n!==this.n)return;const C=S.ctx,s=C.createBufferSource(),g=C.createGain();s.buffer=b;let gain=v*1.15,pan=0;if(o.at){const h=S.hear(o.at[0],o.at[1],o.max||48);if(!h)return;gain*=.25+h.g;pan=h.pan}g.gain.value=gain;s.connect(g);if(pan&&C.createStereoPanner){const q=C.createStereoPanner();q.pan.value=pan;g.connect(q).connect(S.out)}else g.connect(S.master);s.start();if(!o.at){this.cur=s;S.duck?.(b.duration)}}).catch(()=>{});return R}
 // people on the street, one at a time
 shout(w,t,p,gap=4){const G=this.G;if(!p||this.sh>G.t||G.play.scene||G.testing&&!this.ix.size)return;this.sh=G.t+gap;this.say(w,t,{at:[p.x,p.z]})}
 once(k,w,t){if(store.get('said.'+k,0))return;store.set('said.'+k,1);const n=CHAR[w].n;setTimeout(()=>this.G.W&&!this.G.play.scene&&this.G.ui.say(n,t,0,{w}),2600)}
 stop(){try{this.cur?.stop()}catch{}this.cur=null}
}
