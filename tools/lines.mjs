// Lists every spoken line of the story once, in order: number, who speaks, the English text. node tools/lines.mjs
import {STORY,SIDE,EXTRA} from '../src/story.js';
const seen=new Map();export const LINES=[];const add=(w,t)=>{const k=w+'|'+t;if(seen.has(k))return;seen.set(k,1);LINES.push([w,t])};
const scene=L=>{for(const l of L||[])if(Array.isArray(l))add(l[0],l[1]);else for(const q of Object.values(l))add(q[0],q[1])};
for(const m of[...STORY,...SIDE]){scene(m.pre);scene(m.intro);for(const s of m.s){if(Array.isArray(s.say))Array.isArray(s.say[0])?scene(s.say):add(...s.say);else if(s.say)add(m.by,s.say);for(const o of s.o||[])scene(o[2])}}
for(const l of EXTRA)add(...l);
if(process.argv[1]?.endsWith('lines.mjs'))LINES.forEach(([w,t],i)=>console.log(i,w,t));
