# The brass and glass of the home page, and the things that stand for its sections: rendered, with transparent ground.
# python ui.py <outdir> [names…]
import bpy,sys,os,math,mathutils
from mathutils import Vector,Euler,Matrix
OUT=os.path.abspath(sys.argv[1]); os.makedirs(OUT,exist_ok=True); ONLY=sys.argv[2:]
D=math.radians
def fresh(w,h,tall,samples=48,hdr='umhlanga_sunrise'):
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene
    s.render.engine='CYCLES'; s.cycles.samples=samples; s.cycles.use_denoising=True; s.cycles.max_bounces=5; s.render.film_transparent=True
    s.render.resolution_x=w; s.render.resolution_y=h; s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - Medium High Contrast'
    s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGBA'
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); cam.data.type='ORTHO'; cam.data.sensor_fit='VERTICAL'; cam.data.ortho_scale=tall; cam.location=(0,-20,0); cam.rotation_euler=(D(90),0,0); s.collection.objects.link(cam); s.camera=cam
    wd=bpy.data.worlds.new('w'); s.world=wd; wd.use_nodes=True; nt=wd.node_tree; e=nt.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load(os.path.abspath(f'lib/{hdr}/{hdr}.hdr')); nt.links.new(e.outputs[0],nt.nodes['Background'].inputs[0]); nt.nodes['Background'].inputs[1].default_value=.55
    def area(at,e,col,size):
        l=bpy.data.lights.new('l','AREA'); l.energy=e; l.color=col; l.size=size; o=bpy.data.objects.new('l',l); o.location=at; o.rotation_euler=(-Vector(at)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o)
    k=tall*tall
    area((-tall*.9,-tall*1.3,tall*1.3),70*k,(1,.80,.55),tall*.9)         # warm, from the fire
    area((tall*1.2,-tall*.5,tall*.7),34*k,(.55,.72,1),tall*.8)           # cold, from the sky
    return s
def mat(name,col,metal=0,rough=.4,bump=0,scale=30,worn=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rough
    n=nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=scale; n.inputs['Detail'].default_value=8; g=nt.nodes.new('ShaderNodeTexCoord'); nt.links.new(g.outputs['Object'],n.inputs['Vector'])
    r=nt.nodes.new('ShaderNodeMapRange'); r.inputs['To Min'].default_value=max(rough-.14,.05); r.inputs['To Max'].default_value=rough+.2; nt.links.new(n.outputs['Fac'],r.inputs['Value']); nt.links.new(r.outputs[0],b.inputs['Roughness'])
    if worn:
        x=nt.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.inputs['A'].default_value=(*col,1); x.inputs['B'].default_value=(*worn,1); q=nt.nodes.new('ShaderNodeTexNoise'); q.inputs['Scale'].default_value=scale*.12; q.inputs['Detail'].default_value=10; q.inputs['Roughness'].default_value=.7; nt.links.new(g.outputs['Object'],q.inputs['Vector'])
        rr=nt.nodes.new('ShaderNodeMapRange'); rr.inputs['From Min'].default_value=.42; rr.inputs['From Max'].default_value=.68; nt.links.new(q.outputs['Fac'],rr.inputs['Value']); nt.links.new(rr.outputs[0],x.inputs['Factor']); nt.links.new(x.outputs['Result'],b.inputs['Base Color'])
    if bump:
        u=nt.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value=bump; u.inputs['Distance'].default_value=.01; nt.links.new(n.outputs['Fac'],u.inputs['Height']); nt.links.new(u.outputs[0],b.inputs['Normal'])
    return m
def brass(): return mat('brass',(.78,.50,.19),1,.26,.12,26,(.40,.22,.08))
def dark(): return mat('dark',(.012,.016,.022),.2,.34,.05,18)
def amber():
    m=mat('amber',(.93,.42,.035),.55,.30,.10,14,(.70,.24,.015)); return m
def cut(w,h,c):                                  # a plate with cut corners
    return [(-w/2+c,-h/2),(w/2-c,-h/2),(w/2,-h/2+c),(w/2,h/2-c),(w/2-c,h/2),(-w/2+c,h/2),(-w/2,h/2-c),(-w/2,-h/2+c)]
def poly(n,r,turn=0): return [(r*math.cos(turn+i*math.tau/n),r*math.sin(turn+i*math.tau/n)) for i in range(n)]
def plate(outline,m,deep=.06,bevel=.02,y=0,hole=None,res=4):
    c=bpy.data.curves.new('p','CURVE'); c.dimensions='2D'; c.fill_mode='BOTH'; c.extrude=deep/2; c.bevel_depth=bevel; c.bevel_resolution=res; c.offset=-bevel
    for q in [outline]+([hole] if hole else []):
        sp=c.splines.new('POLY'); sp.points.add(len(q)-1); sp.use_cyclic_u=True
        for p,v in zip(sp.points,q): p.co=(v[0],v[1],0,1)
    o=bpy.data.objects.new('p',c); o.rotation_euler=(D(90),0,0); o.location=(0,y,0); bpy.context.scene.collection.objects.link(o); c.materials.append(m); return o
def ball(at,r,m):
    import bmesh
    me=bpy.data.meshes.new('b'); b=bmesh.new(); bmesh.ops.create_uvsphere(b,u_segments=24,v_segments=14,radius=r); b.to_mesh(me); b.free()
    for f in me.polygons: f.use_smooth=True
    o=bpy.data.objects.new('b',me); o.location=at; bpy.context.scene.collection.objects.link(o); me.materials.append(m); return o
def model(n,at=(0,0,0),rot=(0,0,0),k=1,skip=(),only=None):
    with bpy.data.libraries.load(os.path.abspath(f'lib/{n}/{n}.blend'),link=False) as (a,b): b.objects=[x for x in a.objects if not x.startswith('wdg') and not any(q in x for q in skip) and (not only or any(q in x for q in only))]
    r=[o for o in b.objects if o.type=='MESH']
    for o in b.objects: bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    P=[o.matrix_world@Vector(c) for o in r for c in o.bound_box]; lo=Vector([min(p[i] for p in P) for i in range(3)]); hi=Vector([max(p[i] for p in P) for i in range(3)]); mid=(lo+hi)/2; big=max(hi-lo)
    T=Matrix.Translation(at)@Euler([D(x) for x in rot]).to_matrix().to_4x4()@Matrix.Scale(k/big,4)@Matrix.Translation(-mid)
    W={o.name:T@o.matrix_world for o in r}
    for o in r: o.parent=None; o.constraints.clear(); o.animation_data_clear(); o.matrix_world=W[o.name]
    return r
def out(n):
    s=bpy.context.scene; s.render.filepath=f'{OUT}/{n}.png'; bpy.ops.render.render(write_still=True); print('done',n,flush=True)
def do(n): return not ONLY or n in ONLY
# things: each fills a square of 1
THINGS={'trunk':('vintage_suitcase',(6,0,24),.92,(),('01',)),'bench':('bolt_action_rifle_7_62',(0,-34,8),1.12,('bullet','scope','wrap'),None),'bazaar':('treasure_chest',(16,0,28),.90,(),None),'tide':('seadogs_compass',(28,0,22),.98,(),None),'sky':('vintage_binocular',(-52,18,24),.84,(),None),
 'trail':('brass_diya_lantern',(4,0,20),1.02,('chain',),None),'oil':('vintage_oil_lamp',(4,0,0),1.0,(),None),'nights':('mantel_clock_01',(8,0,18),1.0,(),None),'tools':('metal_toolbox',(16,0,24),.88,(),None),'pocket':('pocket_watch',(0,0,0),1.0,(),None),'alarm':('alarm_clock_01',(6,0,16),1.0,(),None)}
for n,(m,rot,k,skip,only) in THINGS.items():
    if do(n): fresh(320,320,1.06); model(m,rot=rot,k=k,skip=skip,only=only); out(n)
if do('watch'): fresh(900,900,1.04,72); r=model('vintage_pocket_watch',k=1.0,skip=('hand',)); out('watch')
if do('hands'):
    fresh(900,900,1.04,24); model('vintage_pocket_watch',k=1.0); out('hands')
if do('go'):
    fresh(1200,340,1.0,64); w=3.42; plate(cut(w,.90,.16),brass(),.10,.035,0); plate(cut(w-.13,.77,.12),dark(),.10,.01,-.045); plate(cut(w-.19,.71,.10),amber(),.10,.028,-.08)
    b=brass(); [ball((x*(w/2-.17),-.17,z*.27),.026,b) for x in (-1,1) for z in (-1,1)]; out('go')
if do('face'):
    fresh(420,420,1.0); b=brass(); plate(cut(.96,.96,.12),b,.10,.030,0,cut(.80,.80,.085)[::-1]); plate(cut(.99,.10,.03),b,.06,.02,.02).location.z=0; [ball((x*.44,-.09,z*.44),.022,b) for x in (-1,1) for z in (-1,1)]; bpy.data.objects.remove(bpy.data.objects[[o.name for o in bpy.data.objects if o.type=='CURVE'][1]]); out('face')
if do('medal'):
    fresh(300,300,1.0); b=brass(); plate(poly(6,.47,D(90)),b,.10,.035,0); plate(poly(6,.385,D(90)),dark(),.10,.012,-.045); [ball((.415*math.cos(D(90+60*i)),-.10,.415*math.sin(D(90+60*i))),.020,b) for i in range(6)]; out('medal')
if do('card'):                                 # stretched in nine parts: corners of brass, dark glass between
    fresh(384,384,1.0,48); b=brass(); plate(cut(.98,.98,.11),b,.05,.010,0,cut(.955,.955,.10)[::-1])
    for sx in (-1,1):
        for sz in (-1,1):
            q=[(0,.0),(-.20,0),(-.20,-.032),(-.10,-.032),(-.032,-.10),(-.032,-.20),(0,-.20)]
            q=[(-.10,.0),(-.23,0),(-.215,-.026),(-.112,-.026),(-.026,-.112),(-.026,-.215),(0,-.23),(0,-.10)]
            q=[((x+.49)*sx,(z+.49)*sz) for x,z in q]; plate(q,b,.07,.008,-.02)
    out('card')
if do('chip'):
    fresh(480,160,1.0,48); plate(cut(2.94,.94,.22),brass(),.06,.02,0); plate(cut(2.86,.86,.19),dark(),.06,.008,-.03); out('chip')
if do('slot'):
    fresh(300,300,1.0,48); b=mat('steel',(.22,.24,.27),1,.34,.1,22,(.10,.10,.11)); plate(cut(.97,.97,.12),b,.05,.014,0,cut(.925,.925,.105)[::-1]); out('slot')
if do('slot_on'):
    fresh(300,300,1.0,48); plate(cut(.97,.97,.12),brass(),.05,.018,0,cut(.90,.90,.10)[::-1]); out('slot_on')
