from common import auto
NUM, SLUG, TITLE = 64, "inverse-kinematics", "Inverse kinematics: feet, hands, look-at, lean"
CORE = r"""
## 64.1 IK set
- **Feet:** two-bone IK + pelvis offset on slopes and stairs; foot rotation aligned to ground normal.
- **Hands:** left hand to the weapon's grip point (per weapon), hands to cover edges, ledges, ladders, door handles.
- **Look-at:** head and eyes toward aim direction and points of interest (limited angles).
- **Lean:** spine bend for peeking (cover) and corner lean.

## 64.2 Implementation
Godot's SkeletonModifier3D stack (4.4+): TwoBoneIK, LookAt, custom modifiers; run after the AnimationTree.

## 64.3 Budget
Full IK within 15 m; feet-only 15–40 m; none beyond.
"""
def appendices(ctx):
    return auto(ctx, "IK", 0.02, "contact accuracy", "feet-only IK beyond 15 m",
                "Interactions it adds have hand/foot contacts via IK")
