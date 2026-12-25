EYE=(0,0,2.75); PITCH=1.5
G=1.55                                   # height of the ground where you stand
# sea
me=bpy.data.meshes.new('sea'); sea=bpy.data.objects.new('sea',me); C.objects.link(sea)
m=sea.modifiers.new('o','OCEAN'); m.geometry_mode='GENERATE'; m.repeat_x=9; m.repeat_y=9; m.resolution=12; m.viewport_resolution=12; m.spatial_size=60; m.wave_scale=.55; m.choppiness=1.15; m.wind_velocity=9; m.wave_scale_min=.02; m.wave_alignment=.4; m.wave_direction=D(200); m.time=3; m.use_foam=True; m.foam_layer_name='foam'; m.foam_coverage=.12; m.use_normals=False
sea.location=(-230,8,0); sea.pass_index=1
wm=bpy.data.materials.new('water'); wm.use_nodes=True; n=wm.node_tree; b=n.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(.006,.022,.030,1); b.inputs['Roughness'].default_value=.06; b.inputs['IOR'].default_value=1.33
at=n.nodes.new('ShaderNodeAttribute'); at.attribute_name='foam'; no=n.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=2.2; no.inputs['Detail'].default_value=9
mu=n.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; ra=n.nodes.new('ShaderNodeValToRGB'); ra.color_ramp.elements[0].position=.12; ra.color_ramp.elements[1].position=.42
n.links.new(at.outputs['Fac'],mu.inputs[0]); n.links.new(no.outputs[0],mu.inputs[1]); n.links.new(mu.outputs[0],ra.inputs[0])
mx=n.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.inputs[6].default_value=(.006,.022,.030,1); mx.inputs[7].default_value=(.75,.78,.8,1); n.links.new(ra.outputs[0],mx.inputs[0]); n.links.new(mx.outputs[2],b.inputs['Base Color'])
rm=n.nodes.new('ShaderNodeMath'); rm.operation='MULTIPLY_ADD'; rm.inputs[1].default_value=.6; rm.inputs[2].default_value=.06; n.links.new(ra.outputs[0],rm.inputs[0]); n.links.new(rm.outputs[0],b.inputs['Roughness'])
me.materials.append(wm)
far=bpy.data.meshes.new('f'); far.from_pydata([(-9000,300,-.3),(9000,300,-.3),(9000,16000,-.3),(-9000,16000,-.3)],[],[(0,1,2,3)]); far.materials.append(wm); C.objects.link(bpy.data.objects.new('f',far))

def high(x,y,top=300):
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); sea.hide_viewport=False
    z=top
    while True:
        ok,loc,nn,ii,ob,mm=sc.ray_cast(dg,Vector((x,y,z)),Vector((0,0,-1)))
        if not ok: return 0.0
        if ob.name.startswith(('sea','f.','grass','fern','shrub')) or ob.name=='f': z=loc.z-.01; continue
        return loc.z
# where you stand
put('coast_land_rocks_04',(-.6,4.4,G-.12),D(20),1.0,0)
put('coast_land_rocks_04',(6.5,7.5,G-.45),D(140),1.1,0)
put('coast_land_rocks_04',(-7.8,5.2,G-.40),D(250),1.0,0)
put('coast_land_rocks_03',(6.3,8.6,G-.50),D(-12),1.0,0)
put('coast_land_rocks_02',(-6.8,8.0,G-.75),D(14),.9,0)
put('coast_rocks_03',(-3,17.5,-.10),D(75),1.0,0)
put('coast_rocks_03',(13,19,.15),D(200),1.1,0)
put('coast_rocks_02',(33,36,-.2),D(95),1.1,1)
put('coast_rocks_01',(34,48,-.9),D(-60),1.0,1)
# the wreck on the reef
put('coast_rocks_03',(2,55,-1.0),D(10),1.0,1)
SHIP=(3.5,54,1.5)
put('dutch_ship_medium',SHIP,D(128),1.1,0,(D(3),D(15)))
light('POINT',(0,50,4.6),260,(1,.5,.18),.2)
# the cliff and the fort
put('coastal_cliff_04',(37,82,-.3),D(-58),1.75,0)
put('coastal_cliff_01',(110,230,-1),D(-24),2.6,1)
q=[(45.5,97,'tower_round',D(-60),1.15),(43.0,79,'wall_thick_straight_01',D(4),1),(43.6,64.6,'wall_thick_straight_02',D(0),1),(44.0,50.2,'wall_thick_straight_01',D(-2),1)]
for x,y,n_,r_,k_ in q:
    t_=n_[0]=='t'; z=min(high(x-1,y),14.5) if not t_ else 13.6; print('FORT',x,y,z); put('modular_fort_01',(x,y,z-.8),r_,k_,1,only=n_)
    for dy in ((0,) if t_ else (-4.5,0,4.5)):
        light('POINT',(x-(0 if t_ else 3.4),y+dy,z+(16.6 if t_ else 3.4)),2600 if t_ else 150,(1,.45,.15),.3)
light('POINT',(37,86,14.6),500,(1,.45,.15),.3)
# far stacks in the mist
for x_,y_,r_,k_ in ((-300,560,40,58),(-205,590,150,34),(-560,1000,220,130),(-250,1250,10,95),(-30,1500,300,70)): put('coast_rocks_05',(x_,y_,-.30*k_),D(r_),k_,0)
# the fire
fx,fy=.52,4.75; F=(fx,fy,high(fx,fy)); print('FIRE',F,'YOU',high(-.75,3.3))
put('stone_fire_pit',(fx,fy,F[2]-.05),D(30),1,0)
light('POINT',(fx,fy,F[2]+.45),95,(1,.42,.13),.16)
for i in range(7):
    t_=i*6.283/7+.3; bz=F[2]+.05
    o=put('dry_branches_medium_01',(0,0,0),0,1,0,only='_'+'abc'[i%3])[0]; o.matrix_world=Matrix.Translation((fx+.30*math.cos(t_),fy+.30*math.sin(t_),bz))@Euler((0,0,t_+D(90))).to_matrix().to_4x4()@Euler((D(38+5*(i%3)),0,0)).to_matrix().to_4x4()@Matrix.Scale(.62,4)
put('dead_tree_trunk_02',(1.75,6.5,high(1.75,6.5)+.10),D(18),.9,0)
lz=high(-1.85,4.5); put('wooden_lantern_01',(-1.85,4.5,lz),D(25),1,0)
light('POINT',(-1.85,4.5,lz+.17),3,(1,.55,.2),.02)

# grass that the storm has pressed down, between the stones
for i in range(130):
    x=R.uniform(-7,8); y=R.uniform(3.2,11)
    if -2.3<x<2.0 and y<6.0: continue
    if R.random()<.35: continue
    k=R.uniform(.9,1.8); put('grass_medium_02',(x,y,high(x,y)-.03),R.uniform(0,6.28),k,0,(R.uniform(-.2,.2),R.uniform(-.2,.2)),only='grass_medium_02_'+R.choice('de'))
b_=put('wooden_barrels_01',(0,0,0),0,1,0)
print(sorted(set(o.name.split('.')[0] for o in b_)))
for o in b_: bpy.data.objects.remove(o)
# everything is wet from the rain
for m_ in bpy.data.materials:
    if m_.use_nodes and any(k in m_.name for k in ('coast','cliff','fire_pit','trunk','fort')):
        t=m_.node_tree
        for b in [n for n in t.nodes if n.type=='BSDF_PRINCIPLED']:
            near='land' in m_.name or 'coast_rocks_03' in m_.name or 'pit' in m_.name or 'trunk' in m_.name
            for sock,op,v in (('Roughness','MULTIPLY',.50 if near else .75),):
                if b.inputs[sock].links:
                    f=b.inputs[sock].links[0].from_socket; q_=t.nodes.new('ShaderNodeMath'); q_.operation=op; q_.inputs[1].default_value=v; t.links.new(f,q_.inputs[0]); t.links.new(q_.outputs[0],b.inputs[sock])
            if b.inputs['Base Color'].links:
                f=b.inputs['Base Color'].links[0].from_socket; q_=t.nodes.new('ShaderNodeMix'); q_.data_type='RGBA'; q_.blend_type='MULTIPLY'; q_.inputs[0].default_value=1; q_.inputs[7].default_value=(.62,.62,.64,1) if near else (.8,.8,.82,1); t.links.new(f,q_.inputs[6]); t.links.new(q_.outputs[2],b.inputs['Base Color'])
            b.inputs['Coat Weight'].default_value=.35 if near else .1; b.inputs['Coat Roughness'].default_value=.12

if a.mode=='snow':
    for m_ in bpy.data.materials:
        if not m_.use_nodes or m_.name.startswith('water'): continue
        t=m_.node_tree; 
        for b in [n for n in t.nodes if n.type=='BSDF_PRINCIPLED']:
            g_=t.nodes.new('ShaderNodeNewGeometry'); x_=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(g_.outputs['Normal'],x_.inputs[0])
            nn=t.nodes.new('ShaderNodeTexNoise'); nn.inputs['Scale'].default_value=1.4; nn.inputs['Detail'].default_value=8; tc_=t.nodes.new('ShaderNodeNewGeometry'); t.links.new(tc_.outputs['Position'],nn.inputs['Vector'])
            ad=t.nodes.new('ShaderNodeMath'); ad.operation='ADD'; t.links.new(x_.outputs[2],ad.inputs[0]); t.links.new(nn.outputs[0],ad.inputs[1])
            mr=t.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value=1.02; mr.inputs[2].default_value=1.30; t.links.new(ad.outputs[0],mr.inputs[0])
            for sock,v in (('Base Color',(.80,.83,.88,1)),('Roughness',.75)):
                q_=t.nodes.new('ShaderNodeMix'); q_.data_type='RGBA' if sock=='Base Color' else 'FLOAT'; A,B_,O=(6,7,2) if sock=='Base Color' else (2,3,0)
                if b.inputs[sock].links: t.links.new(b.inputs[sock].links[0].from_socket,q_.inputs[A])
                else: q_.inputs[A].default_value=b.inputs[sock].default_value
                q_.inputs[B_].default_value=v; t.links.new(mr.outputs[0],q_.inputs[0]); t.links.new(q_.outputs[O],b.inputs[sock])
            b.inputs['Coat Weight'].default_value=0
if a.ground:
    import json
    N=60; json.dump({'x0':-4,'y0':1.5,'step':.13,'n':N,'h':[[round(high(-4+i*.13,1.5+j*.13),3) for i in range(N)] for j in range(N)],'fire':list(F),'lantern':[-1.85,4.5,lz],'eye':EYE,'pitch':PITCH,'torches':[[round(v,2) for v in o.location] for o in C.objects if o.type=='LIGHT']},open('ground.json','w')); sys.exit()
