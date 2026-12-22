#define NEAR .02
#define STEPS 150
#define EXPO 1.2
void cam(){ro=vec3(-.75,-1.0,2.55);ta=vec3(.02,.10,0.);fov=2.0;far=12.;}
float thr(float d,float w){return sqrt(max(w*w-d*d,0.));}
float gr(vec2 p,vec2 c,float r,float nT,float ph,out float e){p-=c;float l=length(p),a=atan(p.y,p.x)+ph;float R0=r+r*.075*(2.*smoothstep(-.35,.35,cos(a*nT))-1.);float d=l-R0;float sp=max(abs(l-r*.54)-r*.25,-(abs(fract(a*6./(2.*PI))-.5)*2.*PI/6.*l-r*.05));d=max(d,-sp);d=max(d,-(l-r*.09));e=abs(l-r*.86);return d;}
float gold(vec2 p,out float gi){gi=0.;float h=0.,e,d;vec2 P=vec2(abs(p.x),p.y);
 d=gr(p,vec2(.62,.30),.42,26.,.1,e);h=max(h,.05*smoothstep(.0,-.02,d)+.012*smoothstep(.012,.0,e)*step(d,0.));d=gr(p,vec2(1.13,-.12),.25,18.,.07,e);h=max(h,.035*smoothstep(0.,-.02,d));d=gr(p,vec2(.52,-.36),.24,18.,.2,e);h=max(h,.04*smoothstep(0.,-.02,d));d=gr(p,vec2(1.12,.62),.21,16.,0.,e);h=max(h,.03*smoothstep(0.,-.02,d));d=gr(p,vec2(-.66,.34),.26,18.,.3,e);h=max(h,.035*smoothstep(0.,-.02,d));d=gr(p,vec2(-.98,-.10),.33,22.,.1,e);h=max(h,.045*smoothstep(0.,-.02,d)); if(h>0.)gi=1.;
 // vines of gold thread along the opening
 float v=1e9;for(int i=0;i<3;i++){float fi=float(i);float x=.17+.055*fi+.045*sin(P.y*(7.+fi*2.)+fi*2.);v=min(v,abs(P.x-x));}float th=thr(v,.012);vec2 q=vec2(P.x-.225,mod(p.y,.22)-.11);float lf=1e9;for(int i=0;i<5;i++){float a=-1.2+float(i)*.6;vec2 k=q-vec2(cos(a),sin(a))*.045;k*=rot(a);lf=min(lf,length(k*vec2(.55,1.6))-.022);}th=max(th,.018*smoothstep(.003,-.012,lf));
 float swirl=1e9;for(int i=0;i<4;i++){float fi=float(i);vec2 c=vec2(i<2?.40:-.42,-.86+1.62*mod(fi,2.));vec2 k=p-c;float a=atan(k.y,k.x),l=length(k);swirl=min(swirl,abs(fract((log(l+.02)*1.5-a/(2.*PI)))-.5)*l*.62+step(.27,l)*.1);}th=max(th,thr(swirl,.010)*1.1);if(th>h){h=th;gi=2.;}return h;}
float cloth(vec2 p){return .10*sin(p.x*1.4+.6)+.06*sin(p.x*3.1+p.y*1.1)+.045*sin(p.y*2.3-p.x*1.7)-.30*p.x*p.x*.35;}
float map(vec3 p,out float m,int q){float gi;float g=gold(p.xy,gi);float base=cloth(p.xy);float x=abs(p.x);float pl=.05*smoothstep(.115,.095,x)+.018*smoothstep(.014,.0,abs(x-.108));base+=pl;m=gi>0.?2.+gi:0.;float d=p.z-base-g;if(q==1&&gi==0.)d-=.0016*n2(p.xy*230.);if(q==1&&gi==2.)d-=.0035*sin((p.x+p.y)*420.);if(q==1&&gi==1.)d-=.002*sin(length(p.xy-vec2(.62,.30))*300.)*0.;
 vec3 b=p;b.y=mod(p.y+.2,.42)-.21;b.z-=cloth(vec2(0.,p.y))+.085;float bt=length(b*vec3(1,1,1.7))-.062;bt=min(bt,tor(b,.062,.012));if(bt*.7<d){d=bt*.7;m=5.;}return d*.62;}
vec3 env(vec3 r){vec3 c=mix(vec3(.015,.02,.03),vec3(.05,.07,.12),r.y*.5+.5);c+=vec3(3.4,2.1,1.)*smoothstep(.80,.97,dot(r,normalize(vec3(-.6,.65,.5))));c+=vec3(.25,.75,1.3)*smoothstep(.75,.97,dot(r,normalize(vec3(.85,.1,.45))));c+=vec3(1.2,.55,.2)*.5*smoothstep(.12,.0,abs(r.y+.35));return c;}
vec3 sky(vec3 r){return env(r)*.2;}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){vec3 L=normalize(vec3(-.6,.65,.75)),B=normalize(vec3(.85,.1,.4));float s=shad(p,L,.01,16.),A=ao(p,n,.06);float ri=pow(1.-max(dot(n,-r),0.),2.2);
 if(m<.5){vec3 base=vec3(.012,.042,.052);float gr=.7+.6*n2(p.xy*160.);vec3 c=base*(max(dot(n,L),0.)*s*vec3(3.,2.2,1.5)+.35*A)*gr;c+=ri*(vec3(.05,.20,.24)*1.5+vec3(.30,.18,.08)*max(dot(n,L),0.)*s)*gr*A;c+=max(dot(n,B),0.)*vec3(.004,.05,.08)*A;return c;}
 vec3 rf=reflect(r,n);if(m>4.5){vec3 g=mix(vec3(.05,.35,.38),vec3(1.,.62,.22),smoothstep(.040,.052,length(vec2(p.x,mod(p.y+.2,.42)-.21))));return g*env(rf)*1.1+g*max(dot(n,L),0.)*s*.5+env(rf)*.2*pow(1.-max(dot(n,-r),0.),4.);}
 vec3 g=m>3.5?vec3(1.,.66,.26):vec3(1.,.60,.21);vec3 c=g*env(rf)*(.55+.5*A)+g*max(dot(n,L),0.)*s*vec3(1.1,.85,.6)*.9;return c*mix(.55,1.,A)+g*.012;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){return c;}
