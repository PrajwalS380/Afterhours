from common import auto
NUM, SLUG, TITLE = 81, "jolt-physics-online", "Jolt physics setup and rules for an online game"
CORE = r"""
## 81.1 Engine
Godot 4.4+ includes Jolt as a 3D physics engine option. We switch `physics/3d/physics_engine` to Jolt in R5 after
regression tests (character controller, vehicles, ragdolls).
## 81.2 Authority (CLAUDE.md net rules)
Gameplay physics (players, projectiles, doors that block, breakable cover, vehicles) is **server-authoritative** at 30 Hz.
Cosmetic physics (debris, shell casings, small props, ragdoll settling, cloth springs) is client-only and never affects
gameplay.
## 81.3 Determinism
Not required across machines; the server's result is truth; clients interpolate.
## 81.4 Budgets
Active rigid bodies per tier (cosmetic): low 40, medium 80, high 160, ultra 300; sleeping thresholds aggressive.
## 81.5 Agent B
Server-side World state stores only persistent results (a door destroyed, a wall breached), not physics simulation.
"""
def appendices(ctx):
    return auto(ctx, "Physics", 0.05, "active bodies", "fewer cosmetic bodies",
                "Physics it adds respects authority rules and body budgets")
