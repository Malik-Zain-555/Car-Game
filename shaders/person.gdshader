shader_type spatial;
render_mode cull_back;
// Skin, hair and clothes. COLOR.r says which garment a vertex belongs to, so shirts and trousers can be dyed and cut differently per person.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform bool cutout = false; uniform vec4 lum = vec4(0., .2, .1, .15);
instance uniform vec4 top : source_color = vec4(1., 1., 1., 0.); instance uniform vec4 low : source_color = vec4(1., 1., 1., 0.); instance uniform vec3 skin : source_color = vec3(1.); instance uniform float wetp = 0.;
instance uniform vec4 scarf : source_color = vec4(1., 1., 1., 0.); uniform float eye = 1.6;
varying float reg; varying vec3 rp;
void vertex(){rp=VERTEX;reg=COLOR.r*4.;}
void fragment(){vec4 t=texture(tex,UV);if(cutout){if(t.a<.4)discard;}vec3 c=t.rgb;float r=floor(reg+.5);float l=dot(c,vec3(.3,.59,.11));
 if(r==1.&&top.a>.5)c=mix(c,top.rgb*clamp(l/max(lum.y,.03),.25,1.9),.94);else if(r==2.&&low.a>.5)c=mix(c,low.rgb*clamp(l/max(lum.z,.03),.25,1.9),.94);
 float sk=1.;if(scarf.a>.5){float mx=max(c.r,max(c.g,c.b)),mn=min(c.r,min(c.g,c.b));float k=smoothstep(.2,.1,(mx-mn)/max(mx,.01))*smoothstep(.12,.25,mx)*smoothstep(.052,.066,length((rp.xy-vec2(0.,eye))*vec2(1.,.75)));c=mix(c,scarf.rgb*clamp(l*1.5,.2,1.5),k);sk=1.-k;}if(r<.5||r>3.5)c*=mix(vec3(1.),skin,sk);ALBEDO=c*(1.-wetp*.3);ROUGHNESS=mix(r<.5?.55:.88,.35,wetp);SPECULAR=r<.5?.35:.18;if(r<.5&&!cutout){SSS_STRENGTH=.18;}RIM=.12;RIM_TINT=.6;}
