shader_type spatial;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform float pk; uniform float plain;
varying vec3 wp;
void vertex(){wp=VERTEX;}
void fragment(){vec2 w=wp.xz;vec3 c=texture(tex,w*.35).rgb*mix(vec3(1.02),vec3(1.05,.98,.88),pk);vec2 q=UV*1.6;vec2 f=abs(fract(q)-.5);float j=smoothstep(.46,.49,max(f.x,f.y))*(1.-smoothstep(.1,.5,max(fwidth(q.x),fwidth(q.y))))*(1.-plain);c*=1.-j*.35;c*=.75+.4*vn(w*.2);float litter=pk*smoothstep(.74,.78,vn(w*3.1))*step(.55,vn(w*.23));c=mix(c,vec3(.55,.5,.42)*(.5+vn(w*9.)),litter*.6);if(UV.x<.3&&plain<.5)c=pk>.5?mix(c,mod(floor(UV.y/1.2),2.)<1.?vec3(.62,.5,.06):vec3(.05),.75):c*1.15;c*=1.-g_wet*.35;float sn=g_snow*smoothstep(.25,.5,vn(w*.6)*.6+vn(w*2.3)*.4+g_snow*.3)*step(.13,UV.x);ALBEDO=mix(c,vec3(.8,.84,.9),sn);ROUGHNESS=mix(.92,.35,g_wet*(1.-g_snow));float D=length(VERTEX);if(D<26.)NORMAL=bump(NORMAL,VERTEX,-j,.012*smoothstep(26.,7.,D));}
