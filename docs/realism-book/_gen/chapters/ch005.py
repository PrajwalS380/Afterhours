from common import auto
from dims import TIERS

NUM, SLUG, TITLE = 5, "device-tiers-budgets", "Device tiers, frame budgets and automatic fallback"

CORE = r"""
## 5.1 Principle (owner decision D-65, Confirmed)
Everything is designed for **full realism first**. Phones that can't run it fall back **automatically** to a lighter
version of the *same* scene. The fallback is never the design target, and it never changes what players can see in a
way that affects gameplay.

## 5.2 The four tiers
| Tier | Renderer | FPS | Render scale | Triangles in view | Draw calls | Max texture | Shadow distance | Lights/object | Rain particles |
|---|---|---|---|---|---|---|---|---|---|
| low | Mobile | 30 | 0.70 | 150k | 150 | 512 | 25 m | 4 | 1,500 |
| medium | Mobile | 30 | 0.85 | 300k | 250 | 1,024 | 45 m | 8 | 4,000 |
| high | Mobile | 45 | 1.00 | 500k | 400 | 2,048 | 70 m | 8 | 8,000 |
| ultra | Forward+ | 60 | 1.00 | 900k | 650 | 4,096 | 110 m | 16 | 16,000 |

## 5.3 Frame-time budgets
| Tier | Frame | GPU | CPU (main) | Physics (30 Hz) | Audio |
|---|---|---|---|---|---|
| low | 33.3 ms | 22 | 14 | 4 | 1.5 |
| medium | 33.3 ms | 24 | 14 | 4 | 1.5 |
| high | 22.2 ms | 16 | 10 | 4 | 1.5 |
| ultra | 16.6 ms | 12 | 8 | 4 | 1.5 |

GPU budget split (high tier example): opaque 6.0, dynamic lights 2.5, shadows 2.5, decals 0.8, transparents 2.0,
wet trick 1.0, post 1.2, UI 0.6 (Ch 4.4).

## 5.4 Memory budgets
| Tier | Total RAM for the game | Textures | Meshes | Audio | Streaming pool |
|---|---|---|---|---|---|
| low (4 GB phones) | 1.2 GB | 350 MB | 200 MB | 80 MB | 150 MB |
| medium (6 GB) | 1.6 GB | 550 MB | 300 MB | 110 MB | 250 MB |
| high (8 GB) | 2.2 GB | 850 MB | 450 MB | 140 MB | 350 MB |
| ultra (12 GB) | 3.0 GB | 1.3 GB | 650 MB | 180 MB | 500 MB |

## 5.5 Detection (DR-002 + `graphics.gd`)
1. First launch: the server's device-class table (DR-002) suggests a tier from GPU family, RAM and Android version.
2. A **2-second benchmark** runs during the intro's window beat (DR-001) to confirm: if average frame time > budget × 1.1,
   step down one tier.
3. Saved per device; the player can choose a lower tier any time; choosing a higher tier shows a warning
   (it's allowed but the automatic fallback may still step down under heat).

## 5.6 Automatic fallback at runtime (the "governor")
The governor watches frame time (rolling 3 s), thermal state (Android thermal API status) and battery saver.
| Trigger | Action order (one step at a time, 5 s apart) |
|---|---|
| p95 frame > budget × 1.15 for 3 s | 1. render scale −0.05 (min tier floor) → 2. shadow distance −20% → 3. rain particles −30% → 4. crowd/traffic −25% → 5. step down one tier |
| Thermal "severe" | Jump to steps 2–4 at once; cap fps to tier floor |
| Battery saver on | Use the menu-mode rules (built) in menus; cap fps at 30 in play |
| Recovery (p95 < budget × 0.85 for 20 s and thermal normal) | Undo one step at a time, 10 s apart |

**Never stepped down:** anything affecting gameplay visibility (fog density, smoke opacity, darkness level, foliage
hiding power). These are identical on all tiers (Ch 1.7).

## 5.7 What each tier changes visually (same scene, same meaning)
| Feature | low | medium | high | ultra |
|---|---|---|---|---|
| Reflections | Probes only + simple wet sheen | Probes + wet trick (half res) | Probes + wet trick (full) | Probes + SSR |
| Ambient occlusion | Baked | Baked | Baked | Baked + SSAO |
| Fog | Depth fog + cards | + more cards | + animated cards | Volumetric fog |
| Rain | 1,500 particles + screen streaks | 4,000 | 8,000 + splashes | 16,000 + splashes + drips |
| Characters | LOD1 at 10 m | LOD1 at 20 m | LOD1 at 35 m | LOD1 at 50 m |
| Hair | Cards, no anisotropy | Cards + anisotropy | Full | Full + more strands |
| Shadows | 25 m, 1,024 map | 45 m, 2,048 | 70 m, 2,048 | 110 m, 4,096 |
| Textures | 512 | 1,024 | 2,048 | 4,096 hero, 2,048 rest |
| Decals | 50% density, short life | 75% | 100% | 100% + longer life |
| Crowds | 12 visible | 30 | 60 | 120 |
| Traffic | 6 | 14 | 24 | 40 |

## 5.8 Testing
- Frame-budget tests in CI on software Vulkan are **relative** (regression detection only), not absolute.
- Absolute budgets are tested on real phones during look tests (Ch 3) and with friends later.
- Every chapter lists its budget share; the sum per tier must stay ≤ 100% (this book's appendices track it).

## 5.9 Agent B
The device-class table and tier suggestion live on the server (DR-002); B maintains it as data.
"""


def appendices(ctx):
    return auto(ctx, "Tier budgets", 1.0, "frame time", "lowest-tier path, same meaning",
                "Lists its per-tier budget share and passes the governor test on every tier")
