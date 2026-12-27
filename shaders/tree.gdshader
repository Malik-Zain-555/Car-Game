shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform float palm;
varying vec3 vt; varying float hy;
void vertex(){vec3 o=MODEL_MATRIX[3].xyz;vt=vec3(fract(o.x*.37+o.z*.73),fract(o.z*.31+o.x*.17),fract(o.x*1.91+o.z*.31));hy=VERTEX.y*.1;float sw=hy*hy*.16;VERTEX.x+=sin(TIME*1.3+o.x+VERTEX.y*.4)*sw;VERTEX.z+=cos(TIME*1.1+o.z)*sw;}
void fragment(){vec4 t=texture(tex,UV);float a=t.a*(1.+max(0.,length(fwidth(UV*512.))*.12));vec3 b=t.rgb;float lu=dot(b,vec3(.3,.55,.15));float lf=palm>.5?0.:smoothstep(.0,.05,b.g-b.r*.86);b*=mix(vec3(.8,.85,.7),vec3(1.15,1.1,.95),vt.y);vec3 au=mix(mix(vec3(2.6,.85,.12),vec3(2.5,1.55,.2),vt.x),vec3(2.1,.38,.12),step(.72,vt.z))*lu*1.25;b=mix(b,au,g_season.y*lf);b=mix(b,b*vec3(.8,1.12,.7),g_season.x*lf);
 if(g_snow>.01){float bare=lf*smoothstep(.2,.8,g_snow);if(bare*.62>vn(UV*vec2(210.,170.)+vt.x*50.))discard;b=mix(b,vec3(.75,.8,.88),g_snow*smoothstep(.38,.75,vn(UV*vec2(140.,90.)+vt.z*9.)*.55+hy*.45)*.85);}
 ALBEDO=b;ALPHA=a;ALPHA_SCISSOR_THRESHOLD=.42;ROUGHNESS=1.;SPECULAR=.05;BACKLIGHT=b*.9;vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;NORMAL=normalize(mix(NORMAL,up,.65));}
