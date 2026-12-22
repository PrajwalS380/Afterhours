#define NEAR .3
#define STEPS 170
#define EXPO .62
void cam(){ro=vec3(-.9,1.62,-9.);ta=vec3(.25,2.75,6.);fov=1.25;far=90.;}
vec3 lc(vec2 g){float h=h2(g+4.);return h<.5?vec3(1.,.50,.13):h<.72?vec3(1.,.24,.34):h<.88?vec3(.16,.78,.72):vec3(1.,.74,.30);}
vec3 lpos(vec2 g){float z=g.y*1.9+(h2(g)-.5)*.5;float x=g.x*1.5+.4*(h2(g+2.)-.5)+(mod(g.y,2.)-.5)*.6;float y=4.15+.075*x*x+.8*(h2(g+3.)-.5)+.35*sin(g.y*1.3);return vec3(x,y,z);}
float lantern(vec3 p,float h){float r=.17+.09*h;vec3 q=p/vec3(1.,h>.5?1.35:.92,1.);float a=atan(q.x,q.z);float d=length(q)-r-.010*cos(a*12.);d=min(d,max(length(p.xz)-.075,abs(abs(p.y)-r*(h>.5?1.33:.92))-.025));d=min(d,max(length(p.xz)-.022-.02*n2(vec2(a*4.,p.y*9.)),abs(p.y+r*1.35+.17)-.15));return d*.85;}
float map(vec3 p,out float m,int q){m=0.;float d=p.y-.02*fbm(p.xz*1.3,4)-.012*smoothstep(.42,.5,abs(fract(p.x*1.6+.5*floor(p.z*2.6))-.5));
 // lanterns
 vec2 g=vec2(floor(p.x/1.5+.5),floor(p.z/1.9+.5));float L=1e9;if(p.y>2.2){for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){vec2 k=g+vec2(i,j);if(abs(k.x)>2.5||k.y<-3.)continue;vec3 c=lpos(k);L=min(L,lantern(p-c,h2(k+6.)));L=min(L,max(length(p.xz-c.xz)-.006,abs(p.y-c.y-1.)-1.));}}else L=2.4-p.y+.35;if(L<d){d=L;m=1.;}
 float sd=sign(p.x),x=abs(p.x);float bz=floor(p.z/3.6),f=p.z-(bz+.5)*3.6;float h=h1(bz*3.+sd*5.);
 // awning: cloth that sags between poles
 float ay=2.62+.30*(x-2.3)*.9+.10*cos(f*1.75)*-1.+.05*sin(x*5.+f*3.)+.25*(h-.5);float aw=max(max(abs(p.y-ay)-.018,2.15-x),max(x-4.7,abs(f)-1.74));aw=min(aw,max(max(abs(x-2.17)-.014,abs(f)-1.74),abs(p.y-ay+.12+.035*cos(f*17.))-.12));if(aw*.7<d){d=aw*.7;m=2.;}
 float po=max(length(vec2(x-2.25,abs(f)-1.7))-.035-.006*n3(p*8.),p.y-2.75);if(po<d){d=po;m=3.;}
 // counter with heaped goods
 float ct=box(vec3(x-3.25,p.y-.42,f),vec3(.62,.40,1.45))-.03+.012*sin(f*34.)*step(x,2.7);if(ct<d){d=ct;m=3.;}
 vec2 b=vec2(floor((f+1.45)/.58),0.);float fx=mod(f+1.45,.58)-.29;if(abs(f)<1.45){vec3 k=vec3(x-3.05,p.y-.86,fx);float bas=max(length(k.xz)-.25-.12*k.y,abs(k.y-.03)-.07);float hp=length(k*vec3(1,1.05,1)-vec3(0,.02,0))-.235+.035*(n3(p*17.)-.5);bas=min(bas,max(hp,-k.y));if(bas*.8<d){d=bas*.8;m=4.;}}
 float wl=5.6+.3*h-x+.05*n3(p*2.);float fy=mod(p.y-3.6,2.7);float wn=max(abs(abs(f)-.85)-.36,abs(fy-1.3)-.62);if(p.y>3.8)wl=max(wl,-max(wn,wl-.3));if(wl<d){d=wl;m=5.;}
 // the crowd
 float pe=1e9;for(int i=0;i<11;i++){float fi=float(i);vec3 k=p-vec3((h1(fi+3.1)-.5)*3.5,0,-3.2+fi*1.55);if(i==0)k=p-vec3(-.15,0,-4.6);if(dot(k,k)>7.){pe=min(pe,length(k)-2.);continue;}float an=i==0?.1:(h1(fi+9.)<.55?0.:PI)+(h1(fi+5.)-.5)*1.3;k.xz=rot(an)*k.xz;pe=min(pe,fig(k/(.93+.12*h1(fi)),.18*(mod(fi,2.)*2.-1.),step(.6,h1(fi+1.)),step(.7,h1(fi+2.)))*.93);}if(pe<d){d=pe;m=6.;}return d*.85;}
vec3 sky(vec3 r){return vec3(.02,.025,.05);}
vec3 lights(vec3 p,vec3 n,vec3 al,int w){vec3 c=vec3(0);float g0=floor(p.z/1.9+.5);for(int j=-w;j<=w;j++)for(int i=-2;i<=2;i++){vec2 k=vec2(i,g0+float(j));if(k.y<-3.)continue;vec3 l=lpos(k)-p;float d2=dot(l,l);c+=lc(k)*(.22+.78*max(dot(n,l/sqrt(d2)),0.))*2.1/(.5+d2);}
 float bz=floor(p.z/3.6);for(int j=-1;j<=1;j++)for(float s=-1.;s<2.;s+=2.){vec3 l=vec3(s*3.2,2.1,(bz+.5+float(j))*3.6)-p;float d2=dot(l,l);c+=vec3(1.,.72,.38)*(.2+.8*max(dot(n,l/sqrt(d2)),0.))*3.6/(.4+d2)*smoothstep(2.6,2.1,p.y);}return c*al;}
vec3 mate(vec3 p,vec3 n,float m,out vec3 em){em=vec3(0);float sd=sign(p.x),x=abs(p.x);float bz=floor(p.z/3.6),f=p.z-(bz+.5)*3.6;float h=h1(bz*3.+sd*5.);
 if(m==1.){vec2 g=vec2(floor(p.x/1.5+.5),floor(p.z/1.9+.5));float b=1e9;vec2 G=g;for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){vec2 k=g+vec2(i,j);float e=length(p-lpos(k));if(e<b){b=e;G=k;}}vec3 q=p-lpos(G);float a=atan(q.x,q.z);if(b<.40&&abs(q.y)<.28)em=lc(G)*(1.1+1.5*exp(-b*0.)*smoothstep(.3,.0,abs(q.y+.03)))*(.72+.28*cos(a*12.))*(.8+.4*step(.12,abs(fract(q.y*14.)-.5)));return vec3(.1);}
 if(m==2.){float st=step(.5,fract(f*1.45));vec3 a=h<.33?vec3(.62,.12,.16):h<.66?vec3(.08,.38,.40):vec3(.70,.36,.08);return mix(vec3(.62,.54,.42),a,st)*(.7+.5*n3(p*3.));}
 if(m==4.){float b=floor((f+1.45)/.58);float k=h1(b+bz*7.+sd*3.);vec3 a=k<.25?vec3(.85,.42,.05):k<.45?vec3(.75,.62,.10):k<.62?vec3(.52,.10,.24):k<.8?vec3(.22,.42,.12):vec3(.80,.74,.62);return p.y<.93?vec3(.22,.14,.08):a*(.65+.6*n3(p*30.));}
 if(m==5.)return mix(vec3(.26,.17,.13),vec3(.13,.20,.22),h)*(.4+.9*fbm(p.zy*.9,5));if(m==6.){float k=floor((p.z+4.)/1.55);float a=h1(k+2.);vec3 q=a<.3?vec3(.30,.07,.11):a<.55?vec3(.05,.19,.20):a<.8?vec3(.34,.20,.06):vec3(.24,.22,.21);return p.y>1.5*1.0?vec3(.05,.035,.03):p.y<.75?q*.25:q*.5;}if(m==3.)return vec3(.18,.11,.07)*(.5+n3(p*vec3(3.,12.,3.)));return vec3(.085,.075,.07)*(.45+fbm(p.xz*2.2,5));}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){vec3 em;vec3 al=mate(p,n,m,em);if(m==1.&&dot(em,vec3(1))>.1)return em;vec3 c=em+lights(p,n,al,2)*ao(p,n,.35)+al*vec3(.03,.04,.07);
 if(m==2.)c+=lights(p,-n,al,1)*.35;if(m==5.&&p.y>3.8){float bz=floor(p.z/3.6),f=p.z-(bz+.5)*3.6,fy=mod(p.y-3.6,2.7);if(max(abs(abs(f)-.85)-.33,abs(fy-1.3)-.58)<0.)c+=vec3(1.,.6,.26)*step(.5,h2(vec2(bz*2.+sign(f),floor((p.y-3.6)/2.7)+sign(p.x)*3.)))*.7*(1.-.6*step(abs(abs(f)-.85),.025));}
 if(m<.5){float w=smoothstep(.40,.55,fbm(p.xz*.9+1.,5));vec3 g=nd(p.xz*8.);vec3 nn=normalize(n+vec3(g.y,0,g.z)*(.05-.042*w));vec3 rf=reflect(r,nn);float mm;float tr=march(p+vec3(0,.02,0),rf,.05,40.,46,mm);vec3 k=vec3(.02);if(tr>0.){vec3 z=p+rf*tr,e2;vec3 zn=nor(z,tr+t);vec3 a2=mate(z,zn,mm,e2);k=e2+lights(z,zn,a2,1);}c+=k*mix(.10,.75,w)*(.22+.78*pow(1.-max(dot(nn,-r),0.),3.));}
 c+=pow(1.-max(dot(n,-r),0.),3.)*vec3(1.,.55,.25)*(m==6.?.6:.02);return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){float T=min(t,26.);vec3 a=vec3(0);float j=h2(gl_FragCoord.xy+3.);for(int i=0;i<14;i++){float d=T*(float(i)+j)/14.;vec3 p=o+r*d;float g0=floor(p.z/1.9+.5);for(int k=-1;k<=1;k++)for(int q=-2;q<=2;q++){vec2 z=vec2(q,g0+float(k));if(z.y<-3.)continue;vec3 l=lpos(z)-p;a+=lc(z)/(.35+dot(l,l)*1.6);}}c+=a*T*.0004*(.6+.8*fbm(r.xy*6.,5));c=mix(c,vec3(.13,.07,.075),1.-exp(-pow(min(t,far)*.017,1.5)));
 // steam from the cooking pots
 float s=0.;for(int i=0;i<4;i++){float z=-2.+float(i)*4.2;float d=(z-o.z)/r.z;if(d>t)break;vec3 p=o+r*d;float sx=i%2==0?-2.7:2.6;float w=.25+.35*max(p.y-1.,0.);s+=exp(-pow((p.x-sx+.3*sin(p.y*2.+float(i)))/w,2.))*smoothstep(1.,1.3,p.y)*smoothstep(4.2,2.,p.y)*fbm(vec2(p.x*2.5,p.y*1.6+float(i)*5.),6)*.8;}return mix(c,vec3(.75,.48,.28),clamp(s*.55,0.,.6));}
