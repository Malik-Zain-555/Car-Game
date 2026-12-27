shader_type spatial;
#include "common.gdshaderinc"
// Facades: photographed wall textures with windows, shutters, shop fronts and lit rooms computed per building.
uniform sampler2DArray walls : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic; uniform vec3 pal[10]; uniform float pk; uniform float stone; uniform float warm = 1.;
varying vec3 wp; varying vec3 wn;
void vertex(){wp=VERTEX;wn=NORMAL;}
vec3 room(vec2 f,vec2 sz,float r,float r2,vec3 cam){vec3 V=normalize(wp-cam),N=normalize(wn);vec3 d=vec3(dot(V,vec3(-N.z,0.,N.x)),V.y,max(dot(V,-N),.02))/vec3(sz,mix(3.,6.,r2));vec3 p=vec3(f,0.);vec3 t=(step(vec3(0.),d)-p)/(d+sign(d+1e-6)*1e-6);float m=min(min(t.x,t.y),t.z);vec3 h=p+d*m;vec3 wl=mix(vec3(.62,.55,.45),mix(vec3(.4,.52,.55),vec3(.66,.42,.33),r),r2);vec3 c=wl;
 if(m==t.y)c=h.y>.5?vec3(.8):mix(vec3(.3,.2,.13),vec3(.35,.33,.3),step(.5,r));else if(m==t.z){c=wl*.9;float b=step(.12,h.x)*step(h.x,mix(.4,.9,r))*step(h.y,mix(.3,.55,r2));c=mix(c,vec3(.24,.16,.11)*(.7+.6*step(.5,fract(h.y*9.))),b);float q=step(abs(h.x-.7),.09)*step(abs(h.y-.62),.08);c=mix(c,vec3(.5,.35,.2),q);}else c*=.82;
 return c*(1.-.45*h.z)*(.55+.45*h.y);}
void fragment(){
 float st=floor(UV2.x);int pi=int(floor(fract(UV2.x)*100.));vec3 tint=pal[pi];float sd=COLOR.r,H=UV2.y,sh1=COLOR.g;vec2 vF=UV;vec3 c;float R=.9,M=0.,B=0.;vec3 EM=vec3(0.);float dist=length(VERTEX);
 if(st>19.5){float t=fract(vF.y*2.8);vec3 b=mix(mix(vec3(.23,.2,.19),vec3(.36,.2,.15),sd),vec3(.42,.38,.33),stone);c=b*(.75+.4*t)*(.8+.4*vn(wp.xz*2.));}
 else if(wn.y>.5){c=texture(walls,vec3(wp.xz*.12,6.)).rgb*mix(vec3(.75),tint,.4)*(.65+.5*vn(wp.xz*.35+sd*40.));}
 else{bool gl=st>9.5;float fw=max(fwidth(vF.x),1e-4),fh=max(fwidth(vF.y),1e-4);float lay=gl?6.:st;c=texture(walls,vec3(vF*.3+sd*7.,lay)).rgb;float lum=dot(c,vec3(.33));bool br=st==3.||st==4.||st==7.;c=mix(c,vec3(lum),br?.25:.75);c=c*tint*(br?1.9:1.65);
  B=dot(c,vec3(.33));c*=.82+.3*vn(vec2(vF.x*.6+sd*90.,vF.y*.08));c*=1.-.3*smoothstep(1.6,0.,vF.y)-(.13+.09*pk)*vn(vec2(vF.x*1.1+sd*50.,vF.y*.7))*smoothstep(H-5.,H,vF.y);
  // damp, peeling paint on old Pakistani walls
  float dm=pk*smoothstep(.62,.8,vn(vF*vec2(.35,.28)+sd*77.)*.7+vn(vF*1.9)*.3);c=mix(c,vec3(.42,.36,.3)*(.6+.5*vn(vF*5.)),dm*.5*(gl?0.:1.));
  float fl=gl?3.7:mix(3.05,3.6,fract(sd*7.3));float g0=sh1>.5?3.7:.4;float y=vF.y-g0;float ws=gl?mix(1.4,2.2,fract(sd*3.7)):mix(2.3,3.9,fract(sd*13.7));
  if(vF.y>-.5&&y>0.&&vF.y<H-.45){vec2 id=vec2(floor(vF.x/ws),floor(y/fl));vec2 f=vec2(fract(vF.x/ws),fract(y/fl));float r=h2(id+floor(sd*977.)),r2=h2(id*1.7+floor(sd*533.)+3.);
   float hw=gl?.47:mix(.2,.34,fract(sd*5.1)),lo=gl?.05:mix(.2,.34,fract(sd*9.7)),hi=gl?.95:mix(.72,.86,fract(sd*2.9));float ax=fw/ws,ay=fh/fl;float fade=1.-smoothstep(.35,1.1,max(ax,ay));
   float wd=bx(f.x,.5-hw,.5+hw,ax*.6+.004)*bx(f.y,lo,hi,ay*.6+.004);float fr=bx(f.x,.5-hw-.03,.5+hw+.03,ax*.6+.004)*bx(f.y,lo-.03,hi+.03,ay*.6+.004)-wd;float mul=gl?0.:bx(f.x,.49,.51,ax+.002)*wd;
   float has=gl?1.:step(.1,r2);wd*=has;fr*=has;float avg=(hw*2.)*(hi-lo)*.9;wd=mix(avg,wd,fade);
   c*=1.-.28*bx(f.y,lo-.075,lo-.03,ay+.004)*(gl?0.:1.)*fade;c=mix(c,mix(vec3(.78,.77,.74),vec3(.5,.47,.42),pk)*mix(1.,.4,step(.6,fract(sd*31.))),clamp(fr+mul,0.,1.)*fade*.85);
   vec3 gc=gl?mix(vec3(.05,.1,.13),st<11.?vec3(.09,.14,.17):st<12.?vec3(.05,.12,.12):st<13.?vec3(.12,.12,.11):vec3(.04,.07,.13),.8):vec3(.045,.055,.065);float cur=step(.45,r)*(gl?.25:.8);gc=mix(gc,vec3(.33,.3,.26)*mix(.6,1.1,r2),cur*step(mix(.3,.75,r2),f.y)*.6*fade);
   vec3 rm=vec3(0.);float nr=1.-smoothstep(.02,.09,max(ax,ay));if(wd>.01&&nr>0.)rm=room(f,vec2(ws,fl),r,r2,CAMERA_POSITION_WORLD);gc=mix(gc,gc*.55+rm*.1,nr*(1.-cur*.6));float sd2=min(min(f.x-(.5-hw),.5+hw-f.x)*ws,min(f.y-lo,hi-f.y)*fl);gc*=mix(1.,smoothstep(-.02,.16,sd2)*.65+.35,gl?0.:nr);B=mix(B,-.6,wd*(gl?.2:1.)*fade);c=mix(c,gc,wd);
   float grille=pk*(gl?0.:1.)*wd*nr*max(step(.86,fract(f.x*ws*7.)),step(.92,fract(f.y*fl*3.)))*step(.35,fract(sd*21.));c=mix(c,vec3(.12,.1,.09),grille*.9);R=mix(.9,gl?.09:.16,wd);M=gl?wd*.55:0.;
   float lit=step(1.-mix(.12,.5,fract(sd*17.))*(gl?1.1:1.),r)*wd*(1.-grille*.8);vec3 lc=mix(vec3(1.,.62,.28),r2>.7?vec3(.75,.88,1.):vec3(1.,.78,.48),r2);EM+=lc*lit*g_night*(.35+.9*r2)*mix(vec3(.55+.45*smoothstep(0.,1.,f.y)),rm*2.1,nr);
   if(pk>.5&&!gl){float ac=bx(f.x,.5+hw+.05,.5+hw+.2,ax+.003)*bx(f.y,.12,.3,ay+.003)*step(.72,r2)*fade;c=mix(c,vec3(.6)*(.7+.3*step(.5,fract(f.y*30.))),ac);}
  }else if(sh1>.5&&vF.y>-.5&&vF.y<3.7){float sw=mix(3.2,5.,fract(sd*11.3));float id=floor(vF.x/sw),fx=fract(vF.x/sw);float r=h2(vec2(id,floor(sd*733.))),r2=h2(vec2(id+9.,floor(sd*331.)));float in1=bx(fx,.05,.95,fw/sw+.004);float op=in1*bx(vF.y,.12,2.75,fh+.01);float shut=step(mix(.86,.62,pk),r);
   vec3 sh=mix(vec3(.3,.34,.36),mix(vec3(.35),mix(vec3(.12,.25,.38),vec3(.38,.3,.12),r2),pk),.6)*(.7+.35*smoothstep(.2,.8,fract(vF.y*7.))*(1.-smoothstep(.2,.6,fh*7.)));float shelf=smoothstep(.0,.35,fract(vF.y*1.6))*(.55+.45*vn(vec2(vF.x*7.,floor(vF.y*1.6)*9.)))*(1.-smoothstep(.08,.3,fw));vec3 gl2=mix(vec3(.045,.05,.055),vec3(.24,.19,.13),shelf*.6*smoothstep(2.6,.6,vF.y));
   float nr=1.-smoothstep(.015,.07,fw/sw);if(op>.01&&shut<.5&&nr>0.){vec3 rs=room(vec2(fx,clamp((vF.y-.12)/2.63,0.,1.)),vec2(sw,2.63),r,r2,CAMERA_POSITION_WORLD);gl2=mix(gl2,gl2*.5+rs*.2,nr);shelf=mix(shelf,dot(rs,vec3(1.1)),nr*.8);}B=mix(B,-.4,op*(1.-shut));c=mix(c,mix(gl2,sh,shut),op);R=mix(R,mix(.12,.6,shut),op);EM+=vec3(1.,.8,.55)*op*(1.-shut)*g_night*(.12+.5*shelf)*mix(vec3(1.),vec3(.75,.95,1.15),step(.6,r2))*(.45+.8*r);
   float sg=in1*bx(vF.y,2.85,3.62,fh+.01)*step(mix(.35,.1,pk),r2);vec2 su=vec2(1.-(fx-.05)/.9,(floor(r2*15.99)+1.-clamp((vF.y-2.85)/.77,.02,.98))/16.);vec3 sc=texture(signs,su).rgb;c=mix(c,sc,sg);EM+=sc*sg*g_night*1.1;}
  c*=1.-.35*bx(vF.y,H-.42,H-.3,fh+.02);
 }
 if(wn.y>.3&&g_snow>.01)c=mix(c,vec3(.8,.85,.92),g_snow*smoothstep(.15,.45,vn(wp.xz*.4)*.6+g_snow*.4));else if(g_snow>.01)c=mix(c,vec3(.8,.85,.92),g_snow*.55*smoothstep(.5,0.,vF.y+vn(wp.xz*1.5)*.4));
 if(any(isnan(c))||any(isinf(c))||isnan(R)||isnan(M)){c=tint*.45;R=.9;M=0.;}if(any(isnan(EM))||any(isinf(EM)))EM=vec3(0.);if(isnan(B)||isinf(B))B=0.;c=clamp(c,vec3(0.),vec3(1.));R=clamp(R,.06,1.);EM=clamp(EM,vec3(0.),vec3(4.));
 ALBEDO=c*(1.-g_wet*.15);ROUGHNESS=R;METALLIC=M;SPECULAR=.4;EMISSION=EM*EM*.4+EM*.3;if(abs(wn.y)<.5&&dist<70.)NORMAL=bump(NORMAL,VERTEX,B,.035*(1.-smoothstep(30.,70.,dist)));
}
