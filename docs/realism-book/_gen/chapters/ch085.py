from common import auto
NUM, SLUG, TITLE = 85, "ropes-cloth-soft", "Ropes, cloth and soft bodies"
CORE = r"""
## 85.1 Ropes
Climbing ropes: server distance constraint + client verlet visual rope with sag (DR-025); wires: static catenaries with
shader sway (Ch 41); mooring ropes: static.
## 85.2 Cloth
Laundry, flags, tarps, awnings: vertex-shader wind (cheap); tearing tarps in storms as physics props (client).
Character loose cloth: bone springs (Ch 53).
## 85.3 Soft bodies
Not used (cost); sandbags and mattresses as rigid props with squash animation.
"""
def appendices(ctx):
    return auto(ctx, "Ropes and cloth", 0.02, "stability", "shader-only cloth",
                "Ropes and cloth it adds use the cheap techniques defined here")
