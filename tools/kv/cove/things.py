# python things.py <raw dir> <out dir>: cuts every picture to what is on it and fits it into 256 px
import sys,glob,os
from PIL import Image
for p in sorted(glob.glob(sys.argv[1]+'/*.png')):
    m=Image.open(p).convert('RGBA'); n=os.path.basename(p)[:-4]
    if n.startswith('who_'): m=m.resize((256,256),Image.LANCZOS)
    else:
        b=m.getchannel('A').point(lambda x:255 if x>24 else 0).getbbox()
        if not b: print('EMPTY',n); continue
        m=m.crop(b)
        if n.startswith('arm_'): m=m.rotate(24,expand=True,resample=Image.BICUBIC); m=m.crop(m.getbbox())
        m.thumbnail((240,240),Image.LANCZOS); q=Image.new('RGBA',(256,256)); q.paste(m,((256-m.width)//2,(256-m.height)//2)); m=q
    if n.startswith('arm_'):                     # dark steel, lifted so its form shows
        import numpy as np
        a=np.asarray(m).astype('f4')/255; a[...,:3]=np.clip(a[...,:3]*1.5,0,1)**.72; m=Image.fromarray((a*255).astype('u1'),'RGBA')
    m.save(f'{sys.argv[2]}/{n}.webp',quality=90,method=6)
