#!/usr/bin/env python3
"""The pack on everybody's back (chapter 74), made in Blender: a canvas sack whose folds come from a cloth simulation, a rolled
blanket, leather straps with brass buckles; a tin mug and two loose strap ends are parts of their own, because they swing.
   <python with bpy> tools/kv/pack/pack.py <folder with rough_linen, brown_leather, wool_boucle as 1k jpg> <out folder> [--look]
Fine model → light model, all baked into one picture. In Blender x is right, +y away from the back, z up; origin: where the
straps meet the back. Sources and licence: docs/kaalvansh/sources.md"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector, noise

SRC, OUT = sys.argv[1], sys.argv[2]
QUICK = "--quick" in sys.argv                              # a small picture, to look at the shape
N = 512 if QUICK else 1024
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
random.seed(4)


def stuff(name, pic, scale, tint, metal=0.0, rough=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t, l = m.node_tree.nodes, m.node_tree.links
    b = t["Principled BSDF"]
    b.inputs["Metallic"].default_value = metal
    if pic is None:
        n = t.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = 38
        n.inputs["Detail"].default_value = 8
        r = t.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = 0.35, 0.7
        r.color_ramp.elements[0].color = (*[c * 0.45 for c in tint], 1)
        r.color_ramp.elements[1].color = (*tint, 1)
        l.new(n.outputs["Fac"], r.inputs["Fac"])
        l.new(r.outputs["Color"], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = rough
        return m
    co = t.new("ShaderNodeTexCoord")
    mp = t.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (scale,) * 3
    l.new(co.outputs["Object"], mp.inputs["Vector"])

    def img(kind, data):
        i = t.new("ShaderNodeTexImage")
        i.image = bpy.data.images.load(os.path.join(SRC, f"{pic}_{kind}.jpg"))
        i.projection, i.projection_blend = "BOX", 0.3
        if data:
            i.image.colorspace_settings.name = "Non-Color"
        l.new(mp.outputs["Vector"], i.inputs["Vector"])
        return i
    mix = t.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs["Factor"].default_value = 1
    l.new(img("diff", False).outputs["Color"], mix.inputs[6])
    dirt = t.new("ShaderNodeTexNoise")                   # worn paler in some places, darker in others
    dirt.inputs["Scale"].default_value = 9
    dirt.inputs["Detail"].default_value = 7
    ramp = t.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.3, 0.72
    ramp.color_ramp.elements[0].color = (*[c * 0.55 for c in tint], 1)
    ramp.color_ramp.elements[1].color = (*tint, 1)
    l.new(dirt.outputs["Fac"], ramp.inputs["Fac"])
    l.new(ramp.outputs["Color"], mix.inputs[7])
    l.new(mix.outputs[2], b.inputs["Base Color"])
    l.new(img("rough", True).outputs["Color"], b.inputs["Roughness"])
    bump = t.new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = 0.0012
    l.new(img("diff", True).outputs["Color"], bump.inputs["Height"])
    l.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


CANVAS = stuff("canvas", "rough_linen", 5.0, (0.66, 0.47, 0.22))
WOOL = stuff("wool", "wool_boucle", 6.0, (0.62, 0.16, 0.10))
LEATHER = stuff("leather", "brown_leather", 4.0, (0.95, 0.72, 0.55))
BRASS = stuff("brass", None, 0, (0.78, 0.52, 0.20), 1.0, 0.36)
TIN = stuff("tin", None, 0, (0.60, 0.66, 0.66), 0.85, 0.42)
ROPE = stuff("rope", "rough_linen", 9.0, (0.95, 0.80, 0.55))


def made(name, verts, faces, mat, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    o = bpy.data.objects.new(name, me)
    scene.collection.objects.link(o)
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = smooth
    return o


def use(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def baked_in(o):                                         # all modifiers become shape
    use(o)
    bpy.ops.object.convert(target="MESH")
    return o


def sack():
    """A rounded box of cloth, blown up a little by what is in it, hanging from its top: the folds are simulated."""
    nx, ny, nz = 54, 26, 70
    w, d, h = 0.300, 0.145, 0.400
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.name = "sack"
    import bmesh
    bm = bmesh.new()
    idx = {}

    def v(i, j, k):
        if (i, j, k) not in idx:
            p = Vector((i / nx - 0.5, j / ny, k / nz - 0.5))
            q = Vector((p.x * 2, p.y * 2 - 1, p.z * 2))           # corners rounded off, belly out, wider at the foot
            r = Vector((q.x * math.sqrt(1 - 0.28 * q.y ** 2), q.y * math.sqrt(1 - 0.20 * q.x ** 2) * math.sqrt(1 - 0.16 * q.z ** 2), q.z * math.sqrt(1 - 0.14 * q.x ** 2)))
            wide = 1.0 - 0.10 * (q.z * 0.5 + 0.5)
            idx[(i, j, k)] = bm.verts.new((r.x * w / 2 * wide, (r.y + 1) * d / 2 * (1.06 - 0.14 * (q.z * 0.5 + 0.5)), r.z * h / 2 - 0.15))
        return idx[(i, j, k)]
    for i in range(nx):
        for k in range(nz):
            bm.faces.new((v(i, 0, k), v(i + 1, 0, k), v(i + 1, 0, k + 1), v(i, 0, k + 1)))
            bm.faces.new((v(i, ny, k), v(i, ny, k + 1), v(i + 1, ny, k + 1), v(i + 1, ny, k)))
        for j in range(ny):
            bm.faces.new((v(i, j, 0), v(i, j + 1, 0), v(i + 1, j + 1, 0), v(i + 1, j, 0)))
            bm.faces.new((v(i, j, nz), v(i + 1, j, nz), v(i + 1, j + 1, nz), v(i, j + 1, nz)))
    for j in range(ny):
        for k in range(nz):
            bm.faces.new((v(0, j, k), v(0, j, k + 1), v(0, j + 1, k + 1), v(0, j + 1, k)))
            bm.faces.new((v(nx, j, k), v(nx, j + 1, k), v(nx, j + 1, k + 1), v(nx, j, k + 1)))
    bm.normal_update()
    bm.to_mesh(o.data)
    bm.free()
    o.data.materials.append(CANVAS)
    g = o.vertex_groups.new(name="pin")
    for p in o.data.vertices:
        c = p.co
        back = max(0.0, 1.0 - c.y / 0.012)                        # the side on the back keeps its place, the top too, and the seams a little
        top = max(0.0, (c.z - 0.030) / 0.02)
        straps = 0.75 * max(0.0, 1 - abs(abs(c.x) - 0.075) / 0.010) * (1 if c.y > 0.10 else 0)
        side = 0.35 * max(0.0, (abs(c.x) - 0.10) / 0.03)          # what is packed inside holds the sides up
        g.add([p.index], min(1.0, max(back, top, straps, side)), "REPLACE")
    c = o.modifiers.new("cloth", "CLOTH")
    s = c.settings
    s.quality = 8
    s.mass = 0.4
    s.tension_stiffness = s.compression_stiffness = 18
    s.shear_stiffness = 8
    s.bending_stiffness = 0.6
    s.use_pressure = True
    s.uniform_pressure_force = 9.0
    s.shrink_min = -0.055                                         # more cloth than there is place for: that is what folds are
    s.vertex_group_mass = "pin"
    s.pin_stiffness = 0.9
    c.collision_settings.use_collision = False
    c.point_cache.frame_end = 34
    for f in range(1, 35):
        scene.frame_set(f)
    baked_in(o)
    whole = o.modifiers.new("whole", "REMESH")                    # one clean skin: where the cloth went through itself it is closed
    whole.mode, whole.voxel_size = "VOXEL", 0.0028
    sm = o.modifiers.new("soft", "SMOOTH")
    sm.factor, sm.iterations = 0.5, 3
    baked_in(o)
    for p in o.data.polygons:
        p.use_smooth = True
    for p in o.data.vertices:                                     # wear: small dents, never the same twice
        p.co += p.normal * (0.0022 * noise.noise(p.co * 26) + 0.0010 * noise.noise(p.co * 70))
    return o


def tree_of(o):
    from mathutils.bvhtree import BVHTree
    return BVHTree.FromObject(o, bpy.context.evaluated_depsgraph_get())


def on_sack(t, x, z, off):
    hit = t.ray_cast(Vector((x, 0.5, z)), Vector((0, -1, 0)))
    return Vector((x, (hit[0].y if hit[0] else 0.05) + off, z))


def over(t, x, s, off):
    """A point on the way from the back over the top of the sack and down its front; s in m from the back edge."""
    top = 0.055
    if s < 0.115:
        hit = t.ray_cast(Vector((x, 0.012 + s, 0.5)), Vector((0, 0, -1)))
        return Vector((x, 0.012 + s, (hit[0].z if hit[0] else top) + off))
    z = 0.030 - (s - 0.115)
    p = on_sack(t, x, z, off)
    k = min(1.0, (s - 0.115) / 0.035)                              # round over the edge
    a = Vector((x, 0.127, (t.ray_cast(Vector((x, 0.115, 0.5)), Vector((0, 0, -1)))[0] or Vector((0, 0, top))).z + off))
    return a.lerp(p, k * k * (3 - 2 * k))


def flap(t):
    nx, ns = 60, 74
    long = 0.285
    vs, fs = [], []
    for j in range(ns + 1):
        for i in range(nx + 1):
            u = i / nx * 2 - 1
            s = long * j / ns * (1 - 0.10 * u * u * (j / ns) ** 2)          # its front edge is a bow
            x = u * (0.150 - 0.006 * (j / ns))
            p = over(t, max(-0.112, min(0.112, x * 0.93)), s, 0.0075 + 0.004 * (j / ns) ** 2 * abs(noise.noise(Vector((x * 14, 3, s * 5)))) * 2)
            p.x = x
            if abs(u) > 0.9:
                p.y -= 0.016 * (abs(u) - 0.9) / 0.1 if s > 0.11 else 0
                p.z -= 0.012 * (abs(u) - 0.9) / 0.1 if s <= 0.11 else 0
            vs.append(p + Vector((0, 0.0025 * noise.noise(Vector((x * 20, s * 14, 1))), 0)))
    for j in range(ns):
        for i in range(nx):
            a = j * (nx + 1) + i
            fs.append((a, a + nx + 1, a + nx + 2, a + 1))
    o = made("flap", vs, fs, CANVAS)
    m = o.modifiers.new("thick", "SOLIDIFY")
    m.thickness, m.offset = 0.0035, -1
    b = o.modifiers.new("soft", "SUBSURF")
    b.levels = 1
    return baked_in(o)


def band(name, pts, wide, thick, mat, across=None):
    """A strap along points; `across`: its width's way."""
    vs, fs = [], []
    n = len(pts)
    for i, p in enumerate(pts):
        a = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        side = (across or Vector((1, 0, 0))).copy()
        side = (side - a * side.dot(a)).normalized()
        up = side.cross(a).normalized()
        e = thick * 0.5
        for s, h in ((-1, -1), (-1, 0.5), (-0.86, 1), (0.86, 1), (1, 0.5), (1, -1)):
            vs.append(p + side * s * wide / 2 + up * h * e)
    for i in range(n - 1):
        for k in range(6):
            a, b = i * 6 + k, i * 6 + (k + 1) % 6
            fs.append((a, a + 6, b + 6, b))
    fs.append(tuple(range(6)))
    fs.append(tuple(reversed(range(6 * (n - 1), 6 * n))))
    o = made(name, vs, fs, mat)
    o.data.update()
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    return o


def tube(name, pts, r, mat, closed=False, res=6):
    c = bpy.data.curves.new(name, "CURVE")
    c.dimensions, c.bevel_depth, c.bevel_resolution, c.resolution_u = "3D", r, res, 6
    s = c.splines.new("NURBS" if not closed else "POLY")
    s.points.add(len(pts) - 1)
    for q, p in zip(s.points, pts):
        q.co = (*p, 1)
    s.use_cyclic_u = closed
    s.use_endpoint_u = True
    o = bpy.data.objects.new(name, c)
    scene.collection.objects.link(o)
    c.materials.append(mat)
    return baked_in(o)


def buckle(at, wide, high, normal=Vector((0, 1, 0))):
    w, h, pts = wide / 2, high / 2, []
    for cx, cz, a0 in ((w, h, 0), (-w, h, 90), (-w, -h, 180), (w, -h, 270)):
        for a in range(0, 91, 18):
            r = math.radians(a0 + a)
            pts.append(at + Vector((cx + 0.005 * (math.cos(r) - math.copysign(1, cx)), 0, cz + 0.005 * (math.sin(r) - math.copysign(1, cz)))))
    a = tube("buckle", pts, 0.0026, BRASS, True)
    b = tube("pin", [at + Vector((0, 0.001, h)), at + Vector((0, 0.005, 0)), at + Vector((0, 0.001, -h - 0.002))], 0.0017, BRASS)
    return [a, b]


def blanket():
    """Wool rolled up, a real spiral, squeezed where the two straps go round it."""
    turns, na, nx = 3.4, 150, 90
    half = 0.152
    vs, fs = [], []
    at = Vector((0, 0.070, 0.118))
    sheet = []
    for side in (0, 1):
        for i in range(nx + 1):
            x = (i / nx * 2 - 1) * half
            pinch = 1 - 0.20 * sum(math.exp(-((x - s) / 0.016) ** 2) for s in (-0.075, 0.075)) - 0.10 * (abs(x) / half) ** 6
            for j in range(na + 1):
                t = j / na
                a = t * turns * math.tau + 2.1
                r = (0.010 + 0.052 * t) * pinch - side * 0.0068
                edge = 0.004 * noise.noise(Vector((a * 0.5, x * 9, 2))) + 0.0016 * noise.noise(Vector((a * 2.2, x * 30, 5)))
                r += edge * t
                shift = 0.007 * noise.noise(Vector((a * 0.35, 0, 7))) * (abs(x) / half) ** 3        # its ends don't lie even
                vs.append(at + Vector((x + math.copysign(shift, x), r * math.cos(a), r * math.sin(a) * 0.93)))
    row = na + 1
    n1 = (nx + 1) * row
    for i in range(nx):
        for j in range(na):
            a = i * row + j
            fs.append((a, a + 1, a + row + 1, a + row))
            fs.append((n1 + a, n1 + a + row, n1 + a + row + 1, n1 + a + 1))
    for i in (0, nx):
        for j in range(na):
            a = i * row + j
            f = (a, n1 + a, n1 + a + 1, a + 1)
            fs.append(f if i == 0 else tuple(reversed(f)))
    for i in range(nx):
        a = i * row + na
        fs.append((a, n1 + a, n1 + a + row, a + row))
    o = made("blanket", vs, fs, WOOL)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    return o, at


def mug():
    """Hangs by its handle; its own origin is the knot of the cord."""
    prof = [(0.0, 0.0), (0.030, 0.0), (0.0345, 0.003), (0.0355, 0.010), (0.0350, 0.040), (0.0362, 0.070), (0.0385, 0.073), (0.0380, 0.076), (0.0345, 0.074), (0.0335, 0.060), (0.0330, 0.012), (0.0, 0.006)]
    n, vs, fs = 40, [], []
    for r, z in prof:
        for i in range(n):
            a = i / n * math.tau
            dent = 1 - 0.05 * math.exp(-((a - 2.0) / 0.35) ** 2) * math.exp(-((z - 0.045) / 0.02) ** 2)
            vs.append(Vector((r * dent * math.cos(a), r * dent * math.sin(a), z)))
    for j in range(len(prof) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            fs.append((a, b, b + n, a + n))
    body = made("mug", vs, fs, TIN)
    h = tube("handle", [Vector((0.034, 0, 0.062)), Vector((0.052, 0, 0.064)), Vector((0.062, 0, 0.045)), Vector((0.056, 0, 0.022)), Vector((0.035, 0, 0.016))], 0.0030, TIN)
    parts = [body, h]
    for o in parts:                                               # turned so that the handle is on top, tilted as a hung mug is
        for v in o.data.vertices:
            p = v.co - Vector((0.060, 0, 0.044))
            a = math.radians(72)
            v.co = Vector((p.x * math.cos(a) - p.z * math.sin(a), p.y, p.x * math.sin(a) + p.z * math.cos(a))) + Vector((0, 0, -0.045))
    parts.append(tube("cord", [Vector((0, 0, 0)), Vector((0.003, 0.001, -0.015)), Vector((-0.002, 0, -0.032)), Vector((0, 0.003, -0.049))], 0.0019, ROPE))
    return parts


def joined(name, parts):
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = o.data.name = name
    return o


s = sack()
t = tree_of(s)
fl = flap(t)
tf = tree_of(fl)
body = [s, fl]
for x in (-0.075, 0.075):                                          # two straps over the lid, each through its buckle
    pts = []
    for i in range(40):
        q = 0.02 + 0.275 * i / 39
        p = over(t, x, q, 0.0)
        hit = tf.ray_cast(p + Vector((0, 0.06, 0)) if q > 0.13 else p + Vector((0, 0.0, 0.06)), Vector((0, -1, 0)) if q > 0.13 else Vector((0, 0, -1)))
        pts.append((hit[0] if hit[0] else p) + (Vector((0, 0.0025, 0)) if q > 0.13 else Vector((0, 0.001, 0.0025))))
    for _ in range(4):
        pts = [pts[0]] + [(pts[i - 1] + pts[i] * 2 + pts[i + 1]) / 4 for i in range(1, len(pts) - 1)] + [pts[-1]]
    body.append(band("strap", pts, 0.024, 0.0042, LEATHER))
    low = pts[-7] + Vector((0, 0.0042, 0))
    body += buckle(low, 0.030, 0.022)
    body.append(band("loop", [low + Vector((-0.017, -0.003, -0.022)), low + Vector((-0.008, 0.002, -0.022)), low + Vector((0.008, 0.002, -0.022)), low + Vector((0.017, -0.003, -0.022))], 0.008, 0.003, LEATHER, Vector((0, 0, 1))))
b, mid = blanket()
body.append(b)
for x in (-0.075, 0.075):                                          # and round the blanket
    pts = [mid + Vector((x, 0.0535 * math.cos(a), 0.0500 * math.sin(a))) for a in [i / 30 * math.tau for i in range(31)]]
    body.append(band("round", pts, 0.019, 0.0038, LEATHER))
    body += buckle(mid + Vector((x, 0.0555, 0.004)), 0.025, 0.018)
for k in (-1, 1):                                                  # a side pocket with something round in it, and the edges bound with leather
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=32)
    o = bpy.context.object
    for v in o.data.vertices:
        c = v.co
        r = Vector((math.copysign(abs(c.x) ** 0.8, c.x) * 0.030, math.copysign(abs(c.y) ** 0.65, c.y) * 0.052, math.copysign(abs(c.z) ** 0.55, c.z) * 0.085))
        v.co = r * (1 + 0.05 * noise.noise(c * 2.2 + Vector((k * 5, 0, 0)))) + Vector((k * 0.148, 0.072, -0.235))
    o.data.materials.append(CANVAS)
    for p in o.data.polygons:
        p.use_smooth = True
    body.append(o)
    body.append(band("lid", [Vector((k * (0.146 + 0.034 * math.sin(a)), 0.072 + 0.056 * math.cos(a), -0.166)) for a in [math.pi * i / 16 for i in range(17)]], 0.016, 0.004, LEATHER, Vector((0, 0, 1))))
body.append(tube("grip", [Vector((-0.028, 0.006, 0.045)), Vector((-0.024, 0.002, 0.078)), Vector((0.024, 0.002, 0.078)), Vector((0.028, 0.006, 0.045))], 0.0052, LEATHER))
ends = []
for x in (-0.075, 0.075):                                          # what is left over of the lid's straps, hanging from the buckle; each its own origin
    pts = [Vector((0.002 * math.sin(i * 0.9), 0.004 * math.sin(i * 0.5), -0.075 * i / 12)) for i in range(13)]
    ends.append(band("end", pts, 0.021, 0.0036, LEATHER))
fine = {"pack": joined("pack_fine", body), "mug": joined("mug_fine", mug()), "end": joined("end_fine", [ends[0]])}
bpy.data.objects.remove(ends[1])
print("FINE", {k: len(o.data.polygons) for k, o in fine.items()})

BUDGET = {"pack": 3300, "mug": 420, "end": 44}
light = {}
for k, o in fine.items():
    use(o)
    bpy.ops.object.duplicate()
    q = bpy.context.object
    q.name = q.data.name = k
    m = q.modifiers.new("few", "DECIMATE")
    m.ratio = min(1.0, BUDGET[k] / sum(len(p.vertices) - 2 for p in q.data.polygons))
    tri = q.modifiers.new("tri", "TRIANGULATE")
    baked_in(q)
    q.data.materials.clear()
    light[k] = q

fine["mug"].location = light["mug"].location = (1, 0, 0)           # apart while the picture is baked
fine["end"].location = light["end"].location = (2, 0, 0)
bpy.ops.object.select_all(action="DESELECT")
for q in light.values():
    q.select_set(True)
bpy.context.view_layer.objects.active = light["pack"]
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.004, area_weight=0.3)
bpy.ops.uv.average_islands_scale()
bpy.ops.uv.pack_islands(margin=0.004)
bpy.ops.object.mode_set(mode="OBJECT")

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.render.threads_mode, scene.render.threads = "FIXED", 3
scene.render.bake.use_selected_to_active = True
scene.render.bake.cage_extrusion = 0.012
scene.render.bake.max_ray_distance = 0.03
scene.render.bake.margin = 6
pics = {}
for kind, samples in (("DIFFUSE", 4), ("NORMAL", 4), ("ROUGHNESS", 4), ("AO", 12 if QUICK else 48), ("METAL", 1)):
    img = bpy.data.images.new(kind, N, N, alpha=False)
    if kind not in ("DIFFUSE",):
        img.colorspace_settings.name = "Non-Color"
    pics[kind] = img
    bm = bpy.data.materials.get("bake") or bpy.data.materials.new("bake")
    bm.use_nodes = True
    node = bm.node_tree.nodes.get("to") or bm.node_tree.nodes.new("ShaderNodeTexImage")
    node.name = "to"
    node.image = img
    bm.node_tree.nodes.active = node
    if kind == "METAL":                                            # metal shown as light: Blender has no bake of its own for it
        for mat in (CANVAS, WOOL, LEATHER, BRASS, TIN, ROPE):
            nt = mat.node_tree
            e = nt.nodes.new("ShaderNodeEmission")
            v = nt.nodes["Principled BSDF"].inputs["Metallic"].default_value
            e.inputs["Color"].default_value = (v, v, v, 1)
            nt.links.new(e.outputs[0], nt.nodes["Material Output"].inputs[0])
    else:
        for mat in (BRASS, TIN):                                   # the colour of metal is only baked from something that isn't metal
            mat.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 0.0 if kind == "DIFFUSE" else {"brass": 1.0, "tin": 0.85}[mat.name]
    scene.cycles.samples = samples
    for i, (k, q) in enumerate(light.items()):
        if not q.data.materials:
            q.data.materials.append(bm)
        bpy.ops.object.select_all(action="DESELECT")
        fine[k].select_set(True)
        q.select_set(True)
        bpy.context.view_layer.objects.active = q
        scene.render.bake.use_clear = i == 0
        a = {"type": "EMIT" if kind == "METAL" else kind}
        if kind == "DIFFUSE":
            a["pass_filter"] = {"COLOR"}
        bpy.ops.object.bake(**a)
    img.filepath_raw = os.path.join(OUT, f"{kind.lower()}.png")
    img.file_format = "PNG"
    img.save()
for k, q in light.items():
    q.location = (0, 0, 0)
    q.data.materials.clear()
    print("LIGHT", k, len(q.data.polygons), "triangles", [round(v, 3) for c in (min, max) for v in [c(p.co[i] for p in q.data.vertices) for i in range(3)]])
bpy.ops.object.select_all(action="DESELECT")
for q in light.values():
    q.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "pack.glb"), use_selection=True, export_materials="NONE", export_tangents=True, export_animations=False)
