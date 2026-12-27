export const clamp=(v,a,b)=>v<a?a:v>b?b:v;
export const lerp=(a,b,t)=>a+(b-a)*t;
export const damp=(a,b,k,dt)=>a+(b-a)*(1-Math.exp(-k*dt));
export const smooth=(a,b,v)=>{const t=clamp((v-a)/(b-a),0,1);return t*t*(3-2*t)};
export const TAU=Math.PI*2;
export const wrap=a=>{a=(a+Math.PI)%TAU;return a<0?a+Math.PI:a-Math.PI};
// Small seeded random generator, so every city looks the same on every visit.
export function rng(seed){let s=typeof seed==='string'?[...seed].reduce((h,c)=>Math.imul(h^c.charCodeAt(0),16777619)>>>0,2166136261):seed>>>0;return()=>{s=(s+0x6D2B79F5)>>>0;let t=Math.imul(s^s>>>15,1|s);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
// Uniform grid used for "what is near this point" questions.
export class Grid{
 constructor(cell){this.c=cell;this.m=new Map()}
 key(i,j){return i*73856093^j*19349663}
 add(x0,z0,x1,z1,v){const c=this.c;for(let i=Math.floor(x0/c);i<=Math.floor(x1/c);i++)for(let j=Math.floor(z0/c);j<=Math.floor(z1/c);j++){const k=this.key(i,j);let a=this.m.get(k);if(!a)this.m.set(k,a=[]);a.push(v)}}
 at(x,z){return this.m.get(this.key(Math.floor(x/this.c),Math.floor(z/this.c)))||NONE}
}
const NONE=[];
export const fmtTime=t=>{const m=Math.floor(t/60),s=t-m*60;return m+':'+(s<10?'0':'')+s.toFixed(2)};
export const store={get(k,d){try{const v=localStorage.getItem('shahrah.'+k);return v===null?d:JSON.parse(v)}catch{return d}},set(k,v){try{localStorage.setItem('shahrah.'+k,JSON.stringify(v))}catch{}}};
