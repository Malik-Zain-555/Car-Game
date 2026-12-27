shader_type spatial;
render_mode cull_disabled;
#include "common.gdshaderinc"
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec2 q=wp.xz;float D=length(VERTEX),f=1./(1.+D*.006),t=TIME;vec2 d=vec2(vn(q*.35+t*.5)+vn(q*1.3-t*.8)*.5-.75,vn(q*.35-t*.4+31.)+vn(q*1.3+t*.7+11.)*.5-.75)+.7*vec2(vn(q*.07+t*.15)-.5,vn(q*.07-t*.13+9.)-.5);NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(d.x,0.,d.y,0.)).xyz*.16*f);ALBEDO=mix(vec3(.012,.05,.055),vec3(.03,.11,.10),vn(q*.01));ROUGHNESS=.06+.14*smoothstep(100.,1500.,D);SPECULAR=.6;METALLIC=.05;}
