// Joins the many short sounds into one file, so the game makes one request instead of 240.
// Run after adding or changing a sound: node tools/pack_audio.mjs
import {readdirSync,readFileSync,writeFileSync} from 'node:fs';
const root=new URL('../',import.meta.url),A=new URL('assets/audio/',root),src=readFileSync(new URL('src/audio.js',root),'utf8');
// the street sounds that load first stay as single files
const first=new Set(src.match(/const (?:ONE|LOOP)='([^']*)'/g).flatMap(s=>s.split("'")[1].split(' ')));
const at={},parts=[];let n=0;
for(const d of['eng','fx'])for(const f of readdirSync(new URL(d+'/',A)).sort()){const k=f.replace('.mp3','');if(!f.endsWith('.mp3')||d==='fx'&&(first.has(k)||k.startsWith('eng_')))continue;const b=readFileSync(new URL(d+'/'+f,A));at[d+'/'+k]=[n,b.length];parts.push(b);n+=b.length}
writeFileSync(new URL('pack.mp3',A),Buffer.concat(parts));
writeFileSync(new URL('src/pack.js',root),'// made by tools/pack_audio.mjs: where each sound starts in assets/audio/pack.mp3, and its length\nexport const PACK='+JSON.stringify(at)+';\n');
console.log(Object.keys(at).length,'sounds,',(n/1e6).toFixed(1),'MB');
