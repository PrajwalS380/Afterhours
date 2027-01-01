#!/usr/bin/env python3
"""The owner's rifle pack (Mixamo, .fbx) → joints in the world, one .npz. Needs Blender as a module (pip install bpy).
     python -I tools/kv/moves/rifle_read.py <dir with .fbx> <out.npz>
   The files themselves never go into the repository (docs/kaalvansh/sources.md)."""
import os, sys
import bpy
import numpy as np

NAMES = {n: n for n in "Hips Head LeftArm LeftForeArm LeftHand RightArm RightForeArm RightHand LeftUpLeg LeftLeg LeftFoot LeftToeBase RightUpLeg RightLeg RightFoot RightToeBase".split()}
NAMES.update({s + "Palm": s + "HandMiddle1" for s in ("Left", "Right")})
NAMES["Spine1"] = "Spine2"                # the chest
UP = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)       # Blender's z up → y up, looking along +z

out = {}
for f in sorted(os.listdir(sys.argv[1])):
    if not f.lower().endswith(".fbx") or f == "X Bot.fbx":
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(sys.argv[1], f))
    a = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    s = bpy.context.scene; first, last = (int(round(v)) for v in a.animation_data.action.frame_range)
    w = np.array(a.matrix_world); size = abs(np.linalg.det(w[:3, :3])) ** (1 / 3); wr = w[:3, :3] / size
    rest = {n: wr @ np.array(a.data.bones["mixamorig:" + b].matrix_local)[:3, :3] for n, b in NAMES.items()}
    R = {n: [] for n in NAMES}; P = {n: [] for n in NAMES}
    for k in range(first, last + 1):
        s.frame_set(k)
        for n, b in NAMES.items():
            m = w @ np.array(a.pose.bones["mixamorig:" + b].matrix)
            r = m[:3, :3] / np.linalg.norm(m[:3, :3], axis=0)
            R[n].append(UP @ r @ rest[n].T @ UP.T); P[n].append(UP @ m[:3, 3])
    for n in NAMES:
        out[f[:-4] + "|R|" + n] = np.array(R[n]); out[f[:-4] + "|P|" + n] = np.array(P[n])
    out[f[:-4] + "|rate"] = s.render.fps
np.savez_compressed(sys.argv[2], **out)
print(len({k.split("|")[0] for k in out}), "movements")
