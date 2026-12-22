#define NEAR .02
#define STEPS 160
#define EXPO .95
void cam(){ro=vec3(-1.3,3.3,2.5);ta=vec3(-.35,.05,.05);fov=2.1;far=30.;}
float hand(vec3 p,float a,float L,float w,float y){p.xz=rot(a)*p.xz;float z=-p.z;float W=w*(1.-.75*clamp(z/L,0.,1.))+.03*smoothstep(.06,.0,abs(z-L*.62));return max(box(p-vec3(0,y,-L*.45),vec3(W,.008,L*.55)),-1.)-.003;}
float gear(vec3 p,vec2 c,float r,float nT,float y){p.xz-=c;float a=atan(p.z,p.x),l=length(p.xz);float R0=r+.018*smoothstep(-.3,.3,cos(a*nT));float d=max(l-R0,abs(p.y-y)-.012);
 float sp=max(max(abs(l-r*.55)-r*.24,-( abs(fract(a*5./(2.*PI))-.5)*2.*PI/5.*l-.02)),abs(p.y-y)-.03);d=max(d,-sp);return min(d,max(l-r*.16,abs(p.y-y)-.03));}
float map(vec3 p,out float m,int q){
 float g=p.y+.16-.012*fbm(p.xz*3.,4);m=0.;float d=g;
 vec3 w=p;float l=length(w.xz);
 float body=max(l-1.13,abs(w.y+.03)-.11)-.03;body=max(body,-max(l-1.,-.1-w.y));
 float rim=length(vec2(l-1.075,w.y-.085))-.052;rim=min(rim,length(vec2(l-1.16,w.y+.02))-.02+.004*cos(atan(w.z,w.x)*90.));
 body=min(body,rim);
 vec3 s=w-vec3(0,0,-1.27);body=min(body,cap(s,vec3(0,0,.12),vec3(0,0,-.05),.065));body=min(body,max(length(s.xy)-.1-.006*cos(atan(s.y,s.x)*22.),abs(s.z+.12)-.055)-.01);
 vec3 b=w-vec3(0,0,-1.6);b=b.xzy;body=min(body,tor(b,.2,.032));
 if(body<d){d=body;m=1.;}
 // open heart
 float hole=length(w.xz-vec2(.34,.36))-.36;
 float dial=max(max(l-1.01,abs(w.y+.005)-.012),-hole);if(dial<d){d=dial;m=2.;}
 float hr=max(abs(hole)-.018,abs(w.y-.012)-.012)-.004;if(hr<d){d=hr;m=1.;}
 float ge=min(gear(w,vec2(.24,.26),.19,26.,-.03),min(gear(w,vec2(.5,.42),.14,20.,-.05),gear(w,vec2(.3,.58),.13,18.,-.07)));ge=min(ge,max(l-1.,abs(w.y+.12)-.01));if(ge<d){d=ge;m=3.;}
 float a3=(3.+17./60.)/12.*2.*PI,a17=17./60.*2.*PI;
 float h=min(hand(w,a3,.52,.045,.05),hand(w,a17,.82,.034,.075));h=min(h,max(l-.05,abs(w.y-.06)-.03));if(h<d){d=h;m=4.;}
 // chain
 float c=1e9;for(int i=0;i<26;i++){float f=float(i);vec2 k=vec2(-.10*f-.05*sin(f*.5)*3.-.0,-1.86-.05*f+.45*sin(f*.21));vec2 k2=vec2(-.10*(f+1.)-.15*sin((f+1.)*.5),-1.86-.05*(f+1.)+.45*sin((f+1.)*.21));vec3 z=p-vec3(k.x,-.09,k.y);if(dot(z,z)>.2)continue;float an=atan(k2.y-k.y,k2.x-k.x);z.xz=rot(-an)*z.xz;if(mod(f,2.)<1.)z=z.xzy;z.x/=1.45;c=min(c,tor(z,.05,.015)*.8);}if(c<d){d=c;m=1.;}
 if(q==1&&m==0.){float dr=fbm(p.xz*34.,2);d-=.004*smoothstep(.66,.74,dr);}
 return d*.85;}
vec3 env(vec3 r){vec3 c=mix(vec3(.02,.03,.06),vec3(.05,.10,.2),smoothstep(-.2,.9,r.y));
 c+=vec3(3.2,1.9,.8)*smoothstep(.93,.985,dot(r,normalize(vec3(-.7,.55,-.5))))*1.6;c+=vec3(.22,.5,1.15)*smoothstep(.78,.98,dot(r,normalize(vec3(.8,.5,-.35))));c+=vec3(1.,.55,.2)*.5*smoothstep(.1,.0,abs(r.y-.25))*smoothstep(-.2,.5,-r.z)*(.5+.5*sin(atan(r.x,r.z)*14.));return c;}
vec3 sky(vec3 r){return env(r);}
float dig(vec2 q,float s){return 0.;}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){vec3 rf=reflect(r,n);float A=ao(p,n,.12);vec3 L=normalize(vec3(-.7,.75,-.5));float s=shad(p,L,.03,14.);float D=max(dot(n,L),0.)*s;float fr=pow(1.-max(dot(n,-r),0.),5.);vec3 c;
 if(m<.5){float wet=smoothstep(.35,.6,fbm(p.xz*1.3+4.,5));vec3 al=vec3(.035,.032,.034)*(.5+fbm(p.xz*9.,4));vec3 nn=normalize(n+vec3(nd(p.xz*40.).y,0,nd(p.xz*40.).z)*.01);c=al*(D*vec3(3.,2.,1.2)+.25)+env(reflect(r,nn))*mix(.05,.35,wet)*A+env(rf)*fr*.6;return c*A;}
 if(m<1.5||m==4.){vec3 g=m==4.?vec3(.05,.08,.2):vec3(1.,.56,.17);float scr=fbm(vec2(atan(p.z,p.x)*60.,p.y*30.),4);c=g*env(rf)*(.75+.35*scr)*(.35+.65*A)+g*D*.55+g*.02;return c+fr*env(rf)*.4;}
 if(m<2.5){float l=length(p.xz),a=atan(p.x,-p.z);vec3 al=vec3(.72,.66,.52)*(.85+.2*fbm(p.xz*6.,5));al*=1.-.18*smoothstep(.5,.62,fbm(p.xz*2.4+9.,5));
  float k=a/(2.*PI)*60.;float mn=abs(fract(k+.5)-.5)/60.*2.*PI*l;float hr=abs(fract(k/5.+.5)-.5)/12.*2.*PI*l;float ink=0.;
  ink=max(ink,smoothstep(.006,.003,mn)*step(.90,l)*step(l,.95));ink=max(ink,smoothstep(.02,.015,hr)*step(.88,l)*step(l,.955));ink=max(ink,smoothstep(.005,.002,min(abs(l-.955),abs(l-.895))));
  float idx=floor(k/5.+.5);idx=mod(idx+12.,12.);if(idx==0.)idx=12.;float u=(fract(k/5.+.5)-.5)/12.*2.*PI*l;float v=(l-.74)/.085; // roman
  float I=0.;if(abs(v)<1.){float w=.013;
   if(idx==1.||idx==2.||idx==3.){for(float i=0.;i<idx;i++)I=max(I,step(abs(u-(i-(idx-1.)*.5)*.045),w));}
   if(idx==5.||idx==6.||idx==7.||idx==8.||idx==4.){float o=idx==4.?.03:-.02*(idx-5.);I=max(I,step(abs(abs(u-o)-.045*(v*.5+.5)),w*.8));float cn=idx==4.?1.:idx-5.;for(float i=0.;i<cn;i++){float q=idx==4.?-.06:o+.075+i*.04;I=max(I,step(abs(u-q),w));}}
   if(idx>=9.){float o=idx==9.?.03:-.022*(idx-10.);I=max(I,step(abs(abs(u-o)-.042*abs(v)),w*.8));float cn=idx==9.?1.:idx-10.;for(float i=0.;i<cn;i++){float q=idx==9.?-.055:o+.07+i*.04;I=max(I,step(abs(u-q),w));}}
   I=max(I,0.);}
  ink=max(ink,I);al=mix(al,vec3(.03,.03,.05),ink*.95);c=al*(D*vec3(1.7,1.25,.8)+vec3(.10,.14,.22)*A);c+=env(rf)*(.035+.5*fr);return c;}
 vec3 g=vec3(.85,.62,.36);c=g*env(rf)*.8*A+g*D*.8+vec3(1.,.45,.12)*.06;return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){ // rain streaks catching the light
 vec2 u=vec2(r.x*60.+r.y*6.,r.y*7.);float h=h2(floor(u));c+=vec3(.35,.4,.5)*.10*step(.985,h)*smoothstep(.5,.0,abs(fract(u.x)-.5)*5.)*fract(u.y);return c;}
