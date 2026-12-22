#define NEAR .2
#define STEPS 170
#define EXPO 1.5
vec3 P[26];float A[26];vec3 TL;
void cam(){ro=vec3(.5,1.75,-6.);ta=vec3(-.2,1.75,8.);fov=1.45;far=70.;for(int i=0;i<26;i++){float f=float(i);float z=1.1+f*.8;float x=(h1(f+1.)-.5)*9.;if(abs(x)<1.5)x=sign(x+.01)*(1.5+h1(f)*1.6);P[i]=vec3(x,0,z);A[i]=PI+(h1(f+5.)-.5)*2.2;}TL=vec3(.42,1.32,-.55);}
float G(vec2 p){return .16*fbm(p*.9,5)-.05;}
float cave(vec3 p){float w=6.6+1.6*sin(p.z*.3)+1.2*sin(p.z*.13+1.);vec2 q=vec2(p.x/w,(p.y-1.)/6.4);float d=(1.-length(q))*5.4;d-=2.2*(n3(p*.32)-.5)+1.1*(n3(p*.8+4.)-.5)+.5*(n3(p*2.)-.5)+.2*(n3(p*5.)-.5);
 vec2 c=floor(p.xz/1.7),f=(fract(p.xz/1.7)-.5)*1.7-(vec2(h2(c),h2(c+3.))-.5)*.8;float L=2.6*h2(c+9.)*step(.35,h2(c+5.));float y=5.4-p.y;float r=.30*clamp(1.-y/(L+.01),0.,1.);float s=max(length(f)-r-.05*n3(p*4.),y-L);return min(d,max(s,-.5)*.7);}
float map(vec3 p,out float m,int q){m=1.;float d=min(p.y-G(p.xz),cave(p))*.62;float b=1e9;
 for(int i=0;i<26;i++){vec3 k=p-P[i];if(dot(k,k)>9.){b=min(b,length(k)-2.2);continue;}k.xz=rot(A[i])*k.xz;float s=1.+.10*(h1(float(i)+8.)-.5);b=min(b,fig(k/s,.10*(h1(float(i))-.5)*4.,step(.6,h1(float(i)+3.)),0.));}
 b-=.012*n3(p*14.);if(b<d){d=b*.9;m=2.;}
 vec3 k=p-vec3(0.05,0,-1.1);float me=fig(k,.2,1.,1.);if(me<d){d=me;m=3.;}
 float t=length(p-TL)-.055;if(t<d){d=t;m=4.;}return d;}
vec3 sky(vec3 r){return vec3(.05,.12,.2);}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){if(m>3.5)return vec3(9.,5.,2.);vec3 al=m<1.5?vec3(.13,.115,.105)*(.5+n3(p*3.)):m<2.5?mix(vec3(.24,.25,.26),vec3(.36,.38,.40),n3(p*9.)):vec3(.07,.05,.04);
 vec3 l=TL-p;float d2=dot(l,l);vec3 L=l/sqrt(d2);float s=1.;{float tt=.05,mm;for(int i=0;i<34;i++){float d=map(p+L*tt,mm,0);if(mm==4.||tt*tt>d2*.92)break;if(mm!=3.||m!=3.)s=min(s,10.*max(d,0.)/tt);tt+=max(d,.03);if(s<.01)break;}}
 vec3 c=al*vec3(1.,.55,.22)*max(dot(n,L),0.)*s*16./(.6+d2);
 vec3 B=vec3(0,3.4,31.)-p;float bd=dot(B,B);c+=al*vec3(.25,.55,1.)*max(dot(n,normalize(B)),0.)*170./(20.+bd)*1.5;
 c+=al*vec3(.03,.05,.085)*ao(p,n,.6)*1.5;float fr=pow(1.-max(dot(n,-r),0.),3.);c+=vec3(.16,.36,.65)*fr*(m>1.5?.5:.06)*smoothstep(-2.,14.,p.z);
 if(m==2.&&p.y>1.55)c+=0.;if(m<1.5&&n.y>.6){vec3 rf=reflect(r,normalize(n+vec3(nd(p.xz*3.).y,0,nd(p.xz*3.).z)*.05));float w=smoothstep(.40,.55,fbm(p.xz*.8,4));c+=w*vec3(.3,.6,1.)*pow(max(dot(rf,normalize(B)),0.),14.)*.7;}return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){float f=1.-exp(-t*.035);c=mix(c,vec3(.045,.11,.19),f*.75);float g=pow(max(dot(r,normalize(vec3(0,3.4,31.)-o)),0.),26.);c+=vec3(.12,.3,.5)*g*smoothstep(9.,30.,t)*(.6+.8*fbm(r.xy*9.,5));
 vec3 l=TL-o;float k=dot(l,r);if(k<t+.4){float d=length(l-r*k);c+=vec3(1.,.5,.18)*(.03/(d*d+.03)*.35+.03/(d+.12));}
 for(int i=0;i<3;i++){vec2 u=r.xy/r.z*(22.+float(i)*17.)+float(i)*9.;vec2 g2=floor(u);float h=h2(g2);c+=vec3(.6,.6,.65)*step(.95,h)*smoothstep(.10,.0,length(fract(u)-.5-(vec2(h2(g2+1.),h2(g2+2.))-.5)*.6))*.35;}return c;}
