#define NEAR 1.
#define STEPS 220
#define EXPO 1.25
void cam(){ro=vec3(0,150,-900);ta=vec3(20,255,600);fov=1.5;far=5200.;}
float land(vec2 p,int o){ // left shore = Kalapur, right shore = the new island, the range rises between
 float c=p.x*.9+90.*sin(p.y*.004);float mt=exp(-pow(abs(c-60.)/980.,2.6))*smoothstep(-60.,900.,p.y);
 float e=ero(p*.0034+vec2(3.1,1.7),o);float r=rid(p*.0021+vec2(.4,2.3),min(o,7));
 float h=mt*(250.+(e-.4)*430.+r*760.);
 float shL=smoothstep(170.,330.,-p.x-120.*n2(p*.004)+p.y*.10);float shR=smoothstep(210.,380.,p.x-110.*n2(p*.004+7.)+p.y*.12);
 h+=-46.+shL*58.+shR*(66.+46.*fbm(p*.007,4));return h;}
float map(vec3 p,out float m,int q){m=1.;float d=(p.y-land(p.xz,q==1?12:7))*.42;
 float w=p.y-.0;if(q==1)w+=.0;if(w<d){d=w;m=0.;}
 if(p.x<-150.&&p.y<230.&&p.z<1300.){vec2 g;float b=city(p-vec3(0,8,0),46.,150.*smoothstep(900.,-300.,p.z)+26.,g);float ok=step(6.,land((g+.5)*46.,4))*step(land((g+.5)*46.,4),40.);if(ok<.5)b=max(b,14.);if(b<d){d=b;m=2.;}}
 return d;}
vec3 MO=normalize(vec3(.34,.40,.86));
vec3 sky(vec3 r){vec3 c=mix(vec3(.05,.075,.13),vec3(.008,.013,.032),pow(max(r.y,0.),.5));c+=vec3(.30,.12,.05)*exp(-abs(r.y)*7.)*.8;
 float md=dot(r,MO);c+=vec3(.5,.62,.85)*(.05*pow(max(md,0.),24.)+.35*pow(max(md,0.),900.));c+=vec3(1.3,1.35,1.4)*smoothstep(.99972,.99979,md)*(.75+.35*fbm(r.xy*90.,4));
 c+=stars(r)*.5;float k=clouds(r,1.5,.42);vec3 cc=mix(vec3(.018,.024,.042),vec3(.22,.26,.36),pow(max(md,0.),5.));c=mix(c,cc,k*.9);
 // lightning over the new peaks
 float x=r.x/r.z+.12,y=r.y/r.z;float b=.02*(fbm(vec2(y*22.,1.),6)-.5)*6.;float L=abs(x-b*.55);float lm=smoothstep(.17,.3,y)*smoothstep(.95,.6,y);c+=vec3(.75,.82,1.5)*(.0016/(L+.0006)*.45+.055*exp(-L*9.))*lm;return c;}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){float s=shad(p,MO,3.,9.);vec3 mc=vec3(.55,.68,1.)*1.15;
 if(m<.5){vec2 u=p.xz*.05;float f=1./(1.+t*.0016);vec3 a=nd(u*1.3+3.),b=nd(M*u*3.1),d=nd(u*7.);n=normalize(vec3(-(a.y*.09+b.y*.09+d.y*.05)*f,1,-(a.z*.09+b.z*.09+d.z*.05)*f));vec3 rf=reflect(r,n);rf.y=abs(rf.y);float mm;float tr=march(p+vec3(0,.5,0),rf,2.,2600.,60,mm);vec3 c;
  if(tr>0.&&mm==2.){vec3 q=p+rf*tr;c=windows(q,nor(q,tr),5.,.5)*2.;}else c=tr>0.?vec3(.012,.016,.024):sky(rf);
  float fr=.03+.97*pow(1.-max(dot(n,-r),0.),5.);c=c*fr*1.1+vec3(.003,.007,.011);c+=mc*pow(max(dot(rf,MO),0.),220.)*2.;
  float h=land(p.xz,7);float fo=smoothstep(-26.,-1.,h)*smoothstep(.42,.75,fbm(p.xz*.05+3.,6)+.15);c=mix(c,vec3(.26,.30,.36),fo*.8);return c;}
 if(m>1.5){vec3 c=vec3(.03,.032,.04)*(.4+max(dot(n,MO),0.)*s*1.4);c+=windows(p,n,5.,.52)*2.1;return c;}
 float D=max(dot(n,MO),0.)*s,A=.5+.5*n.y;float sn=smoothstep(.50,.72,n.y+.18*(fbm(p.xz*.03,4)-.5)*2.)*smoothstep(230.,420.,p.y+90.*fbm(p.xz*.01,4));
 vec3 al=mix(vec3(.085,.072,.064),vec3(.15,.125,.105),fbm(p.xz*.02+p.y*.05,5));al=mix(al,vec3(.72,.78,.86),sn);
 vec3 c=al*(D*mc*2.1+vec3(.055,.075,.12)*A+max(dot(n,normalize(vec3(-.6,.3,-.6))),0.)*vec3(.10,.07,.05));
 // glowing cracks where the land has just broken
 float cr=abs(fbm(p.xz*.011+vec2(0,p.y*.004),6)-.5);c+=vec3(2.6,.75,.14)*smoothstep(.008,.0,cr)*smoothstep(330.,20.,p.y)*smoothstep(0.,60.,p.z)*smoothstep(700.,300.,abs(p.x-40.));return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){float f=1.-exp(-pow(t*.00033,1.35));vec3 fc=vec3(.05,.07,.115)+vec3(.35,.13,.045)*exp(-max(r.y,0.)*9.)*.55;if(t<far)c=mix(c,fc,f);
 // dust and spray thrown up at the foot of the range
 float a=0.;for(int i=0;i<7;i++){float d=620.+float(i)*110.;if(d>t)break;vec3 p=o+r*d;float g=exp(-max(p.y-10.,0.)/ (55.+50.*fbm(p.xz*.004+2.,3)));a+=g*smoothstep(.35,.8,fbm(vec2(p.x*.009+float(i)*3.,p.y*.012),6))*exp(-pow((p.x-40.)/620.,2.))*.26;}
 return mix(c,vec3(.34,.24,.19),clamp(a,0.,.8));}
