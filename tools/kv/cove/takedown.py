# python takedown.py <raw dir of kv_things_shot> <project>: faces and what was in the hand from its side, into game/ui/takedown
import sys,glob,os
import numpy as np
from PIL import Image,ImageFilter
raw,out=sys.argv[1],sys.argv[2]
for d in ('takedown',): os.makedirs(f'{out}/game/ui/{d}',exist_ok=True)
for p in sorted(glob.glob(raw+'/face_*.png')):
    m=Image.open(p).convert('RGBA').resize((128,128),Image.LANCZOS); a=np.asarray(m).astype('f4')/255
    a[...,:3]=np.clip(a[...,:3]*1.25,0,1)**.80
    Image.fromarray((a*255).astype('u1'),'RGBA').save(f'{out}/game/ui/takedown/{os.path.basename(p)}'.replace('.png','.webp'),quality=88,method=6)
for p in sorted(glob.glob(raw+'/arm_*.png')):
    m=Image.open(p).convert('RGBA'); b=m.getchannel('A').point(lambda x:255 if x>24 else 0).getbbox()
    if not b: print('EMPTY',p); continue
    m=m.crop(b); m.thumbnail((368,112),Image.LANCZOS)
    a=np.asarray(m).astype('f4')/255; l=a[...,:3].max(2); on=a[...,3]>.5
    l=np.clip((l-np.percentile(l[on],4))/(np.percentile(l[on],96)-np.percentile(l[on],4)+1e-6),0,1)*.55+.45      # white, its form still seen
    g=Image.fromarray((np.dstack([l,l,l,a[...,3]])*255).astype('u1'),'RGBA')
    q=Image.new('RGBA',(384,128)); at=((384-g.width)//2,(128-g.height)//2)
    rim=Image.new('L',q.size); rim.paste(g.getchannel('A'),at); rim=rim.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2))
    q.putalpha(rim.point(lambda x:int(x*.8))); q.alpha_composite(g,at)
    q.save(f'{out}/game/ui/takedown/{os.path.basename(p)[4:]}'.replace('.png','.webp'),quality=90,method=6)
