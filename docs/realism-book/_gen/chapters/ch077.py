from common import auto
NUM, SLUG, TITLE = 77, "grenades-explosives-blast", "Grenades, explosives and blast physics"
CORE = r"""
## 77.1 Frag (built, refined)
Fuse 4.0 s (cook-able), lethal radius 4 m, injury radius 10 m (damage falls with distance squared and cover), fragments
ray-cast in 40–80 directions (server) so cover matters, shockwave pushes props and ragdolls, dust and smoke (Ch 18).
## 77.2 Smoke and flash (built)
Smoke 8 m radius in 4 s for 40 s (wind drift); flash blinds by view angle and distance (blind_left in snapshot) with
ringing audio.
## 77.3 Breach charges (heists, sieges)
Shaped charges on doors/walls (pre-defined breach points), 3 s fuse, door/wall destruction (Ch 82), concussion nearby.
## 77.4 Vehicle explosions
Fuel fire → explosion after damage threshold (Ch 83).
## 77.5 Physics
Bounce off surfaces with restitution by material (concrete 0.4, metal 0.5, mud 0.1, water sinks), rolling on slopes.
"""
def appendices(ctx):
    return auto(ctx, "Explosives", 0.04, "blast correctness", "fewer debris particles",
                "Explosives it adds use fragment rays, cover and material bounces")
