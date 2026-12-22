#define NEAR .5
#define STEPS 200
#define EXPO 1.2
void cam(){ro=vec3(1.5,2.3,-20.);ta=vec3(-1.,13.5,60.);fov=1.2;far=700.;}
vec3 nc(float h){return h<.3?vec3(.1,.85,1.):h<.55?vec3(1.,.18,.55):h<.75?vec3(1.,.6,.15):vec3(.45,.35,1.);}
float map(vec3 p,out float m,int q){m=0.;float d=p.y-.12*smoothstep(4.6,4.7,abs(p.x));float sd=sign(p.x);float x=abs(p.x);float c=floor(p.z/13.);float f=(fract(p.z/13.)-.5)*13.;float h=h1(c*2.+sd+40.);float W=7.4+h*1.6;float HH=26.+70.*h1(c+sd*7.);
 float b=max(max(W-x,x-W-14.),max(abs(f)-6.3+.2*h,p.y-HH));float up=max(W+2.4+h-x,max(abs(f)-6.3,p.y-HH-1.));b=max(b,-max(-(W+2.4+h-x),p.y-1e3)*0.-1e3);
 float fl=fract(p.y/3.3)*3.3;float led=max(max(W-.75-x,x-W-1.),max(abs(f)-5.3,abs(fl-.35)-.14));led=max(led,p.y-HH+6.);b=min(b,max(led,3.-p.y));float ac=max(max(W-.6-x,x-W),max(abs(abs(f)-2.6)-.5,abs(fl-1.3)-.38));b=min(b,max(ac,max(4.-p.y,p.y-HH+9.)));
 b=min(b,length(vec2(x-W+.18,f-5.6))-.09);b=max(b,p.y-HH);if(b<d){d=b;m=1.;}
 float sg=max(abs(x-W+1.35)-.95,max(abs(f-1.5*(h-.5)*4.)-.12,abs(p.y-7.5-4.*h)-2.3-2.*h));if(sg<d){d=sg;m=2.;}
 float aw=max(abs(x-W+.9)-1.1,max(abs(f)-4.6,abs(p.y-3.3-.22*(W-x))-.06));if(aw<d){d=aw;m=1.;}
 vec3 t=p-vec3(0,15.5,74.);float br=box(t,vec3(60,.9,3.2));br=min(br,max(length(vec2(abs(p.x)-6.6,t.z))-.8,p.y-15.));if(br<d){d=br;m=3.;}float tr=length(vec2(max(abs(t.x+6.)-34.,0.),length(vec2(max(abs(t.y-2.9)-.9,0.),max(abs(t.z)-.8,0.)))))-.9;if(tr<d){d=tr;m=4.;}
 float w=1e9;for(int i=0;i<4;i++){float yy=9.+float(i)*.7;w=min(w,length(vec2(p.y-yy-.02*p.x*p.x,mod(p.z+float(i)*3.,17.)-8.5))-.03);}if(w<d){d=w;m=1.;}
 float pe=1e9;for(int i=0;i<7;i++){float fi=float(i);vec3 k=p-vec3((h1(fi+2.)-.5)*8.,0,-9.+fi*5.2);if(dot(k,k)>12.){pe=min(pe,length(k)-2.6);continue;}float g=fig(k,.2*(mod(fi,2.)*2.-1.),1.,0.);vec3 u=k-vec3(.32,1.72,.38);float um=max(abs(length(u*vec3(1,1.5,1))-.78)-.015,-u.y+.12);um=min(um,cap(k,vec3(.36,1.1,.4),vec3(.32,2.2,.38),.014));pe=min(pe,min(g,um*.7));}if(pe<d){d=pe;m=5.;}
 return d*.8;}
vec3 sky(vec3 r){return mix(vec3(.075,.07,.13),vec3(.02,.022,.045),clamp(r.y*1.4,0.,1.))+vec3(.06,.03,.07)*fbm(r.xy*5.,5);}
vec3 emi(vec3 p,vec3 n,float m){float sd=sign(p.x);float c=floor(p.z/13.);float f=(fract(p.z/13.)-.5)*13.;float h=h1(c*2.+sd+40.);if(m==2.){float i=floor((p.y)*1.15);float g=fract(p.y*1.15);vec2 u=vec2(fract((abs(p.x))*.9+.3)*5.,g*5.);float gl=step(.42,h2(floor(u)+i*3.+c))*step(.12,g)*step(g,.88);vec3 k=nc(h1(c+sd*3.+1.));return k*(.18+1.25*gl);}
 if(m==4.){return vec3(1.,.9,.7)*step(abs(p.y-18.8),.36)*step(.3,fract(p.x*.42))*2.4+vec3(.2,.9,1.)*step(abs(p.y-17.6),.09)*2.;}
 if(m==1.&&abs(n.x)>.6){vec3 k=windows(p.zyx,vec3(0,0,1),1.7,.34)*.24;if(p.y<3.1)k=mix(vec3(1.,.75,.45),nc(h1(c+sd)),.35)*.20*step(abs(f),4.4)*(.35+.65*step(.12,fract(p.z*.6)))*(.35+.9*n3(vec3(p.z*2.2,p.y*2.4,c)));return k;}return vec3(0);}
vec3 shade(vec3 p,vec3 n,vec3 r,float t,float m){vec3 al=m<.5?vec3(.03,.03,.036):m==1.?vec3(.09,.085,.095)*(.5+n3(p*1.5)):m>=5.?vec3(.05,.05,.06):vec3(.14);vec3 e=emi(p,n,m);vec3 c=e+al*vec3(.10,.10,.18)*(.4+.6*n.y);
 for(int i=-2;i<8;i++){for(float s=-1.;s<2.;s+=2.){float cc=float(i);float h=h1(cc*2.+s+40.);vec3 L=vec3(s*(6.05+h*1.6),7.5+4.*h,(cc+.5)*13.+1.5*(h-.5)*4.);vec3 l=L-p;float d2=dot(l,l);if(d2>900.)continue;c+=al*nc(h1(cc+s*3.+1.))*(.25+.75*max(dot(n,normalize(l)),0.))*30./(3.+d2);vec3 l2=vec3(s*6.2,2.4,(cc+.5)*13.)-p;d2=dot(l2,l2);c+=al*vec3(1.,.7,.4)*(.3+.7*max(dot(n,normalize(l2)),0.))*13./(1.5+d2);}}
 if(m<.5){float pd=smoothstep(.38,.55,fbm(p.xz*.35,5));vec3 g=nd(p.xz*7.);float rg=0.;vec2 ce=floor(p.xz*1.6);vec2 q=fract(p.xz*1.6)-.5;float rr=length(q);rg=sin(rr*50.)*exp(-rr*8.)*step(.5,h2(ce));vec3 nn=normalize(vec3(g.y*(.05-.04*pd)+q.x*rg*.12,1,g.z*(.05-.04*pd)+q.y*rg*.12));vec3 rf=reflect(r,nn);float mm;float tr=march(p+vec3(0,.03,0),rf,.1,220.,60,mm);vec3 k=sky(rf);if(tr>0.){vec3 z=p+rf*tr;k=emi(z,nor(z,tr+t),mm)+.02;k=mix(k,vec3(.07,.065,.12),1.-exp(-tr*.012));}c+=k*mix(.30,.85,pd)*(.25+.75*pow(1.-max(dot(nn,-r),0.),2.));}
 c+=pow(1.-max(dot(n,-r),0.),3.)*vec3(.20,.22,.34)*(m>=5.?1.:.12);return c;}
vec3 post(vec3 o,vec3 r,float t,vec3 c){c=mix(c,vec3(.085,.075,.14),1.-exp(-pow(min(t,far)*.0085,1.3)));for(int i=0;i<4;i++){vec2 u=r.xy/r.z*rot(.06)*vec2(70.+float(i)*50.,5.+float(i)*3.)+float(i)*9.;vec2 g=floor(u);c+=vec3(.4,.45,.6)*step(.88,h2(g))*smoothstep(.5,.2,abs(fract(u.x)-.5)*2.)*pow(fract(u.y),3.)*.22;}return c;}
