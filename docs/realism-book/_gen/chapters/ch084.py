from common import auto
NUM, SLUG, TITLE = 84, "water-buoyancy-boats", "Water, buoyancy and boats"
CORE = r"""
## 84.1 Buoyancy
Sample points per hull; force = water density × submerged volume estimate × g; drag in water; waves from the water shader
height function replicated on the server (same function, seeded).
## 84.2 Boats
Thrust at the stern, rudder steering, planing at speed, wake, collisions with docks; sinking when damaged.
## 84.3 Floating props
Crates, debris (floods), bodies (ragdolls float face-down — no gore), map pieces (DR-067).
"""
def appendices(ctx):
    return auto(ctx, "Buoyancy", 0.02, "float stability", "fewer sample points",
                "Water interactions it adds use the buoyancy model with server-replicated waves")
