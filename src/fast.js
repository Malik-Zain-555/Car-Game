// Cheap lighting for weak graphics chips. It switches itself on for every material that has no environment map,
// which is how the "low" quality level runs: one simple highlight, and a made-up sky and ground to reflect.
import {ShaderChunk as C,ShaderLib,DataTexture,RedFormat,LinearFilter,RepeatWrapping} from 'three';
// one small picture of random numbers, shared by every material: much cheaper than working them out for each pixel
const N=new Uint8Array(65536);{let a=7;for(let i=0;i<65536;i++){a=Math.imul(a,1664525)+1013904223|0;let t=a^a>>>15;t=Math.imul(t,t|1);t^=t+Math.imul(t^t>>>7,t|61);N[i]=(t^t>>>14)&255}}
const nz=new DataTexture(N,256,256,RedFormat);nz.magFilter=nz.minFilter=LinearFilter;nz.wrapS=nz.wrapT=RepeatWrapping;nz.needsUpdate=true;for(const k of['standard','physical','lambert','basic','phong'])ShaderLib[k].uniforms.nzT={value:nz};
const put=(k,a,b)=>{if(!C[k].includes(a))console.warn('fast lighting: '+k+' changed');C[k]=C[k].replace(a,b)};
const body=(name,code)=>{const s=C.lights_physical_pars_fragment,i=s.indexOf('void '+name+'(');const j=s.indexOf(') {',i)+3;C.lights_physical_pars_fragment=s.slice(0,j)+'\n#ifdef FASTL\n'+code+'\nreturn;\n#endif\n'+s.slice(j)};
body('RE_Direct_Physical',`float nl=saturate(dot(geometryNormal,directLight.direction));vec3 ir=nl*directLight.color;reflectedLight.directDiffuse+=ir*RECIPROCAL_PI*material.diffuseContribution;
if(material.roughness<.8){vec3 hv=normalize(directLight.direction+geometryViewDir);float nh=saturate(dot(geometryNormal,hv)),a=material.roughness*material.roughness,a2=a*a+.0008,d=nh*nh*(a2-1.)+1.;reflectedLight.directSpecular+=ir*min(a2/(12.*d*d*(a+.1)),40.)*material.specularColorBlended;}`);
body('RE_IndirectDiffuse_Physical','reflectedLight.indirectDiffuse+=irradiance*RECIPROCAL_PI*1.55*material.diffuseContribution;');
body('RE_IndirectSpecular_Physical',`#if NUM_HEMI_LIGHTS > 0
vec3 up=viewMatrix[1].xyz;float g=1.-saturate(dot(geometryNormal,geometryViewDir));g*=g*g*g;vec3 r=reflect(-geometryViewDir,geometryNormal);float u=dot(r,up),q=.06+material.roughness*.8;
vec3 sk=mix(hemisphereLights[0].groundColor*.32,hemisphereLights[0].skyColor*.62,smoothstep(-q,q+.14,u-.08));
reflectedLight.indirectSpecular+=sk*(material.specularColorBlended+(1.-material.roughness)*(1.-material.roughness)*g)*(1.-material.roughness*.45);
#ifdef USE_CLEARCOAT
float g2=1.-saturate(dot(geometryClearcoatNormal,geometryViewDir));g2*=g2*g2*g2;clearcoatSpecularIndirect+=mix(hemisphereLights[0].groundColor*.25,hemisphereLights[0].skyColor*(.62+.5*max(u,0.)),smoothstep(.0,.16,u))*(.05+.95*g2);
#endif
#endif`);
C.lights_physical_pars_fragment='#ifndef USE_ENVMAP\n#define FASTL\n#endif\n'+C.lights_physical_pars_fragment;
put('lights_fragment_begin','#ifdef STANDARD\n\tfloat dotNVms','#if defined( STANDARD ) && ! defined( FASTL )\n\tfloat dotNVms');
put('lights_physical_fragment','vec3 dxy = max( abs( dFdx( nonPerturbedNormal ) ), abs( dFdy( nonPerturbedNormal ) ) );\nfloat geometryRoughness = max( max( dxy.x, dxy.y ), dxy.z );','#ifdef FASTL\nfloat geometryRoughness = 0.;\n#else\nvec3 dxy = max( abs( dFdx( nonPerturbedNormal ) ), abs( dFdy( nonPerturbedNormal ) ) );\nfloat geometryRoughness = max( max( dxy.x, dxy.y ), dxy.z );\n#endif');
