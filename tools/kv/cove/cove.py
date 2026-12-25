import bpy,sys,os,math,random,argparse
from mathutils import Vector,Matrix,Euler
import numpy as np
p=argparse.ArgumentParser(); p.add_argument('--out',default='cove'); p.add_argument('--w',type=int,default=1066); p.add_argument('--h',type=int,default=480); p.add_argument('--s',type=int,default=24)
p.add_argument('--sky',default='the_sky_is_on_fire'); p.add_argument('--turn',type=float,default=-148); p.add_argument('--sky_k',type=float,default=.9); p.add_argument('--grass',type=int,default=1); p.add_argument('--fov',type=float,default=37)
p.add_argument('--light',default='all'); p.add_argument('--mode',default=''); p.add_argument('--ground',type=int,default=0); p.add_argument('--top',type=int,default=0); a=p.parse_args()
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene; C=sc.collection
R=random.Random(5); lib={}
def load(n):
    if n not in lib:
        before=set(bpy.data.objects)
        with bpy.data.libraries.load(os.path.abspath(f'lib/{n}/{n}.blend'),link=False) as (x,y): y.objects=x.objects
        lib[n]={o.name:o for o in bpy.data.objects if o not in before}
    return lib[n]
def put(n,at,rz=0,k=1,lod=1,tilt=(0,0),only=None):
    r=[]
    for name,o in load(n).items():
        if o.type!='MESH' or 'LOD' in name and not name.endswith(f'LOD{lod}') or only and only not in name: continue
        q=o.copy(); C.objects.link(q)
        base=Matrix() if only else o.matrix_world.copy()
        q.parent=None; q.matrix_world=Matrix.Translation(at)@Euler((tilt[0],tilt[1],rz)).to_matrix().to_4x4()@Matrix.Scale(k,4)@base; r.append(q)
    assert r,(n,only,list(lib[n])[:6]); return r
def light(kind,at,e,col,size=.1,group='fire'):
    l=bpy.data.lights.new('l',kind); l.energy=e; l.color=col
    if kind=='POINT': l.shadow_soft_size=size
    o=bpy.data.objects.new('l',l); o.location=at; C.objects.link(o); o.lightgroup=group; return o
D=math.radians
exec(open('set.py').read())
# sky
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; nt=w.node_tree; bg=nt.nodes['Background']
env=nt.nodes.new('ShaderNodeTexEnvironment'); env.image=bpy.data.images.load(os.path.abspath(f'lib/{a.sky}/{a.sky}.hdr')); mp=nt.nodes.new('ShaderNodeMapping'); tc=nt.nodes.new('ShaderNodeTexCoord')
mp.inputs['Rotation'].default_value[2]=D(a.turn); nt.links.new(tc.outputs['Generated'],mp.inputs[0]); nt.links.new(mp.outputs[0],env.inputs[0]); nt.links.new(env.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=a.sky_k; w.lightgroup='sky'
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); C.objects.link(cam); sc.camera=cam
cam.data.sensor_fit='VERTICAL'; cam.data.angle_y=D(a.fov); cam.data.clip_end=20000; cam.data.clip_start=.05
cam.location=EYE; cam.rotation_euler=(D(90+PITCH),0,0)
if a.top: cam.location=(0,45,130); cam.rotation_euler=(0,0,0); cam.data.angle_y=D(60)
vl=sc.view_layers[0]; vl.use_pass_z=True; vl.use_pass_object_index=True
for g in ('sky','fire'): vl.lightgroups.add(name=g)
r=sc.render; r.engine='CYCLES'; r.resolution_x=a.w; r.resolution_y=a.h; c=sc.cycles; c.samples=a.s; c.use_denoising=True; c.denoising_input_passes='RGB_ALBEDO_NORMAL'; c.max_bounces=5; c.diffuse_bounces=2; c.transparent_max_bounces=12; c.sample_clamp_indirect=4; c.use_adaptive_sampling=True; c.adaptive_threshold=.02
if a.light!='all':
    for o in list(C.objects):
        if o.type=='LIGHT' and a.light=='sky': bpy.data.objects.remove(o)
    if a.light=='fire': bg.inputs[1].default_value=0
r.film_transparent=True
r.image_settings.media_type='MULTI_LAYER_IMAGE'; r.image_settings.file_format='OPEN_EXR_MULTILAYER'; r.image_settings.color_depth='16'
r.filepath=os.path.abspath(a.out+'.exr'); bpy.ops.render.render(write_still=True)
