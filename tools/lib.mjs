import {NodeIO} from '@gltf-transform/core';import {ALL_EXTENSIONS} from '@gltf-transform/extensions';import draco3d from 'draco3dgltf';import {MeshoptDecoder,MeshoptEncoder} from 'meshoptimizer';
await MeshoptDecoder.ready;await MeshoptEncoder.ready;
export const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'draco3d.decoder':await draco3d.createDecoderModule(),'meshopt.decoder':MeshoptDecoder,'meshopt.encoder':MeshoptEncoder});
export function xf(m,x,y,z,w=1){return[m[0]*x+m[4]*y+m[8]*z+m[12]*w,m[1]*x+m[5]*y+m[9]*z+m[13]*w,m[2]*x+m[6]*y+m[10]*z+m[14]*w]}
export async function load(f){const d=await io.read(f);const out=[];const sc=d.getRoot().getDefaultScene()||d.getRoot().listScenes()[0];
sc.traverse(n=>{const me=n.getMesh();if(!me)return;const M=n.getWorldMatrix();const det=M[0]*(M[5]*M[10]-M[6]*M[9])-M[4]*(M[1]*M[10]-M[2]*M[9])+M[8]*(M[1]*M[6]-M[2]*M[5]);
for(const p of me.listPrimitives()){if(p.getMode()!==4)continue;const P=p.getAttribute('POSITION'),N=p.getAttribute('NORMAL'),mt=p.getMaterial();const ci=mt?.getBaseColorTextureInfo()?.getTexCoord()||0;const U=p.getAttribute('TEXCOORD_'+ci);const c=P.getCount();const pos=new Float32Array(c*3),nor=new Float32Array(c*3),uv=new Float32Array(c*2);const e=[];
for(let i=0;i<c;i++){P.getElement(i,e);pos.set(xf(M,e[0],e[1],e[2]),i*3);if(N){N.getElement(i,e);const v=xf(M,e[0],e[1],e[2],0),l=Math.hypot(...v)||1;nor.set(v.map(a=>a/l),i*3)}if(U){U.getElement(i,e);uv.set(e.slice(0,2),i*2)}}
let ix=p.getIndices()?Uint32Array.from(p.getIndices().getArray()):Uint32Array.from({length:c},(_,i)=>i);if(det<0)for(let i=0;i<ix.length;i+=3){const t=ix[i];ix[i]=ix[i+1];ix[i+1]=t}
out.push({name:n.getName()+'/'+me.getName(),pos,nor:N?nor:null,uv:U?uv:null,ix,mat:mt})}});return{doc:d,prims:out}}
