#version 300 es
precision highp float; precision highp int;
uniform vec2 R; uniform float SEED; out vec4 O;
#define PI 3.14159265
float h1(float n){return fract(sin(n*12.9898)*43758.5453);}
float h2(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
vec3 nd(vec2 x){vec2 i=floor(x),f=fract(x),u=f*f*f*(f*(f*6.-15.)+10.),du=30.*f*f*(f*(f-2.)+1.);
 float a=h2(i),b=h2(i+vec2(1,0)),c=h2(i+vec2(0,1)),d=h2(i+1.);
 return vec3(a+(b-a)*u.x+(c-a)*u.y+(a-b-c+d)*u.x*u.y,du*(vec2(b-a,c-a)+(a-b-c+d)*u.yx));}
float n2(vec2 x){return nd(x).x;}
const mat2 M=mat2(.8,-.6,.6,.8);
float fbm(vec2 p,int o){float a=0.,b=.5;for(int i=0;i<o;i++){a+=b*n2(p);p=M*p*2.02;b*=.5;}return a;}
float ero(vec2 p,int o){float a=0.,b=1.;vec2 d=vec2(0);for(int i=0;i<o;i++){vec3 n=nd(p);d+=n.yz;a+=b*n.x/(1.+dot(d,d));b*=.5;p=M*p*2.;}return a;}
float rid(vec2 p,int o){float a=0.,b=.5,w=1.;for(int i=0;i<o;i++){float n=1.-abs(2.*n2(p)-1.);n*=n;a+=b*n*w;w=clamp(n*1.6,0.,1.);p=M*p*2.1;b*=.5;}return a;}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);float z=i.z*37.;vec2 q=i.xy+vec2(z,z*1.7);
 float a=mix(mix(h2(q),h2(q+vec2(1,0)),f.x),mix(h2(q+vec2(0,1)),h2(q+1.),f.x),f.y);z=37.;q+=vec2(z,z*1.7);
 float b=mix(mix(h2(q),h2(q+vec2(1,0)),f.x),mix(h2(q+vec2(0,1)),h2(q+1.),f.x),f.y);return mix(a,b,f.z);}
float smin(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
float cap(vec3 p,vec3 a,vec3 b,float r){vec3 q=p-a,c=b-a;return length(q-c*clamp(dot(q,c)/dot(c,c),0.,1.))-r;}
float cone(vec3 p,float r1,float r2,float h){vec2 q=vec2(length(p.xz),p.y);float b=(r1-r2)/h,a=sqrt(1.-b*b),k=dot(q,vec2(-b,a));if(k<0.)return length(q)-r1;if(k>a*h)return length(q-vec2(0,h))-r2;return dot(q,vec2(a,b))-r1;}
float box(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float tor(vec3 p,float r,float t){return length(vec2(length(p.xy)-r,p.z))-t;}
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
// a person: feet at 0, facing +z, step = stride
float fig(vec3 p,float st,float arm,float pack){
 float d=cone(p-vec3(0,.78,0),.235,.16,.58);                      // coat
 d=smin(d,cone(p-vec3(0,.60,0),.25,.17,.4),.12);
 d=smin(d,cap(p,vec3(-.2,1.36,0),vec3(.2,1.36,0),.085),.12);
 d=smin(d,length((p-vec3(0,1.66,.02))*vec3(1.1,.92,1.))-.115,.06);
 d=min(d,length((p-vec3(0,1.70,-.02))*vec3(1.,1.,.95))-.125);
 d=smin(d,cap(p,vec3(-.1,.75,0),vec3(-.12,.06,st),.075),.06);
 d=smin(d,cap(p,vec3(.1,.75,0),vec3(.12,.06,-st),.075),.06);
 d=smin(d,cap(p,vec3(-.24,1.34,0),vec3(-.33,.85,.05+st*.6),.058),.05);
 d=smin(d,cap(p,vec3(.24,1.34,0),mix(vec3(.33,.85,.05),vec3(.36,1.12,.42),arm),.058),.05);
 if(pack>0.)d=smin(d,box(p-vec3(0,1.15,-.27),vec3(.15,.23,.07))-.06,.04);
 return d;}
float stars(vec3 r){vec2 p=vec2(atan(r.x,r.z),asin(clamp(r.y,-1.,1.)))*190.;vec2 i=floor(p),f=fract(p)-.5;float h=h2(i);vec2 o=(vec2(h2(i+7.),h2(i+9.))-.5)*.6;return h>.955?exp(-dot(f-o,f-o)*60.)*(h-.955)*30.:0.;}
float clouds(vec3 r,float s,float c){if(r.y<.01)return 0.;vec2 p=r.xz/(r.y+.12)*s;return smoothstep(c,c+.45,fbm(p+fbm(p*1.7,4)*1.1,7));}

struct S{vec3 col,n;float rough,em;};
vec3 ro,ta,sunD,sunC,fogC;float fov=1.6,fogD=.002,far=2500.;
// ---- city block field, returns distance; g = cell
float city(vec3 p,float cs,float hmax,out vec2 g){g=floor(p.xz/cs);vec2 f=(fract(p.xz/cs)-.5)*cs;float h=h2(g+3.7);float H=hmax*(.18+h*h*.9);
 float tw=cs*(.30+.09*h2(g+1.));vec3 q=vec3(f.x,p.y,f.y);float d;
 float kind=h2(g+8.);
 if(kind<.3)d=max(length(q.xz)-tw*.95,abs(p.y)-H);
 else {q.xz=rot(floor(kind*4.)*.12)*q.xz;d=box(q-vec3(0,H*.3,0),vec3(tw,H*.3,tw*.9));d=min(d,box(q-vec3(0,H*.5,0),vec3(tw*.78,H*.5,tw*.68)));d=min(d,box(q-vec3(0,H*.56,0),vec3(tw*.4,H*.56,tw*.3)));}
 d=min(d,cap(q,vec3(0,H,0),vec3(0,H*1.22,0),cs*.006));
 float e=cs*.5-max(abs(f.x),abs(f.y));return min(d,e+cs*.09);}
vec3 windows(vec3 p,vec3 n,float s,float lit){vec2 u=abs(n.x)>abs(n.z)?p.zy:p.xy;u/=vec2(s,s*1.25);vec2 i=floor(u),f=fract(u);float h=h2(i+floor(p.xz/40.)*13.);
 float w=step(.2,f.x)*step(f.x,.8)*step(.3,f.y)*step(f.y,.82);vec3 c=mix(vec3(1.,.62,.28),vec3(.65,.85,1.),step(.72,h2(i+5.)));return abs(n.y)>.5?vec3(0):c*w*step(1.-lit,h)*(.4+h2(i+2.));}
float map(vec3 p,out float m,int q);
vec3 nor(vec3 p,float t){float e=max(.0008,t*.0009);vec2 k=vec2(1,-1);float m;return normalize(k.xyy*map(p+k.xyy*e,m,1)+k.yyx*map(p+k.yyx*e,m,1)+k.yxy*map(p+k.yxy*e,m,1)+k.xxx*map(p+k.xxx*e,m,1));}
float march(vec3 o,vec3 r,float t0,float t1,int N,out float m){float t=t0;for(int i=0;i<N;i++){float d=map(o+r*t,m,0);if(abs(d)<.0006*t+.0002)return t;t+=d;if(t>t1)break;}return t>t1?-1.:t;}
float shad(vec3 p,vec3 l,float t0,float k){float s=1.,t=t0,m;for(int i=0;i<44;i++){float d=map(p+l*t,m,0);s=min(s,k*d/t);t+=clamp(d,t0,far*.03);if(s<.004||t>far*.4)break;}return clamp(s,0.,1.);}
float ao(vec3 p,vec3 n,float s){float a=0.,m,w=1.;for(int i=1;i<6;i++){float h=s*float(i)/5.;a+=(h-map(p+n*h,m,0))*w;w*=.7;}return clamp(1.-a*1.1/s,0.,1.);}
#include SCENE
vec3 scene(vec3 o,vec3 r,int depth){float m;float t=march(o,r,NEAR,far,STEPS,m);vec3 c;if(t<0.){c=sky(r);return post(o,r,far,c);}
 vec3 p=o+r*t,n=nor(p,t);c=shade(p,n,r,t,m);return post(o,r,t,c);}
vec3 aces(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
void main(){vec3 tot=vec3(0);
 for(int s=0;s<AA;s++){vec2 j=vec2(fract(float(s)*.618+.25),fract(float(s)*.5+.25))-.5;vec2 u=(2.*(gl_FragCoord.xy+j)-R)/R.y;cam();
 vec3 f=normalize(ta-ro),x=normalize(cross(f,vec3(0,1,0))),y=cross(x,f);vec3 r=normalize(u.x*x+u.y*y+fov*f);
 vec3 c=max(scene(ro,r,0),0.);tot+=c;}
 tot/=float(AA);vec2 q=gl_FragCoord.xy/R;tot*=.35+.65*pow(20.*q.x*q.y*(1.-q.x)*(1.-q.y),.18);
 tot=aces(tot*EXPO);tot=pow(tot,vec3(1./2.2));tot+=(h2(gl_FragCoord.xy+SEED)-.5)*.022;O=vec4(tot,1);}
