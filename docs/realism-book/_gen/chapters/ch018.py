from common import auto
NUM, SLUG, TITLE = 18, "fire-smoke-explosions-vfx", "Fire, smoke, sparks and explosions (VFX)"
CORE = r"""
## 18.1 Principles
- VFX are lights as well as particles: fire and explosions light the scene (dynamic lights, short-lived).
- Smoke has weight: it rises when hot, spreads along ceilings, drifts with wind, and fades slowly.
- No gore effects (impacts on people show dust/fabric, not blood sprays; owner's 18+ but no-gore direction for this game).

## 18.2 Effect library
| Effect | Look | Light | Duration | Sound |
|---|---|---|---|---|
| Muzzle flash | 3–5 flipbook variants per weapon class, side flashes for rifles | 0.05 s, 2,500 K–3,500 K, radius 3 m | 1 frame–3 frames | Ch 87 |
| Bullet impact | Material-specific: sparks (metal), chips+dust (concrete/brick), splinters (wood), splash (water), glass shards | Sparks: tiny light on ultra | 0.2–1.5 s + decal | Ch 87 |
| Frag explosion | Flash, fireball 0.3 s, shockwave dust ring, debris, smoke column 20–40 s | 0.2 s bright, 1,800 K glow | 30 s | Ch 77 |
| Smoke grenade | Dense coloured/grey smoke expanding to 8 m radius in 4 s, lasting 40 s, drifting with wind | — | 40 s | Hiss |
| Flash grenade | Bright flash; blind effect via DR existing system | 1 frame very bright | — | Bang + ringing |
| Fire barrel | Flames flipbook + embers + light flicker | 1,850 K, flicker 0.35 | Loop | Crackle |
| Vehicle fire | Engine smoke → flames → explosion (Ch 83) | Yes | Minutes | |
| Lava (Rift) | Emissive flow + heat haze + embers | Area glow | Loop | Rumble |

## 18.3 Smoke fairness
Smoke grenade opacity and size are identical on all tiers (gameplay). Low tier uses fewer, larger particles with the
same coverage, tested by a ray-cast coverage test.

## 18.4 Performance
Particle caps per tier; GPU particles; soft particles on medium+; light count caps for dynamic VFX lights (Ch 11.6).

## 18.5 Tests
Coverage test for smoke; screenshot test for impacts on each surface; frame-time test with 4 simultaneous explosions.
"""
def appendices(ctx):
    return auto(ctx, "VFX", 0.08, "particle coverage", "fewer larger particles, same coverage",
                "Every effect it adds follows the library rules, lights the scene and keeps smoke fair")
