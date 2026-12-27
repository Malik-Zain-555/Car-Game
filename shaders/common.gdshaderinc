global uniform float g_night; global uniform float g_wet; global uniform float g_snow; global uniform vec3 g_season; global uniform sampler2D g_noise : repeat_enable, filter_linear;
float h2(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vn(vec2 p){vec2 i=floor(p),f=p-i;return textureLod(g_noise,(i+f*f*(3.-2.*f)+.5)*.00390625,0.).r;}
float bx(float v,float a,float b,float w){return smoothstep(a-w,a+w,v)-smoothstep(b-w,b+w,v);}
vec3 bump(vec3 n,vec3 v,float h,float k){vec3 a=dFdx(v),b=dFdy(v),r1=cross(b,n),r2=cross(n,a);float dt=dot(a,r1);vec3 q=abs(dt)*n-sign(dt)*(clamp(dFdx(h),-.4,.4)*r1+clamp(dFdy(h),-.4,.4)*r2)*k;float l=length(q);return l>1e-9&&l<1e9?q/l:n;}
