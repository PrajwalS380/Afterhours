#define NEAR 1.
#define STEPS 200
#define EXPO 1.25
float crk(vec2 p){float a=abs(fbm(p*.016+vec2(2.),6)-.5);return smoothstep(.022,.0,a)*smoothstep(-40.,40.,p.y);}
float H(vec2 p,int o){float l=length(p-vec2(170,820));float v=640.*exp(-l/300.)-150.*exp(-l*l/2600.);v*=.86+.28*ero(vec2(atan(p.x-170.,p.y-820.)*5.,l*.006),6);float g=(ero(p*.018,o)-.5)*17.*smoothstep(0.,80.,p.y+40.)+4.*fbm(p*.12,min(o,6));return v+g-5.*crk(p)*.8-2.;}
vec3 A1,A2;
void cam(){far=2600.;ro=vec3(0,0,-60);ro.y=H(ro.xz,7)+9.;ta=vec3(44,ro.y+34.,300);fov=1.7;A1=vec3(3.2,0,-44.);A1.y=H(A1.xz,7)-.1;A2=vec3(5.,0,-42.8);A2.y=H(A2.xz,7)-.1;}
float map(vec3 p,out float m,int q){m=1.;float d=(p.y-H(p.xz,q==1?11:6))*.5;
 vec3 k=p-A1;float f=fig(k,.1,1.,1.);vec3 z=p-A2;f=min(f,fig(z,-.05,.0,1.));if(f<d){d=f;m=2.;}return d;}
vec3 V=vec3(170,430,820);
vec3 sky(vec3 r){vec3 c=mix(vec3(.16,.075,.045),vec3(.018,.016,.024),pow(max(r.y,0.),.45));vec2 u=r.xy/r.z;vec2 v=(V-ro).xy/(V-ro).z;vec2 e=u-v;float w=.045+.34*max(e.y,0.);float x=e.x+.22*e.y+.13*(fbm(vec2(e.y*5.,3.),4)-.5);float sm=smoothstep(w*1.5,w*.35,abs(x)+.10*(fbm(u*9.,6)-.5)*2.)*smoothstep(-.02,.03,e.y);float tx=fbm(u*8.+vec2(0,e.y*-2.)+fbm(u*14.,5),7);c=mix(c,vec3(.075,.06,.058)*(.3+1.5*tx)+vec3(1.5,.48,.10)*exp(-max(e.y,0.)*7.)*tx*1.3,sm*.95);
 c+=vec3(1.4,.42,.08)*exp(-length(e)*7.)*.7;for(int i=0;i<3;i++){vec2 q=u*(60.+float(i)*40.)+float(i);vec2 g=floor(q);c+=vec3(3.,1.1,.2)*step(.975,h2(g))*smoothstep(.3,.0,length(fract(q)-.5))*exp(-length(e*vec2(1.3,.9))*4.5);}return c;}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){vec3 l=V-p;float d=length(l);l/=d;vec3 al=m<1.5?vec3(.055,.05,.052)*(.5+fbm(p.xz*.3,5)):vec3(.11,.085,.075);vec3 c=al*(max(dot(n,l),0.)*vec3(1.6,.62,.2)*1.6*shad(p,l,1.,8.)+vec3(.10,.12,.19)*(.5+.5*n.y)*1.1+vec3(.5,.16,.04)*pow(max(1.-n.y,0.),2.));
 if(m<1.5){float k=crk(p.xz);float hot=pow(k,2.2);c+=vec3(5.,1.25,.12)*hot*(.6+.8*fbm(p.xz*.4,5))+vec3(.55,.13,.02)*smoothstep(0.,.5,k)*.5;float lf=smoothstep(.02,.0,abs(fbm(vec2(atan(p.x-170.,p.z-820.)*3.4,length(p.xz-vec2(170,820))*.004),5)-.5))*smoothstep(120.,380.,p.y);c+=vec3(4.,1.1,.12)*lf*.9;}
 c+=pow(1.-max(dot(n,-r),0.),3.)*vec3(.35,.13,.04)*(m>1.5?.35:.15);return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){if(t<far)c=mix(c,vec3(.15,.075,.05),1.-exp(-pow(t*.0013,1.3)));for(int i=0;i<4;i++){vec2 u=r.xy/r.z*(16.+float(i)*13.)*rot(.3)+float(i)*7.;vec2 g=floor(u);float h=h2(g);vec3 a=h>.975?vec3(3.,1.,.2):vec3(.16,.14,.14);c+=a*step(.95,h)*smoothstep(.09,.0,length(fract(u)-.5-(vec2(h2(g+1.),h2(g+2.))-.5)*.7));}return c;}
