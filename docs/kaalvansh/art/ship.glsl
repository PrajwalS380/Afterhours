#define NEAR .5
#define STEPS 200
#define EXPO 1.5
void cam(){ro=vec3(7.,4.2,-17.);ta=vec3(-5.,10.5,40.);fov=1.35;far=900.;}
float hull(vec3 p){p.xy=rot(.05)*p.xy;float L=(p.z)/46.;float bow=smoothstep(.45,1.,-L);float w=8.6*sqrt(max(1.-pow(abs(L)*.99,2.6),.0));w*=mix(1.,.62+.38*clamp(p.y/11.,0.,1.),1.);float sh=10.+3.5*bow+1.2*L*L;float d=max(abs(p.x)-w,max(p.y-sh,-3.-p.y));d=max(d,-max(abs(p.x)-w+.35,sh-1.3-p.y));d=max(d,abs(p.z+(p.y-6.)*.28*step(p.z,0.))-46.)*.7;
 vec3 q=p-vec3(0,0,24);float c=box(q-vec3(0,14.5,0),vec3(6.4,4.6,6.));c=min(c,box(q-vec3(0,20.3,-1.),vec3(5.2,1.7,4.6)));c=min(c,box(q-vec3(0,19.,-1.),vec3(7.6,.14,5.6)));c=min(c,max(length(q.xz-vec2(0,2.5))-1.7-.02*(q.y-20.),abs(q.y-24.)-4.5));c=max(c,-(max(abs(abs(q.x)-2.6)-1.05,max(abs(q.y-20.6)-.75,abs(q.z+5.4)-.8))));d=min(d,c);
 float m=cap(p,vec3(0,10,-8),vec3(0,33,-8),.32);m=min(m,cap(p,vec3(0,12,-8),vec3(5.,25,-20),.17));m=min(m,cap(p,vec3(0,12,-8),vec3(-4.5,24,5),.17));m=min(m,cap(p,vec3(0,32,-8),vec3(0,14.,-44),.045));m=min(m,cap(p,vec3(0,32,-8),vec3(0,26,21),.045));m=min(m,cap(p,vec3(0,26,-8.),vec3(-8,10.6,-2),.04));m=min(m,cap(p,vec3(0,26,-8.),vec3(8,10.6,-2),.04));
 float rl=1e9;if(abs(p.y-sh-.6)<2.){float e=abs(abs(p.x)-w+.12);rl=min(length(vec2(e,p.y-sh-1.05))-.04,length(vec2(e,p.y-sh-.55))-.03);rl=min(rl,max(length(vec2(e,mod(p.z,2.)-1.))-.04,abs(p.y-sh-.5)-.55));}return min(min(d,m),max(rl,abs(p.z)-40.));}
float pier(vec3 p){vec3 q=p;float pl=box(q-vec3(9.,1.55,8.),vec3(5.2,.13,42.));pl=max(pl,-(abs(fract(q.z/.42)-.5)*.42-.19)*-1.-.17);float d=box(q-vec3(9.,1.5,8.),vec3(5.2,.12,42.));d+=.03*step(.93,abs(fract(q.z/.42)*2.-1.));q.z=mod(p.z,6.)-3.;float po=max(length(vec2(abs(q.x-9.)-5.,q.z))-.27-.04*n3(p*2.),abs(p.y)-2.7);d=min(d,max(po,p.z-50.));
 d=min(d,max(length(vec2(abs(q.x-9.)-5.,abs(p.y-1.9+.28*(1.-pow(q.z/3.,2.))-.45)))-.05,p.z-50.));return d;}
vec3 LM=vec3(4.6,6.2,2.);
float map(vec3 p,out float m,int q){m=0.;float d=p.y;vec3 k=p-vec3(-13.5,-1.,42.);k.xz=rot(-.16)*k.xz;float b=length(k-vec3(0,12,0))-56.;if(b<2.)b=hull(k)*.75;if(b<d){d=b;m=1.;}b=pier(p)*.8;if(b<d){d=b;m=2.;}
 b=min(cap(p,vec3(4.,1.6,2.),vec3(4.,6.6,2.),.08),cap(p,vec3(4.,6.6,2.),vec3(4.6,6.7,2.),.05));b=min(b,max(length((p-LM-vec3(0,.12,0)).xz)-.26+.5*max(p.y-LM.y-.1,0.),abs(p.y-LM.y-.2)-.22));if(b<d){d=b;m=3.;}
 b=fig(p-vec3(6.6,1.66,-5.),.16,1.,0.);if(b<d){d=b;m=4.;}return d;}
vec3 MO=normalize(vec3(-.42,.30,.86));
vec3 sky(vec3 r){vec3 c=mix(vec3(.075,.13,.17),vec3(.012,.022,.045),pow(max(r.y,0.),.5));float md=max(dot(r,MO),0.);c+=vec3(.42,.6,.75)*(.3*pow(md,12.)+.5*pow(md,300.));c+=stars(r)*.4;return mix(c,vec3(.085,.125,.165)+vec3(.32,.42,.5)*pow(md,9.),clouds(r,1.2,.36)*.85);}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){vec3 l=LM-p;float d2=dot(l,l);vec3 Ln=normalize(l);
 if(m<.5){vec3 a=nd(p.xz*.55),b=nd(M*p.xz*1.7),e=nd(p.xz*.13);float f=1./(1.+t*.02);n=normalize(vec3(-(a.y*.07+b.y*.05+e.y*.05)*f,1,-(a.z*.07+b.z*.05+e.z*.05)*f));vec3 rf=reflect(r,n);rf.y=abs(rf.y);float mm;float tr=march(p+vec3(0,.05,0),rf,.2,260.,60,mm);vec3 c=tr>0.?(mm==1.?vec3(.016,.022,.028):vec3(.05,.035,.02)):sky(rf);if(tr>0.)c=mix(c,vec3(.075,.12,.155),1.-exp(-tr*.012));vec3 Lr=normalize(LM-p);c+=vec3(1.,.55,.2)*pow(max(dot(rf,Lr),0.),260.)*6.;return c*(.10+.9*pow(1.-max(dot(n,-r),0.),3.))+vec3(.002,.007,.01);}
 float s=shad(p,MO,.3,9.);vec3 al=vec3(.1);if(m==1.){vec3 k=p-vec3(-13.5,-1.,42.);float ru=fbm(vec2(k.z*.35,k.y*.12)+fbm(k.zy*.7,4),6);al=mix(vec3(.045,.06,.07),vec3(.17,.085,.045),smoothstep(.42,.62,ru));al=mix(al,vec3(.12,.13,.13),step(9.8,k.y)*.6);al*=1.-.35*step(.96,fract(k.y*.45))-.25*step(.97,fract(k.z*.16));}
 if(m==2.)al=vec3(.10,.072,.05)*(.4+fbm(vec2(p.x*.9,p.z*9.),5));if(m==4.)al=vec3(.035,.035,.04);if(m==3.)al=vec3(.05);
 vec3 c=al*(max(dot(n,MO),0.)*s*vec3(.65,.85,1.)*2.2+vec3(.06,.10,.14)*(.5+.5*n.y)*ao(p,n,.8)*1.3);c+=al*vec3(1.,.55,.2)*(.12+.88*max(dot(n,Ln),0.))*70./(2.+d2)*shad(p,Ln,.4,10.);
 if(m==2.&&n.y>.6){vec3 rf=reflect(r,n);c+=vec3(1.,.55,.2)*pow(max(dot(rf,Ln),0.),30.)*.6*smoothstep(.4,.6,fbm(p.xz*1.2,4))+sky(vec3(rf.x,abs(rf.y),rf.z))*.15;}
 if(m==1.){vec3 k=p-vec3(-13.5,-1.,42.);k.xz=rot(-.16)*k.xz;if(k.y>13.&&k.z>17.&&k.y<18.&&abs(fract(k.x*.5)-.5)<.22&&abs(k.y-15.6)<.5&&n.z<-.5)c+=vec3(1.4,.75,.28)*(step(.55,h1(floor(k.x*.5)+3.)));}
 if(m==3.&&p.y<LM.y+.05)c+=vec3(6.,3.4,1.3);c+=pow(1.-max(dot(n,-r),0.),4.)*vec3(.10,.16,.2)*.6;return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){float md=max(dot(r,MO),0.);vec3 fc=vec3(.07,.115,.15)+vec3(.26,.36,.44)*pow(md,7.);float f=1.-exp(-pow(min(t,far)*.0105,1.35));if(t<far)c=mix(c,fc,f*.80);float g=0.;for(int i=0;i<6;i++){float d=9.+float(i)*float(i)*3.2;if(d>t)break;vec3 p=o+r*d;g+=.20*exp(-max(p.y,0.)*.42)*smoothstep(.3,.8,fbm(p.xz*.12+vec2(float(i)*4.,p.y*.3),5));}c=mix(c,fc*1.25,clamp(g,0.,.75));
 vec3 l=LM-o;float k=dot(l,r);if(k<t+.5){float d=length(l-r*k);c+=vec3(1.,.55,.2)*(.05/(d*d+.05)*.5+.14/(d+.3)*.32);}for(int i=0;i<3;i++){vec2 u=r.xy/r.z*rot(.08)*vec2(80.+float(i)*50.,6.+float(i)*3.)+float(i)*9.;c+=vec3(.35,.42,.5)*step(.93,h2(floor(u)))*smoothstep(.5,.2,abs(fract(u.x)-.5)*2.)*pow(fract(u.y),3.)*.15;}return c;}
