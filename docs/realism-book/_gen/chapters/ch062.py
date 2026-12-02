from common import auto
NUM, SLUG, TITLE = 62, "mocap-sources-retargeting", "Motion capture sources and retargeting"
CORE = r"""
## 62.1 Sources
CMU mocap (free, BVH): walking, running, jumping, climbing, fighting, everyday actions; Mixamo (if the owner approves the
manual download); procedural animation for what's missing; later a paid mocap session (Ch 99).

## 62.2 Retargeting (`mocap_retarget` recipe)
Blender headless: import BVH → map bones to the game skeleton → fix scale/root → clean foot sliding (foot locking pass)
→ loop seams → export animation library glTF → Godot import into AnimationLibrary resources.

## 62.3 Cleaning rules
Remove jitter (filter), fix foot contacts, align forward axis, trim to loops, name by convention
(`loco_run_fwd`, `act_reload_rifle_tac`).

## 62.4 Gaps we author procedurally
Weapon-specific reloads (keyframed in scripts from pose libraries), Indian-specific gestures (namaste wave, head
wobble — subtle, respectful), climbing holds (IK-driven).
"""
def appendices(ctx):
    return auto(ctx, "Mocap", 0.0, "cleaned clips", "same clips",
                "Animations it needs come from cleaned mocap or procedural authoring with naming rules")
