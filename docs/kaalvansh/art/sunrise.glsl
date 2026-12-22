#define NEAR .5
#define STEPS 220
#define EXPO 1.05
void cam(){ro=vec3(-3.4,31.6,-11.);ta=vec3(3.,33.,60.);fov=1.5;far=9000.;}
float isl(vec2 p,vec2 c,float r,float h,int o){vec2 q=p-c;float l=length(q)/r;if(l>2.2)return -20.;return h*exp(-l*l*2.2)*(.35+1.1*rid(q/r*2.4+c*.01,o))-12.;}
float H(vec2 p,int o){float h=isl(p,vec2(-900,2300),700.,330.,o);h=max(h,isl(p,vec2(900,3300),950.,560.,o));h=max(h,isl(p,vec2(-2100,5200),1300.,640.,o));h=max(h,isl(p,vec2(2500,6200),1500.,760.,o));h=max(h,isl(p,vec2(150,6900),1200.,480.,o));
 float cl=30.-smoothstep(1.,17.,p.y+4.*n2(p*.2)+abs(p.x)*.12)*60.+2.*(ero(p*.12,o)-.5)+.15*fbm(p*3.,3);return max(h,cl);}
float map(vec3 p,out float m,int q){m=1.;float d=(p.y-H(p.xz,q==1?11:7))*.5;if(p.y<0.0+d){}float w=p.y;if(w<d){d=w;m=0.;}float y=H(vec2(-.6,-1.6),7);vec3 a=p-vec3(-.55,y-.03,-1.6),b=p-vec3(.45,y-.03,-1.5);float f=min(fig(a,.03,0.,0.),fig(b/.94,-.03,0.,1.)*.94);if(f<d){d=f;m=2.;}return d;}
vec3 SU=normalize(vec3(.10,.045,1.));
vec3 sky(vec3 r){float y=max(r.y,0.);float md=max(dot(r,SU),0.);vec3 c=mix(vec3(.98,.46,.20),vec3(.42,.32,.42),smoothstep(0.,.22,y));c=mix(c,vec3(.10,.15,.32),smoothstep(.1,.62,y));c+=vec3(1.5,.62,.18)*(.35*pow(md,10.)+.8*pow(md,160.))+vec3(5.,3.2,1.6)*smoothstep(.99945,.9997,md);float k=clouds(r,.8,.40);vec3 cc=mix(vec3(.34,.24,.32),vec3(1.6,.72,.34),smoothstep(.5,0.,y)*(.35+.65*pow(md,3.)));c=mix(c,cc,k*.8);c+=stars(r)*smoothstep(.35,.8,y)*.5;return c;}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){if(m<.5){float f=1./(1.+t*.004);vec3 a=nd(p.xz*.12),b=nd(M*p.xz*.33),d=nd(p.xz*.02);n=normalize(vec3(-(a.y+b.y*.8+d.y)*.12*max(f,.10),1,-(a.z+b.z*.8+d.z)*.12*max(f,.10)));vec3 rf=reflect(r,n);rf.y=abs(rf.y);float fr=.04+.96*pow(1.-max(dot(n,-r),0.),5.);return sky(rf)*fr+vec3(.015,.035,.055)*(1.-fr);}
 float s=shad(p,SU,.4,8.);vec3 al=m<1.5?mix(vec3(.10,.085,.07),vec3(.07,.10,.045),smoothstep(.6,.8,n.y)*step(p.y,200.)):vec3(.035,.03,.035);if(m<1.5)al=mix(al,vec3(.8),smoothstep(.55,.7,n.y)*smoothstep(230.,330.,p.y));vec3 c=al*(max(dot(n,SU),0.)*s*vec3(3.4,1.6,.7)+vec3(.20,.22,.34)*(.5+.5*n.y));c+=pow(1.-max(dot(n,-r),0.),3.)*vec3(1.5,.7,.28)*(m>1.5?.9:.10)*max(dot(r,SU),0.);return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){float md=max(dot(r,SU),0.);if(t<far){vec3 fc=mix(vec3(.46,.33,.38),vec3(1.25,.60,.28),pow(md,6.));c=mix(c,fc,1.-exp(-pow(t*.00021,1.05)));}return c;}
