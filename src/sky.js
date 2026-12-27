// A high-dynamic-range sky: the air is ray-marched, the clouds are lit by the sun, and the result is kept in a
// panorama that refreshes a strip at a time, so a rich sky costs very little per frame.
import * as T from 'three';import {FullScreenQuad} from 'three/addons/postprocessing/Pass.js';
const W=1536,H=512,STRIPS=8;
export const DIR=`
const float PI2=6.2831853;
vec2 dirUv(vec3 d){float e=asin(clamp(d.y,-1.,1.))/1.5708;return vec2(atan(d.z,d.x)/PI2+.5,sqrt(clamp((e+.04)/1.04,0.,1.)));}
vec3 uvDir(vec2 u){float e=(u.y*u.y*1.04-.04)*1.5708,a=(u.x-.5)*PI2;return vec3(cos(e)*cos(a),sin(e),cos(e)*sin(a));}`;
const FRAG=`varying vec2 vUv;uniform vec3 sun,moon,sunC,haze;uniform float t,cov,night,turb,city,dust;${DIR}
float h(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p,int o){float a=.5,s=0.;for(int i=0;i<o;i++){s+=a*n(p);p=mat2(1.62,1.18,-1.18,1.62)*p+3.1;a*=.5;}return s;}
float cloud(vec2 p,int o){vec2 q=p+vec2(t*.006,t*.002);float w=fbm(q*.45+7.,2);float d=fbm(q+w*1.3,o);float c=mix(.72,.24,cov);return smoothstep(c,c+.34,d);}
vec2 rs(vec3 o,vec3 d,float r){float b=dot(o,d),c=dot(o,o)-r*r,q=b*b-c;return q<0.?vec2(1e5,-1e5):vec2(-b-sqrt(q),-b+sqrt(q));}
vec3 air(vec3 d,vec3 s,float I){const float R=6371e3,A=6471e3;vec3 o=vec3(0.,R+900.,0.);float L=rs(o,d,A).y;vec2 g=rs(o,d,R);if(g.x>0.&&g.x<g.y)L=min(L,g.x);const int N=12,M=5;float st=L/float(N),ti=0.,oR=0.,oM=0.;vec3 tR=vec3(0.),tM=vec3(0.);const vec3 kR=vec3(5.5e-6,13e-6,22.4e-6);float kM=(6e-6+15e-6*dust)*turb;
 for(int i=0;i<N;i++){vec3 p=o+d*(ti+st*.5);float hh=length(p)-R,r=exp(-hh/8e3)*st,m=exp(-hh/1400.)*st;oR+=r;oM+=m;float sl=rs(p,s,A).y/float(M),tj=0.,jR=0.,jM=0.;for(int j=0;j<M;j++){float hj=length(p+s*(tj+sl*.5))-R;jR+=exp(-hj/8e3)*sl;jM+=exp(-hj/1400.)*sl;tj+=sl;}vec3 a=exp(-(kM*(oM+jM)+kR*(oR+jR)));tR+=r*a;tM+=m*a;ti+=st;}
 float mu=dot(d,s),mm=mu*mu,g1=.76,gg=g1*g1;float pR=.0597*(1.+mm),pM=.1194*((1.-gg)*(mm+1.))/(pow(1.+gg-2.*mu*g1,1.5)*(2.+gg));return I*(pR*kR*tR+pM*kM*tM*mix(vec3(1.),vec3(1.05,.92,.72),dust));}
void main(){vec3 d=uvDir(vUv);vec3 e=normalize(vec3(d.x,max(d.y,.004),d.z));vec3 c=air(e,sun,21.);
 vec3 nt=mix(vec3(.011,.016,.03),vec3(.0035,.006,.016),smoothstep(0.,.6,d.y));c+=nt*night+city*night*vec3(.085,.048,.022)*exp(-max(d.y,0.)*7.);
 float md=max(dot(e,moon),0.);c+=night*vec3(.05,.065,.09)*pow(md,60.)*(1.-cov*.6);
 float a=0.;if(d.y>.005){vec2 p=e.xz/(e.y+.09)*.95;float k=cloud(p,6);float ci=smoothstep(.45,.95,fbm(vec2(p.x*.35+t*.002,p.y*1.5)*1.1+30.,4))*.38*(1.-cov);
  vec2 sd=normalize(sun.xz+1e-4)*(1.-abs(sun.y))*.5+.04;float occ=0.;if(k>.01)for(int i=1;i<=3;i++)occ+=cloud(p+sd*float(i)*.22,4);
  float mu=dot(e,sun);float sil=pow(max(mu,0.),8.)*exp(-k*2.6)*2.2;vec3 amb=air(vec3(0.,1.,0.),sun,21.)*.95+haze*.42+nt*night*1.5+city*night*vec3(.05,.03,.016);
  float base=mix(1.,.42,cov*k);vec3 lit=amb*base+sunC*(exp(-occ*1.15)*.34+sil*.3)*mix(1.,.35,cov);lit+=night*vec3(.03,.036,.05)*pow(md,6.);
  float fade=smoothstep(.0,.16,d.y);k*=fade;ci*=fade;c=mix(c,sunC*.42+amb*.55,ci);c=mix(c,lit,k*.96);a=max(k,ci*.7);}
 gl_FragColor=vec4(min(c,vec3(60.)),1.-a);}`;
export class SkyMap{
 constructor(r){this.r=r;this.rt=new T.WebGLRenderTarget(W,H,{type:T.HalfFloatType,depthBuffer:false,minFilter:T.LinearFilter,magFilter:T.LinearFilter});this.rt.texture.wrapS=T.RepeatWrapping;this.i=0;
  this.u={sun:{value:new T.Vector3(0,1,0)},moon:{value:new T.Vector3(.4,.8,.35).normalize()},sunC:{value:new T.Color()},haze:{value:new T.Color()},t:{value:0},cov:{value:.3},night:{value:0},turb:{value:1},city:{value:1},dust:{value:0}};
  this.q=new FullScreenQuad(new T.ShaderMaterial({uniforms:this.u,vertexShader:'varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}',fragmentShader:FRAG,depthTest:false,depthWrite:false}))}
 // all: redraw the whole panorama at once (after a jump in time or weather)
 draw(all){const r=this.r,o=r.getRenderTarget(),h=H/STRIPS,ac=r.autoClear;r.autoClear=false;this.rt.scissorTest=!all;if(!all){this.rt.scissor.set(0,this.i*h,W,h);this.i=(this.i+1)%STRIPS}else this.rt.scissor.set(0,0,W,H);r.setRenderTarget(this.rt);this.q.render(r);r.setRenderTarget(o);r.autoClear=ac}
 dome(size,sunDisc){const m=new T.ShaderMaterial({side:T.BackSide,depthWrite:false,uniforms:{map:{value:this.rt.texture},sun:this.u.sun,moon:this.u.moon,sunC:this.u.sunC,night:this.u.night,fogC:{value:new T.Color()},fogK:{value:.5},disc:{value:sunDisc?1:0}},vertexShader:'varying vec3 d;void main(){d=position;vec4 p=projectionMatrix*modelViewMatrix*vec4(position,1.);gl_Position=p.xyww;}',
  fragmentShader:`varying vec3 d;uniform sampler2D map;uniform vec3 sun,moon,sunC,fogC;uniform float fogK,disc,night;${DIR}
  void main(){vec3 v=normalize(d);vec2 u=dirUv(v);vec4 s=textureGrad(map,u,vec2(0.),vec2(0.));vec3 c=s.rgb;float mu=dot(v,sun);c+=disc*sunC*s.a*(smoothstep(.99992,.99998,mu)*26.+pow(max(mu,0.),900.)*1.6)*smoothstep(-.02,.01,v.y);
  float mm=dot(v,moon);vec3 mx=normalize(cross(moon,vec3(0.,1.,0.))),my=cross(mx,moon);vec2 q=vec2(dot(v,mx),dot(v,my))*110.;float cr=.75+.25*sin(q.x*3.1+sin(q.y*2.3)*1.7)*sin(q.y*2.7+1.);c+=disc*night*s.a*smoothstep(.99995,.99997,mm)*vec3(1.5,1.55,1.6)*cr;
  c=mix(c,fogC,clamp(exp(-max(v.y,0.)*mix(15.,5.,fogK))*mix(.92,1.,fogK),0.,1.));gl_FragColor=vec4(c,1.);}`});const g=new T.Mesh(new T.SphereGeometry(size,48,24),m);g.frustumCulled=false;g.renderOrder=-10;return g}
}
