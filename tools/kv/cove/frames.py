# The sets of frames one collects (D-1854): python frames.py <outdir> [set…] → <set>_face.png, <set>_name.png, <set>_card.png
import sys,random
exec(open('uilib.py').read())
def emit(m,col,k):
    b=m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value=(*col,1); b.inputs['Emission Strength'].default_value=k; return m
def cracks(m,col,k,scale=7):                      # glows only in thin lines
    nt=m.node_tree; b=nt.nodes['Principled BSDF']; g=nt.nodes.new('ShaderNodeTexCoord'); v=nt.nodes.new('ShaderNodeTexVoronoi'); v.feature='DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value=scale; nt.links.new(g.outputs['Object'],v.inputs['Vector'])
    r=nt.nodes.new('ShaderNodeMapRange'); r.inputs['From Max'].default_value=.045; r.inputs['To Min'].default_value=k; r.inputs['To Max'].default_value=0; nt.links.new(v.outputs['Distance'],r.inputs['Value']); b.inputs['Emission Color'].default_value=(*col,1); nt.links.new(r.outputs[0],b.inputs['Emission Strength']); return m
def wood():
    m=mat('wood',(.34,.25,.17),0,.75,0,8); nt=m.node_tree; b=nt.nodes['Principled BSDF']; g=nt.nodes.new('ShaderNodeTexCoord'); mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1.2,22,22); w=nt.nodes.new('ShaderNodeTexNoise'); w.inputs['Scale'].default_value=3; w.inputs['Detail'].default_value=9
    nt.links.new(g.outputs['Object'],mp.inputs[0]); nt.links.new(mp.outputs[0],w.inputs['Vector']); c=nt.nodes.new('ShaderNodeValToRGB'); c.color_ramp.elements[0].position=.32; c.color_ramp.elements[0].color=(.07,.045,.028,1); c.color_ramp.elements[1].position=.68; c.color_ramp.elements[1].color=(.55,.43,.31,1); nt.links.new(w.outputs['Fac'],c.inputs[0]); nt.links.new(c.outputs[0],b.inputs['Base Color'])
    u=nt.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value=.6; u.inputs['Distance'].default_value=.012; nt.links.new(w.outputs['Fac'],u.inputs['Height']); nt.links.new(u.outputs[0],b.inputs['Normal']); return m
def ice():
    m=mat('ice',(.22,.55,.90),0,.08,.35,9); b=m.node_tree.nodes['Principled BSDF']; b.inputs['Transmission Weight'].default_value=.45; b.inputs['IOR'].default_value=1.31; return emit(m,(.10,.40,1),.10)
M=lambda *a,**k: mat('m',*a,**k)
LOOK={
 'driftwood':dict(edge=wood,pin=lambda:M((.10,.09,.08),1,.5)),
 'tin':dict(edge=lambda:M((.52,.54,.56),1,.42,.35,9,(.30,.31,.32)),pin=lambda:M((.62,.63,.64),1,.3)),
 'rope':dict(edge=lambda:M((.56,.42,.24),0,.85,.5,60,(.36,.25,.13)),pin=lambda:M((.12,.12,.13),1,.45)),
 'rust':dict(edge=lambda:M((.17,.15,.14),.85,.55,.6,16,(.44,.15,.035)),pin=lambda:M((.30,.13,.05),.7,.6,.4)),
 'copper':dict(edge=lambda:M((.90,.38,.20),1,.24,.15,18,(.14,.42,.34)),pin=lambda:M((.95,.50,.30),1,.18)),
 'steel':dict(edge=lambda:M((.10,.13,.19),1,.22,.08,24,(.22,.27,.36)),pin=lambda:M((.75,.80,.88),1,.15)),
 'ember':dict(edge=lambda:cracks(M((.025,.02,.018),0,.8,.8,12),(1,.17,.005),2.6),pin=lambda:emit(M((1,.4,.05)),(1,.22,.01),2.0)),
 'frost':dict(edge=ice,pin=lambda:emit(M((.85,.95,1),0,.1),(.6,.85,1),1.2)),
 'clock':dict(edge=lambda:M((.80,.52,.20),1,.22,.12,26,(.42,.24,.08)),pin=lambda:M((.90,.88,.84),1,.12)),
 'gold':dict(edge=lambda:M((1,.66,.16),1,.12,.05,20,(.95,.50,.08)),pin=lambda:emit(M((.9,.06,.04),.2,.05),(1,.03,.01),.12)),
 'lantern':dict(edge=lambda:M((.36,.21,.08),1,.30,.2,20,(.12,.07,.03)),pin=lambda:emit(M((1,.75,.35)),(1,.45,.08),1.6)),
 'moon':dict(edge=lambda:M((.035,.05,.20),.75,.16,.05,20,(.11,.06,.32)),pin=lambda:emit(M((.92,.94,1),.1,.1),(.45,.60,1),.35)),
}
def tube(points,r,m,closed=True):
    c=bpy.data.curves.new('t','CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=4; sp=c.splines.new('POLY'); sp.points.add(len(points)-1); sp.use_cyclic_u=closed
    for p,v in zip(sp.points,points): p.co=(*v,1)
    o=bpy.data.objects.new('t',c); bpy.context.scene.collection.objects.link(o); c.materials.append(m); return o
def along(w,h,r,step):                            # a rounded rectangle, walked: (x,z,nx,nz)
    L=[(w-2*r),(math.pi/2*r)]; out=[]
    segs=[((-w/2+r,h/2),(1,0),w-2*r),((w/2-r,h/2-r),0,None),((w/2,h/2-r),(0,-1),h-2*r),((w/2-r,-h/2+r),1,None),((w/2-r,-h/2),(-1,0),w-2*r),((-w/2+r,-h/2+r),2,None),((-w/2,-h/2+r),(0,1),h-2*r),((-w/2+r,h/2-r),3,None)]
    for a,d,l in segs:
        if l is not None:
            n=max(int(l/step),1)
            for i in range(n): t=i/n*l; out.append((a[0]+d[0]*t,a[1]+d[1]*t,-d[1],d[0]))
        else:
            n=max(int(math.pi/2*r/step),3)
            for i in range(n): g=math.pi/2-(d+i/n)*math.pi/2; out.append((a[0]+r*math.cos(g),a[1]+r*math.sin(g),math.cos(g),math.sin(g)))
    return out
def gear(x,z,r,m,y=-.05,teeth=12,hole=.45,turn=0):
    q=[]
    for i in range(teeth*4): a=turn+i/(teeth*4)*math.tau; k=r if i%4 in(1,2) else r*.80; q.append((x+k*math.cos(a),z+k*math.sin(a)))
    hq=[(x+r*hole*math.cos(-i/20*math.tau),z+r*hole*math.sin(-i/20*math.tau)) for i in range(20)]
    return plate(q,m,.04,.007,y,hq,2)
def shard(x,z,ang,l,wd,m,y=-.05):
    import bmesh
    me=bpy.data.meshes.new('s'); b=bmesh.new(); d=Vector((math.cos(ang),0,math.sin(ang))); n=Vector((-d.z,0,d.x)); o=Vector((x,y,z))
    base=[b.verts.new(o+n*wd*math.cos(i/5*math.tau)+Vector((0,1,0))*wd*math.sin(i/5*math.tau)) for i in range(5)]; mid=[b.verts.new(o+d*l*.6+n*wd*.9*math.cos(i/5*math.tau)+Vector((0,1,0))*wd*.9*math.sin(i/5*math.tau)) for i in range(5)]; tip=b.verts.new(o+d*l)
    for i in range(5): j=(i+1)%5; b.faces.new((base[i],base[j],mid[j],mid[i])); b.faces.new((mid[i],mid[j],tip))
    b.to_mesh(me); b.free(); ob=bpy.data.objects.new('s',me); bpy.context.scene.collection.objects.link(ob); me.materials.append(m)
def rim(w,h,t,cx,m,deep=.10,bev=.02,y=0): return plate(cut(w,h,cx),m,deep,min(bev,t*.42),y,cut(w-2*t,h-2*t,max(cx-t*.58,.01))[::-1])
def frame(name,w,h,t,cx,kind):
    k=LOOK[name]; e=k['edge'](); p=k['pin'](); R=random.Random(name+kind); corners=[(sx,sz) for sx in(-1,1) for sz in(-1,1)]; top=kind!='card'; X=w/2-t*.55; Z=h/2-t*.55
    if name=='driftwood':
        for s in(-1,1):
            for (a,b_,rot) in (((0,s*Z),w*1.0,0),((s*X,0),h*1.0,90)):
                n=7; q=[(-b_/2+R.uniform(-.0,.02),-t*.42),(b_/2,-t*.5),(b_/2+R.uniform(-.02,.01),t*.45)]+[(b_/2-b_*i/n,t*.5+R.uniform(-.012,.012)) for i in range(1,n)]+[(-b_/2,t*.42)]
                o=plate(q,e,.07,.012,-.02 if rot else 0); o.rotation_euler=(D(90),D(-rot+R.uniform(-1.2,1.2)*(1 if w<2 else .3)),0); o.location=(a[0],o.location.y,a[1])
        for sx,sz in corners: ball((sx*X,-.075,sz*Z),t*.20,p)
    elif name=='rope':
        P=along(w-t,h-t,t*1.6,.010); n=len(P); turns=round(n*.010/(t*1.9)); 
        for j in range(3):
            q=[]
            for i,(x,z,nx,nz) in enumerate(P): g=j/3*math.tau+i/n*turns*math.tau; q.append((x+nx*math.cos(g)*t*.24,math.sin(g)*t*.24,z+nz*math.cos(g)*t*.24))
            tube(q,t*.25,e)
        for sx,sz in corners:
            for o_ in(-.6,.6):
                c=Vector((sx*(w/2-t*.95),0,sz*(h/2-t*.95))); d=Vector((sx,0,sz)).normalized(); s=Vector((-d.z,0,d.x)); q=[tuple(c+d*(.20*t)+s*o_*t*.55+d*math.cos(i/18*math.tau)*t*.62+Vector((0,math.sin(i/18*math.tau)*t*.62,0))) for i in range(18)]; tube(q,t*.10,p)
    else:
        rim(w,h,t,cx,e)
        if name in('tin','rust'):
            for sx,sz in corners: ball((sx*(w/2-cx*.62-t*.18),-.065,sz*(h/2-cx*.62-t*.18)),t*.21,p)
            for sx in(-1,1): ball((sx*(w/2-t*.5),-.06,0),t*.16,p)
        if name=='rust':
            for sx,sz in corners: o=plate([(0,0),(t*2.6,0),(t*2.2,-t*.55),(t*.55,-t*.55),(t*.55,-t*2.2),(0,-t*2.6)],e,.05,.008,-.055); o.scale=(-sx,sz,1); o.location=(sx*(w/2+t*.10),-.05,sz*(h/2+t*.10))
        if name=='copper':
            q=k['pin'](); rim(w-t*.75,h-t*.75,t*.20,cx*.82,q,.05,.01,-.055)
            for sx,sz in corners: ball((sx*(w/2-cx*.5),-.05,sz*(h/2-cx*.5)),t*.34,q)
        if name=='steel':
            rim(w-t*.9,h-t*.9,t*.14,cx*.8,p,.04,.005,-.055)
            for sx,sz in corners:
                for a in(-.42,0,.42): shard(sx*(w/2-cx*.45),sz*(h/2-cx*.45),math.atan2(sz,sx)+a,t*(1.9 if a==0 else 1.35),t*.20,p if a==0 else e,-.03)
        if name=='ember':
            for sx,sz in corners:
                for i in range(5): shard(sx*(w/2-t*.7-R.random()*t*1.6),sz*(h/2-t*.7),math.pi/2+R.uniform(-.5,.5) if sz>0 else math.atan2(sz,sx)+R.uniform(-.5,.5),t*R.uniform(.7,1.7),t*.17,p if i%2 else e,-.04)
            for i in range(10): x=R.choice((-1,1))*R.uniform(w*.30,w/2); ball((x,-.1,R.choice((-1,1))*(h/2-t*R.uniform(-.2,.9))),t*R.uniform(.05,.11),p)
        if name=='frost':
            for sx,sz in corners:
                for i in range(9): shard(sx*(w/2-t*.6-(R.random()**2)*t*2.6*(i%2)),sz*(h/2-t*.6-(R.random()**2)*t*2.6*((i+1)%2)),math.atan2(sz,sx)+R.uniform(-1.0,1.0),t*R.uniform(.7,1.9),t*R.uniform(.10,.20),e if i%3 else p,-.05)
        if name=='clock':
            for j,(sx,sz) in enumerate(corners): gear(sx*(w/2-t*.95),sz*(h/2-t*.95),t*1.15,e,-.06,12,.50,j); gear(sx*(w/2-t*.95),sz*(h/2-t*.95),t*.52,p,-.09,8,.35,j)
            if top: gear(0,h/2-t*.45,t*.95,p,-.06,14,.55)
        if name=='gold':
            rim(w-t*.8,h-t*.8,t*.13,cx*.8,e,.05,.008,-.05)
            for sx,sz in corners:
                for a in(-.75,-.38,0,.38,.75): shard(sx*(w/2-cx*.42),sz*(h/2-cx*.42),math.atan2(sz,sx)+a,t*(1.85-abs(a)*.9),t*.20,e,-.03)
                ball((sx*(w/2-cx*.42),-.09,sz*(h/2-cx*.42)),t*.40,p)
            if top:
                for a in(-.8,-.4,0,.4,.8): shard(0,h/2-t*.3,math.pi/2+a,t*(1.7-abs(a)*.7),t*.19,e,-.03)
                ball((0,-.09,h/2-t*.3),t*.36,p)
        if name=='lantern':
            for sx,sz in corners: ball((sx*(w/2-cx*.45),-.06,sz*(h/2-cx*.45)),t*.42,p); o=rim(t*1.35,t*1.35,t*.16,t*.35,e,.05,.008,-.12); o.location=(sx*(w/2-cx*.45),-.12,sz*(h/2-cx*.45))
            if top:
                n=max(int(w/(t*2.2)),3)
                for i in range(1,n): ball((-w/2+w*i/n,-.07,h/2-t*.5),t*.17,p); ball((-w/2+w*i/n,-.07,-h/2+t*.5),t*.17,p)
        if name=='moon':
            q=k['pin'](); rim(w-t*1.1,h-t*1.1,t*.10,cx*.75,q,.04,.004,-.055); rim(w+t*.06,h+t*.06,t*.10,cx,q,.05,.004,-.03)
            for sx,sz in corners:
                c=[(math.cos(a)*t*.95,math.sin(a)*t*.95) for a in [i/20*math.pi*1.3-math.pi*.65 for i in range(21)]]+[(math.cos(a)*t*.80+t*-.36+.0,math.sin(a)*t*.80) for a in [math.pi*.58-i/20*math.pi*1.16 for i in range(21)]]
                o=plate(c,q,.05,.006,-.08); o.scale=(sx,1,1); o.location=(sx*(w/2-t*.95),-.08,sz*(h/2-t*.95)); ball((sx*(w/2-t*1.15),-.08,sz*(h/2-t*.95)),t*.20,q)
    return e,p
for n in LOOK:
    if ONLY and n not in ONLY: continue
    fresh(360,360,1.0,40); frame(n,.86,.86,.080,.12,'face'); out(n+'_face')
    fresh(760,200,1.0,40); frame(n,3.56,.80,.085,.20,'name'); plate(cut(3.50,.74,.19),dark(),.03,.004,.05); out(n+'_name')
    fresh(512,512,1.0,40); frame(n,.90,.90,.040,.085,'card'); out(n+'_card')
