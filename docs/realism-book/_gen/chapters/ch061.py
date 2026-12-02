from common import auto
NUM, SLUG, TITLE = 61, "animation-architecture", "Animation architecture (state machines, blend trees, layers)"
CORE = r"""
## 61.1 Principle
Movement logic lives only in `PlayerBody.apply_command()` (T-19). Animation **reads** the body's state (velocity, stance,
aim, grounded, climbing…) and never moves the body (except root-motion-informed timing for vaults, validated by the
server).

## 61.2 AnimationTree layout
| Layer | Content | Blend |
|---|---|---|
| Base locomotion | 2D blend space (speed × direction) per stance (stand, crouch, prone) + starts/stops/turns | Full body |
| Additive lean | Lean into turns and acceleration | Additive |
| Upper body aim | Aim offsets (pitch/yaw grid) per weapon class | Upper body mask |
| Actions | Reload, switch, throw, melee, interact (one-shots) | Upper body or full by action |
| IK pass | Feet, hands, look-at (Ch 64) | Post |
| Procedural | Breathing, recoil, hit reactions (Ch 68), weapon sway | Additive |
| Face | Ch 58 | Separate |

## 61.3 Network
Remote players animate from replicated state (velocity, stance, aim angles, action events), not from transmitted
animation data. Puppets interpolate; actions are event-driven with timestamps.

## 61.4 Performance
Animation update rate by distance: full rate < 15 m, half rate 15–40 m, quarter rate beyond; crowds share playback.
"""
def appendices(ctx):
    return auto(ctx, "Animation system", 0.05, "update cost", "lower update rates at distance",
                "Animated characters it adds follow the layer structure and T-19")
