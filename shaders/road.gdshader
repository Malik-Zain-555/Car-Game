shader_type spatial;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D worn : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex(){wp=VERTEX;}
void fragment(){vec2 w=wp.xz;vec3 A=texture(tex,w*.2).rgb,B=texture(worn,w*.1).rgb;float n=vn(w*.05)*.6+vn(w*.31)*.4,W=UV2.x,wd=UV2.y;float k=clamp(W*.75+smoothstep(.45,.75,n)*.55,0.,1.)*.5;vec3 c=mix(A,B*.8,k);c*=.62+.5*vn(w*.013+7.);float pud=smoothstep(.52,.7,vn(w*.11+3.))*g_wet;c*=1.-g_wet*.45;c=mix(vec3(dot(c,vec3(.33))),c,.35)*2.3+.03;float px=UV.x*wd,ed=min(px,wd-px);float trk=smoothstep(.5,.15,abs(abs(mod(px,3.5)-1.75)-.78));float D=length(VERTEX),fd=1.-smoothstep(30.,90.,D);
 c*=1.-.16*trk*step(4.,wd);c=mix(c,c*vec3(.86,.8,.72)*1.05,smoothstep(.9,.1,ed)*.5);float cr=vn(w*1.7+vn(w*4.)*.8);float ck=smoothstep(.035,.0,abs(cr-.5))*smoothstep(.66,.8,vn(w*.05+20.));c*=1.-ck*.35*fd;float pt=smoothstep(.72,.74,vn(floor(w*.22)*3.7))*step(.4,n);c*=1.-pt*.22;
 float sn=0.;if(g_snow>.01){sn=clamp(g_snow*1.25-trk*.85*step(4.,wd)-(1.-smoothstep(.2,.75,vn(w*.35)+vn(w*1.9)*.35+smoothstep(1.6,0.,ed)*.8))*.75,0.,1.);c=mix(c*(1.-g_snow*.35),vec3(.8,.84,.9)*(.86+.14*vn(w*5.)),sn);}
 ALBEDO=c;ROUGHNESS=mix(.95-.14*trk,mix(.4,.04,pud),g_wet*(1.-sn));SPECULAR=.35;vec3 t=texture(nrm,w*.2).xyz*2.-1.;float q=(1.-smoothstep(20.,70.,D))*(1.-clamp(g_wet*.6+pud,0.,1.))*.8;NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(t.x*q,0.,-t.y*q,0.)).xyz);}
