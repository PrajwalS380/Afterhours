# python uipics.py <ui dir of ui.py> <climb.png> <walk.png> <water.png> <out dir>
import sys,os,numpy as np
from PIL import Image,ImageFilter
u,*pics,out=sys.argv[1:]
SIZE={'watch':520,'go':1000,'medal':200,'face':320,'card':256,'chip':360,'slot':200,'slot_on':200}
USE=['trunk','bench','bazaar','tide','sky','trail','nights','pocket','watch','go','medal','face','card','chip','slot','slot_on']
for n in USE:
    m=Image.open(f'{u}/{n}.png').convert('RGBA'); w=SIZE.get(n,280); m=m.resize((w,round(m.height*w/m.width)),Image.LANCZOS)
    if n in('tide','sky','trunk','trail'):                       # dark things: lifted, or they drown in the night
        a=np.asarray(m).astype('f4')/255; a[...,:3]=np.clip(a[...,:3]*(1.75 if n in('tide','sky') else 1.25),0,1)**.88; m=Image.fromarray((a*255).astype('u1'),'RGBA')
    m.save(f'{out}/{n}.webp',quality=92,method=6)
for n,p in zip(('m_climb','m_walk','m_water'),pics):
    m=Image.open(p).convert('RGB').crop((150,60,1040,440)); a=np.asarray(m.resize((760,324),Image.LANCZOS)).astype('f4')/255
    y=a.mean(-1,keepdims=True); a=a*1.35; t=np.clip(y*2.2,0,1); a=a*(np.array([.72,.88,1.12])*(1-t)+np.array([1.16,.98,.78])*t); a=a/(1+a*.35); a=np.clip((a-.02)*1.18,0,1)
    b=np.asarray(Image.fromarray((np.clip(a-.45,0,1)*255).astype('u1')).filter(ImageFilter.GaussianBlur(14))).astype('f4')/255; a=np.clip(a+b*.9,0,1)
    Image.fromarray((a*255).astype('u1')).save(f'{out}/{n}.webp',quality=88,method=6)
