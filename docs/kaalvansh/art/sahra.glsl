#define NEAR .5
#define STEPS 230
#define EXPO 1.0
float D0(vec2 p,int o){float w=p.x*.012+p.y*.007+.9*fbm(p*.006,3);float a=abs(fract(w)-.62);float s=fract(w);float du=s<.7?s/.7:(1.-s)/.3;du=smoothstep(0.,1.,du);float h=du*15.*(.5+fbm(p*.004+5.,3));w=p.x*.03-p.y*.02+fbm(p*.02,3);s=fract(w);h+=(s<.7?s/.7:(1.-s)/.3)*2.2;h*=smoothstep(10.,90.,length(p-vec2(-4.,26.)));if(o>8)h+=.035*sin(p.x*3.+p.y*1.4+6.*fbm(p*.25,3));return h;}
void cam(){ro=vec3(5.,2.7,3.5);ta=vec3(-6.,6.5,60.);fov=1.3;far=1800.;}
float dome(vec3 p,float r){return length(p*vec3(1,1.12,1))-r;}
float palace(vec3 p){vec3 q=p;q.x=abs(q.x);float d=box(q-vec3(0,4,0),vec3(26,13,10));d=min(d,box(q-vec3(0,18,0),vec3(11,6,9)));d=min(d,dome(p-vec3(0,25,0),9.5));d=min(d,max(length(p.xz)-9.6,abs(p.y-23.)-2.));d=min(d,dome(q-vec3(20,18,0),4.8));vec3 wt=q-vec3(33,0,-5);float tH=p.x>0.?34.:24.;float W=max(max(abs(wt.x),abs(wt.z))-4.+.03*wt.y,wt.y-tH-3.*n3(p*.4));W=max(W,-max(abs(abs(wt.x)-1.4)-.8,abs(wt.y-tH+6.)-3.6));d=min(d,W);
 vec3 a=q;a.x=mod(q.x,5.2)-2.6;if(q.x>26.)a.x=q.x-23.4;float ar=min(max(abs(a.x)-1.45,a.y-9.),length(vec2(a.x,a.y-9.))-1.45);ar=max(ar,abs(p.z+10.)-1.8);ar=max(ar,-(p.y-1.));d=max(d,-ar);float e=length(vec2(p.x,p.y-16.))-4.;e=max(min(e,max(abs(p.x)-4.,p.y-16.)),abs(p.z+9.)-1.6);d=max(d,-e);
 // broken corner
 d=max(d,-(length(p-vec3(-27,20,-6))-9.-2.5*n3(p*.5)));return d;}
float shel(vec3 p){vec3 q=p;q.xz=rot(-.5)*q.xz;float w=length(vec2(max(abs(length(q.xz)-3.1)-.32,0.),max(q.y-1.05-.16*n3(q*3.),0.)))-.10-.10*n3(q*2.6);w=max(w,-(cap(q,vec3(0,.7,-2.),vec3(0,.7,-5.),1.1)));vec3 t=q-vec3(0,2.05,.9);t.yz=rot(.28)*t.yz;float c=box(t,vec3(2.9,.03,2.4))-.02;c+=.10*sin(t.x*1.6)*cos(t.z*1.3);float po=min(cap(q,vec3(-2.3,0,-1.4),vec3(-2.3,2.7,-1.4),.05),cap(q,vec3(2.3,0,-1.4),vec3(2.3,2.7,-1.4),.05));return min(min(w,c*.7),po);}
vec3 F=vec3(1.2,.35,14.);
float map(vec3 p,out float m,int q){m=1.;float d=(p.y-D0(p.xz,q==1?12:5))*.62;vec3 k=p-vec3(-34,2,150);k.xz=rot(.32)*k.xz;float b=palace(k)*.8;if(b<d){d=b;m=2.;}b=shel(p-vec3(-4.5,0,19.))*.75;if(b<d){d=b;m=3.;}
 b=fig(p-vec3(-.55,-.02,13.2),.0,1.,0.);vec3 z=p-vec3(2.9,-.02,14.6);z.xz=rot(1.7)*z.xz;b=min(b,fig(z,.05,.0,1.));if(b<d){d=b;m=4.;}
 b=1e9;for(int i=0;i<5;i++){float a=float(i)*1.256;b=min(b,cap(p-F+vec3(0,.28,0),vec3(cos(a)*.5,0,sin(a)*.5),vec3(0,.3,0),.05));}if(b<d){d=b;m=5.;}return d;}
vec3 MO=normalize(vec3(-.55,.42,.35));
vec3 sky(vec3 r){vec3 c=mix(vec3(.17,.15,.17),vec3(.012,.018,.045),pow(max(r.y,0.),.42));c+=vec3(.40,.22,.10)*exp(-abs(r.y)*9.)*.5;c+=stars(r)*1.1;float a=dot(r,normalize(vec3(.55,-.62,.55)));c+=vec3(.16,.15,.20)*exp(-a*a*14.)*pow(fbm(r.xy*6.+1.,7),2.)*3.;float md=max(dot(r,MO),0.);c+=vec3(.8,.8,.75)*.35*pow(md,120.);
 float s=smoothstep(.17+.10*fbm(vec2(r.x/r.z*5.,2.),5),.02,r.y)*smoothstep(-.05,.55,r.x/r.z);c=mix(c,vec3(.24,.155,.095)*(.6+.8*fbm(r.xy/r.z*vec2(7.,13.),7)),s*.92);return c;}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){if(m==5.)return vec3(1.6,.5,.1)*(1.+n3(p*20.));float s=shad(p,MO,.3,10.);vec3 al=m<1.5?vec3(.42,.29,.18)*(.85+.3*fbm(p.xz*2.,4)):m<2.5?vec3(.36,.27,.19)*(.55+.7*fbm(p.xy*.35+p.z*.2,6)):m<3.5?vec3(.26,.19,.14)*(.6+.6*n3(p*4.)):vec3(.08,.06,.06);
 vec3 c=al*(max(dot(n,MO),0.)*s*vec3(.72,.78,1.)*1.35+vec3(.06,.075,.13)*(.5+.5*n.y)*ao(p,n,1.));vec3 l=F+vec3(0,.5,0)-p;float d2=dot(l,l);if(d2<2500.){c+=al*vec3(1.,.45,.13)*(.2+.8*max(dot(n,normalize(l)),0.))*30./(1.+d2)*mix(shad(p,normalize(l),.15,5.),1.,.25);}
 if(m==2.){vec3 k=p-vec3(-34,2,150);k.xz=rot(.32)*k.xz;c+=al*vec3(1.,.5,.16)*smoothstep(14.,0.,length(k-vec3(2,14,-7)))*2.6;}return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){vec3 fc=vec3(.18,.14,.13);c=mix(c,fc,t<far?1.-exp(-pow(t*.0017,1.2)):0.);vec3 q=F+vec3(0,.35,0);float k=dot(q-o,r);if(k<t+1.2){vec3 e=o+r*k-q;float fl=exp(-dot(e.xz,e.xz)*14./(1.05-min(e.y,1.)))*smoothstep(1.,.05,e.y+.35*fbm(vec2(e.x*6.,e.y*4.),4))*smoothstep(-.35,-.05,e.y);c+=vec3(4.,1.7,.4)*fl;float d=length(e);c+=vec3(1.,.45,.13)*(.25/(d*d+1.6)*.5);
  vec2 u=vec2(e.x*3.,e.y*2.2-1.);vec2 g=floor(u);c+=vec3(3.,1.2,.3)*step(.86,h2(g))*smoothstep(.09,.0,length(fract(u)-.5-(vec2(h2(g+1.),h2(g+3.))-.5)*.7))*smoothstep(4.5,.5,e.y)*step(0.,e.y)*step(abs(e.x),.4+e.y*.5);}return c;}
