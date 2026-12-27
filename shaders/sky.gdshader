shader_type sky;
render_mode use_half_res_pass;
uniform vec3 sun = vec3(0.,1.,0.); uniform vec3 zen : source_color; uniform vec3 hor : source_color; uniform vec3 gnd : source_color; uniform vec3 glow : source_color; uniform vec3 sunc; uniform float cover = .4; uniform float night; uniform float ct; uniform sampler2D nz : repeat_enable, filter_linear; uniform float flash;
float vn(vec2 p){vec2 i=floor(p),f=p-i;return textureLod(nz,(i+f*f*(3.-2.*f)+.5)*.00390625,0.).r;}
float fb(vec2 p){float a=.5,s=0.;for(int i=0;i<5;i++){s+=a*vn(p);p=p*2.13+11.;a*=.5;}return s;}
void sky(){vec3 d=EYEDIR;
 if(AT_HALF_RES_PASS){float y=max(d.y,.012);vec2 p=d.xz/(y+.12)*1.5+ct*.02;float n=fb(p+fb(p*.6)*.7);float c=smoothstep(1.-cover,1.35-cover*.9,n+.25);float l=fb(p+normalize(sun.xz+.001)*.12+fb(p*.6)*.7);float s=clamp(.62+(n-l)*2.6,0.,1.);vec3 lit=mix(hor*.75+zen*.15,sunc*.55+hor*.5,s);COLOR=lit;ALPHA=c*smoothstep(.0,.16,d.y);}
 else{float y=d.y;vec3 c=y>0.?mix(hor,zen,pow(smoothstep(0.,1.,y),.55)):mix(hor,gnd,smoothstep(0.,-.12,y));float s=max(dot(d,sun),0.);c+=glow*(pow(s,6.)*.35+pow(s,48.)*.5)*step(-.2,sun.y);
  if(night>.05&&y>0.){vec2 q=d.xz/(y+.35)*90.;vec2 i=floor(q);float h=fract(sin(dot(i,vec2(127.1,311.7)))*43758.5);vec2 o=fract(q)-.5;c+=vec3(.8,.88,1.)*night*step(.985,h)*smoothstep(.12,.0,length(o))*(.4+.6*fract(h*77.))*smoothstep(0.,.25,y)*(1.-cover*.8);}
  if(AT_CUBEMAP_PASS){}else{c+=sunc*9.*smoothstep(.99985,.99993,s)*step(0.,sun.y+.05)*(1.-cover*.7);vec3 mn=normalize(vec3(-sun.x,abs(sun.y)+.35,-sun.z));float m=dot(d,mn);c+=vec3(.75,.8,.9)*night*smoothstep(.99965,.99975,m)*(.7+.3*vn(d.xy*160.));}
  vec4 h=HALF_RES_COLOR;c=mix(c,h.rgb,h.a);COLOR=c+flash*vec3(.6,.7,1.);}}
