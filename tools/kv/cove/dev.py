import OpenEXR,numpy as np
from PIL import Image
def read(f):
    d={}
    for p in OpenEXR.File(f).parts:
        for k,v in p.channels.items(): d[(p.name() or '')+'.'+k]=v.pixels
    c=next(v for k,v in d.items() if 'Combined' in k); z=next((v for k,v in d.items() if 'Depth' in k or k.split('.')[-1] in 'ZV'),None)
    global last; last=d
    return c.astype('f4'),(z if z is None or z.ndim==2 else z[...,0])
def tone(c,k=1.0):
    c=c*k; c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14); return Image.fromarray((np.clip(c,0,1)**(1/2.2)*255+.5).astype('uint8'))
def hdr(f):
    b=open(f,'rb').read(); i=b.index(b'\n\n')+2; j=b.index(b'\n',i); l=b[i:j].split(); H,W=int(l[1]),int(l[3]); a=np.frombuffer(b,'u1',offset=j+1); out=np.empty((H,W,4),'u1'); p=0
    for y in range(H):
        assert a[p]==2 and a[p+1]==2; p+=4
        for ch in range(4):
            x=0
            while x<W:
                n=int(a[p]); p+=1
                if n>128: out[y,x:x+n-128,ch]=a[p]; p+=1; x+=n-128
                else: out[y,x:x+n,ch]=a[p:p+n]; p+=n; x+=n
    return out
def sky(f,w,h,turn,fov,pitch,k,off=(0,0)):
    """the sky as the lens sees it, from the raw photograph (RGBE), sharp"""
    import os
    c=f+'.npy'
    if not os.path.exists(c): np.save(c,hdr(f))
    im=np.load(c,mmap_mode='r'); H,W=im.shape[:2]
    t=np.tan(np.radians(fov/2)); xs=(np.arange(w)+.5)/h*2-w/h; ys=1-(np.arange(h)+.5)/h*2
    X,Y=np.meshgrid(xs*t,ys*t); p=np.radians(pitch); d=np.stack([X,np.cos(p)-Y*np.sin(p),np.sin(p)+Y*np.cos(p)],-1); d/=np.linalg.norm(d,axis=-1,keepdims=True)
    a=np.radians(turn); dx=d[...,0]*np.cos(a)-d[...,1]*np.sin(a); dy=d[...,0]*np.sin(a)+d[...,1]*np.cos(a)
    u=(-np.arctan2(dy,dx)/(2*np.pi)+.5+off[0])%1*W-.5; v=np.clip((.5-np.arcsin(d[...,2])/np.pi)*H-.5,0,H-2)
    x0=np.floor(u).astype(int); y0=np.floor(v).astype(int); fx=(u-x0)[...,None]; fy=(v-y0)[...,None]
    g=lambda y,x:(lambda q:q[...,:3].astype('f4')*np.exp2(q[...,3:].astype('f4')-136))(im[y,x%W])
    return ((g(y0,x0)*(1-fx)+g(y0,x0+1)*fx)*(1-fy)+(g(y0+1,x0)*(1-fx)+g(y0+1,x0+1)*fx)*fy)*k
def blur(a,r):
    from PIL import ImageFilter
    h,w=a.shape[:2]; k=max(1,int(r/6)); out=[]
    for ch in range(a.shape[2]):
        im=Image.fromarray(a[...,ch]).resize((w//k,h//k),Image.BILINEAR); b=np.array(im); n=int(3*r/k)|1; x=np.arange(-n,n+1); g=np.exp(-.5*(x*k/r)**2); g/=g.sum()
        b=np.pad(b,n,mode='edge'); b=np.apply_along_axis(lambda m:np.convolve(m,g,'valid'),0,b); b=np.apply_along_axis(lambda m:np.convolve(m,g,'valid'),1,b)
        out.append(np.array(Image.fromarray(b.astype('f4')).resize((w,h),Image.BILINEAR)))
    return np.stack(out,-1)
def grade(c,k,look):
    """linear light → the picture: heavy weather above, gold at the sun, teal in the shade"""
    h,w=c.shape[:2]; c=c*k; lum=c@np.array([.2126,.7152,.0722],'f4'); 
    c=np.maximum(lum[...,None]+(c-lum[...,None])*look['sat'],0)
    s=1/(1+np.exp(-(np.log2(lum+1e-4)-look['mid'])*1.1))[...,None]
    c=c*(np.array(look['shade'],'f4')*(1-s)+np.array(look['light'],'f4')*s)
    top=c.max(-1,keepdims=True)+1e-6; hue=c/top; t=(top*(2.51*top+.03))/(top*(2.43*top+.59)+.14); t=np.clip(t,0,1); w=np.clip((top-1.1)/9,0,1)**.6; c=(hue*(1-w)+w)*t; return np.clip(c,0,1)**(1/2.2)
LOOK={'sat':1.0,'mid':-3.0,'shade':(.74,.92,1.06),'light':(1.06,.97,.90)}
def storm(s,z=None):
    h,w=s.shape[:2]; y=np.linspace(0,1,h)[:,None,None]
    return s*(.20+.80*np.clip((y-.0)/.52,0,1)**1.3)
def compose(f,turn,k=.75,fov=37):
    c,z=read(f); h,w=z.shape
    s=storm(sky('lib8/the_sky_is_on_fire/the_sky_is_on_fire.hdr',w,h,turn,fov,1.5,.9))
    low=blur(s,h*.05); row=int(h*.52); air=low[row:row+1].repeat(h,0)*1.0; al=air.mean(-1,keepdims=True); air=np.minimum(al,.75)*(air/al*.45+np.array([.80,.74,.86],'f4')*.55)*.8
    far=np.minimum(z,9000.); fog=(1-np.exp(-np.maximum(far-30,0)/620))[...,None]
    a=c[...,3:]; land=c[...,:3]*(1-fog*a)+air*fog*a
    return s,land,a,z
if __name__=='__main__':
    import sys
    s,land,a,z=compose(sys.argv[1],-148)
    o=land+s*(1-a); o=o+.10*blur(np.minimum(o,6),z.shape[0]*.035)
    Image.fromarray((grade(o,float(sys.argv[3]),LOOK)*255+.5).astype('uint8')).save(sys.argv[2])
