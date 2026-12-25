"""The rendered cove → what the phone needs (D-1852). python bake.py <folder> storm first clear snow"""
exec(open('dev.py').read().split("if __name__")[0])
import json,sys,os
OUT=sys.argv[1]; FOV=40.; PITCH=1.5
SKY={'storm':('the_sky_is_on_fire',-148,.9,.36,{},.75),'first':('umhlanga_sunrise',-120,.9,.52,{'shade':(.90,.96,1.08),'light':(1.04,.98,.94),'mid':-3.0,'sat':1.08},.45),
 'clear':('qwantani_moonrise_puresky',-150,.9,.115,{'shade':(.62,.86,1.25),'light':(.82,.96,1.14),'mid':-3.6,'sat':.80},.9),'snow':('kloppenheim_07_puresky',-150,.8,.62,{'shade':(.78,.94,1.16),'light':(.98,.98,1.02),'mid':-3.0,'sat':1.0},.45)}
def pic(a,name,q,size=None):
    n=np.random.default_rng(1).random(a.shape[:2]+(1,))-.5; b=a.copy(); b[...,:3]+=n/255
    im=Image.fromarray((np.clip(b,0,1)*255+.5).astype('uint8'))
    if size: im=im.resize(size,Image.LANCZOS)
    im.save(f'{OUT}/{name}.webp',quality=q,method=6,exact=True); print(name,im.size,os.path.getsize(f'{OUT}/{name}.webp')>>10,'KB',flush=True)
z0=None
for n in sys.argv[2:]:
    f,turn,k_sky,k,look,dark=SKY[n]; look={**LOOK,**look}
    c,z=read(f'F_{n}.exr'); h,w=z.shape; idx=next(v for q,v in last.items() if 'Index' in q)
    fire=read('F_fire_snow.exr' if n=='snow' else 'F_fire.exr')[0][...,:3]
    fire=fire*np.array([1,.78,.62],'f4')
    s=sky(f'lib8/{f}/{f}.hdr',w,h,turn,FOV,PITCH,k_sky)
    y=np.linspace(0,1,h)[:,None,None]; s=s*((1-dark)+dark*np.clip(y/.52,0,1)**1.3)
    a=c[...,3:]; row=int(h*.52); al=(low:=blur(s,h*.05))[row:row+1].repeat(h,0); m=al.mean(-1,keepdims=True)
    air=np.minimum(m,.75)*(al/m*.45+np.array([.80,.74,.86],'f4')*.55)*.8
    fog=(1-np.exp(-np.maximum(np.minimum(z,9000.)-30,0)/620))[...,None]
    def picture(fk):
        land=(c[...,:3]+fire*fk)*(1-fog)+air*fog*a; o=land+s*(1-a); return grade(o+.10*blur(np.minimum(o,6),h*.035),k,look)
    kf=.36/k*3.4
    lit=picture(kf); un=picture(kf*.55)
    pic(np.concatenate([lit,a],-1),n+'_land',90)
    card=lit*1.0; pic(card[int(h*.06):int(h*.94),int(w*.12):int(w*.95)],n+'_card',88,(560,247))
    pic(np.clip(un/np.maximum(lit,.02),0,1),n+'_low',80,(w//4,h//4))
    pic(grade(s+.10*blur(np.minimum(s,6),h*.035),k,look),n+'_sky',93,(w*3//4//4*4,h*3//4//4*4))
    if z0 is None:
        z0=z; water=((idx>.5)|((z>250)&(a[...,0]>.5)&(np.arange(h)[:,None]>h*.53))).astype('f4')
        far=np.clip((np.minimum(z,2000.)-20)/60,0,1)*a[...,0]
        pic(np.stack([water,far,np.zeros_like(far)],-1),'map',85,(w//4,h//4))
        # the shape the picture lies on, so the lens can move a little: only what is near matters
        gx,gy=96,40; zz=np.where(a[...,0]>.5,z,400.); zz=np.minimum(zz,400.); g=np.empty((gy+1,gx+1))
        for j in range(gy+1):
            for i in range(gx+1):
                cy,cx=int(j*(h-1)/gy),int(i*(w-1)/gx); g[j,i]=1/np.mean(1/zz[max(0,cy-14):cy+15,max(0,cx-14):cx+15])
        d=json.load(open('ground.json')); d.update(fov=FOV,aspect=w/h,gx=gx,gy=gy,depth=[round(float(v),2) for v in g.flat]); json.dump(d,open(OUT+'/cove.json','w'),separators=(',',':'))
    u=np.load(f'lib8/{f}/{f}.hdr.npy',mmap_mode='r'); H,W=u.shape[:2]; q=W//256; e=u[::max(1,q//4),::max(1,q//4)]; e=e[...,:3].astype('f4')*np.exp2(e[...,3:].astype('f4')-136); r=e.shape[1]//256
    e=np.minimum(e[:128*r,:256*r].reshape(128,r,256,r,3).mean((1,3)),12)*k_sky*k; np.save(f'{n}_env.npy',e); print(n,'mean',e.mean((0,1)))
    t=np.clip(e/4,0,1)**.5; Image.fromarray((t*255+.5).astype('uint8')).save(f'{OUT}/{n}_env.webp',quality=92)
