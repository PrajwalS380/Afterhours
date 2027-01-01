"""Three views of the light pack with its baked pictures:  <python with bpy> tools/kv/pack/look.py <folder> <picture.png>"""
import math, os, sys
import bpy
from mathutils import Vector
D, OUT = sys.argv[1], sys.argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=os.path.join(D, "pack.glb"))
m = bpy.data.materials.new("m"); m.use_nodes = True
t, l = m.node_tree.nodes, m.node_tree.links
b = t["Principled BSDF"]
def pic(k, data=True):
    i = t.new("ShaderNodeTexImage"); i.image = bpy.data.images.load(os.path.join(D, k + ".png"))
    if data: i.image.colorspace_settings.name = "Non-Color"
    return i
l.new(pic("diffuse", False).outputs[0], b.inputs["Base Color"])
l.new(pic("roughness").outputs[0], b.inputs["Roughness"])
l.new(pic("metal").outputs[0], b.inputs["Metallic"])
n = t.new("ShaderNodeNormalMap"); l.new(pic("normal").outputs[0], n.inputs["Color"]); l.new(n.outputs[0], b.inputs["Normal"])
at = {"pack": [(0, 0, 0)], "mug": [(0.075, 0.178, -0.165)], "end": [(-0.075, 0.172, -0.165)]}
for o in [o for o in s.objects if o.type == "MESH"]:
    o.data.materials.clear(); o.data.materials.append(m)
    o.location = at[o.name.split(".")[0]][0]
for k, (p, e) in enumerate((((1.2, 1.5, 1.6), 90), ((-1.5, 0.6, 0.8), 40))):
    d = bpy.data.lights.new("l", "AREA"); d.energy, d.size = e, 1.0
    o = bpy.data.objects.new("l", d); s.collection.objects.link(o); o.location = p
    o.rotation_euler = (Vector((0, 0.07, -0.1)) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.3, 0.35, 0.42, 1)
c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(c); s.camera = c; c.data.lens = 70
s.render.engine = "CYCLES"; s.cycles.samples = 32; s.render.resolution_x = s.render.resolution_y = 620
s.view_settings.view_transform = "AgX"
for i, a in enumerate((90, 40, 150)):
    p = Vector((1.35 * math.cos(math.radians(a)), 1.35 * math.sin(math.radians(a)), 0.22))
    c.location = p
    c.rotation_euler = (Vector((0, 0.06, -0.10)) - p).to_track_quat("-Z", "Y").to_euler()
    s.render.filepath = f"{OUT}_{i}.png"
    bpy.ops.render.render(write_still=True)
