// Things people hold and wear. Each kind is one instanced mesh, placed on the hand or the head after the crowd has been posed.
import * as T from 'three';import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js';
const K=new T.Color();
const P=(g,c,x=0,y=0,z=0,rx=0,ry=0,rz=0)=>{g=g.index?g.toNonIndexed():g;g.deleteAttribute('uv');if(rz)g.rotateZ(rz);if(rx)g.rotateX(rx);if(ry)g.rotateY(ry);g.translate(x,y,z);const n=g.attributes.position.count,a=new Float32Array(n*3);K.set(c);for(let i=0;i<n;i++)a.set([K.r,K.g,K.b],i*3);g.setAttribute('color',new T.BufferAttribute(a,3));return g};
const B=(w,h,d)=>new T.BoxGeometry(w,h,d),C=(a,b,h,n=14)=>new T.CylinderGeometry(a,b,h,n),H=Math.PI/2;
const GUN='#1b1d20',STEEL='#5d636a',WOOD='#6b4023',BLK='#101113';
// hands: z points along the fingers and the barrel, y points up along the thumb. hats: the head is .18 wide, .27 tall and .25 deep around 0
const KIT={
 pistol:()=>[P(B(.028,.034,.17),STEEL,0,.045,.07),P(B(.026,.022,.13),GUN,0,.02,.06),P(B(.026,.1,.04),BLK,0,-.03,.0,.22),P(B(.006,.03,.045),GUN,0,-.002,.045),P(C(.006,.006,.02,8),BLK,0,.045,.16,H)],
 smg:()=>[P(B(.045,.06,.24),GUN,0,.04,.08),P(C(.012,.012,.12,8),STEEL,0,.045,.25,H),P(B(.028,.18,.036),BLK,0,-.07,.12,.08),P(B(.028,.1,.04),BLK,0,-.03,0,.25),P(B(.02,.05,.2),GUN,0,.03,-.13),P(B(.03,.09,.02),BLK,0,.015,-.23),P(B(.01,.02,.02),GUN,0,.08,.17)],
 rifle:()=>[P(B(.045,.065,.3),GUN,0,.04,.1),P(C(.011,.011,.34,8),STEEL,0,.05,.5,H),P(B(.042,.05,.2),WOOD,0,.045,.32),P(B(.03,.17,.055),'#3a3d42',0,-.06,.16,-.3),P(B(.028,.1,.04),WOOD,0,-.03,0,.3),P(B(.035,.075,.24),WOOD,0,.01,-.17,-.12),P(B(.008,.04,.01),GUN,0,.085,.62),P(B(.01,.02,.05),GUN,0,.085,.22)],
 shotgun:()=>[P(C(.014,.014,.52,10),STEEL,0,.055,.42,H),P(C(.013,.013,.42,10),GUN,0,.026,.37,H),P(C(.026,.026,.17,10),WOOD,0,.028,.36,H),P(B(.042,.06,.22),GUN,0,.04,.05),P(B(.03,.1,.04),WOOD,0,-.03,-.03,.4),P(B(.036,.085,.26),WOOD,0,.005,-.2,-.15)],
 bat:()=>[P(C(.016,.018,.3,10),'#c0392b',0,0,.04,H),P(B(.03,.1,.52),'#d9b074',0,0,.44),P(B(.05,.05,.46),'#cfa264',.012,0,.45,0,0,.78),P(B(.032,.102,.05),'#1b6b3a',0,0,.55)],
 knife:()=>[P(B(.02,.028,.11),'#4a2f1a',0,0,.0),P(B(.026,.045,.014),STEEL,0,0,.06),P(B(.006,.034,.17),'#d5dade',0,.002,.15)],
 baton:()=>[P(C(.016,.016,.56,10),BLK,0,0,.2,H)],
 phone:()=>[P(B(.012,.15,.074),BLK,0,.05,.03),P(B(.004,.13,.064),'#7fb7ff',-.007,.05,.03)],
 cup:()=>[P(C(.036,.026,.085,14),'#f3ead8',0,.03,.035),P(C(.031,.031,.004,14),'#8a4b20',0,.071,.035),P(new T.TorusGeometry(.02,.005,6,12),'#f3ead8',0,.03,-.004,0,H)],
 bottle:()=>[P(C(.032,.032,.15,14),'#a2200f',0,.03,.035),P(C(.012,.03,.06,14),'#a2200f',0,.135,.035),P(C(.013,.013,.02,10),'#f3e9d2',0,.172,.035),P(C(.033,.033,.05,14),'#fbf3e1',0,.03,.035)],
 can:()=>[P(C(.031,.031,.13,14),'#1b4fa0',0,.04,.035),P(C(.028,.031,.01,14),'#cfd3d6',0,.11,.035)],
 bun:()=>[P(new T.SphereGeometry(.055,14,8,0,6.3,0,H),'#c98a3c',0,.03,.05),P(C(.058,.058,.018,14),'#5a2f16',0,.024,.05),P(C(.06,.06,.008,14),'#4f8f35',0,.034,.05),P(C(.055,.05,.024,14),'#d39a4b',0,.006,.05)],
 roll:()=>[P(C(.024,.024,.17,12),'#d9ad6b',0,.05,.045),P(C(.026,.026,.09,12),'#f1efe8',0,.0,.045)],
 samosa:()=>[P(new T.ConeGeometry(.055,.075,3),'#c77f2b',0,.03,.05)],
 bag:()=>[P(B(.42,.3,.2),'#23272c',0,-.24,.05),P(new T.TorusGeometry(.09,.012,6,14,Math.PI),'#15171a',0,-.09,.05),P(B(.43,.03,.21),'#f6ac26',0,-.2,.05)],
 parcel:()=>[P(B(.3,.2,.24),'#b98a55',0,-.12,.06),P(B(.05,.204,.244),'#dcc79a',0,-.12,.06)],
 cash:()=>[P(B(.16,.05,.075),'#3f8f55',0,0,0),P(B(.03,.053,.078),'#f3e9d2',0,0,0)],
 camera:()=>[P(B(.12,.08,.05),BLK,0,.03,.05),P(C(.03,.032,.07,14),GUN,0,.03,.1,H),P(B(.04,.02,.03),GUN,0,.08,.05)],
 cap:()=>[P(new T.SphereGeometry(.128,18,8,0,6.3,0,H),'#b3121d',0,.055,-.01),P(C(.1,.1,.012,18),'#7d1020',0,.062,.1),P(B(.05,.035,.006),'#fbf3e1',0,.1,.112,-.4)],
 blackcap:()=>[P(new T.SphereGeometry(.128,18,8,0,6.3,0,H),'#15171a',0,.055,-.01),P(C(.1,.1,.012,18),'#0b0c0e',0,.062,.1)],
 topi:()=>[P(C(.108,.116,.07,20),'#c2242f',0,.1,-.01),P(C(.1165,.1175,.022,20),'#fbf3e1',0,.076,-.01),P(C(.1085,.109,.012,20),'#f6ac26',0,.128,-.01)],
 pakol:()=>[P(C(.115,.118,.05,20),'#8a6f4d',0,.125,-.01),P(new T.TorusGeometry(.115,.03,10,24),'#7a6143',0,.088,-.01,H)],
 pagri:()=>[P(new T.TorusGeometry(.105,.042,10,24),'#f3ead8',0,.085,-.01,H+.12),P(new T.TorusGeometry(.09,.045,10,24),'#e8dcc2',0,.13,-.01,H-.14),P(new T.SphereGeometry(.1,16,8,0,6.3,0,H),'#d8c7a4',0,.13,-.01)],
 beanie:()=>[P(new T.SphereGeometry(.13,18,10,0,6.3,0,H),'#26352f',0,.045,-.01),P(new T.TorusGeometry(.124,.016,8,24),'#1b2723',0,.05,-.01,H)],
 mask:()=>[P(new T.SphereGeometry(.128,20,14).scale(.9,1.12,1.03),'#141518',0,.03,-.005),P(new T.SphereGeometry(.13,20,4,H-.55,1.1,1.25,.24).scale(.9,1.12,1.04),'#c99a77',0,.03,-.005)],
 helmet:()=>[P(new T.SphereGeometry(.158,22,14,0,6.3,0,2.0),'#c2242f',0,.02,-.01),P(new T.SphereGeometry(.16,20,8,H-1.05,2.1,1.12,.62),'#0d1114',0,.02,-.006)],
 blackhelmet:()=>[P(new T.SphereGeometry(.158,22,14,0,6.3,0,2.0),'#1a1c1f',0,.02,-.01),P(new T.SphereGeometry(.16,20,8,H-1.05,2.1,1.12,.62),'#31424d',0,.02,-.006)],
 shades:()=>[P(B(.064,.034,.008),'#08090a',.037,.03,.128),P(B(.064,.034,.008),'#08090a',-.037,.03,.128),P(B(.15,.007,.01),'#15171a',0,.046,.126),P(B(.006,.008,.12),'#15171a',.082,.044,.07),P(B(.006,.008,.12),'#15171a',-.082,.044,.07)],
 gold:()=>[P(new T.TorusGeometry(.026,.003,6,16),'#d8a21c',.035,.03,.128),P(new T.TorusGeometry(.026,.003,6,16),'#d8a21c',-.035,.03,.128),P(B(.02,.004,.004),'#d8a21c',0,.034,.13),P(B(.004,.004,.12),'#d8a21c',.076,.038,.07),P(B(.004,.004,.12),'#d8a21c',-.076,.038,.07)]};
export const HATS=[['','Bare head',0],['cap','Red cap',400],['blackcap','Black cap',400],['topi','Sindhi topi',600],['pakol','Pakol',800],['pagri','Pagri',1200],['beanie','Wool cap',500],['helmet','Red helmet',1500],['blackhelmet','Black helmet',1500],['mask','Ski mask',2000]];
export const EYES=[['','No glasses',0],['shades','Black shades',900],['gold','Gold frames',1800]];
const CAP=48,M=new T.Matrix4(),S=new T.Matrix4();
export class Props{
 constructor(scene){this.scene=scene;this.k={};this.mat=new T.MeshStandardMaterial({vertexColors:true,roughness:.5,metalness:.15,side:T.DoubleSide})}
 mesh(k){if(!this.k[k]){const I=new T.InstancedMesh(mergeGeometries(KIT[k]()),this.mat,CAP);I.frustumCulled=false;I.castShadow=true;I.count=0;I.instanceMatrix.setUsage(T.DynamicDrawUsage);this.scene.add(I);this.k[k]={I,n:0}}return this.k[k]}
 put(k,m){const q=this.mesh(k);if(q.n<CAP)q.I.setMatrixAt(q.n++,m)}
 draw(crowd,items,t,...lists){for(const k in this.k)this.k[k].n=0;for(const q of items)this.put(q.k,M.compose(V.set(q.x,q.y+(q.spin?Math.sin(t*2)*.08+.35:0),q.z),Q.setFromEuler(E.set(q.w?0:0,(q.r||0)+(q.spin?t:0),q.w?Math.PI/2:0)),O.setScalar(q.spin?1.5:q.k==='cash'?1.5:1)));for(const L of lists)for(const a of L){if(!a.on||!(a.hold||a.off||a.hat||a.eye)||a.hide)continue;if(a.hold)this.put(a.hold,crowd.part(a,'R',M));if(a.off)this.put(a.off,crowd.part(a,'L',M));if(a.hat||a.eye){crowd.part(a,'H',M);const s=a.D.hold.H[2];if(a.hat){const k=Math.min(1.12,Math.max(.98,s[2]/.246));this.put(a.hat,S.copy(M).multiply(OF).scale(V.set(k*.94,k,k)))}if(a.eye)this.put(a.eye,S.copy(M).multiply(OG))}}
  for(const k in this.k){const q=this.k[k];q.I.count=q.n;q.I.visible=q.n>0;if(q.n)q.I.instanceMatrix.needsUpdate=true}}
 dispose(){for(const k in this.k){this.k[k].I.removeFromParent();this.k[k].I.geometry.dispose();this.k[k].I.dispose()}this.k={};this.mat.dispose()}
}
const O=new T.Vector3(),Q=new T.Quaternion(),E=new T.Euler(),V=new T.Vector3(),OF=new T.Matrix4().makeTranslation(0,-.032,.004),OG=new T.Matrix4().makeTranslation(0,-.02,-.02);
