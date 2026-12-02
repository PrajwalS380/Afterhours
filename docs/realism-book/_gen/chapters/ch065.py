from common import auto
NUM, SLUG, TITLE = 65, "combat-animations", "Combat animations: aim, fire, reload, switch, throw"
CORE = r"""
## 65.1 Reloads (real steps)
| Class | Tactical reload | Empty reload |
|---|---|---|
| Pistol | Mag out (catch or drop), mag in, 1.4–1.8 s | + slide release, 1.9–2.3 s |
| Rifle | Mag out, mag in, 2.0–2.4 s | + bolt release / charging handle, 2.6–3.1 s |
| SMG | 1.8–2.2 s | + charging handle, 2.4–2.8 s |
| Shotgun | Shell by shell 0.5 s each, interruptible | + pump |
| Sniper (bolt) | Bolt per shot 0.9 s; mag swap 3.0 s | |
| LMG | Box swap 5–6 s | |
Timings feed gameplay data (Ch 74) so animation and rules match exactly.

## 65.2 Aim and fire
Aim-down-sights transitions 0.2–0.35 s by weapon weight; firing shows recoil via the procedural layer (Ch 74) on top of
a subtle per-shot animation.

## 65.3 Switch and throw
Holster/draw times by weapon size; throws with overarm/underarm by distance (arc preview built).
"""
def appendices(ctx):
    return auto(ctx, "Combat animation", 0.02, "timing match", "same timings",
                "Weapons it adds have reload/aim/switch animations matching gameplay data")
