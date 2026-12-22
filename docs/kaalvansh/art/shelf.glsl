#define NEAR .5
#define STEPS 220
#define EXPO 1.3
void cam(){ro=vec3(0,3.4,-14);ta=vec3(-5,9.,40);fov=1.4;far=1500.;}
float H(vec2 p,int o){float h=(ero(p*.035,o)-.42)*4.2+(fbm(p*.011,4)-.45)*10.;h=max(h,-1.5+.6*fbm(p*.3,3));h+=smoothstep(120.,520.,length(p))*(rid(p*.004,min(o,7))*190.);return h;}
float ship(vec3 p){p.xy=rot(.24)*p.xy;p.yz=rot(.05)*p.yz;float L=p.z/30.;float w=7.6*sqrt(max(1.-L*L*.92,.02));float y=p.y-1.;float prof=w*(1.-exp(-(y+1.)*.36));float hull=abs(abs(p.x)-prof)-.16;hull=max(hull,abs(p.z)-29.);float top=9.+5.*L*L-3.*n3(p*.25)*2.*smoothstep(-.9,.4,L+.25*sin(p.z*.5));hull=max(hull,y-top);
 float pl=max(hull,-(n3(p*vec3(.32,.55,.28)+3.)-.40)*2.2);float rb=max(abs(fract(p.z/2.4)-.5)*2.4-.16,max(abs(abs(p.x)-prof+.25)-.32,max(y-11.5-4.*L*L,abs(p.z)-28.)));float d=min(pl,rb);d=max(d,-y-1.);
 d=min(d,cap(p,vec3(0,0,-28),vec3(0,-.3,28),.55));d=min(d,cap(p,vec3(0,1,-5),vec3(1.4,27,-7),.42));d=min(d,cap(p,vec3(-6.5,20,-6.4),vec3(8.,21.5,-6.7),.2));d=min(d,cap(p,vec3(0,1,13),vec3(-1,16,13.6),.4));d=min(d,cap(p,vec3(0,13,28),vec3(0,18,41),.28));return d;}
vec3 F=vec3(3.3,1.4,9.);
float map(vec3 p,out float m,int q){m=1.;float d=(p.y-H(p.xz,q==1?11:6))*.55;vec3 k=p-vec3(-15,.2,46);k.xz=rot(-1.05)*k.xz;float b=length(k-vec3(0,12,0))-46.;if(b<2.)b=ship(k)*.6;if(b<d){d=b;m=2.;}float w=p.y+.25;if(w<d){d=w;m=0.;}
 b=fig(p-vec3(3.,-.4,5.5),.18,1.,1.);b=min(b,fig(p-vec3(4.7,-.42,7.4),-.18,.0,1.));if(b<d){d=b;m=3.;}return d;}
vec3 MO=normalize(vec3(.34,.36,.80));
vec3 sky(vec3 r){vec3 c=mix(vec3(.07,.15,.17),vec3(.01,.022,.04),pow(max(r.y,0.),.5));float md=max(dot(r,MO),0.);c+=vec3(.45,.66,.72)*(.25*pow(md,14.)+.6*pow(md,400.));c+=vec3(1.2)*smoothstep(.9992,.9994,md);c+=stars(r)*.5;return mix(c,vec3(.09,.15,.17)+vec3(.35,.42,.42)*pow(md,10.),clouds(r,1.3,.4)*.75);}
vec3 lp(){return vec3(3.38,.76,6.0);}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){vec3 l=lp()-p;float d2=dot(l,l);if(m<.5){n=normalize(vec3(-(nd(p.xz*1.3).y+nd(p.xz*4.).y*.6)*.02,1,-(nd(p.xz*1.3).z+nd(p.xz*4.).z*.6)*.02));vec3 rf=reflect(r,n);float mm;float tr=march(p,rf,.3,200.,50,mm);vec3 c=tr>0.?vec3(.018,.026,.03):sky(rf);return c*(.12+.88*pow(1.-max(dot(n,-r),0.),3.))+vec3(.002,.010,.012);}
 float s=shad(p,MO,.3,9.);vec3 al=m<1.5?mix(vec3(.10,.10,.085),vec3(.05,.085,.055),smoothstep(.45,.6,fbm(p.xz*.4,5)))*(.6+.8*fbm(p.xz*2.,4)):m<2.5?vec3(.11,.085,.065)*(.4+n3(p*vec3(2.,9.,2.))):vec3(.05);
 vec3 c=al*(max(dot(n,MO),0.)*s*vec3(.7,.95,1.)*2.6+vec3(.05,.10,.12)*(.5+.5*n.y)*1.4*ao(p,n,1.));c+=al*vec3(1.,.55,.2)*(.2+.8*max(dot(n,normalize(l)),0.))*16./(.6+d2);vec3 rf=reflect(r,n);c+=sky(vec3(rf.x,abs(rf.y),rf.z))*(m<1.5?.22:.1)*pow(1.-max(dot(n,-r),0.),2.);
 float b=step(.988,h2(floor(p.xz*5.)))*step(m,1.5);c+=vec3(.05,.7,.65)*b*smoothstep(.45,.65,fbm(p.xz*.15+3.,3));return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){float md=max(dot(r,MO),0.);if(t<far)c=mix(c,vec3(.075,.13,.145)+vec3(.25,.32,.32)*pow(md,8.),1.-exp(-pow(t*.0062,1.25)));float g=.35*exp(-max(o.y+r.y*min(t,60.),0.)*.35)*smoothstep(12.,60.,t)*(.4+fbm(vec2(r.x/r.z*5.,r.y*20.),5));c=mix(c,vec3(.12,.19,.21),clamp(g,0.,.6));vec3 l=lp()-o;float k=dot(l,r);if(k<t+.3){float d=length(l-r*k);c+=vec3(1.,.55,.2)*(.02/(d*d+.02)*.6+.05/(d+.2)*.3);}return c;}
