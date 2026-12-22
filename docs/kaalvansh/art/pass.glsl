#define NEAR .3
#define STEPS 230
#define EXPO 1.3
float path(float z){return 9.*sin(z*.045)+.10*z;}
float T0(vec2 p,int o){float x=p.x-path(p.y);float w=smoothstep(2.2,30.,abs(x));float big=smoothstep(40.,420.,abs(x)+max(p.y-150.,0.)*.8);
 float h=p.y*.11+ w*(x<0.?-26.:22.)*(.7+.6*fbm(p*.03,4))+big*(rid(p*.0033+2.,min(o,8))*430.+ (ero(p*.006,o)-.5)*170.-60.);
 h+=(1.-.75*(1.-w))*(ero(p*.05,o)-.5)*3.;h-=.35*exp(-x*x*.9);h+=.05*fbm(p*2.,3);return h;}
vec3 FP[9];
float zf(int i){return 1.5+float(i)*3.7+1.2*h1(float(i)+2.);}
void cam(){for(int i=0;i<9;i++){float z=zf(i),x=path(z)+.5*(h1(float(i))-.5);FP[i]=vec3(x,T0(vec2(x,z),7)-.03,z);}ro=vec3(path(-9.)+3.4,4.6,-9.);ro.y=T0(vec2(path(-9.),-9.),6)+4.4;ta=vec3(path(26.)-1.,T0(vec2(path(26.),26.),6)+5.5,26.);fov=1.5;far=2200.;}
float people(vec3 p){float d=1e9;for(int i=0;i<9;i++){vec3 q=p-FP[i];if(dot(q,q)>16.){d=min(d,length(q)-3.);continue;}q.yz=rot(-.13)*q.yz;d=min(d,fig(q/1.05,(mod(float(i),2.)<1.?.22:-.2),1.,mod(float(i),3.)<2.?1.:0.)*1.0);
  d=min(d,length(q-vec3(.38,1.02,.47))-.07);}return d;}
float map(vec3 p,out float m,int q){m=1.;float d=(p.y-T0(p.xz,q==1?12:7))*.45;float f=people(p)*.9;if(f<d){d=f;m=2.;}return d;}
vec3 MO=normalize(vec3(.62,.50,.55));
vec3 sky(vec3 r){vec3 c=mix(vec3(.075,.12,.19),vec3(.01,.018,.045),pow(max(r.y,0.),.45));float md=max(dot(r,MO),0.);c+=vec3(.55,.68,.9)*(.12*pow(md,9.)+.5*pow(md,300.));c+=stars(r)*.7;float mw=exp(-pow(dot(r,normalize(vec3(.7,-.5,.35)))*3.2,2.));c+=vec3(.10,.11,.17)*mw*pow(fbm(r.xy*7.+3.,7),2.)*2.2;c=mix(c,vec3(.10,.14,.2),clouds(r,1.,.55)*.55);return c;}
vec3 lan(int i){return FP[i]+vec3(.38,1.05,.47);}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){float s=shad(p,MO,.3,12.);float D=max(dot(n,MO),0.)*s;vec3 al;
 if(m<1.5){float sn=smoothstep(.42,.66,n.y+.25*(fbm(p.xz*.12,5)-.5));al=mix(vec3(.06,.058,.06)*(.6+fbm(p.xz*.4+p.y*.3,5)),vec3(.78,.84,.93),sn);if(sn>.5&&t<90.)n=normalize(n+.09*vec3(nd(p.xz*6.).y,0,nd(p.xz*6.).z)+.05*vec3(nd(p.xz*25.).y,0,0));}
 else al=mix(vec3(.05,.045,.05),vec3(.16,.07,.035),h1(floor(p.z/4.6)));
 vec3 c=al*(D*vec3(.55,.70,1.)*1.7+vec3(.05,.085,.15)*(.5+.5*n.y)*ao(p,n,1.5));
 for(int i=0;i<9;i++){vec3 l=lan(i)-p;float d2=dot(l,l);if(d2>260.)continue;c+=al*vec3(1.,.50,.17)*(.25+.75*max(dot(n,normalize(l)),0.))*3.4/(.35+d2);if(m>1.5&&d2<.014)return vec3(6.,3.2,1.2);}
 return c+pow(1.-max(dot(n,-r),0.),4.)*vec3(.05,.08,.13)*(m>1.5?2.:.3);}
vec3 post(vec3 o,vec3 r,float t,vec3 c){vec3 fc=vec3(.085,.125,.19)*(1.+1.2*pow(max(dot(r,MO),0.),6.));c=mix(c,fc,t<far?1.-exp(-pow(t*.0011,1.2)):0.);
 for(int i=0;i<9;i++){vec3 l=lan(i)-o;float k=dot(l,r);if(k<t+.3&&k>0.){float d=length(l-r*k);c+=vec3(1.,.50,.17)*(.012/(d*d+.012)*.5+.05/(d+.25)*.16);}}
 for(int i=0;i<5;i++){float d=1.5*pow(1.9,float(i));if(d>t)break;vec2 u=vec2(r.x/r.z,r.y/r.z)*rot(.5)*vec2(26.,42.)+float(i)*17.;vec2 g=floor(u),f=fract(u)-.5;float h=h2(g);f-=(vec2(h2(g+1.),h2(g+2.))-.5)*.7;c+=vec3(.55,.65,.8)*step(.87,h)*smoothstep(.13-.018*float(i),.0,length(f*vec2(.55,1.)))*.42;}
 float a=.35*smoothstep(.45,.85,fbm(vec2(r.x/r.z*3.-r.y*2.,r.y/r.z*9.),6))*smoothstep(.2,-.12,r.y);return mix(c,vec3(.20,.27,.37),a*smoothstep(2.,60.,t));}
