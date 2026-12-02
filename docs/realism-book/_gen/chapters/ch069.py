from common import auto
NUM, SLUG, TITLE = 69, "ragdoll-physical-animation", "Ragdoll and physical animation"
CORE = r"""
## 69.1 Ragdolls
Jolt physical bones with joint limits from anatomy; blend from animation to ragdoll over 0.1–0.2 s; impulses from the
killing shot; settle detection; client-side only (visual), server owns the body position for gameplay (loot drop point).
## 69.2 Partial physics
Arms/head react physically to hits and bumps (blend weight 0.2–0.4) while animation continues.
## 69.3 Limits
Max ragdolls simulated per tier (low 2, medium 4, high 8, ultra 16); others freeze to a pose.
"""
def appendices(ctx):
    return auto(ctx, "Ragdoll", 0.03, "ragdoll count", "fewer simulated ragdolls",
                "Deaths and impacts it adds use ragdoll rules with server-owned positions")
