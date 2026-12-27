// Everything that happens to the picture after the 3D scene is drawn: ambient occlusion, screen-space reflections,
// sun shafts, bloom, motion blur, film tone and edge smoothing. Heavy steps run at half or quarter size.
import * as T from 'three';import {FullScreenQuad} from 'three/addons/postprocessing/Pass.js';
const VS='varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}';
const COMMON=`precision highp float;varying vec2 vUv;uniform highp sampler2D tD;uniform mat4 iP,iV,P,V;uniform vec2 px;uniform vec3 eye;
float lin(float d){vec4 v=iP*vec4(0.,0.,d*2.-1.,1.);return -v.z/v.w;}
vec3 vpos(vec2 u,float d){vec4 v=iP*vec4(u*2.-1.,d*2.-1.,1.);return v.xyz/v.w;}
vec2 sn(vec2 u){return (floor(u/px)+.5)*px;}
vec3 vp(vec2 u){u=sn(u);return vpos(u,texture2D(tD,u).r);}
float ign(vec2 p){return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715))));}
vec3 nrm(vec2 u,vec3 p){vec3 r=vp(u+vec2(px.x,0.)),l=vp(u-vec2(px.x,0.)),t=vp(u+vec2(0.,px.y)),b=vp(u-vec2(0.,px.y));vec3 dx=abs(r.z-p.z)<abs(p.z-l.z)?r-p:p-l,dy=abs(t.z-p.z)<abs(p.z-b.z)?t-p:p-b;return normalize(cross(dx,dy));}
float h2(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
`;
const AO=COMMON+`uniform float rad;void main(){vec2 vUv=sn(vUv+px*.25);float d=texture2D(tD,vUv).r;if(d>=.99999){gl_FragColor=vec4(1.);return;}vec3 p=vpos(vUv,d);float D=-p.z;float fade=1.-smoothstep(60.,140.,D);if(fade<=0.){gl_FragColor=vec4(1.);return;}vec3 n=nrm(vUv,p);
 float a=ign(gl_FragCoord.xy)*6.2831,o=0.;float R=rad*(1.+D*.02);vec2 sc=vec2(P[0][0],P[1][1])*R*.5/D;sc=min(sc,vec2(.18));
 for(int i=0;i<TAPS;i++){float f=(float(i)+.5)/float(TAPS);a+=2.399963;vec2 u=vUv+vec2(cos(a),sin(a))*sc*sqrt(f);if(u.x<0.||u.y<0.||u.x>1.||u.y>1.)continue;vec3 q=vp(u)-p;float l2=dot(q,q);float k=max(0.,dot(q,n)-.012*D*.12-.02)/(l2+.06);o+=k*max(0.,1.-l2/(R*R));}
 o=clamp(1.-o*2.4*R/float(TAPS),0.,1.);gl_FragColor=vec4(vec3(mix(1.,o*o,fade)),1.);}`;
const BLUR=COMMON+`uniform sampler2D tA;uniform vec2 ap;void main(){float d=lin(texture2D(tD,vUv).r);vec4 s=vec4(0.);float w=0.;for(int x=-1;x<=2;x++)for(int y=-1;y<=2;y++){vec2 u=vUv+(vec2(x,y)-.5)*ap;float e=lin(texture2D(tD,u).r);float k=1./(1.+abs(e-d)/(d*.02+.05)*2.);s+=texture2D(tA,u)*k;w+=k;}gl_FragColor=s/w;}`;
// Wet streets and water mirror what is on screen. Puddles use the same noise as the road surface, so the two line up.
const SSR=COMMON+`uniform sampler2D tC;uniform float wet,water,snow;uniform float t;void main(){vec2 vUv=sn(vUv+px*.25);gl_FragColor=vec4(0.);float d=texture2D(tD,vUv).r;if(d>=.99999)return;vec3 p=vpos(vUv,d);float D=-p.z;if(D>260.)return;vec3 n=nrm(vUv,p);vec3 wn=normalize((iV*vec4(n,0.)).xyz);if(wn.y<.93)return;vec3 w=(iV*vec4(p,1.)).xyz;
 float iw=water*step(w.y,-1.2);float pud=smoothstep(.52,.7,vn(w.xz*.11+3.))*wet;float m=max(iw,wet*mix(.42,1.,pud)*step(-1.,w.y));m*=1.-snow*(1.-iw);if(m<.02)return;
 vec2 rp=iw>.5?vec2(vn(w.xz*.7+t*.7)-.5,vn(w.xz*.7-t*.6+9.)-.5)*.05/(1.+D*.02):(vec2(vn(w.xz*3.1)-.5,vn(w.xz*3.1+5.)-.5)*mix(.09,.006,pud));vec3 up=normalize((V*vec4(rp.x,1.,rp.y,0.)).xyz);vec3 v=normalize(p),r=reflect(v,up);if(r.z>.35)return;
 float F=mix(.03,1.,pow(1.-max(dot(-v,up),0.),iw>.5?4.:3.2));float j=ign(gl_FragCoord.xy);float s=.25+D*.006,tt=s*(.4+j);vec2 hit=vec2(-1.);float pt=0.;
 for(int i=0;i<STEPS;i++){vec3 q=p+r*tt;if(q.z>-.2)break;vec4 c=P*vec4(q,1.);vec2 u=c.xy/c.w*.5+.5;if(u.x<0.||u.x>1.||u.y>1.||u.y<0.)break;float z=lin(texture2D(tD,u).r);float df=-q.z-z;if(df>0.&&df<s*1.6+.35+tt*.05&&z<5000.){float a=pt,b=tt;for(int k=0;k<4;k++){float mt=(a+b)*.5;vec3 y=p+r*mt;vec4 e=P*vec4(y,1.);vec2 g=e.xy/e.w*.5+.5;if(-y.z-lin(texture2D(tD,g).r)>0.){b=mt;u=g;}else a=mt;}hit=u;break;}pt=tt;s*=1.19;tt+=s;}
 if(hit.x<0.)return;vec2 e=smoothstep(vec2(0.),vec2(.09),hit)*smoothstep(vec2(0.),vec2(.09),1.-hit);vec3 c=min(texture2D(tC,hit).rgb,vec3(12.));float a=m*F*e.x*e.y;gl_FragColor=vec4(c*a,a);}`;
const RAYS=COMMON+`uniform sampler2D tC;uniform vec2 sp;void main(){vec2 dl=(sp-vUv)*.9/float(18);vec2 u=vUv+dl*ign(gl_FragCoord.xy);float s=0.,k=1.;for(int i=0;i<18;i++){vec2 q=clamp(u,0.,1.);float z=step(.99999,texture2D(tD,q).r);vec3 c=texture2D(tC,q).rgb;s+=z*min(dot(c,vec3(.3,.5,.2)),6.)*k;k*=.945;u+=dl;}gl_FragColor=vec4(vec3(s/18.),1.);}`;
const DOWN=`varying vec2 vUv;uniform sampler2D tA;uniform vec2 px;uniform float th;void main(){vec3 c=texture2D(tA,vUv).rgb*4.;for(int i=0;i<4;i++){vec2 o=vec2(i<2?-1.:1.,(i==0||i==2)?-1.:1.);c+=texture2D(tA,vUv+o*px).rgb;}c/=8.;c=min(c,vec3(40.));if(th>0.){float b=max(c.r,max(c.g,c.b));c*=max(0.,b-th)/max(b,1e-4);c/=1.+max(c.r,max(c.g,c.b))*.05;}gl_FragColor=vec4(c,1.);}`;
const UP=`varying vec2 vUv;uniform sampler2D tA;uniform vec2 px;uniform float k;void main(){vec3 c=vec3(0.);for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)c+=texture2D(tA,vUv+vec2(x,y)*px).rgb*(x==0?2.:1.)*(y==0?2.:1.);gl_FragColor=vec4(c/16.*k,1.);}`;
const FINAL=COMMON+`uniform sampler2D tC,tAO,tR,tG,tB;uniform mat4 pVP,car;uniform vec3 cb,sunV,sunC,lift,gain;uniform float ray,bloom,mb,ex,sat,vig,time,fogD,rain,flash,dmg,speed,cold;
vec3 aces(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
void main(){vec2 u=vUv;
 #ifdef DROPS
 if(rain>.02){vec2 g=u*vec2(9.,5.);for(int i=0;i<2;i++){vec2 id=floor(g),f=fract(g)-.5;float r=h2(id+float(i)*17.);float tt=fract(time*.16*(.5+r)+r*7.);vec2 c=vec2(h2(id+3.)-.5,h2(id+8.)-.5)*.6;c.y+=(tt-.5)*.35*step(.6,r);float q=length((f-c)*vec2(1.,.8));float m=smoothstep(.13*r+.03,.0,q)*step(.72,r)*(1.-tt);u+=(f-c)*m*-.09*rain;g=g*1.9+4.3;}}
 #endif
 float d=texture2D(tD,u).r;vec3 p=vpos(u,d);float D=length(p);vec3 wd=(iV*vec4(p,0.)).xyz,w=wd+eye;vec3 c=texture2D(tC,u).rgb;
 #ifdef MB
 vec3 cl=(car*vec4(w,1.)).xyz;bool own=all(lessThan(abs(cl),cb));if(!own&&mb>0.){vec4 q=pVP*vec4(d>=.99999?wd*200.+eye:w,1.);vec2 vel=(u-(q.xy/q.w*.5+.5))*mb;float L=length(vel);vel*=min(1.,.045/max(L,1e-5));if(L>.0012){float z=-p.z,s=1.;float j=ign(gl_FragCoord.xy)-.5;for(int i=0;i<6;i++){float k=(float(i)+j+.5)/6.-.5;vec2 q2=clamp(u+vel*k,px,1.-px);float zz=lin(texture2D(tD,q2).r);if(zz>z*.72){c+=texture2D(tC,q2).rgb;s+=1.;}}c/=s;}}
 #endif
 #ifdef AOC
 if(d<.99999)c*=mix(vec3(1.),vec3(texture2D(tAO,u).r),.92);
 #endif
 #ifdef REFL
 vec4 r=texture2D(tR,u);c=c*(1.-clamp(r.a,0.,1.))+r.rgb;
 #endif
 vec3 vd=normalize(wd);float mu=max(dot(vd,sunV),0.);float f=1.-exp(-min(D,4000.)*fogD);c+=sunC*(pow(mu,6.)*.16+pow(mu,40.)*.2)*f*step(d,.99999);
 #ifdef BLOOM
 c+=sunC*texture2D(tG,u).r*ray;c=c+texture2D(tB,u).rgb*bloom;
 #endif
 c*=ex*(1.+flash);c=aces(c);float l=dot(c,vec3(.2126,.7152,.0722));c=mix(vec3(l),c,sat);c=mix(c,c*c*(3.-2.*c),.2);c=c*mix(vec3(1.),gain,l)+lift*(1.-l)*.35;
 vec2 q=u-.5;float r2=dot(q,q);c*=1.-vig*smoothstep(.12,.72,r2*1.7);c=mix(c,vec3(l*.8,l*.12,l*.1),dmg*smoothstep(.1,.5,r2)*.7);
 #ifdef DROPS
 if(cold>.01){float e=smoothstep(.17,.62,r2+(vn(u*vec2(26.,15.))-.5)*.22+(vn(u*vec2(90.,50.))-.5)*.08);c=mix(c,c*.7+vec3(.27,.3,.33),e*cold*.55);}
 #endif
 c=clamp(c,0.,1.);c=mix(12.92*c,1.055*pow(max(c,vec3(0.)),vec3(1./2.4))-.055,step(.0031308,c));c+=(h2(gl_FragCoord.xy+time*61.)-.5)*.013;gl_FragColor=vec4(c,1.);}`;
// Edge smoothing plus light sharpening while scaling to the window
const FXAA=`varying vec2 vUv;uniform sampler2D tA;uniform vec2 px;uniform float sh;float L(vec3 c){return dot(c,vec3(.299,.587,.114));}
void main(){vec3 m=texture2D(tA,vUv).rgb,n=texture2D(tA,vUv+vec2(0.,px.y)).rgb,s=texture2D(tA,vUv-vec2(0.,px.y)).rgb,e=texture2D(tA,vUv+vec2(px.x,0.)).rgb,w=texture2D(tA,vUv-vec2(px.x,0.)).rgb;float lm=L(m),ln=L(n),ls=L(s),le=L(e),lw=L(w);float mn=min(lm,min(min(ln,ls),min(le,lw))),mx=max(lm,max(max(ln,ls),max(le,lw)));float ra=mx-mn;vec3 c=m;
 if(ra>max(.045,mx*.13)){float nw=L(texture2D(tA,vUv+vec2(-px.x,px.y)).rgb),ne=L(texture2D(tA,vUv+px).rgb),sw=L(texture2D(tA,vUv-px).rgb),se=L(texture2D(tA,vUv+vec2(px.x,-px.y)).rgb);vec2 d=vec2(-((nw+ne)-(sw+se)),(nw+sw)-(ne+se));d=vec2(-d.x,d.y)*vec2(-1.,1.);float rd=max((nw+ne+sw+se)*.03125,.0078);d=clamp(d/(min(abs(d.x),abs(d.y))+rd),-8.,8.)*px;vec3 a=.5*(texture2D(tA,vUv+d*(1./3.-.5)).rgb+texture2D(tA,vUv+d*(2./3.-.5)).rgb),b=a*.5+.25*(texture2D(tA,vUv-d*.5).rgb+texture2D(tA,vUv+d*.5).rgb);float lb=L(b);c=(lb<mn||lb>mx)?a:b;}
 else{vec3 bl=(n+s+e+w)*.25;c=clamp(m+(m-bl)*sh,0.,1.);}
 gl_FragColor=vec4(c,1.);}`;
export class Post{
 constructor(r){this.r=r;this.q=new FullScreenQuad();const v=()=>new T.Vector2(),m=()=>new T.Matrix4();this.g={tD:{value:null},iP:{value:m()},iV:{value:m()},P:{value:m()},V:{value:m()},px:{value:v()},eye:{value:new T.Vector3()}};this.pVP=m();this.f=0;
  this.u={ex:{value:1},sat:{value:1.06},vig:{value:.3},time:{value:0},fogD:{value:.0005},rain:{value:0},flash:{value:0},dmg:{value:0},speed:{value:0},cold:{value:0},bloom:{value:.1},ray:{value:0},mb:{value:0},lift:{value:new T.Vector3()},gain:{value:new T.Vector3(1,1,1)},sunV:{value:new T.Vector3(0,1,0)},sunC:{value:new T.Color()},car:{value:m()},cb:{value:new T.Vector3()},pVP:{value:m()}};
  this.wet=0;this.water=0;this.snow=0;this.sun=new T.Vector3(0,1,0);this.sunOn=0;this.th=1.2}
 mat(fs,u={},d={}){return new T.ShaderMaterial({vertexShader:VS,fragmentShader:fs,uniforms:u,defines:d,depthTest:false,depthWrite:false})}
 // o: {aa samples, ao taps, ssr steps, rays, bloom, mb}
 setup(o){this.o=o;for(const k in this.M||{})this.M[k].dispose();const g=this.g,A=()=>({value:null});const M=this.M={};
  if(o.ao){M.ao=this.mat(AO,{...g,rad:{value:1.5}},{TAPS:o.ao});M.blur=this.mat(BLUR,{...g,tA:A(),ap:{value:new T.Vector2()}})}
  if(o.ssr){M.ssr=this.mat(SSR,{...g,tC:A(),wet:{value:0},water:{value:0},snow:{value:0},t:{value:0}},{STEPS:o.ssr});M.blur??=this.mat(BLUR,{...g,tA:A(),ap:{value:new T.Vector2()}})}
  if(o.bloom){M.rays=this.mat(RAYS,{...g,tC:A(),sp:{value:new T.Vector2()}});M.down=this.mat(DOWN,{tA:A(),px:{value:new T.Vector2()},th:{value:0}});M.up=this.mat(UP,{tA:A(),px:{value:new T.Vector2()},k:{value:1}});M.up.blending=T.AdditiveBlending;M.up.transparent=true}
  const d={};if(o.ao)d.AOC=1;if(o.ssr)d.REFL=1;if(o.bloom)d.BLOOM=1;if(o.mb)d.MB=1;if(o.drops)d.DROPS=1;M.fin=this.mat(FINAL,{...g,...this.u,tC:A(),tAO:A(),tR:A(),tG:A(),tB:A()},d);M.fx=this.mat(FXAA,{tA:A(),px:{value:new T.Vector2()},sh:{value:o.sharp??.18}});this.w=0}
 // w,h: window size in real pixels; s: how much of it the scene is drawn at
 size(w,h,s){const W=Math.max(2,Math.round(w*s)),H=Math.max(2,Math.round(h*s));if(W===this.w&&H===this.h)return;this.w=W;this.h=H;this.free();const o=this.o,R=(w,h,t=T.HalfFloatType,x={})=>new T.WebGLRenderTarget(Math.max(1,w|0),Math.max(1,h|0),{type:t,depthBuffer:false,...x});
  const main=R(W,H,T.HalfFloatType,{depthBuffer:true,samples:o.aa||0});main.depthTexture=new T.DepthTexture(W,H,T.UnsignedIntType);main.depthTexture.minFilter=main.depthTexture.magFilter=T.NearestFilter;this.t={main,ldr:R(W,H,T.UnsignedByteType)};const t=this.t,k=o.half||2;
  if(o.ao){t.ao=R(W/k,H/k,T.UnsignedByteType);t.ao2=R(W/k,H/k,T.UnsignedByteType)}if(o.ssr){t.rf=R(W/k,H/k);t.rf2=R(W/k,H/k)}
  if(o.bloom){t.rays=R(W/4,H/4,T.UnsignedByteType);t.b=[];let a=W/2,b=H/2;for(let i=0;i<o.bloom&&b>6;i++){t.b.push(R(a,b));a/=2;b/=2}}}
 free(){if(!this.t)return;for(const k in this.t)[].concat(this.t[k]).forEach(x=>{x.depthTexture?.dispose();x.dispose()});this.t=null}
 pass(m,to){this.q.material=m;this.r.setRenderTarget(to);this.q.render(this.r)}
 render(scene,cam,full=true){const r=this.r,t=this.t,M=this.M,g=this.g,u=this.u,o=this.o;r.setRenderTarget(t.main);r.autoClear=true;r.render(scene,cam);this.info={calls:r.info.render.calls,tris:r.info.render.triangles};r.autoClear=false;
  g.tD.value=t.main.depthTexture;g.P.value.copy(cam.projectionMatrix);g.iP.value.copy(cam.projectionMatrixInverse);g.V.value.copy(cam.matrixWorldInverse);g.iV.value.copy(cam.matrixWorld);g.px.value.set(1/this.w,1/this.h);g.eye.value.setFromMatrixPosition(cam.matrixWorld);
  const C=t.main.texture;const f=M.fin.uniforms;f.tC.value=C;
  if(M.ao){this.pass(M.ao,t.ao);const b=M.blur.uniforms;b.tA.value=t.ao.texture;b.ap.value.set(1/t.ao.width,1/t.ao.height);this.pass(M.blur,t.ao2);f.tAO.value=t.ao2.texture}
  if(M.ssr){const on=full&&(this.wet>.03||this.water);if(on){const s=M.ssr.uniforms;s.tC.value=C;s.wet.value=this.wet;s.water.value=this.water;s.snow.value=this.snow;s.t.value=u.time.value;this.pass(M.ssr,t.rf);const b=M.blur.uniforms;b.tA.value=t.rf.texture;b.ap.value.set(1/t.rf.width,1/t.rf.height);this.pass(M.blur,t.rf2)}f.tR.value=on?t.rf2.texture:this.black()}
  if(o.bloom){const v=new T.Vector3().copy(this.sun).multiplyScalar(1e4).add(g.eye.value).project(cam);const vis=full&&this.sunOn>.01&&v.z<1&&Math.abs(v.x)<1.5&&Math.abs(v.y)<1.6;u.ray.value=vis?this.sunOn*Math.max(0,1.5-Math.hypot(v.x,v.y))*.6:0;if(vis){const s=M.rays.uniforms;s.tC.value=C;s.sp.value.set(v.x*.5+.5,v.y*.5+.5);this.pass(M.rays,t.rays)}f.tG.value=vis?t.rays.texture:this.black();
   const d=M.down.uniforms;let src=C,w=this.w,h=this.h;for(let i=0;i<t.b.length;i++){const q=t.b[i];d.tA.value=src;d.px.value.set(1/w,1/h);d.th.value=i?0:this.th;this.pass(M.down,q);src=q.texture;w=q.width;h=q.height}const y=M.up.uniforms;for(let i=t.b.length-1;i>0;i--){const q=t.b[i];y.tA.value=q.texture;y.px.value.set(1/q.width,1/q.height);y.k.value=.85;this.pass(M.up,t.b[i-1])}f.tB.value=t.b[0].texture}
  u.pVP.value.copy(this.pVP);this.pVP.multiplyMatrices(cam.projectionMatrix,cam.matrixWorldInverse);if(!full)u.pVP.value.copy(this.pVP);
  this.pass(M.fin,t.ldr);const x=M.fx.uniforms;x.tA.value=t.ldr.texture;x.px.value.set(1/this.w,1/this.h);this.pass(M.fx,null);r.autoClear=true}
 black(){if(!this.bk){this.bk=new T.DataTexture(new Uint8Array(4),1,1);this.bk.needsUpdate=true}return this.bk}
}
