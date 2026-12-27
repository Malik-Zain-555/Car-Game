// Joins the recorded lines into files of 40 and writes the index the game reads. node tools/pack_voice.mjs <folder with mp3s> <text from: python3 tools/urdu.py>
import fs from 'fs';import {LINES} from './lines.mjs';
const [dir,txt]=process.argv.slice(2),ur=Object.fromEntries(fs.readFileSync(txt,'utf8').trim().split('\n').map(l=>{const m=/^(\d+) (.*?) \| /.exec(l);return[m[1],m[2]]})),out='assets/voice';
fs.rmSync(out,{recursive:true,force:true});fs.mkdirSync(out,{recursive:true});const F={},L=[];let miss=0;
const put=(f,k)=>{if(!fs.existsSync(f)){miss++;return[0,0,0]}const b=fs.readFileSync(f),q=F[k]??={b:[],n:0},o=q.n;q.b.push(b);q.n+=b.length;return[o,b.length,+(b.length/5000).toFixed(2)]};
LINES.forEach(([w,t],i)=>{const c=Math.floor(i/40);L.push([w,t,ur[i],c,...put(`${dir}/${i}.mp3`,'v'+c),...(w==='me'?put(`${dir}/${i}f.mp3`,'f'+c):[])])});
for(const[k,q]of Object.entries(F))fs.writeFileSync(`${out}/${k}.mp3`,Buffer.concat(q.b));fs.writeFileSync(`${out}/index.json`,JSON.stringify(L));
console.log(L.length,'lines',Object.keys(F).length,'files',(Object.values(F).reduce((a,q)=>a+q.n,0)/1e6).toFixed(1)+' MB','missing',miss);
