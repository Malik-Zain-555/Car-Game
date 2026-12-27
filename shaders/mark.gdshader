shader_type spatial;
render_mode depth_draw_opaque;
#include "common.gdshaderinc"
varying vec3 wp;
void vertex(){wp=VERTEX;}
void fragment(){if(g_snow*1.1>vn(wp.xz*1.3)+.12)discard;float w=vn(wp.xz*3.)*.5+vn(wp.xz*.4)*.5;if(w>.83)discard;ALBEDO=mix(mix(vec3(.72),vec3(.75,.5,.07),UV2.x),vec3(.13),smoothstep(.5,.85,w)*.75)*(1.-g_wet*.3);ROUGHNESS=mix(.7,.3,g_wet);}
