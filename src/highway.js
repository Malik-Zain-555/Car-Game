// The roads between the cities. Each one is made up, about five kilometres long, and dressed as the country it crosses.
import * as T from 'three';import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js';import {rng,clamp,lerp,smooth} from './util.js';
import {Builder,curve,VN,stand,M,B} from './gen.js';
// a: west end, b: east end
export const ROADS=[
{id:'m2-north',a:'chakwal',b:'islamabad',n:'M-2 Motorway',ur:'موٹروے',km:90,land:'salt',seed:3},
{id:'m2-south',a:'chakwal',b:'lahore',n:'M-2 Motorway',ur:'موٹروے',km:280,land:'salt',seed:11,lake:1,katas:1},
{id:'m3',a:'faisalabad',b:'lahore',n:'M-3 Motorway',ur:'موٹروے',km:180,land:'plain',seed:5},
{id:'m5',a:'karachi',b:'faisalabad',n:'M-5 and M-9 Motorway',ur:'موٹروے',km:1090,land:'desert',seed:7},
{id:'kkh',a:'islamabad',b:'hunza',n:'Karakoram Highway',ur:'شاہراہِ قراقرم',km:600,land:'mount',seed:9,one:1}];
export const UR={chakwal:'چکوال',lahore:'لاہور',islamabad:'اسلام آباد',faisalabad:'فیصل آباد',karachi:'کراچی',hunza:'ہنزہ'};
export const NAME={chakwal:'Chakwal',lahore:'Lahore',islamabad:'Islamabad',faisalabad:'Faisalabad',karachi:'Karachi',hunza:'Hunza'};
const LAND={salt:{base:'dirt',palm:.02,fir:.1,haze:.3,pal:['#d9b48a','#b88563','#d8cdbb','#c4b49a'],walls:[0,5,2]},plain:{base:'grass',palm:.12,haze:.5,lush:1,pal:['#e3c9a0','#c98f62','#d9d2c0'],walls:[0,2,3]},desert:{base:'sand',palm:.5,haze:.5,pal:['#d9c49a','#c9a877','#e4dcc8'],walls:[0,5,2]},mount:{base:'mountain',palm:0,haze:.1,pal:['#d8cdbb','#c4b49a','#b8ab98'],walls:[0,7,5]}};
export const HMAPS=ROADS.map(r=>({id:r.id,gen:'highway',hw:r,g:9,name:r.n,country:'Pakistan',blurb:`${NAME[r.a]} to ${NAME[r.b]}`,left:1,pk:1,tint:'desert',...LAND[r.land]}));
export function highway(def){
 const h=def.hw,R=2600,b=new Builder(def.id,R),r=rng('hw'+h.seed),L=h.land,E=2440,amp={salt:430,plain:210,desert:260,mount:520}[L];
 const P=[[-E,0]];for(let i=1;i<8;i++)P.push([-E+i*2*E/8,(r()*2-1)*amp*(i===1||i===7?.35:1)]);P.push([E,0]);P.splice(1,0,[-E+190,0]);P.splice(P.length-1,0,[E-190,0]);
 const c=curve(P,false,14),n=c.length,nr=c.map((p,i)=>{const a=c[Math.max(0,i-1)],q=c[Math.min(n-1,i+1)],l=Math.hypot(q[0]-a[0],q[1]-a[1])||1;return[(q[1]-a[1])/l,-(q[0]-a[0])/l]}); // left of travel, eastbound
 const side=o=>c.map((p,i)=>[p[0]+nr[i][0]*o,p[1]+nr[i][1]*o]),cut=(pts,k,cls,w,name,fl)=>{const ids=[b.node()],m=pts.length-1;for(let i=0;i<k;i++){const a=Math.round(i*m/k),z=Math.round((i+1)*m/k);ids.push(b.node());b.road(pts.slice(a,z+1),cls,w,name,ids[i],ids[i+1],fl)}return ids};
 let ea,we;if(h.one)ea=cut(c,8,'primary',9.6,h.n,4);else{ea=cut(side(9.5),8,'primary',11,h.n,5);we=cut(side(-9.5).reverse(),8,'primary',11,h.n,5);
  const turn=(x,s,a,z)=>{const q=[];for(let i=0;i<=8;i++){const t=i/8*Math.PI;q.push([x+s*Math.sin(t)*22,-s*Math.cos(t)*9.5])}b.road(q,'primary',9,h.n,a,z,5)};turn(E,1,ea[8],we[0]);turn(-E,-1,we[8],ea[0])}
 // the old road through the villages, on the south side
 const old=curve([c[0].map((v,i)=>i?v+9.5:v),...[1,2,3,4,5,6,7].map(i=>{const q=c[Math.round(i*(n-1)/8)];return[q[0],q[1]+(h.one?0:1)*(150+r()*330)+(h.one?0:0)]}),c[n-1].map((v,i)=>i?v+9.5:v)],false,14);
 if(!h.one)b.road(old,'secondary',8,'Old road',we[8],we[0],4);
 // rest area on the north side
 const k0=Math.round(n*.44),k1=Math.round(n*.56),off=h.one?1:0;if(!h.one){const q=[side(9.5)[k0],...[.18,.35,.5,.65,.82].map(t=>{const i=Math.round(lerp(k0,k1,t));return[c[i][0]+nr[i][0]*52,c[i][1]+nr[i][1]*52]}),side(9.5)[k1]];const e=ea;b.road(curve(q,false,10),'tertiary',8,'Rest area',b.node(),b.node(),4)}
 const mid=c[Math.round(n/2)],mn=nr[Math.round(n/2)];
 const lake=h.lake?[c[Math.round(n*.24)][0]+60,c[Math.round(n*.24)][1]-420]:null;const near=(x,z)=>{let d=1e9;for(let i=0;i<n;i+=2)d=Math.min(d,Math.abs(c[i][0]-x)+Math.abs(c[i][1]-z)*.9);return d};
 const N=(x,z,s)=>VN(x*s+h.seed*7,z*s+h.seed*3),ridge=(x,z,s)=>1-Math.abs(N(x,z,s)*2-1);
 const f={salt:(x,z)=>{let y=(ridge(x,z,.0021)**2*95+ridge(x+90,z,.007)*26+N(x,z,.03)*4);y*=smooth(20,420,near(x,z))*.95+.05;if(lake){const d=Math.hypot((x-lake[0])/1.5,z-lake[1]);y=lerp(2,y,smooth(150,300,d))}return y},plain:(x,z)=>N(x,z,.004)*3,desert:(x,z)=>(ridge(x,z,.006)**1.6*9+N(x,z,.02))*smooth(15,140,near(x,z)),mount:(x,z)=>{const d=near(x,z);return ridge(x,z,.0013)**1.5*620*smooth(40,900,d)+ridge(x,z,.006)*60*smooth(20,200,d)+N(x,z,.0012)*40}}[L];
 const far={salt:(x,z)=>ridge(x,z,.00016)**2*420+N(x,z,.0007)*90-30,plain:()=>-6,desert:(x,z)=>N(x,z,.0005)*40-20,mount:(x,z)=>ridge(x,z,.00011)**2*3300+ridge(x,z,.0005)*900}[L];
 b.land(3000,429,f,22000,161,far,h.one?14:26);if(L==='mount')b.D.terrain.base=1750;
 if(lake)b.poly(b.D.water,Array.from({length:26},(_,i)=>{const a=i/26*6.283,q=150+N(i*40,5,.03)*40;return[lake[0]+Math.cos(a)*q*1.5,lake[1]+Math.sin(a)*q]}));
 // villages along the old road, or along the highway in the mountains
 const V=h.one?c:old,clear=(x,z,m)=>b.P.every(w=>w.pts.every(u=>Math.hypot(u[0]-x,u[1]-z)>w.w/2+m));for(let v=0;v<(h.one?5:9);v++){const i0=Math.round((.08+.84*(v+r()*.6)/(h.one?5:9))*(V.length-1));for(let k=0;k<16;k++){const p=V[clamp(i0+(k>>1)-4,1,V.length-2)],q=V[clamp(i0+(k>>1)-3,2,V.length-1)],a=Math.atan2(q[0]-p[0],q[1]-p[1]),s=k%2?1:-1,o=12+r()*20,x=p[0]+Math.cos(a)*o*s,z=p[1]-Math.sin(a)*o*s;if(clear(x,z,8))b.house(x,z,7+r()*6,7+r()*5,3.2+(r()<.3?3.2:0)+r(),a,r()<.4?1:0)}}
 // fields and trees
 if(L==='plain')for(let k=0;k<70;k++){const x=(r()*2-1)*R*.95,z=(r()*2-1)*1500,w=50+r()*70,d=40+r()*60;b.poly(b.D.green,[[x,z],[x+w,z],[x+w,z+d],[x,z+d]])}
 for(let k=0;k<(L==='plain'?1500:L==='desert'?260:700);k++){const x=(r()*2-1)*R,z=(r()*2-1)*(L==='mount'?700:1500);if(clear(x,z,7)&&(!lake||Math.hypot((x-lake[0])/1.5,z-lake[1])>205))b.D.trees.push(Math.round(x*10),Math.round(z*10))}
 b.D.ends=[{x:-E,z:0,dx:-1,to:h.a},{x:E,z:0,dx:1,to:h.b}];
 b.D.extra=W=>{W.things=[];const s=stand(),g=M('#aeb4b8',{metalness:.5,roughness:.5}),w=M('#e9e4d6'),red=M('#b5362c'),dk=M('#23272a'),con=M('#b9b4a8');const at=(t,o)=>{const i=clamp(Math.round(t*(n-1)),1,n-2),x=c[i][0]+nr[i][0]*o,z=c[i][1]+nr[i][1]*o;return{x,z,y:W.surface(x,z,{}).y,a:Math.atan2(-nr[i][1],nr[i][0]),i}};
  // the concrete middle
  if(!h.one)for(let i=1;i<n-2;i++){const p=c[i],q=c[i+1],l=Math.hypot(q[0]-p[0],q[1]-p[1]),x=(p[0]+q[0])/2,z=(p[1]+q[1])/2,a=Math.atan2(q[0]-p[0],q[1]-p[1]),y=W.surface(x,z,{}).y;s.add(B(.5,.95,l+.2),con,x,y+.4,z,a);W.wall(p[0],p[1],q[0],q[1])}
  // toll plazas
  if(!h.one)for(const t of[.055,.945]){const p=at(t,0),wd=44;s.add(B(wd,1.1,13),M('#1f6b4a'),p.x,p.y+7.2,p.z,p.a);s.add(B(wd+.5,.35,13.5),M('#f6ac26'),p.x,p.y+7.9,p.z,p.a);for(const o of[-19.5,-15.2,-9.6,-3.9,3.9,9.6,15.2,19.5]){const q=at(t,o);s.add(B(.5,7,.5),g,q.x,p.y+3.4,q.z,p.a);if(Math.abs(o)<19&&Math.abs(o)>4){s.add(B(1.3,2.5,3),w,q.x,p.y+1.25,q.z,p.a);s.add(B(1.35,.9,2),dk,q.x,p.y+1.7,q.z,p.a);W.wallBox(q.x,q.z,Math.sin(p.a),Math.cos(p.a),3.4,1.4)}}}
  // big green signs
  const sign=(t,o,a,lines,sub)=>{const p=at(t,o),k=document.createElement('canvas');k.width=1024;k.height=384;const q=k.getContext('2d');q.fillStyle='#0d6a3f';q.fillRect(0,0,1024,384);q.strokeStyle='#fff';q.lineWidth=10;q.strokeRect(14,14,996,356);q.fillStyle='#fff';q.textBaseline='middle';q.textAlign='left';q.font='700 118px "Saira Condensed",sans-serif';q.fillText(lines[0],56,130);q.textAlign='right';q.font='700 104px "Noto Nastaliq Urdu","Noto Naskh Arabic",Tahoma,sans-serif';q.fillText(lines[1],968,130);q.textAlign='left';q.font='600 84px "Saira Condensed",sans-serif';q.fillText(sub,56,286);const tx=new T.CanvasTexture(k);tx.colorSpace=T.SRGBColorSpace;tx.anisotropy=8;const m=new T.Mesh(new T.PlaneGeometry(10,3.75),new T.MeshStandardMaterial({map:tx,roughness:.6,emissiveMap:tx,emissive:'#fff',emissiveIntensity:.18}));m.position.set(p.x,p.y+7.6,p.z);m.rotation.y=a+p.a;W.root.add(m);W.disp.push(m.geometry);s.add(B(10.3,4,.16),g,p.x-Math.sin(a+p.a)*.12,p.y+7.6,p.z-Math.cos(a+p.a)*.12,a+p.a);for(const d of[-3.6,3.6])s.add(B(.3,7,.3),g,p.x+Math.cos(a+p.a)*d,p.y+3,p.z-Math.sin(a+p.a)*d,a+p.a)};
  const oo=h.one?11:21;for(const t of[.1,.5,.86])sign(t,oo,Math.PI,[NAME[h.b],UR[h.b]],Math.round(h.km*(1-t))+' km');for(const t of[.9,.5,.14])sign(t,-oo,0,[NAME[h.a],UR[h.a]],Math.round(h.km*t)+' km');
  // rest area: mosque, shops, petrol
  if(!h.one){const p=at(.5,86),y=p.y,a=p.a,C=Math.cos(a),S=Math.sin(a),q=(u,v)=>[p.x+C*u+S*v,p.z-S*u+C*v];const bx=(u,v,ww,hh,dd,m,yy=0)=>{const[x,z]=q(u,v);s.add(B(ww,hh,dd),m,x,y+yy+hh/2,z,a);if(!yy)W.wallBox(x,z,C,-S,ww,dd)};bx(16,-34,13,4.6,28,w);bx(9,-34,1.2,.9,28,red,3.6);const[mx,mz]=q(16,22);bx(16,22,13,6,13,w);s.add(new T.SphereGeometry(4.6,20,10,0,6.3,0,1.6),M('#2f8f6b',{roughness:.4}),mx,y+6,mz);for(const v of[-7,7]){const[x,z]=q(9,22+v);s.add(new T.CylinderGeometry(.7,.9,17,10),w,x,y+8.5,z);s.add(new T.ConeGeometry(1,2.4,10),M('#2f8f6b'),x,y+18,z)}
   bx(-6,-4,15,.7,11,M('#1f6b4a'),4.6);for(const[u,v]of[[-11,-8],[-1,-8],[-11,0],[-1,0]]){const[x,z]=q(u,v);s.add(B(.4,4.6,.4),g,x,y+2.3,z,a)}for(const u of[-9,-3]){const[x,z]=q(u,-4);s.add(B(.9,1.7,.6),red,x,y+.9,z,a);W.wallBox(x,z,C,-S,1,.7)}W.lm.labels.push({name:'Rest area',x:p.x,z:p.z})}
  if(L==='plain')for(let i=0;i<6;i++){const p=at(.15+i*.14,(i%2?1:-1)*(240+i*40));s.add(new T.CylinderGeometry(1.7,3.2,34,12),M('#8a4a34'),p.x,p.y+17,p.z);s.add(new T.CylinderGeometry(26,28,3,20),M('#9c5a3f'),p.x,p.y+1,p.z)}
  if(h.katas){const p=at(.36,-95),y=W.land(p.x,p.z),st=M('#c9b089'),t2=M('#d9c9a8');for(const[u,v,k]of[[0,0,1.25],[17,8,.8],[-16,10,.85],[8,-18,.65]]){const x=p.x+u,z=p.z+v,o=W.land(x,z)-.6;s.add(B(9*k,8*k,9*k),st,x,o+4*k,z);s.add(B(10*k,.7*k,10*k),t2,x,o+8.2*k,z);for(let i=0;i<7;i++)s.add(new T.CylinderGeometry((4-i*.5)*k,(4.4-i*.5)*k,1.5*k,8),i%2?t2:st,x,o+(9.2+i*1.45)*k,z);s.add(new T.SphereGeometry(.7*k,10,8),t2,x,o+20*k,z);W.wallBox(x,z,1,0,9*k,9*k)}s.add(new T.CylinderGeometry(13,13,.3,30),M('#1f7a78',{roughness:.1,metalness:.2}),p.x+2,y+.35,p.z+27);W.lm.labels.push({name:'Katas Raj temples',x:p.x,z:p.z})}
  if(lake)W.lm.labels.push({name:'Kallar Kahar lake',x:lake[0],z:lake[1]});
  for(const t of[.12,.3,.7,.88]){const p=at(t,h.one?-7:-17.4);for(let i=0;i<5;i++)W.things.push(['cone',p.x+i*1.7,p.z+(i%2)*.4,0])}s.done(W)};
 return b.D}
