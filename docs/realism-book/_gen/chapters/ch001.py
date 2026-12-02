from common import standard
from dims import wet_albedo, wet_rough, kelvin_rgb

NUM, SLUG, TITLE = 1, "realism-vision-principles", "Realism vision, principles and the realism formula"

CORE = r"""
## 1.1 What "realistic" means for AFTERHOURS

Realism is not polygons. A player decides in **under three seconds** whether a game looks real. They decide from
five signals, in this order:

1. **Light behaves correctly.** Bright things are bright, dark things are truly dark, colours of light differ
   (orange sodium vs white LED vs pink neon), and wet surfaces reflect them.
2. **Materials react to the world.** Concrete darkens when wet, metal shines, cloth stays matte, puddles mirror the sky.
3. **Things move with weight.** Feet plant on the ground, guns kick and settle, cars lean in turns, people breathe.
4. **Sound comes from the right place, at the right time.** A far shot cracks before it thumps; a room echoes; rain
   on tin is louder than rain on cloth.
5. **The world is dense and lived in.** Wires, posters, laundry, dents, stains, people doing things.

BGMI wins today on volume (assets, mocap, sound libraries). We win by being **correct on every one of the five signals**
and adding what BGMI lacks: **night, rain, an Indian city that is actually Indian, and a world that remembers**.

## 1.2 The realism formula

> **Feel → Light → Materials → Density → Humans**

| Order | Pillar group | Why this order |
|---|---|---|
| 1 | Feel (gunplay P1, sound P8, movement P4) | Players *feel* realism before they *see* it; it costs code, not art |
| 2 | Light (P2) | Night lighting makes average assets look excellent; bad lighting makes great assets look fake |
| 3 | Materials (P3) | Scanned, worn, wet-aware materials carry 70% of what "looks real" means |
| 4 | Density (P3, P9) | An empty street looks like a test level; clutter tells stories |
| 5 | Humans (P5) | The hardest and most expensive; reached last, after the world around them is convincing |

## 1.3 Ten principles every team member applies

1. **Reference before creation.** Nothing is modelled, lit or tuned without a real-world reference (measured size,
   photographed colour, recorded sound). Chapter 2 is the reference bible.
2. **Physically based or physically motivated.** Values come from the real world (lux, kelvin, albedo, m/s) and are
   bent only for gameplay, and only on purpose (written down in the chapter).
3. **Night is our hero.** We design for 20:00–04:00. Every asset is checked under sodium, LED, neon and flashlight.
4. **Wet is the default test.** If it looks right wet, it looks right dry. Every surface has a wet response (Ch 25).
5. **Imperfection everywhere.** Nothing is clean, straight or new: wear, dirt, chips, stains, bent poles, sagging wires.
6. **Scale is sacred.** One unit is one metre. Doors 2.1 m, steps 0.17 m, people 1.53–1.66 m average (Ch 8).
7. **Sound is half the picture.** A visual change without its sound change is not done (Ch 86–92).
8. **Systems over set-dressing.** Rain, damage, crowds and light are systems that apply everywhere, so realism scales
   without hand work per street.
9. **Realism must run.** A beautiful frame at 12 fps is a failure. Every feature has a per-tier budget (Ch 5) and an
   automatic fallback that keeps the same *meaning* (D-65).
10. **Measured, not argued.** Realism is tested: screenshot tests, side-by-side look tests, blind tests (Ch 3).

## 1.4 Where we stand vs BGMI (honest scorecard, 0–10)

| Signal | BGMI today | AFTERHOURS today | AFTERHOURS target (R7) | How we get there |
|---|---|---|---|---|
| Gunplay feel | 8 | 5 | 9 | Ballistics, recoil patterns, penetration, real reloads (Ch 71–80) |
| Light | 7 | 4 | 9 | Night-first, lightmaps, wet reflections, neon (Ch 11–20) |
| Materials | 8 | 3 | 8 | CC0 scans, wet model, decals (Ch 21–30) |
| World density | 7 | 2 | 8 | Indian street generator, props catalogue (Ch 31–45) |
| Humans | 8 | 2 | 7 (9 with paid assets) | MPFB pipeline, skin/hair shaders, mocap (Ch 46–60) |
| Animation | 8 | 4 | 8 | Mocap + IK layers (Ch 61–70) |
| Sound | 8 | 3 | 9 | Recorded layers, propagation, Indian ambience (Ch 86–92) |
| Destruction | 4 | 2 | 8 | Jolt destruction (Ch 81–85) |
| Living world | 3 | 4 | 9 | Crowds, traffic, memory (Ch 93–96) |
| Weather | 5 | 4 | 9 | Rain, monsoon, wetness (Ch 15–17, 25) |

The targets beat BGMI on 6 of 10 signals and match it on the rest except humans without paid assets.

## 1.5 The north-star scene

Every chapter is judged against one scene, the **Docks hero block at 01:30 in heavy rain**:

- A sodium-lit road with puddles that mirror a pink neon sign and a passing truck's headlights.
- Rusted containers with peeling paint, chalk numbers and water streaks.
- A tea stall under a blue tarp with a dripping edge, steam from the kettle, a radio playing faintly.
- Two players in wet jackets taking cover behind a cart; one reloads (magazine out, in, slide); the shot cracks off the
  containers and echoes down the lane, a dog barks, a light in a window turns on.
- At low tier this scene must still read the same: wet, orange, dangerous and alive.

## 1.6 How realism decisions are made

- **Chapter owners** propose values with references. The Lead approves technical choices; product choices go to the
  owner via `docs/decisions.md` (never decided silently).
- **Agent B** owns the simulation parts that feed realism (World state, witnesses, events, economy) and reads every
  chapter's "Agent B" notes.
- **Conflicts:** realism vs fairness → fairness wins in competitive play (e.g. no foliage that hides players only on
  high tier: low tier must not see *more*); realism vs performance → automatic fallback, never removal of meaning.

## 1.7 Fairness rules for realism (non-negotiable)

1. **No tier advantage.** Anything that hides or reveals players (fog, foliage, darkness, smoke) has the **same
   gameplay effect on every tier**. Low tier may draw it more simply, never thinner.
2. **Darkness is fair.** Night darkness has a minimum readable level for player silhouettes (Ch 11).
3. **Sound cues are equal** on speakers and headphones in what they reveal (Ch 89).
4. **Hit detection ignores visual-only detail** (Ch 75).

## 1.8 Scope by milestone (from `docs/realism-plan.md`)

| Milestone | Chapters that must be implemented |
|---|---|
| R0 Pipeline | 4, 5, 6, 7, 8, 9, 10 |
| R1 Gunplay | 71–80 |
| R2 Sound | 86–92 |
| R3 Hero block | 11–30, 32, 34, 38, 40, 41, 45 |
| R4 Humans | 46–60, 61–70 |
| R5 Destruction | 81–85 |
| R6 Living street | 93–96 |
| R7 Look test | 3, 97, 98 |

## 1.9 What "done" means for any realism feature

A feature is **done** only when all are true:
- matches its reference within the tolerance written in its chapter;
- has a wet response and a night response;
- has sound;
- has a per-tier budget and passes the frame-budget test on every tier;
- has a screenshot test at full and fallback tiers;
- passes the fairness rules (1.7);
- is listed in the asset manifest with a licence (Ch 7).

## 1.10 Later, with money (owner approval, priced first)
The biggest realism gains per rupee, in order: realistic human assets, recorded weapon audio, a mocap session, an
environment artist for landmarks. See Ch 99.
"""


def appendices(ctx):
    def tdw(t, d, w):
        wet = w["wet"]
        return (f"{t['fps']} fps", f"{int(t['rain'] * min(1, w['rain_mm_h'] / 20))}", f"{d['props_per_100m2']}",
                "yes" if t["name"] != "low" or wet < 0.9 else "simplified",
                "same gameplay visibility", f"north-star check: {d['name']} {w['name']}")
    def twt(c, w, t):
        return (f"{c['sky_lux']}", f"{c['windows']:.0%}", f"{w['wet']}", f"{t['ms']} ms",
                "night-first look holds" if c["sky_lux"] < 1 else "dusk/dawn look holds")
    def slw(s, l, w):
        return (wet_albedo(s["albedo"], s["porosity"], w["wet"]), wet_rough(s["rough"], s["porosity"], w["wet"], w["puddle"]),
                kelvin_rgb(l["kelvin"]), s["sound"], "reference photo required")
    def dtt(d, c, t):
        return (f"{int(t['crowd'] * d['people'] * c['crowd'])}", f"{int(t['cars'] * c['traffic'])}", f"{t['tris']:,}",
                f"{t['draws']}", "dense & lived-in")
    def swt(s, w, t):
        return (wet_rough(s["rough"], s["porosity"], w["wet"], w["puddle"]),
                "reflections: probes+SSR" if t["renderer"] == "Forward+" else "reflections: probes+planar wet trick",
                f"{t['tex']} px", "imperfection pass")
    def ltd(l, c, d):
        on = c["street_on"] if "street" in l["name"] else (c["windows"] if "window" in l["name"] else 1)
        return (f"{l['kelvin']} K", kelvin_rgb(l["kelvin"]), f"{on:.2f}", f"{l['lux_ground']} lux", "colour mix check")
    def device_case(dv, d):
        return (f"{d['name']} on {dv['name']}", f"Build on tier '{dv['tier']}', heavy rain, 01:30, two players and bots.",
                ["Walk the main street end to end", "Fight behind cover for 60 s", "Throw a smoke and a frag",
                 "Look at the brightest light and the darkest corner", "Record fps, temperature and a screenshot"],
                "The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.")
    def story(sid, title):
        return "Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds"
    def wst(a, s, t):
        return (f"{a['v0']} m/s", "spark+chip" if s["metal"] > 0.5 else ("dust+chip" if s["porosity"] > 0.4 else "crack/splash"),
                s["sound"], "decal" if t["name"] != "low" else "decal (short life)", "feel before look")
    def clw(c, l, w):
        return (f"{c['height_m']} m", "wet clothes + hair" if w["wet"] > 0.6 else "dry/damp",
                kelvin_rgb(l["kelvin"]), "silhouette readable", "human realism check")
    return standard(ctx, dict(
        wst=(["Muzzle velocity", "Impact", "Impact sound", "Decal", "Principle"], wst),
        clw=(["Height", "Wetness", "Light tint", "Fairness", "Check"], clw),
        tdw=(["FPS target", "Rain particles", "Props/100 m²", "Full effects", "Fairness", "Check"], tdw),
        twt=(["Sky lux", "Windows lit", "Wetness", "Frame budget", "Look"], twt),
        slw=(["Wet albedo", "Wet roughness", "Light tint", "Sound set", "Reference"], slw),
        dtt=(["Crowd", "Cars", "Triangles", "Draw calls", "Density goal"], dtt),
        swt=(["Wet roughness", "Reflections", "Max texture", "Pass"], swt),
        ltd=(["Colour temp", "Tint", "On level", "Ground lux", "Check"], ltd),
        device_case=device_case, story=story))
