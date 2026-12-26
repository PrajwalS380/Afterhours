# The side of the wreck that lies before your cove (chapter 69): ten hatches in tarred planks, once shut and once open.
# python wreck.py <outdir> [--s 24] [--small]      (in the environment of README.md)
import bpy,sys,math,random,os
A=sys.argv[1:]; OUT=A[0]; S=int(A[A.index('--s')+1]) if '--s' in A else 96; SMALL='--small' in A
sys.argv=['x',OUT,'-']; exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'uilib.py')).read())
W,H=8.4,3.0                                           # m of hull in the picture
PX=(840,300) if SMALL else (1680,600)
HATCH=[((i-2)*1.58,(.68,-.68)[j]) for j in range(2) for i in range(5)]; HW,HH=.50,.44       # half sizes of a hatch
R=random.Random(317)

def link(m,a,b): m.node_tree.links.new(a,b)
def timber(name,dark_,light,wet=0.0,paint=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; b=n['Principled BSDF']
    g=n.new('ShaderNodeNewGeometry'); o=n.new('ShaderNodeObjectInfo')
    mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(.55,1,9); link(m,g.outputs['Position'],mp.inputs['Vector'])
    add=n.new('ShaderNodeVectorMath'); add.operation='ADD'; link(m,mp.outputs[0],add.inputs[0])
    mul=n.new('ShaderNodeVectorMath'); mul.operation='SCALE'; mul.inputs[0].default_value=(37,11,53); link(m,o.outputs['Random'],mul.inputs['Scale']); link(m,mul.outputs[0],add.inputs[1])
    grain=n.new('ShaderNodeTexNoise'); grain.inputs['Scale'].default_value=4.2; grain.inputs['Detail'].default_value=12; grain.inputs['Roughness'].default_value=.68; grain.inputs['Distortion'].default_value=.5; link(m,add.outputs[0],grain.inputs['Vector'])
    big=n.new('ShaderNodeTexNoise'); big.inputs['Scale'].default_value=1.3; big.inputs['Detail'].default_value=9; big.inputs['Roughness'].default_value=.62; link(m,g.outputs['Position'],big.inputs['Vector'])
    ramp=n.new('ShaderNodeMix'); ramp.data_type='RGBA'; ramp.inputs['A'].default_value=(*dark_,1); ramp.inputs['B'].default_value=(*light,1)
    f=n.new('ShaderNodeMapRange'); f.inputs['From Min'].default_value=.36; f.inputs['From Max'].default_value=.68; link(m,grain.outputs['Fac'],f.inputs['Value']); link(m,f.outputs[0],ramp.inputs['Factor'])
    each=n.new('ShaderNodeHueSaturation'); v=n.new('ShaderNodeMapRange'); v.inputs['To Min'].default_value=.62; v.inputs['To Max'].default_value=1.35; link(m,o.outputs['Random'],v.inputs['Value']); link(m,v.outputs[0],each.inputs['Value']); link(m,ramp.outputs['Result'],each.inputs['Color'])
    col=each.outputs['Color']
    if paint:                                         # what is left of old paint
        p=n.new('ShaderNodeMix'); p.data_type='RGBA'; q=n.new('ShaderNodeMapRange'); q.inputs['From Min'].default_value=.47; q.inputs['From Max'].default_value=.52; link(m,big.outputs['Fac'],q.inputs['Value']); link(m,q.outputs[0],p.inputs['Factor']); link(m,col,p.inputs['A']); p.inputs['B'].default_value=(*paint,1); col=p.outputs['Result']
    sep=n.new('ShaderNodeSeparateXYZ'); link(m,g.outputs['Position'],sep.inputs[0])
    low=n.new('ShaderNodeMapRange'); low.inputs['From Min'].default_value=.1; low.inputs['From Max'].default_value=-1.5; link(m,sep.outputs['Z'],low.inputs['Value'])      # green and wet towards the water
    am=n.new('ShaderNodeMath'); am.operation='MULTIPLY'; link(m,low.outputs[0],am.inputs[0]); q=n.new('ShaderNodeMapRange'); q.inputs['From Min'].default_value=.44; q.inputs['From Max'].default_value=.60; link(m,big.outputs['Fac'],q.inputs['Value']); link(m,q.outputs[0],am.inputs[1])
    moss=n.new('ShaderNodeMix'); moss.data_type='RGBA'; moss.inputs['B'].default_value=(.030,.055,.018,1); link(m,am.outputs[0],moss.inputs['Factor']); link(m,col,moss.inputs['A']); link(m,moss.outputs['Result'],b.inputs['Base Color'])
    rough=n.new('ShaderNodeMapRange'); rough.inputs['From Min'].default_value=.35; rough.inputs['From Max'].default_value=.65; rough.inputs['To Min'].default_value=.24; rough.inputs['To Max'].default_value=.72; link(m,big.outputs['Fac'],rough.inputs['Value']); link(m,rough.outputs[0],b.inputs['Roughness'])
    u=n.new('ShaderNodeBump'); u.inputs['Strength'].default_value=.75; u.inputs['Distance'].default_value=.020; link(m,grain.outputs['Fac'],u.inputs['Height']); link(m,u.outputs[0],b.inputs['Normal'])
    return m
def box(at,size,m,rot=(0,0,0),bev=.012,parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1); o=bpy.context.object; o.scale=size; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bev:
        k=o.modifiers.new('b','BEVEL'); k.width=min(bev,min(size)*.4); k.segments=2; k.harden_normals=False
    o.location=at; o.rotation_euler=rot; o.data.materials.append(m)
    if parent: o.parent=parent
    return o
def scene():
    s=fresh(PX[0],PX[1],H,S); s.camera.data.sensor_fit='VERTICAL'
    c=s.camera; c.data.type='PERSP'; c.location=(.25,-9.5,-.55); c.rotation_euler=(D(93.2),0,D(1.5)); c.data.sensor_fit='HORIZONTAL'; c.data.angle=2*math.atan(W*.5/9.5)
    for o in list(s.collection.objects):
        if o.type=='LIGHT': bpy.data.objects.remove(o)
    def area(at,e,col,size,to=(0,0,0)):
        l=bpy.data.lights.new('l','AREA'); l.energy=e; l.color=col; l.size=size; o=bpy.data.objects.new('l',l); o.location=at; o.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o)
    area((-6.5,-3.4,2.8),620,(1,.62,.34),1.0,(-.5,0,0)); area((6.5,-4.5,3.5),260,(.45,.64,1),2.0,(1,0,0)); area((0,-6,-3),70,(1,.72,.5),4)
    s.world.node_tree.nodes['Background'].inputs[1].default_value=.22
    s.render.film_transparent=False
    return s
def hull(open_):
    tar=timber('tar',(.010,.008,.007),(.075,.046,.028)); wale=timber('wale',(.014,.010,.008),(.10,.060,.034),paint=(.33,.20,.055)); frame=timber('frame',(.02,.013,.009),(.14,.082,.045)); red=timber('red',(.05,.008,.005),(.16,.028,.014),paint=(.24,.030,.014))
    iron=mat('iron',(.045,.040,.038),.85,.55,.5,34,(.15,.050,.018)); br=brass(); black=mat('black',(.004,.004,.005),0,.9)
    z=-H/2-.35
    while z<H/2+.4:                                   # planks, each a little further out or in than the next
        h=R.uniform(.175,.225); x=-W/2-R.uniform(.4,2)
        while x<W/2+.6:
            l=R.uniform(1.7,3.1); cuts=[(x,x+l-.012)]
            for hx,hz in HATCH:
                if abs(z+h/2-hz)<HH+h/2-.075:
                    cuts=[q for a,b in cuts for q in ((a,min(b,hx-HW)),(max(a,hx+HW),b)) if q[1]-q[0]>.03]
            out_=R.uniform(-.012,.016)
            for a,b in cuts:
                box(((a+b)/2,.06-out_,z+h/2),(b-a,.12,h-.014),tar,(R.uniform(-.02,.02),0,0),.014)
                for nx in (a+.05,b-.05):
                    if R.random()<.8: ball((nx,-.004-out_,z+h/2+R.uniform(-.05,.05)),.011,iron)
            x+=l
        z+=h
    for wz,wh in ((1.36,.17),(0,.20),(-1.37,.18)):    # the thick timbers that run along her
        x=-W/2-1
        while x<W/2+.5:
            l=R.uniform(2.6,3.9); box((x+l/2,-.045,wz),(l-.014,.19,wh),wale,(0,0,0),.025); 
            for k in range(int(l/.42)): ball((x+.2+k*.42,-.145,wz+(.045 if k%2 else -.045)),.021,iron)
            x+=l
    for i,(hx,hz) in enumerate(HATCH):
        for sx in (-1,1): box((hx+sx*(HW+.035),-.03,hz),(.09,.20,2*HH+.16),frame,(0,0,0),.016)
        for sz in (-1,1): box((hx,-.03,hz+sz*(HH+.035)),(2*HW+.16,.20,.09),frame,(0,0,0),.016)
        box((hx,1.3,hz),(2*HW+.5,.02,2*HH+.5),black,bev=0)
        for sx in (-1,1): box((hx+sx*(HW+.02),.65,hz),(.03,1.3,2*HH),frame,bev=0)
        for sz in (-1,1): box((hx,.65,hz+sz*(HH+.02)),(2*HW,1.3,.03),frame,bev=0)
        hinge=bpy.data.objects.new('hinge',None); bpy.context.scene.collection.objects.link(hinge); hinge.location=(hx,-.085,hz+HH-.01); hinge.rotation_euler=(D(-108-R.uniform(-5,6)) if open_ else 0,0,0)
        for k in range(4): box(((k-1.5)*HW*.49,.022,-HH+.01),(HW*.485,.055,2*HH-.03),red if k%4!=9 else tar,parent=hinge,bev=.008)
        for sx in (-1,1):
            box((sx*HW*.60,-.014,-HH*.80),(.070,.018,HH*1.62),iron,parent=hinge,bev=.006)
            for k in range(4): 
                q=ball((sx*HW*.60,-.026,-HH*(.16+.42*k)),.016,iron); q.parent=hinge
            c=box((sx*HW*.60,-.015,.012),(.11,.05,.05),iron,parent=hinge,bev=.02)
        bpy.ops.mesh.primitive_torus_add(major_radius=.072,minor_radius=.013); t=bpy.context.object; t.data.materials.append(br); t.parent=hinge; t.location=(0,-.040,-HH*1.62); t.rotation_euler=(D(78),0,0)
        q=ball((0,-.028,-HH*1.62+.07),.022,br); q.parent=hinge
        plate_=plate(cut(.21,.15,.03),br,.02,.006); plate_.location=(hx,-.150,hz+HH+.035); plate_.rotation_euler=(D(90),0,0)
        t=bpy.data.curves.new('n','FONT'); t.body=str(i+1); t.size=.125; t.align_x='CENTER'; t.align_y='CENTER'; t.extrude=.004; o=bpy.data.objects.new('n',t); o.rotation_euler=(D(90),0,0); o.location=(hx,-.166,hz+HH+.035); t.materials.append(black); bpy.context.scene.collection.objects.link(o)
    shell=mat('shell',(.42,.38,.31),0,.75,.9,60,(.20,.17,.12))
    for k in range(260):                              # barnacles, thick below and in corners
        x=R.uniform(-W/2,W/2); z=-H/2+abs(R.gauss(0,.42))
        if any(abs(x-hx)<HW+.1 and abs(z-hz)<HH+.1 for hx,hz in HATCH): continue
        for _ in range(R.randint(2,7)):
            r=R.uniform(.010,.026); bpy.ops.mesh.primitive_cone_add(vertices=9,radius1=r,radius2=r*.45,depth=r*1.1,location=(x+R.gauss(0,.05),-.015-r*.3,z+R.gauss(0,.05)),rotation=(D(90)+R.uniform(-.3,.3),0,R.uniform(-.3,.3))); bpy.context.object.data.materials.append(shell)
    weed=mat('weed',(.022,.040,.012),0,.28,.4,50,(.05,.045,.012))
    for k in range(120):                              # weed that hangs where the water left it
        x=R.uniform(-W/2,W/2); z=R.choice((-1.30,-1.30,-.12))+R.uniform(-.03,.05); l=R.uniform(.10,.42)*(1 if z<-1 else .7)
        if z>-1 and R.random()<.55: continue
        c=bpy.data.curves.new('w','CURVE'); c.dimensions='3D'; c.bevel_depth=R.uniform(.005,.012); sp=c.splines.new('POLY'); sp.points.add(5)
        for j,p in enumerate(sp.points): p.co=(x+.02*math.sin(j*1.7+k),-.150-.015*math.sin(j+k),z-l*j/5,1); p.radius=1-.12*j
        o=bpy.data.objects.new('w',c); c.materials.append(weed); bpy.context.scene.collection.objects.link(o)
def where():                                         # for KvWreckPage.HATCH
    from bpy_extras.object_utils import world_to_camera_view as v
    s=bpy.context.scene; bpy.context.view_layer.update()
    q=[]
    for hx,hz in HATCH:
        a=v(s,s.camera,Vector((hx-HW-.10,-.13,hz+HH+.13))); b=v(s,s.camera,Vector((hx+HW+.10,-.13,hz-HH-.10))); q.append('Rect2(%.4f, %.4f, %.4f, %.4f)'%(a.x,1-a.y,b.x-a.x,a.y-b.y))
    print('HATCH := ['+', '.join(q)+']',flush=True)
for name,open_ in (('hatches',False),('hatches_open',True)):
    R.seed(317); s=scene(); hull(open_); where(); s.render.image_settings.color_mode='RGB'; out(name)
