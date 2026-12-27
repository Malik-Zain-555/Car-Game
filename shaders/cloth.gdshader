shader_type spatial;
render_mode cull_disabled;
instance uniform vec4 top : source_color = vec4(.8, .8, .75, 1.); instance uniform float wetp = 0.;
void fragment(){float w=sin(UV.x*170.+sin(UV.y*9.)*.6)*.5+.5;float f=sin(UV.x*37.7+UV.y*2.)*.5+.5;vec3 c=top.rgb*(.78+.16*f+.06*w);float hem=smoothstep(.955,.965,UV.y)*smoothstep(.985,.975,UV.y);float slit=smoothstep(.012,.0,min(abs(UV.x-.25),abs(UV.x-.75)))*step(.35,UV.y);c*=1.-.35*hem-.6*slit;ALBEDO=c*(1.-wetp*.3);ROUGHNESS=.92;SPECULAR=.15;if(!FRONT_FACING)ALBEDO*=.45;}
