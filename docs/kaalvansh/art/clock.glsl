#define NEAR .3
#define STEPS 190
#define EXPO 1.35
void cam(){ro=vec3(-2.6,2.1,-6.6);ta=vec3(.9,7.6,10.);fov=1.12;far=90.;}
float gear(vec3 p,vec3 c,float r,float nT,float th,float ph){p-=c;float l=length(p.xy),a=atan(p.y,p.x)+ph;float T=.5+.5*smoothstep(-.35,.35,cos(a*nT));float R0=r+r*.055*(T*2.-1.);float d=max(l-R0,abs(p.z)-th);float sp=max(abs(l-r*.52)-r*.27,-(abs(fract(a*6./(2.*PI))-.5)*2.*PI/6.*l-r*.045));d=max(d,-max(sp,abs(p.z)-th*3.));d=min(d,max(abs(l-r*.86)-r*.03,abs(p.z)-th*1.35));d=min(d,max(l-r*.17,abs(p.z)-th*2.));d=min(d,max(l-r*.06,abs(p.z)-th*4.));return d*.8;}
const vec3 FC=vec3(2.6,10.4,13.);
float map(vec3 p,out float m,int q){m=0.;float d=p.y+.02*n3(p*3.);
 float wl=min(19.-p.z,min(p.x+15.,17.-p.x));vec2 u=abs(19.-p.z)<.6?p.xy:p.zy;u.y/=1.1;u.x+=step(1.,mod(u.y,2.))*.9;vec2 b=abs(fract(u/vec2(1.8,1.))-.5);wl+=.09*smoothstep(.44,.5,max(b.x,b.y))-.10*n3(p*1.6)-.05*n3(p*6.);if(wl<d){d=wl;m=1.;}
 float a=gear(p,vec3(-7.6,6.2,10.5),4.4,30.,.32,.1);a=min(a,gear(p,vec3(-3.9,12.6,12.2),3.2,22.,.28,.2));a=min(a,gear(p,vec3(-10.8,13.2,13.),3.6,24.,.3,0.));a=min(a,gear(p,vec3(11.4,6.6,12.),4.,28.,.34,.0));a=min(a,gear(p,vec3(9.4,2.2,8.2),2.1,18.,.24,.1));a=min(a,gear(p,vec3(-3.2,2.4,8.),2.2,18.,.24,.05));a=min(a,gear(p,vec3(12.6,15.4,14.),4.6,32.,.34,.1));if(a<d){d=a;m=2.;}
 vec3 k=p-FC;float l=length(k.xy);float an=atan(k.x,k.y);float R1=max(abs(l-6.1)-.42,abs(k.z)-.5)-.06;R1=min(R1,max(abs(l-4.35)-.10,abs(k.z)-.35));float nu=abs(fract(an/(2.*PI)*12.+.5)-.5)/12.*2.*PI*l;R1=min(R1,max(max(nu-.13,abs(l-5.05)-.55),abs(k.z)-.3));float nn=abs(fract(an/(2.*PI)*60.+.5)-.5)/60.*2.*PI*l;R1=min(R1,max(max(nn-.045,abs(l-5.62)-.09),abs(k.z)-.3));float sp=abs(fract(an/(2.*PI)*6.+.25)-.5)/6.*2.*PI*l;R1=min(R1,max(max(sp-.05,l-4.4),abs(k.z)-.12));if(R1<d){d=R1;m=2.;}
 float ah=(3.+17./60.)/12.*2.*PI,am=17./60.*2.*PI;vec2 h=k.xy*rot(-ah);h=vec2(k.x*cos(ah)-k.y*sin(ah),k.x*sin(ah)+k.y*cos(ah));float H=max(abs(h.x)-.30*(1.-clamp(h.y/3.4,0.,1.)*.8),max(abs(h.y-1.4)-2.,abs(k.z+.55)-.09));h=vec2(k.x*cos(am)-k.y*sin(am),k.x*sin(am)+k.y*cos(am));H=min(H,max(abs(h.x)-.22*(1.-clamp(h.y/5.2,0.,1.)*.8),max(abs(h.y-2.1)-3.1,abs(k.z+.85)-.08)));H=min(H,max(l-.5,abs(k.z+.6)-.5));if(H<d){d=H;m=3.;}
 // chains, pendulum, walkway
 float c=1e9;for(int i=0;i<4;i++){float x=-12.+float(i)*7.7;vec3 z=p-vec3(x,0,6.+float(i));float id=mod(floor(z.y/.36),2.);z.y=mod(z.y,.36)-.18;if(id<.5)z.xz=z.zx;z.y/=1.5;c=min(c,max(tor(z,.115,.035),3.-p.y));}vec3 pe=p-vec3(5.4,22.,6.);pe.xy=rot(.17)*pe.xy;c=min(c,cap(pe,vec3(0),vec3(0,-15.6,0),.09));c=min(c,(length((pe-vec3(0,-16.4,0))*vec3(1,1,3.))-1.2)*.5);if(c<d){d=c;m=2.;}
 float w=box(p-vec3(0,.12,1.),vec3(1.6,.12,9.))-.02;w=min(w,length(vec2(abs(p.x)-1.6,p.y-1.05))-.035);w=max(w,abs(p.z-1.)-9.);w=min(w,max(length(vec2(abs(p.x)-1.6,mod(p.z,1.8)-.9))-.03,max(p.y-1.05,abs(p.z-1.)-9.)));if(w<d){d=w;m=4.;}
 float f=fig(p-vec3(.1,.24,2.2),.05,.0,1.);if(f<d){d=f;m=5.;}return d;}
vec3 sky(vec3 r){return vec3(.02,.03,.05);}
float shaft(vec3 p){vec3 L=normalize(vec3(-.18,.34,1.));float k=(FC.z-p.z)/L.z;vec3 q=p+L*k-FC;float l=length(q.xy);float an=atan(q.x,q.y);float a=smoothstep(5.7,5.4,l);a*=smoothstep(.02,.10,abs(l-4.35)-.05);a*=l<4.3?smoothstep(.03,.12,abs(fract(an/(2.*PI)*6.+.25)-.5)/6.*2.*PI*l):smoothstep(.10,.2,abs(fract(an/(2.*PI)*12.+.5)-.5)/12.*2.*PI*l);return a*step(p.z,FC.z);}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){vec3 L=normalize(vec3(-.18,.34,1.));float sh=shaft(p);float s=1.;if(p.z<FC.z-.8){float mm;for(float i=0.;i<1.;i++)s=sh;}else s=p.z>FC.z+.6?1.:.6;
 vec3 al=m<.5?vec3(.11,.10,.09)*(.4+n3(p*2.)):m==1.?vec3(.12,.105,.095)*(.35+.9*fbm(p.xy*.8+p.z,5)):m==2.?mix(vec3(.62,.38,.15),vec3(.22,.34,.29),smoothstep(.45,.7,fbm(p.xy*1.1+p.z,6))):m==3.?vec3(.08,.10,.2):m==4.?vec3(.09,.06,.04)*(.5+fbm(vec2(p.x*8.,p.z),4)):vec3(.05,.045,.05);
 vec3 c=al*(max(dot(n,L),0.)*s*vec3(.75,.9,1.2)*3.4+vec3(.035,.05,.085)*(.6+.4*n.y)*ao(p,n,.7)*1.4);
 for(int i=0;i<4;i++){vec3 lp=i==0?vec3(-2.1,1.3,-1.):i==1?vec3(2.1,1.3,4.5):i==2?vec3(-6.,3.,8.4):vec3(8.,4.8,9.);vec3 l=lp-p;float d2=dot(l,l);c+=al*vec3(1.,.52,.18)*(.15+.85*max(dot(n,normalize(l)),0.))*(i<2?7.:16.)/(.8+d2);}
 if(m==2.||m==3.){vec3 rf=reflect(r,n);float w=smoothstep(-.1,.9,rf.z)*smoothstep(-.3,.5,rf.y);c+=al*vec3(.7,.9,1.2)*pow(w,3.)*1.4+al*vec3(1.6,.8,.3)*pow(max(dot(rf,normalize(vec3(-.4,-.25,-.7))),0.),3.)*.5;}
 if(m<.5||m==4.){float w=smoothstep(.42,.6,fbm(p.xz*.7,5));vec3 rf=reflect(r,normalize(n+vec3(nd(p.xz*4.).y,0,nd(p.xz*4.).z)*.03));vec3 h=p+rf*((FC.z-p.z)/max(rf.z,.05));float li=smoothstep(5.8,5.,length(h.xy-FC.xy));c+=w*vec3(.4,.55,.8)*li*.5;}
 c+=pow(1.-max(dot(n,-r),0.),3.)*vec3(.35,.48,.7)*(m==5.?1.:.05);return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){ // moonlit glass of the great dial
 float k=(FC.z+.05-o.z)/r.z;vec3 q=o+r*k;float l=length(q.xy-FC.xy);if(l<5.8&&t>k-.4&&t>k){vec3 g=vec3(.75,.88,1.05)*(.42+.5*fbm(q.xy*.6+3.,6))*(1.15-.12*l*.5);g*=1.-.5*smoothstep(.45,.6,fbm(q.xy*2.+9.,5));c=g;}
 float a=0.;float T=min(t,40.);float j=h2(gl_FragCoord.xy);for(int i=0;i<36;i++){float d=T*(float(i)+j)/36.;vec3 p=o+r*d;a+=shaft(p)*(.5+.9*n3(p*.45))*smoothstep(-12.,10.,p.z);}c+=vec3(.42,.55,.78)*a*T*.0009;
 for(int i=0;i<2;i++){vec3 lp=i==0?vec3(-2.1,1.3,-1.):vec3(2.1,1.3,4.5);vec3 l=lp-o;float kk=dot(l,r);if(kk<t+.4){float d=length(l-r*kk);c+=vec3(1.,.52,.18)*(.006/(d*d+.004)*.6+.03/(d+.1)*.5);}}
 for(int i=0;i<3;i++){vec2 u=r.xy/r.z*(24.+float(i)*19.)+float(i)*9.;c+=vec3(.6,.65,.8)*step(.94,h2(floor(u)))*smoothstep(.08,.0,length(fract(u)-.5-(vec2(h2(floor(u)+1.),h2(floor(u)+2.))-.5)*.7))*.4*smoothstep(-.2,.5,r.y);}return c;}
