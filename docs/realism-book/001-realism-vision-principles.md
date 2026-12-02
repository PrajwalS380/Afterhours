# Chapter 1 — Realism vision, principles and the realism formula

> Part of the AFTERHOURS Realism Book (`docs/realism-book/README.md`). Hand-written core first; the
> appendices after it are **generated** by `_gen/build.py` from this chapter's rules and `_gen/dims.py`,
> and serve as the QA scenario catalogue. Edit the rules, not the generated tables.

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

---

# Generated appendices (QA scenario catalogue)

## A1. Tier × district × weather

Every device tier in every district in every weather state.

| Test ID | Tier | District | Weather | FPS target | Rain particles | Props/100 m² | Full effects | Fairness | Check |
|---|---|---|---|---|---|---|---|---|---|
| RB001-TDW-0001 | low | Docks | clear | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks clear |
| RB001-TDW-0002 | low | Docks | humid haze | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks humid haze |
| RB001-TDW-0003 | low | Docks | drizzle | 30 fps | 112 | 6 | yes | same gameplay visibility | north-star check: Docks drizzle |
| RB001-TDW-0004 | low | Docks | steady rain | 30 fps | 450 | 6 | yes | same gameplay visibility | north-star check: Docks steady rain |
| RB001-TDW-0005 | low | Docks | heavy rain | 30 fps | 1500 | 6 | simplified | same gameplay visibility | north-star check: Docks heavy rain |
| RB001-TDW-0006 | low | Docks | monsoon storm | 30 fps | 1500 | 6 | simplified | same gameplay visibility | north-star check: Docks monsoon storm |
| RB001-TDW-0007 | low | Docks | after rain | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks after rain |
| RB001-TDW-0008 | low | Docks | sea fog | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks sea fog |
| RB001-TDW-0009 | low | Chawl Lanes | clear | 30 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes clear |
| RB001-TDW-0010 | low | Chawl Lanes | humid haze | 30 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes humid haze |
| RB001-TDW-0011 | low | Chawl Lanes | drizzle | 30 fps | 112 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes drizzle |
| RB001-TDW-0012 | low | Chawl Lanes | steady rain | 30 fps | 450 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes steady rain |
| RB001-TDW-0013 | low | Chawl Lanes | heavy rain | 30 fps | 1500 | 18 | simplified | same gameplay visibility | north-star check: Chawl Lanes heavy rain |
| RB001-TDW-0014 | low | Chawl Lanes | monsoon storm | 30 fps | 1500 | 18 | simplified | same gameplay visibility | north-star check: Chawl Lanes monsoon storm |
| RB001-TDW-0015 | low | Chawl Lanes | after rain | 30 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes after rain |
| RB001-TDW-0016 | low | Chawl Lanes | sea fog | 30 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes sea fog |
| RB001-TDW-0017 | low | Old City | clear | 30 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City clear |
| RB001-TDW-0018 | low | Old City | humid haze | 30 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City humid haze |
| RB001-TDW-0019 | low | Old City | drizzle | 30 fps | 112 | 14 | yes | same gameplay visibility | north-star check: Old City drizzle |
| RB001-TDW-0020 | low | Old City | steady rain | 30 fps | 450 | 14 | yes | same gameplay visibility | north-star check: Old City steady rain |
| RB001-TDW-0021 | low | Old City | heavy rain | 30 fps | 1500 | 14 | simplified | same gameplay visibility | north-star check: Old City heavy rain |
| RB001-TDW-0022 | low | Old City | monsoon storm | 30 fps | 1500 | 14 | simplified | same gameplay visibility | north-star check: Old City monsoon storm |
| RB001-TDW-0023 | low | Old City | after rain | 30 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City after rain |
| RB001-TDW-0024 | low | Old City | sea fog | 30 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City sea fog |
| RB001-TDW-0025 | low | Fort | clear | 30 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort clear |
| RB001-TDW-0026 | low | Fort | humid haze | 30 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort humid haze |
| RB001-TDW-0027 | low | Fort | drizzle | 30 fps | 112 | 4 | yes | same gameplay visibility | north-star check: Fort drizzle |
| RB001-TDW-0028 | low | Fort | steady rain | 30 fps | 450 | 4 | yes | same gameplay visibility | north-star check: Fort steady rain |
| RB001-TDW-0029 | low | Fort | heavy rain | 30 fps | 1500 | 4 | simplified | same gameplay visibility | north-star check: Fort heavy rain |
| RB001-TDW-0030 | low | Fort | monsoon storm | 30 fps | 1500 | 4 | simplified | same gameplay visibility | north-star check: Fort monsoon storm |
| RB001-TDW-0031 | low | Fort | after rain | 30 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort after rain |
| RB001-TDW-0032 | low | Fort | sea fog | 30 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort sea fog |
| RB001-TDW-0033 | low | Glass Towers | clear | 30 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers clear |
| RB001-TDW-0034 | low | Glass Towers | humid haze | 30 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers humid haze |
| RB001-TDW-0035 | low | Glass Towers | drizzle | 30 fps | 112 | 7 | yes | same gameplay visibility | north-star check: Glass Towers drizzle |
| RB001-TDW-0036 | low | Glass Towers | steady rain | 30 fps | 450 | 7 | yes | same gameplay visibility | north-star check: Glass Towers steady rain |
| RB001-TDW-0037 | low | Glass Towers | heavy rain | 30 fps | 1500 | 7 | simplified | same gameplay visibility | north-star check: Glass Towers heavy rain |
| RB001-TDW-0038 | low | Glass Towers | monsoon storm | 30 fps | 1500 | 7 | simplified | same gameplay visibility | north-star check: Glass Towers monsoon storm |
| RB001-TDW-0039 | low | Glass Towers | after rain | 30 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers after rain |
| RB001-TDW-0040 | low | Glass Towers | sea fog | 30 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers sea fog |
| RB001-TDW-0041 | low | Fish Market | clear | 30 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market clear |
| RB001-TDW-0042 | low | Fish Market | humid haze | 30 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market humid haze |
| RB001-TDW-0043 | low | Fish Market | drizzle | 30 fps | 112 | 20 | yes | same gameplay visibility | north-star check: Fish Market drizzle |
| RB001-TDW-0044 | low | Fish Market | steady rain | 30 fps | 450 | 20 | yes | same gameplay visibility | north-star check: Fish Market steady rain |
| RB001-TDW-0045 | low | Fish Market | heavy rain | 30 fps | 1500 | 20 | simplified | same gameplay visibility | north-star check: Fish Market heavy rain |
| RB001-TDW-0046 | low | Fish Market | monsoon storm | 30 fps | 1500 | 20 | simplified | same gameplay visibility | north-star check: Fish Market monsoon storm |
| RB001-TDW-0047 | low | Fish Market | after rain | 30 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market after rain |
| RB001-TDW-0048 | low | Fish Market | sea fog | 30 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market sea fog |
| RB001-TDW-0049 | low | Rail Yard | clear | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard clear |
| RB001-TDW-0050 | low | Rail Yard | humid haze | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard humid haze |
| RB001-TDW-0051 | low | Rail Yard | drizzle | 30 fps | 112 | 5 | yes | same gameplay visibility | north-star check: Rail Yard drizzle |
| RB001-TDW-0052 | low | Rail Yard | steady rain | 30 fps | 450 | 5 | yes | same gameplay visibility | north-star check: Rail Yard steady rain |
| RB001-TDW-0053 | low | Rail Yard | heavy rain | 30 fps | 1500 | 5 | simplified | same gameplay visibility | north-star check: Rail Yard heavy rain |
| RB001-TDW-0054 | low | Rail Yard | monsoon storm | 30 fps | 1500 | 5 | simplified | same gameplay visibility | north-star check: Rail Yard monsoon storm |
| RB001-TDW-0055 | low | Rail Yard | after rain | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard after rain |
| RB001-TDW-0056 | low | Rail Yard | sea fog | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard sea fog |
| RB001-TDW-0057 | low | Sea Face | clear | 30 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face clear |
| RB001-TDW-0058 | low | Sea Face | humid haze | 30 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face humid haze |
| RB001-TDW-0059 | low | Sea Face | drizzle | 30 fps | 112 | 8 | yes | same gameplay visibility | north-star check: Sea Face drizzle |
| RB001-TDW-0060 | low | Sea Face | steady rain | 30 fps | 450 | 8 | yes | same gameplay visibility | north-star check: Sea Face steady rain |
| RB001-TDW-0061 | low | Sea Face | heavy rain | 30 fps | 1500 | 8 | simplified | same gameplay visibility | north-star check: Sea Face heavy rain |
| RB001-TDW-0062 | low | Sea Face | monsoon storm | 30 fps | 1500 | 8 | simplified | same gameplay visibility | north-star check: Sea Face monsoon storm |
| RB001-TDW-0063 | low | Sea Face | after rain | 30 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face after rain |
| RB001-TDW-0064 | low | Sea Face | sea fog | 30 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face sea fog |
| RB001-TDW-0065 | low | Tunnels | clear | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels clear |
| RB001-TDW-0066 | low | Tunnels | humid haze | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels humid haze |
| RB001-TDW-0067 | low | Tunnels | drizzle | 30 fps | 112 | 6 | yes | same gameplay visibility | north-star check: Tunnels drizzle |
| RB001-TDW-0068 | low | Tunnels | steady rain | 30 fps | 450 | 6 | yes | same gameplay visibility | north-star check: Tunnels steady rain |
| RB001-TDW-0069 | low | Tunnels | heavy rain | 30 fps | 1500 | 6 | simplified | same gameplay visibility | north-star check: Tunnels heavy rain |
| RB001-TDW-0070 | low | Tunnels | monsoon storm | 30 fps | 1500 | 6 | simplified | same gameplay visibility | north-star check: Tunnels monsoon storm |
| RB001-TDW-0071 | low | Tunnels | after rain | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels after rain |
| RB001-TDW-0072 | low | Tunnels | sea fog | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels sea fog |
| RB001-TDW-0073 | low | Hills | clear | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills clear |
| RB001-TDW-0074 | low | Hills | humid haze | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills humid haze |
| RB001-TDW-0075 | low | Hills | drizzle | 30 fps | 112 | 5 | yes | same gameplay visibility | north-star check: Hills drizzle |
| RB001-TDW-0076 | low | Hills | steady rain | 30 fps | 450 | 5 | yes | same gameplay visibility | north-star check: Hills steady rain |
| RB001-TDW-0077 | low | Hills | heavy rain | 30 fps | 1500 | 5 | simplified | same gameplay visibility | north-star check: Hills heavy rain |
| RB001-TDW-0078 | low | Hills | monsoon storm | 30 fps | 1500 | 5 | simplified | same gameplay visibility | north-star check: Hills monsoon storm |
| RB001-TDW-0079 | low | Hills | after rain | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills after rain |
| RB001-TDW-0080 | low | Hills | sea fog | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills sea fog |
| RB001-TDW-0081 | medium | Docks | clear | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks clear |
| RB001-TDW-0082 | medium | Docks | humid haze | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks humid haze |
| RB001-TDW-0083 | medium | Docks | drizzle | 30 fps | 300 | 6 | yes | same gameplay visibility | north-star check: Docks drizzle |
| RB001-TDW-0084 | medium | Docks | steady rain | 30 fps | 1200 | 6 | yes | same gameplay visibility | north-star check: Docks steady rain |
| RB001-TDW-0085 | medium | Docks | heavy rain | 30 fps | 4000 | 6 | yes | same gameplay visibility | north-star check: Docks heavy rain |
| RB001-TDW-0086 | medium | Docks | monsoon storm | 30 fps | 4000 | 6 | yes | same gameplay visibility | north-star check: Docks monsoon storm |
| RB001-TDW-0087 | medium | Docks | after rain | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks after rain |
| RB001-TDW-0088 | medium | Docks | sea fog | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks sea fog |
| RB001-TDW-0089 | medium | Chawl Lanes | clear | 30 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes clear |
| RB001-TDW-0090 | medium | Chawl Lanes | humid haze | 30 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes humid haze |
| RB001-TDW-0091 | medium | Chawl Lanes | drizzle | 30 fps | 300 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes drizzle |
| RB001-TDW-0092 | medium | Chawl Lanes | steady rain | 30 fps | 1200 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes steady rain |
| RB001-TDW-0093 | medium | Chawl Lanes | heavy rain | 30 fps | 4000 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes heavy rain |
| RB001-TDW-0094 | medium | Chawl Lanes | monsoon storm | 30 fps | 4000 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes monsoon storm |
| RB001-TDW-0095 | medium | Chawl Lanes | after rain | 30 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes after rain |
| RB001-TDW-0096 | medium | Chawl Lanes | sea fog | 30 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes sea fog |
| RB001-TDW-0097 | medium | Old City | clear | 30 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City clear |
| RB001-TDW-0098 | medium | Old City | humid haze | 30 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City humid haze |
| RB001-TDW-0099 | medium | Old City | drizzle | 30 fps | 300 | 14 | yes | same gameplay visibility | north-star check: Old City drizzle |
| RB001-TDW-0100 | medium | Old City | steady rain | 30 fps | 1200 | 14 | yes | same gameplay visibility | north-star check: Old City steady rain |
| RB001-TDW-0101 | medium | Old City | heavy rain | 30 fps | 4000 | 14 | yes | same gameplay visibility | north-star check: Old City heavy rain |
| RB001-TDW-0102 | medium | Old City | monsoon storm | 30 fps | 4000 | 14 | yes | same gameplay visibility | north-star check: Old City monsoon storm |
| RB001-TDW-0103 | medium | Old City | after rain | 30 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City after rain |
| RB001-TDW-0104 | medium | Old City | sea fog | 30 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City sea fog |
| RB001-TDW-0105 | medium | Fort | clear | 30 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort clear |
| RB001-TDW-0106 | medium | Fort | humid haze | 30 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort humid haze |
| RB001-TDW-0107 | medium | Fort | drizzle | 30 fps | 300 | 4 | yes | same gameplay visibility | north-star check: Fort drizzle |
| RB001-TDW-0108 | medium | Fort | steady rain | 30 fps | 1200 | 4 | yes | same gameplay visibility | north-star check: Fort steady rain |
| RB001-TDW-0109 | medium | Fort | heavy rain | 30 fps | 4000 | 4 | yes | same gameplay visibility | north-star check: Fort heavy rain |
| RB001-TDW-0110 | medium | Fort | monsoon storm | 30 fps | 4000 | 4 | yes | same gameplay visibility | north-star check: Fort monsoon storm |
| RB001-TDW-0111 | medium | Fort | after rain | 30 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort after rain |
| RB001-TDW-0112 | medium | Fort | sea fog | 30 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort sea fog |
| RB001-TDW-0113 | medium | Glass Towers | clear | 30 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers clear |
| RB001-TDW-0114 | medium | Glass Towers | humid haze | 30 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers humid haze |
| RB001-TDW-0115 | medium | Glass Towers | drizzle | 30 fps | 300 | 7 | yes | same gameplay visibility | north-star check: Glass Towers drizzle |
| RB001-TDW-0116 | medium | Glass Towers | steady rain | 30 fps | 1200 | 7 | yes | same gameplay visibility | north-star check: Glass Towers steady rain |
| RB001-TDW-0117 | medium | Glass Towers | heavy rain | 30 fps | 4000 | 7 | yes | same gameplay visibility | north-star check: Glass Towers heavy rain |
| RB001-TDW-0118 | medium | Glass Towers | monsoon storm | 30 fps | 4000 | 7 | yes | same gameplay visibility | north-star check: Glass Towers monsoon storm |
| RB001-TDW-0119 | medium | Glass Towers | after rain | 30 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers after rain |
| RB001-TDW-0120 | medium | Glass Towers | sea fog | 30 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers sea fog |
| RB001-TDW-0121 | medium | Fish Market | clear | 30 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market clear |
| RB001-TDW-0122 | medium | Fish Market | humid haze | 30 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market humid haze |
| RB001-TDW-0123 | medium | Fish Market | drizzle | 30 fps | 300 | 20 | yes | same gameplay visibility | north-star check: Fish Market drizzle |
| RB001-TDW-0124 | medium | Fish Market | steady rain | 30 fps | 1200 | 20 | yes | same gameplay visibility | north-star check: Fish Market steady rain |
| RB001-TDW-0125 | medium | Fish Market | heavy rain | 30 fps | 4000 | 20 | yes | same gameplay visibility | north-star check: Fish Market heavy rain |
| RB001-TDW-0126 | medium | Fish Market | monsoon storm | 30 fps | 4000 | 20 | yes | same gameplay visibility | north-star check: Fish Market monsoon storm |
| RB001-TDW-0127 | medium | Fish Market | after rain | 30 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market after rain |
| RB001-TDW-0128 | medium | Fish Market | sea fog | 30 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market sea fog |
| RB001-TDW-0129 | medium | Rail Yard | clear | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard clear |
| RB001-TDW-0130 | medium | Rail Yard | humid haze | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard humid haze |
| RB001-TDW-0131 | medium | Rail Yard | drizzle | 30 fps | 300 | 5 | yes | same gameplay visibility | north-star check: Rail Yard drizzle |
| RB001-TDW-0132 | medium | Rail Yard | steady rain | 30 fps | 1200 | 5 | yes | same gameplay visibility | north-star check: Rail Yard steady rain |
| RB001-TDW-0133 | medium | Rail Yard | heavy rain | 30 fps | 4000 | 5 | yes | same gameplay visibility | north-star check: Rail Yard heavy rain |
| RB001-TDW-0134 | medium | Rail Yard | monsoon storm | 30 fps | 4000 | 5 | yes | same gameplay visibility | north-star check: Rail Yard monsoon storm |
| RB001-TDW-0135 | medium | Rail Yard | after rain | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard after rain |
| RB001-TDW-0136 | medium | Rail Yard | sea fog | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard sea fog |
| RB001-TDW-0137 | medium | Sea Face | clear | 30 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face clear |
| RB001-TDW-0138 | medium | Sea Face | humid haze | 30 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face humid haze |
| RB001-TDW-0139 | medium | Sea Face | drizzle | 30 fps | 300 | 8 | yes | same gameplay visibility | north-star check: Sea Face drizzle |
| RB001-TDW-0140 | medium | Sea Face | steady rain | 30 fps | 1200 | 8 | yes | same gameplay visibility | north-star check: Sea Face steady rain |
| RB001-TDW-0141 | medium | Sea Face | heavy rain | 30 fps | 4000 | 8 | yes | same gameplay visibility | north-star check: Sea Face heavy rain |
| RB001-TDW-0142 | medium | Sea Face | monsoon storm | 30 fps | 4000 | 8 | yes | same gameplay visibility | north-star check: Sea Face monsoon storm |
| RB001-TDW-0143 | medium | Sea Face | after rain | 30 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face after rain |
| RB001-TDW-0144 | medium | Sea Face | sea fog | 30 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face sea fog |
| RB001-TDW-0145 | medium | Tunnels | clear | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels clear |
| RB001-TDW-0146 | medium | Tunnels | humid haze | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels humid haze |
| RB001-TDW-0147 | medium | Tunnels | drizzle | 30 fps | 300 | 6 | yes | same gameplay visibility | north-star check: Tunnels drizzle |
| RB001-TDW-0148 | medium | Tunnels | steady rain | 30 fps | 1200 | 6 | yes | same gameplay visibility | north-star check: Tunnels steady rain |
| RB001-TDW-0149 | medium | Tunnels | heavy rain | 30 fps | 4000 | 6 | yes | same gameplay visibility | north-star check: Tunnels heavy rain |
| RB001-TDW-0150 | medium | Tunnels | monsoon storm | 30 fps | 4000 | 6 | yes | same gameplay visibility | north-star check: Tunnels monsoon storm |
| RB001-TDW-0151 | medium | Tunnels | after rain | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels after rain |
| RB001-TDW-0152 | medium | Tunnels | sea fog | 30 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels sea fog |
| RB001-TDW-0153 | medium | Hills | clear | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills clear |
| RB001-TDW-0154 | medium | Hills | humid haze | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills humid haze |
| RB001-TDW-0155 | medium | Hills | drizzle | 30 fps | 300 | 5 | yes | same gameplay visibility | north-star check: Hills drizzle |
| RB001-TDW-0156 | medium | Hills | steady rain | 30 fps | 1200 | 5 | yes | same gameplay visibility | north-star check: Hills steady rain |
| RB001-TDW-0157 | medium | Hills | heavy rain | 30 fps | 4000 | 5 | yes | same gameplay visibility | north-star check: Hills heavy rain |
| RB001-TDW-0158 | medium | Hills | monsoon storm | 30 fps | 4000 | 5 | yes | same gameplay visibility | north-star check: Hills monsoon storm |
| RB001-TDW-0159 | medium | Hills | after rain | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills after rain |
| RB001-TDW-0160 | medium | Hills | sea fog | 30 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills sea fog |
| RB001-TDW-0161 | high | Docks | clear | 45 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks clear |
| RB001-TDW-0162 | high | Docks | humid haze | 45 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks humid haze |
| RB001-TDW-0163 | high | Docks | drizzle | 45 fps | 600 | 6 | yes | same gameplay visibility | north-star check: Docks drizzle |
| RB001-TDW-0164 | high | Docks | steady rain | 45 fps | 2400 | 6 | yes | same gameplay visibility | north-star check: Docks steady rain |
| RB001-TDW-0165 | high | Docks | heavy rain | 45 fps | 8000 | 6 | yes | same gameplay visibility | north-star check: Docks heavy rain |
| RB001-TDW-0166 | high | Docks | monsoon storm | 45 fps | 8000 | 6 | yes | same gameplay visibility | north-star check: Docks monsoon storm |
| RB001-TDW-0167 | high | Docks | after rain | 45 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks after rain |
| RB001-TDW-0168 | high | Docks | sea fog | 45 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks sea fog |
| RB001-TDW-0169 | high | Chawl Lanes | clear | 45 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes clear |
| RB001-TDW-0170 | high | Chawl Lanes | humid haze | 45 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes humid haze |
| RB001-TDW-0171 | high | Chawl Lanes | drizzle | 45 fps | 600 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes drizzle |
| RB001-TDW-0172 | high | Chawl Lanes | steady rain | 45 fps | 2400 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes steady rain |
| RB001-TDW-0173 | high | Chawl Lanes | heavy rain | 45 fps | 8000 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes heavy rain |
| RB001-TDW-0174 | high | Chawl Lanes | monsoon storm | 45 fps | 8000 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes monsoon storm |
| RB001-TDW-0175 | high | Chawl Lanes | after rain | 45 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes after rain |
| RB001-TDW-0176 | high | Chawl Lanes | sea fog | 45 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes sea fog |
| RB001-TDW-0177 | high | Old City | clear | 45 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City clear |
| RB001-TDW-0178 | high | Old City | humid haze | 45 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City humid haze |
| RB001-TDW-0179 | high | Old City | drizzle | 45 fps | 600 | 14 | yes | same gameplay visibility | north-star check: Old City drizzle |
| RB001-TDW-0180 | high | Old City | steady rain | 45 fps | 2400 | 14 | yes | same gameplay visibility | north-star check: Old City steady rain |
| RB001-TDW-0181 | high | Old City | heavy rain | 45 fps | 8000 | 14 | yes | same gameplay visibility | north-star check: Old City heavy rain |
| RB001-TDW-0182 | high | Old City | monsoon storm | 45 fps | 8000 | 14 | yes | same gameplay visibility | north-star check: Old City monsoon storm |
| RB001-TDW-0183 | high | Old City | after rain | 45 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City after rain |
| RB001-TDW-0184 | high | Old City | sea fog | 45 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City sea fog |
| RB001-TDW-0185 | high | Fort | clear | 45 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort clear |
| RB001-TDW-0186 | high | Fort | humid haze | 45 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort humid haze |
| RB001-TDW-0187 | high | Fort | drizzle | 45 fps | 600 | 4 | yes | same gameplay visibility | north-star check: Fort drizzle |
| RB001-TDW-0188 | high | Fort | steady rain | 45 fps | 2400 | 4 | yes | same gameplay visibility | north-star check: Fort steady rain |
| RB001-TDW-0189 | high | Fort | heavy rain | 45 fps | 8000 | 4 | yes | same gameplay visibility | north-star check: Fort heavy rain |
| RB001-TDW-0190 | high | Fort | monsoon storm | 45 fps | 8000 | 4 | yes | same gameplay visibility | north-star check: Fort monsoon storm |
| RB001-TDW-0191 | high | Fort | after rain | 45 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort after rain |
| RB001-TDW-0192 | high | Fort | sea fog | 45 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort sea fog |
| RB001-TDW-0193 | high | Glass Towers | clear | 45 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers clear |
| RB001-TDW-0194 | high | Glass Towers | humid haze | 45 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers humid haze |
| RB001-TDW-0195 | high | Glass Towers | drizzle | 45 fps | 600 | 7 | yes | same gameplay visibility | north-star check: Glass Towers drizzle |
| RB001-TDW-0196 | high | Glass Towers | steady rain | 45 fps | 2400 | 7 | yes | same gameplay visibility | north-star check: Glass Towers steady rain |
| RB001-TDW-0197 | high | Glass Towers | heavy rain | 45 fps | 8000 | 7 | yes | same gameplay visibility | north-star check: Glass Towers heavy rain |
| RB001-TDW-0198 | high | Glass Towers | monsoon storm | 45 fps | 8000 | 7 | yes | same gameplay visibility | north-star check: Glass Towers monsoon storm |
| RB001-TDW-0199 | high | Glass Towers | after rain | 45 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers after rain |
| RB001-TDW-0200 | high | Glass Towers | sea fog | 45 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers sea fog |
| RB001-TDW-0201 | high | Fish Market | clear | 45 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market clear |
| RB001-TDW-0202 | high | Fish Market | humid haze | 45 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market humid haze |
| RB001-TDW-0203 | high | Fish Market | drizzle | 45 fps | 600 | 20 | yes | same gameplay visibility | north-star check: Fish Market drizzle |
| RB001-TDW-0204 | high | Fish Market | steady rain | 45 fps | 2400 | 20 | yes | same gameplay visibility | north-star check: Fish Market steady rain |
| RB001-TDW-0205 | high | Fish Market | heavy rain | 45 fps | 8000 | 20 | yes | same gameplay visibility | north-star check: Fish Market heavy rain |
| RB001-TDW-0206 | high | Fish Market | monsoon storm | 45 fps | 8000 | 20 | yes | same gameplay visibility | north-star check: Fish Market monsoon storm |
| RB001-TDW-0207 | high | Fish Market | after rain | 45 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market after rain |
| RB001-TDW-0208 | high | Fish Market | sea fog | 45 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market sea fog |
| RB001-TDW-0209 | high | Rail Yard | clear | 45 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard clear |
| RB001-TDW-0210 | high | Rail Yard | humid haze | 45 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard humid haze |
| RB001-TDW-0211 | high | Rail Yard | drizzle | 45 fps | 600 | 5 | yes | same gameplay visibility | north-star check: Rail Yard drizzle |
| RB001-TDW-0212 | high | Rail Yard | steady rain | 45 fps | 2400 | 5 | yes | same gameplay visibility | north-star check: Rail Yard steady rain |
| RB001-TDW-0213 | high | Rail Yard | heavy rain | 45 fps | 8000 | 5 | yes | same gameplay visibility | north-star check: Rail Yard heavy rain |
| RB001-TDW-0214 | high | Rail Yard | monsoon storm | 45 fps | 8000 | 5 | yes | same gameplay visibility | north-star check: Rail Yard monsoon storm |
| RB001-TDW-0215 | high | Rail Yard | after rain | 45 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard after rain |
| RB001-TDW-0216 | high | Rail Yard | sea fog | 45 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard sea fog |
| RB001-TDW-0217 | high | Sea Face | clear | 45 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face clear |
| RB001-TDW-0218 | high | Sea Face | humid haze | 45 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face humid haze |
| RB001-TDW-0219 | high | Sea Face | drizzle | 45 fps | 600 | 8 | yes | same gameplay visibility | north-star check: Sea Face drizzle |
| RB001-TDW-0220 | high | Sea Face | steady rain | 45 fps | 2400 | 8 | yes | same gameplay visibility | north-star check: Sea Face steady rain |
| RB001-TDW-0221 | high | Sea Face | heavy rain | 45 fps | 8000 | 8 | yes | same gameplay visibility | north-star check: Sea Face heavy rain |
| RB001-TDW-0222 | high | Sea Face | monsoon storm | 45 fps | 8000 | 8 | yes | same gameplay visibility | north-star check: Sea Face monsoon storm |
| RB001-TDW-0223 | high | Sea Face | after rain | 45 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face after rain |
| RB001-TDW-0224 | high | Sea Face | sea fog | 45 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face sea fog |
| RB001-TDW-0225 | high | Tunnels | clear | 45 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels clear |
| RB001-TDW-0226 | high | Tunnels | humid haze | 45 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels humid haze |
| RB001-TDW-0227 | high | Tunnels | drizzle | 45 fps | 600 | 6 | yes | same gameplay visibility | north-star check: Tunnels drizzle |
| RB001-TDW-0228 | high | Tunnels | steady rain | 45 fps | 2400 | 6 | yes | same gameplay visibility | north-star check: Tunnels steady rain |
| RB001-TDW-0229 | high | Tunnels | heavy rain | 45 fps | 8000 | 6 | yes | same gameplay visibility | north-star check: Tunnels heavy rain |
| RB001-TDW-0230 | high | Tunnels | monsoon storm | 45 fps | 8000 | 6 | yes | same gameplay visibility | north-star check: Tunnels monsoon storm |
| RB001-TDW-0231 | high | Tunnels | after rain | 45 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels after rain |
| RB001-TDW-0232 | high | Tunnels | sea fog | 45 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels sea fog |
| RB001-TDW-0233 | high | Hills | clear | 45 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills clear |
| RB001-TDW-0234 | high | Hills | humid haze | 45 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills humid haze |
| RB001-TDW-0235 | high | Hills | drizzle | 45 fps | 600 | 5 | yes | same gameplay visibility | north-star check: Hills drizzle |
| RB001-TDW-0236 | high | Hills | steady rain | 45 fps | 2400 | 5 | yes | same gameplay visibility | north-star check: Hills steady rain |
| RB001-TDW-0237 | high | Hills | heavy rain | 45 fps | 8000 | 5 | yes | same gameplay visibility | north-star check: Hills heavy rain |
| RB001-TDW-0238 | high | Hills | monsoon storm | 45 fps | 8000 | 5 | yes | same gameplay visibility | north-star check: Hills monsoon storm |
| RB001-TDW-0239 | high | Hills | after rain | 45 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills after rain |
| RB001-TDW-0240 | high | Hills | sea fog | 45 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills sea fog |
| RB001-TDW-0241 | ultra | Docks | clear | 60 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks clear |
| RB001-TDW-0242 | ultra | Docks | humid haze | 60 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks humid haze |
| RB001-TDW-0243 | ultra | Docks | drizzle | 60 fps | 1200 | 6 | yes | same gameplay visibility | north-star check: Docks drizzle |
| RB001-TDW-0244 | ultra | Docks | steady rain | 60 fps | 4800 | 6 | yes | same gameplay visibility | north-star check: Docks steady rain |
| RB001-TDW-0245 | ultra | Docks | heavy rain | 60 fps | 16000 | 6 | yes | same gameplay visibility | north-star check: Docks heavy rain |
| RB001-TDW-0246 | ultra | Docks | monsoon storm | 60 fps | 16000 | 6 | yes | same gameplay visibility | north-star check: Docks monsoon storm |
| RB001-TDW-0247 | ultra | Docks | after rain | 60 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks after rain |
| RB001-TDW-0248 | ultra | Docks | sea fog | 60 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Docks sea fog |
| RB001-TDW-0249 | ultra | Chawl Lanes | clear | 60 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes clear |
| RB001-TDW-0250 | ultra | Chawl Lanes | humid haze | 60 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes humid haze |
| RB001-TDW-0251 | ultra | Chawl Lanes | drizzle | 60 fps | 1200 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes drizzle |
| RB001-TDW-0252 | ultra | Chawl Lanes | steady rain | 60 fps | 4800 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes steady rain |
| RB001-TDW-0253 | ultra | Chawl Lanes | heavy rain | 60 fps | 16000 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes heavy rain |
| RB001-TDW-0254 | ultra | Chawl Lanes | monsoon storm | 60 fps | 16000 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes monsoon storm |
| RB001-TDW-0255 | ultra | Chawl Lanes | after rain | 60 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes after rain |
| RB001-TDW-0256 | ultra | Chawl Lanes | sea fog | 60 fps | 0 | 18 | yes | same gameplay visibility | north-star check: Chawl Lanes sea fog |
| RB001-TDW-0257 | ultra | Old City | clear | 60 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City clear |
| RB001-TDW-0258 | ultra | Old City | humid haze | 60 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City humid haze |
| RB001-TDW-0259 | ultra | Old City | drizzle | 60 fps | 1200 | 14 | yes | same gameplay visibility | north-star check: Old City drizzle |
| RB001-TDW-0260 | ultra | Old City | steady rain | 60 fps | 4800 | 14 | yes | same gameplay visibility | north-star check: Old City steady rain |
| RB001-TDW-0261 | ultra | Old City | heavy rain | 60 fps | 16000 | 14 | yes | same gameplay visibility | north-star check: Old City heavy rain |
| RB001-TDW-0262 | ultra | Old City | monsoon storm | 60 fps | 16000 | 14 | yes | same gameplay visibility | north-star check: Old City monsoon storm |
| RB001-TDW-0263 | ultra | Old City | after rain | 60 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City after rain |
| RB001-TDW-0264 | ultra | Old City | sea fog | 60 fps | 0 | 14 | yes | same gameplay visibility | north-star check: Old City sea fog |
| RB001-TDW-0265 | ultra | Fort | clear | 60 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort clear |
| RB001-TDW-0266 | ultra | Fort | humid haze | 60 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort humid haze |
| RB001-TDW-0267 | ultra | Fort | drizzle | 60 fps | 1200 | 4 | yes | same gameplay visibility | north-star check: Fort drizzle |
| RB001-TDW-0268 | ultra | Fort | steady rain | 60 fps | 4800 | 4 | yes | same gameplay visibility | north-star check: Fort steady rain |
| RB001-TDW-0269 | ultra | Fort | heavy rain | 60 fps | 16000 | 4 | yes | same gameplay visibility | north-star check: Fort heavy rain |
| RB001-TDW-0270 | ultra | Fort | monsoon storm | 60 fps | 16000 | 4 | yes | same gameplay visibility | north-star check: Fort monsoon storm |
| RB001-TDW-0271 | ultra | Fort | after rain | 60 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort after rain |
| RB001-TDW-0272 | ultra | Fort | sea fog | 60 fps | 0 | 4 | yes | same gameplay visibility | north-star check: Fort sea fog |
| RB001-TDW-0273 | ultra | Glass Towers | clear | 60 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers clear |
| RB001-TDW-0274 | ultra | Glass Towers | humid haze | 60 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers humid haze |
| RB001-TDW-0275 | ultra | Glass Towers | drizzle | 60 fps | 1200 | 7 | yes | same gameplay visibility | north-star check: Glass Towers drizzle |
| RB001-TDW-0276 | ultra | Glass Towers | steady rain | 60 fps | 4800 | 7 | yes | same gameplay visibility | north-star check: Glass Towers steady rain |
| RB001-TDW-0277 | ultra | Glass Towers | heavy rain | 60 fps | 16000 | 7 | yes | same gameplay visibility | north-star check: Glass Towers heavy rain |
| RB001-TDW-0278 | ultra | Glass Towers | monsoon storm | 60 fps | 16000 | 7 | yes | same gameplay visibility | north-star check: Glass Towers monsoon storm |
| RB001-TDW-0279 | ultra | Glass Towers | after rain | 60 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers after rain |
| RB001-TDW-0280 | ultra | Glass Towers | sea fog | 60 fps | 0 | 7 | yes | same gameplay visibility | north-star check: Glass Towers sea fog |
| RB001-TDW-0281 | ultra | Fish Market | clear | 60 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market clear |
| RB001-TDW-0282 | ultra | Fish Market | humid haze | 60 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market humid haze |
| RB001-TDW-0283 | ultra | Fish Market | drizzle | 60 fps | 1200 | 20 | yes | same gameplay visibility | north-star check: Fish Market drizzle |
| RB001-TDW-0284 | ultra | Fish Market | steady rain | 60 fps | 4800 | 20 | yes | same gameplay visibility | north-star check: Fish Market steady rain |
| RB001-TDW-0285 | ultra | Fish Market | heavy rain | 60 fps | 16000 | 20 | yes | same gameplay visibility | north-star check: Fish Market heavy rain |
| RB001-TDW-0286 | ultra | Fish Market | monsoon storm | 60 fps | 16000 | 20 | yes | same gameplay visibility | north-star check: Fish Market monsoon storm |
| RB001-TDW-0287 | ultra | Fish Market | after rain | 60 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market after rain |
| RB001-TDW-0288 | ultra | Fish Market | sea fog | 60 fps | 0 | 20 | yes | same gameplay visibility | north-star check: Fish Market sea fog |
| RB001-TDW-0289 | ultra | Rail Yard | clear | 60 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard clear |
| RB001-TDW-0290 | ultra | Rail Yard | humid haze | 60 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard humid haze |
| RB001-TDW-0291 | ultra | Rail Yard | drizzle | 60 fps | 1200 | 5 | yes | same gameplay visibility | north-star check: Rail Yard drizzle |
| RB001-TDW-0292 | ultra | Rail Yard | steady rain | 60 fps | 4800 | 5 | yes | same gameplay visibility | north-star check: Rail Yard steady rain |
| RB001-TDW-0293 | ultra | Rail Yard | heavy rain | 60 fps | 16000 | 5 | yes | same gameplay visibility | north-star check: Rail Yard heavy rain |
| RB001-TDW-0294 | ultra | Rail Yard | monsoon storm | 60 fps | 16000 | 5 | yes | same gameplay visibility | north-star check: Rail Yard monsoon storm |
| RB001-TDW-0295 | ultra | Rail Yard | after rain | 60 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard after rain |
| RB001-TDW-0296 | ultra | Rail Yard | sea fog | 60 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Rail Yard sea fog |
| RB001-TDW-0297 | ultra | Sea Face | clear | 60 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face clear |
| RB001-TDW-0298 | ultra | Sea Face | humid haze | 60 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face humid haze |
| RB001-TDW-0299 | ultra | Sea Face | drizzle | 60 fps | 1200 | 8 | yes | same gameplay visibility | north-star check: Sea Face drizzle |
| RB001-TDW-0300 | ultra | Sea Face | steady rain | 60 fps | 4800 | 8 | yes | same gameplay visibility | north-star check: Sea Face steady rain |
| RB001-TDW-0301 | ultra | Sea Face | heavy rain | 60 fps | 16000 | 8 | yes | same gameplay visibility | north-star check: Sea Face heavy rain |
| RB001-TDW-0302 | ultra | Sea Face | monsoon storm | 60 fps | 16000 | 8 | yes | same gameplay visibility | north-star check: Sea Face monsoon storm |
| RB001-TDW-0303 | ultra | Sea Face | after rain | 60 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face after rain |
| RB001-TDW-0304 | ultra | Sea Face | sea fog | 60 fps | 0 | 8 | yes | same gameplay visibility | north-star check: Sea Face sea fog |
| RB001-TDW-0305 | ultra | Tunnels | clear | 60 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels clear |
| RB001-TDW-0306 | ultra | Tunnels | humid haze | 60 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels humid haze |
| RB001-TDW-0307 | ultra | Tunnels | drizzle | 60 fps | 1200 | 6 | yes | same gameplay visibility | north-star check: Tunnels drizzle |
| RB001-TDW-0308 | ultra | Tunnels | steady rain | 60 fps | 4800 | 6 | yes | same gameplay visibility | north-star check: Tunnels steady rain |
| RB001-TDW-0309 | ultra | Tunnels | heavy rain | 60 fps | 16000 | 6 | yes | same gameplay visibility | north-star check: Tunnels heavy rain |
| RB001-TDW-0310 | ultra | Tunnels | monsoon storm | 60 fps | 16000 | 6 | yes | same gameplay visibility | north-star check: Tunnels monsoon storm |
| RB001-TDW-0311 | ultra | Tunnels | after rain | 60 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels after rain |
| RB001-TDW-0312 | ultra | Tunnels | sea fog | 60 fps | 0 | 6 | yes | same gameplay visibility | north-star check: Tunnels sea fog |
| RB001-TDW-0313 | ultra | Hills | clear | 60 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills clear |
| RB001-TDW-0314 | ultra | Hills | humid haze | 60 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills humid haze |
| RB001-TDW-0315 | ultra | Hills | drizzle | 60 fps | 1200 | 5 | yes | same gameplay visibility | north-star check: Hills drizzle |
| RB001-TDW-0316 | ultra | Hills | steady rain | 60 fps | 4800 | 5 | yes | same gameplay visibility | north-star check: Hills steady rain |
| RB001-TDW-0317 | ultra | Hills | heavy rain | 60 fps | 16000 | 5 | yes | same gameplay visibility | north-star check: Hills heavy rain |
| RB001-TDW-0318 | ultra | Hills | monsoon storm | 60 fps | 16000 | 5 | yes | same gameplay visibility | north-star check: Hills monsoon storm |
| RB001-TDW-0319 | ultra | Hills | after rain | 60 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills after rain |
| RB001-TDW-0320 | ultra | Hills | sea fog | 60 fps | 0 | 5 | yes | same gameplay visibility | north-star check: Hills sea fog |

## A2. City time × weather × tier

How the topic changes through the night (D-83) and the weather.

| Test ID | Time | Phase | Weather | Tier | Sky lux | Windows lit | Wetness | Frame budget | Look |
|---|---|---|---|---|---|---|---|---|---|
| RB001-TWT-0001 | 20:00 | wake-up | clear | low | 3.0 | 85% | 0.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0002 | 20:00 | wake-up | clear | medium | 3.0 | 85% | 0.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0003 | 20:00 | wake-up | clear | high | 3.0 | 85% | 0.0 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0004 | 20:00 | wake-up | clear | ultra | 3.0 | 85% | 0.0 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0005 | 20:00 | wake-up | humid haze | low | 3.0 | 85% | 0.15 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0006 | 20:00 | wake-up | humid haze | medium | 3.0 | 85% | 0.15 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0007 | 20:00 | wake-up | humid haze | high | 3.0 | 85% | 0.15 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0008 | 20:00 | wake-up | humid haze | ultra | 3.0 | 85% | 0.15 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0009 | 20:00 | wake-up | drizzle | low | 3.0 | 85% | 0.45 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0010 | 20:00 | wake-up | drizzle | medium | 3.0 | 85% | 0.45 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0011 | 20:00 | wake-up | drizzle | high | 3.0 | 85% | 0.45 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0012 | 20:00 | wake-up | drizzle | ultra | 3.0 | 85% | 0.45 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0013 | 20:00 | wake-up | steady rain | low | 3.0 | 85% | 0.8 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0014 | 20:00 | wake-up | steady rain | medium | 3.0 | 85% | 0.8 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0015 | 20:00 | wake-up | steady rain | high | 3.0 | 85% | 0.8 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0016 | 20:00 | wake-up | steady rain | ultra | 3.0 | 85% | 0.8 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0017 | 20:00 | wake-up | heavy rain | low | 3.0 | 85% | 1.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0018 | 20:00 | wake-up | heavy rain | medium | 3.0 | 85% | 1.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0019 | 20:00 | wake-up | heavy rain | high | 3.0 | 85% | 1.0 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0020 | 20:00 | wake-up | heavy rain | ultra | 3.0 | 85% | 1.0 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0021 | 20:00 | wake-up | monsoon storm | low | 3.0 | 85% | 1.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0022 | 20:00 | wake-up | monsoon storm | medium | 3.0 | 85% | 1.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0023 | 20:00 | wake-up | monsoon storm | high | 3.0 | 85% | 1.0 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0024 | 20:00 | wake-up | monsoon storm | ultra | 3.0 | 85% | 1.0 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0025 | 20:00 | wake-up | after rain | low | 3.0 | 85% | 0.7 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0026 | 20:00 | wake-up | after rain | medium | 3.0 | 85% | 0.7 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0027 | 20:00 | wake-up | after rain | high | 3.0 | 85% | 0.7 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0028 | 20:00 | wake-up | after rain | ultra | 3.0 | 85% | 0.7 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0029 | 20:00 | wake-up | sea fog | low | 3.0 | 85% | 0.3 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0030 | 20:00 | wake-up | sea fog | medium | 3.0 | 85% | 0.3 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0031 | 20:00 | wake-up | sea fog | high | 3.0 | 85% | 0.3 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0032 | 20:00 | wake-up | sea fog | ultra | 3.0 | 85% | 0.3 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0033 | 21:00 | working night | clear | low | 0.5 | 80% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0034 | 21:00 | working night | clear | medium | 0.5 | 80% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0035 | 21:00 | working night | clear | high | 0.5 | 80% | 0.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0036 | 21:00 | working night | clear | ultra | 0.5 | 80% | 0.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0037 | 21:00 | working night | humid haze | low | 0.5 | 80% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0038 | 21:00 | working night | humid haze | medium | 0.5 | 80% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0039 | 21:00 | working night | humid haze | high | 0.5 | 80% | 0.15 | 22.2 ms | night-first look holds |
| RB001-TWT-0040 | 21:00 | working night | humid haze | ultra | 0.5 | 80% | 0.15 | 16.6 ms | night-first look holds |
| RB001-TWT-0041 | 21:00 | working night | drizzle | low | 0.5 | 80% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0042 | 21:00 | working night | drizzle | medium | 0.5 | 80% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0043 | 21:00 | working night | drizzle | high | 0.5 | 80% | 0.45 | 22.2 ms | night-first look holds |
| RB001-TWT-0044 | 21:00 | working night | drizzle | ultra | 0.5 | 80% | 0.45 | 16.6 ms | night-first look holds |
| RB001-TWT-0045 | 21:00 | working night | steady rain | low | 0.5 | 80% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0046 | 21:00 | working night | steady rain | medium | 0.5 | 80% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0047 | 21:00 | working night | steady rain | high | 0.5 | 80% | 0.8 | 22.2 ms | night-first look holds |
| RB001-TWT-0048 | 21:00 | working night | steady rain | ultra | 0.5 | 80% | 0.8 | 16.6 ms | night-first look holds |
| RB001-TWT-0049 | 21:00 | working night | heavy rain | low | 0.5 | 80% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0050 | 21:00 | working night | heavy rain | medium | 0.5 | 80% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0051 | 21:00 | working night | heavy rain | high | 0.5 | 80% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0052 | 21:00 | working night | heavy rain | ultra | 0.5 | 80% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0053 | 21:00 | working night | monsoon storm | low | 0.5 | 80% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0054 | 21:00 | working night | monsoon storm | medium | 0.5 | 80% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0055 | 21:00 | working night | monsoon storm | high | 0.5 | 80% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0056 | 21:00 | working night | monsoon storm | ultra | 0.5 | 80% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0057 | 21:00 | working night | after rain | low | 0.5 | 80% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0058 | 21:00 | working night | after rain | medium | 0.5 | 80% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0059 | 21:00 | working night | after rain | high | 0.5 | 80% | 0.7 | 22.2 ms | night-first look holds |
| RB001-TWT-0060 | 21:00 | working night | after rain | ultra | 0.5 | 80% | 0.7 | 16.6 ms | night-first look holds |
| RB001-TWT-0061 | 21:00 | working night | sea fog | low | 0.5 | 80% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0062 | 21:00 | working night | sea fog | medium | 0.5 | 80% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0063 | 21:00 | working night | sea fog | high | 0.5 | 80% | 0.3 | 22.2 ms | night-first look holds |
| RB001-TWT-0064 | 21:00 | working night | sea fog | ultra | 0.5 | 80% | 0.3 | 16.6 ms | night-first look holds |
| RB001-TWT-0065 | 22:00 | working night | clear | low | 0.3 | 70% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0066 | 22:00 | working night | clear | medium | 0.3 | 70% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0067 | 22:00 | working night | clear | high | 0.3 | 70% | 0.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0068 | 22:00 | working night | clear | ultra | 0.3 | 70% | 0.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0069 | 22:00 | working night | humid haze | low | 0.3 | 70% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0070 | 22:00 | working night | humid haze | medium | 0.3 | 70% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0071 | 22:00 | working night | humid haze | high | 0.3 | 70% | 0.15 | 22.2 ms | night-first look holds |
| RB001-TWT-0072 | 22:00 | working night | humid haze | ultra | 0.3 | 70% | 0.15 | 16.6 ms | night-first look holds |
| RB001-TWT-0073 | 22:00 | working night | drizzle | low | 0.3 | 70% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0074 | 22:00 | working night | drizzle | medium | 0.3 | 70% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0075 | 22:00 | working night | drizzle | high | 0.3 | 70% | 0.45 | 22.2 ms | night-first look holds |
| RB001-TWT-0076 | 22:00 | working night | drizzle | ultra | 0.3 | 70% | 0.45 | 16.6 ms | night-first look holds |
| RB001-TWT-0077 | 22:00 | working night | steady rain | low | 0.3 | 70% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0078 | 22:00 | working night | steady rain | medium | 0.3 | 70% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0079 | 22:00 | working night | steady rain | high | 0.3 | 70% | 0.8 | 22.2 ms | night-first look holds |
| RB001-TWT-0080 | 22:00 | working night | steady rain | ultra | 0.3 | 70% | 0.8 | 16.6 ms | night-first look holds |
| RB001-TWT-0081 | 22:00 | working night | heavy rain | low | 0.3 | 70% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0082 | 22:00 | working night | heavy rain | medium | 0.3 | 70% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0083 | 22:00 | working night | heavy rain | high | 0.3 | 70% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0084 | 22:00 | working night | heavy rain | ultra | 0.3 | 70% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0085 | 22:00 | working night | monsoon storm | low | 0.3 | 70% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0086 | 22:00 | working night | monsoon storm | medium | 0.3 | 70% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0087 | 22:00 | working night | monsoon storm | high | 0.3 | 70% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0088 | 22:00 | working night | monsoon storm | ultra | 0.3 | 70% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0089 | 22:00 | working night | after rain | low | 0.3 | 70% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0090 | 22:00 | working night | after rain | medium | 0.3 | 70% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0091 | 22:00 | working night | after rain | high | 0.3 | 70% | 0.7 | 22.2 ms | night-first look holds |
| RB001-TWT-0092 | 22:00 | working night | after rain | ultra | 0.3 | 70% | 0.7 | 16.6 ms | night-first look holds |
| RB001-TWT-0093 | 22:00 | working night | sea fog | low | 0.3 | 70% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0094 | 22:00 | working night | sea fog | medium | 0.3 | 70% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0095 | 22:00 | working night | sea fog | high | 0.3 | 70% | 0.3 | 22.2 ms | night-first look holds |
| RB001-TWT-0096 | 22:00 | working night | sea fog | ultra | 0.3 | 70% | 0.3 | 16.6 ms | night-first look holds |
| RB001-TWT-0097 | 23:00 | working night | clear | low | 0.2 | 55% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0098 | 23:00 | working night | clear | medium | 0.2 | 55% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0099 | 23:00 | working night | clear | high | 0.2 | 55% | 0.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0100 | 23:00 | working night | clear | ultra | 0.2 | 55% | 0.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0101 | 23:00 | working night | humid haze | low | 0.2 | 55% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0102 | 23:00 | working night | humid haze | medium | 0.2 | 55% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0103 | 23:00 | working night | humid haze | high | 0.2 | 55% | 0.15 | 22.2 ms | night-first look holds |
| RB001-TWT-0104 | 23:00 | working night | humid haze | ultra | 0.2 | 55% | 0.15 | 16.6 ms | night-first look holds |
| RB001-TWT-0105 | 23:00 | working night | drizzle | low | 0.2 | 55% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0106 | 23:00 | working night | drizzle | medium | 0.2 | 55% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0107 | 23:00 | working night | drizzle | high | 0.2 | 55% | 0.45 | 22.2 ms | night-first look holds |
| RB001-TWT-0108 | 23:00 | working night | drizzle | ultra | 0.2 | 55% | 0.45 | 16.6 ms | night-first look holds |
| RB001-TWT-0109 | 23:00 | working night | steady rain | low | 0.2 | 55% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0110 | 23:00 | working night | steady rain | medium | 0.2 | 55% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0111 | 23:00 | working night | steady rain | high | 0.2 | 55% | 0.8 | 22.2 ms | night-first look holds |
| RB001-TWT-0112 | 23:00 | working night | steady rain | ultra | 0.2 | 55% | 0.8 | 16.6 ms | night-first look holds |
| RB001-TWT-0113 | 23:00 | working night | heavy rain | low | 0.2 | 55% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0114 | 23:00 | working night | heavy rain | medium | 0.2 | 55% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0115 | 23:00 | working night | heavy rain | high | 0.2 | 55% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0116 | 23:00 | working night | heavy rain | ultra | 0.2 | 55% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0117 | 23:00 | working night | monsoon storm | low | 0.2 | 55% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0118 | 23:00 | working night | monsoon storm | medium | 0.2 | 55% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0119 | 23:00 | working night | monsoon storm | high | 0.2 | 55% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0120 | 23:00 | working night | monsoon storm | ultra | 0.2 | 55% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0121 | 23:00 | working night | after rain | low | 0.2 | 55% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0122 | 23:00 | working night | after rain | medium | 0.2 | 55% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0123 | 23:00 | working night | after rain | high | 0.2 | 55% | 0.7 | 22.2 ms | night-first look holds |
| RB001-TWT-0124 | 23:00 | working night | after rain | ultra | 0.2 | 55% | 0.7 | 16.6 ms | night-first look holds |
| RB001-TWT-0125 | 23:00 | working night | sea fog | low | 0.2 | 55% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0126 | 23:00 | working night | sea fog | medium | 0.2 | 55% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0127 | 23:00 | working night | sea fog | high | 0.2 | 55% | 0.3 | 22.2 ms | night-first look holds |
| RB001-TWT-0128 | 23:00 | working night | sea fog | ultra | 0.2 | 55% | 0.3 | 16.6 ms | night-first look holds |
| RB001-TWT-0129 | 00:00 | midnight event | clear | low | 0.15 | 45% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0130 | 00:00 | midnight event | clear | medium | 0.15 | 45% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0131 | 00:00 | midnight event | clear | high | 0.15 | 45% | 0.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0132 | 00:00 | midnight event | clear | ultra | 0.15 | 45% | 0.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0133 | 00:00 | midnight event | humid haze | low | 0.15 | 45% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0134 | 00:00 | midnight event | humid haze | medium | 0.15 | 45% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0135 | 00:00 | midnight event | humid haze | high | 0.15 | 45% | 0.15 | 22.2 ms | night-first look holds |
| RB001-TWT-0136 | 00:00 | midnight event | humid haze | ultra | 0.15 | 45% | 0.15 | 16.6 ms | night-first look holds |
| RB001-TWT-0137 | 00:00 | midnight event | drizzle | low | 0.15 | 45% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0138 | 00:00 | midnight event | drizzle | medium | 0.15 | 45% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0139 | 00:00 | midnight event | drizzle | high | 0.15 | 45% | 0.45 | 22.2 ms | night-first look holds |
| RB001-TWT-0140 | 00:00 | midnight event | drizzle | ultra | 0.15 | 45% | 0.45 | 16.6 ms | night-first look holds |
| RB001-TWT-0141 | 00:00 | midnight event | steady rain | low | 0.15 | 45% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0142 | 00:00 | midnight event | steady rain | medium | 0.15 | 45% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0143 | 00:00 | midnight event | steady rain | high | 0.15 | 45% | 0.8 | 22.2 ms | night-first look holds |
| RB001-TWT-0144 | 00:00 | midnight event | steady rain | ultra | 0.15 | 45% | 0.8 | 16.6 ms | night-first look holds |
| RB001-TWT-0145 | 00:00 | midnight event | heavy rain | low | 0.15 | 45% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0146 | 00:00 | midnight event | heavy rain | medium | 0.15 | 45% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0147 | 00:00 | midnight event | heavy rain | high | 0.15 | 45% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0148 | 00:00 | midnight event | heavy rain | ultra | 0.15 | 45% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0149 | 00:00 | midnight event | monsoon storm | low | 0.15 | 45% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0150 | 00:00 | midnight event | monsoon storm | medium | 0.15 | 45% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0151 | 00:00 | midnight event | monsoon storm | high | 0.15 | 45% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0152 | 00:00 | midnight event | monsoon storm | ultra | 0.15 | 45% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0153 | 00:00 | midnight event | after rain | low | 0.15 | 45% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0154 | 00:00 | midnight event | after rain | medium | 0.15 | 45% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0155 | 00:00 | midnight event | after rain | high | 0.15 | 45% | 0.7 | 22.2 ms | night-first look holds |
| RB001-TWT-0156 | 00:00 | midnight event | after rain | ultra | 0.15 | 45% | 0.7 | 16.6 ms | night-first look holds |
| RB001-TWT-0157 | 00:00 | midnight event | sea fog | low | 0.15 | 45% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0158 | 00:00 | midnight event | sea fog | medium | 0.15 | 45% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0159 | 00:00 | midnight event | sea fog | high | 0.15 | 45% | 0.3 | 22.2 ms | night-first look holds |
| RB001-TWT-0160 | 00:00 | midnight event | sea fog | ultra | 0.15 | 45% | 0.3 | 16.6 ms | night-first look holds |
| RB001-TWT-0161 | 01:00 | peak hours | clear | low | 0.12 | 35% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0162 | 01:00 | peak hours | clear | medium | 0.12 | 35% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0163 | 01:00 | peak hours | clear | high | 0.12 | 35% | 0.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0164 | 01:00 | peak hours | clear | ultra | 0.12 | 35% | 0.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0165 | 01:00 | peak hours | humid haze | low | 0.12 | 35% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0166 | 01:00 | peak hours | humid haze | medium | 0.12 | 35% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0167 | 01:00 | peak hours | humid haze | high | 0.12 | 35% | 0.15 | 22.2 ms | night-first look holds |
| RB001-TWT-0168 | 01:00 | peak hours | humid haze | ultra | 0.12 | 35% | 0.15 | 16.6 ms | night-first look holds |
| RB001-TWT-0169 | 01:00 | peak hours | drizzle | low | 0.12 | 35% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0170 | 01:00 | peak hours | drizzle | medium | 0.12 | 35% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0171 | 01:00 | peak hours | drizzle | high | 0.12 | 35% | 0.45 | 22.2 ms | night-first look holds |
| RB001-TWT-0172 | 01:00 | peak hours | drizzle | ultra | 0.12 | 35% | 0.45 | 16.6 ms | night-first look holds |
| RB001-TWT-0173 | 01:00 | peak hours | steady rain | low | 0.12 | 35% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0174 | 01:00 | peak hours | steady rain | medium | 0.12 | 35% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0175 | 01:00 | peak hours | steady rain | high | 0.12 | 35% | 0.8 | 22.2 ms | night-first look holds |
| RB001-TWT-0176 | 01:00 | peak hours | steady rain | ultra | 0.12 | 35% | 0.8 | 16.6 ms | night-first look holds |
| RB001-TWT-0177 | 01:00 | peak hours | heavy rain | low | 0.12 | 35% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0178 | 01:00 | peak hours | heavy rain | medium | 0.12 | 35% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0179 | 01:00 | peak hours | heavy rain | high | 0.12 | 35% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0180 | 01:00 | peak hours | heavy rain | ultra | 0.12 | 35% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0181 | 01:00 | peak hours | monsoon storm | low | 0.12 | 35% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0182 | 01:00 | peak hours | monsoon storm | medium | 0.12 | 35% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0183 | 01:00 | peak hours | monsoon storm | high | 0.12 | 35% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0184 | 01:00 | peak hours | monsoon storm | ultra | 0.12 | 35% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0185 | 01:00 | peak hours | after rain | low | 0.12 | 35% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0186 | 01:00 | peak hours | after rain | medium | 0.12 | 35% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0187 | 01:00 | peak hours | after rain | high | 0.12 | 35% | 0.7 | 22.2 ms | night-first look holds |
| RB001-TWT-0188 | 01:00 | peak hours | after rain | ultra | 0.12 | 35% | 0.7 | 16.6 ms | night-first look holds |
| RB001-TWT-0189 | 01:00 | peak hours | sea fog | low | 0.12 | 35% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0190 | 01:00 | peak hours | sea fog | medium | 0.12 | 35% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0191 | 01:00 | peak hours | sea fog | high | 0.12 | 35% | 0.3 | 22.2 ms | night-first look holds |
| RB001-TWT-0192 | 01:00 | peak hours | sea fog | ultra | 0.12 | 35% | 0.3 | 16.6 ms | night-first look holds |
| RB001-TWT-0193 | 02:00 | peak hours | clear | low | 0.1 | 25% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0194 | 02:00 | peak hours | clear | medium | 0.1 | 25% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0195 | 02:00 | peak hours | clear | high | 0.1 | 25% | 0.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0196 | 02:00 | peak hours | clear | ultra | 0.1 | 25% | 0.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0197 | 02:00 | peak hours | humid haze | low | 0.1 | 25% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0198 | 02:00 | peak hours | humid haze | medium | 0.1 | 25% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0199 | 02:00 | peak hours | humid haze | high | 0.1 | 25% | 0.15 | 22.2 ms | night-first look holds |
| RB001-TWT-0200 | 02:00 | peak hours | humid haze | ultra | 0.1 | 25% | 0.15 | 16.6 ms | night-first look holds |
| RB001-TWT-0201 | 02:00 | peak hours | drizzle | low | 0.1 | 25% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0202 | 02:00 | peak hours | drizzle | medium | 0.1 | 25% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0203 | 02:00 | peak hours | drizzle | high | 0.1 | 25% | 0.45 | 22.2 ms | night-first look holds |
| RB001-TWT-0204 | 02:00 | peak hours | drizzle | ultra | 0.1 | 25% | 0.45 | 16.6 ms | night-first look holds |
| RB001-TWT-0205 | 02:00 | peak hours | steady rain | low | 0.1 | 25% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0206 | 02:00 | peak hours | steady rain | medium | 0.1 | 25% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0207 | 02:00 | peak hours | steady rain | high | 0.1 | 25% | 0.8 | 22.2 ms | night-first look holds |
| RB001-TWT-0208 | 02:00 | peak hours | steady rain | ultra | 0.1 | 25% | 0.8 | 16.6 ms | night-first look holds |
| RB001-TWT-0209 | 02:00 | peak hours | heavy rain | low | 0.1 | 25% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0210 | 02:00 | peak hours | heavy rain | medium | 0.1 | 25% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0211 | 02:00 | peak hours | heavy rain | high | 0.1 | 25% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0212 | 02:00 | peak hours | heavy rain | ultra | 0.1 | 25% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0213 | 02:00 | peak hours | monsoon storm | low | 0.1 | 25% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0214 | 02:00 | peak hours | monsoon storm | medium | 0.1 | 25% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0215 | 02:00 | peak hours | monsoon storm | high | 0.1 | 25% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0216 | 02:00 | peak hours | monsoon storm | ultra | 0.1 | 25% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0217 | 02:00 | peak hours | after rain | low | 0.1 | 25% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0218 | 02:00 | peak hours | after rain | medium | 0.1 | 25% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0219 | 02:00 | peak hours | after rain | high | 0.1 | 25% | 0.7 | 22.2 ms | night-first look holds |
| RB001-TWT-0220 | 02:00 | peak hours | after rain | ultra | 0.1 | 25% | 0.7 | 16.6 ms | night-first look holds |
| RB001-TWT-0221 | 02:00 | peak hours | sea fog | low | 0.1 | 25% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0222 | 02:00 | peak hours | sea fog | medium | 0.1 | 25% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0223 | 02:00 | peak hours | sea fog | high | 0.1 | 25% | 0.3 | 22.2 ms | night-first look holds |
| RB001-TWT-0224 | 02:00 | peak hours | sea fog | ultra | 0.1 | 25% | 0.3 | 16.6 ms | night-first look holds |
| RB001-TWT-0225 | 03:00 | last run | clear | low | 0.1 | 20% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0226 | 03:00 | last run | clear | medium | 0.1 | 20% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0227 | 03:00 | last run | clear | high | 0.1 | 20% | 0.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0228 | 03:00 | last run | clear | ultra | 0.1 | 20% | 0.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0229 | 03:00 | last run | humid haze | low | 0.1 | 20% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0230 | 03:00 | last run | humid haze | medium | 0.1 | 20% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0231 | 03:00 | last run | humid haze | high | 0.1 | 20% | 0.15 | 22.2 ms | night-first look holds |
| RB001-TWT-0232 | 03:00 | last run | humid haze | ultra | 0.1 | 20% | 0.15 | 16.6 ms | night-first look holds |
| RB001-TWT-0233 | 03:00 | last run | drizzle | low | 0.1 | 20% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0234 | 03:00 | last run | drizzle | medium | 0.1 | 20% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0235 | 03:00 | last run | drizzle | high | 0.1 | 20% | 0.45 | 22.2 ms | night-first look holds |
| RB001-TWT-0236 | 03:00 | last run | drizzle | ultra | 0.1 | 20% | 0.45 | 16.6 ms | night-first look holds |
| RB001-TWT-0237 | 03:00 | last run | steady rain | low | 0.1 | 20% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0238 | 03:00 | last run | steady rain | medium | 0.1 | 20% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0239 | 03:00 | last run | steady rain | high | 0.1 | 20% | 0.8 | 22.2 ms | night-first look holds |
| RB001-TWT-0240 | 03:00 | last run | steady rain | ultra | 0.1 | 20% | 0.8 | 16.6 ms | night-first look holds |
| RB001-TWT-0241 | 03:00 | last run | heavy rain | low | 0.1 | 20% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0242 | 03:00 | last run | heavy rain | medium | 0.1 | 20% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0243 | 03:00 | last run | heavy rain | high | 0.1 | 20% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0244 | 03:00 | last run | heavy rain | ultra | 0.1 | 20% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0245 | 03:00 | last run | monsoon storm | low | 0.1 | 20% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0246 | 03:00 | last run | monsoon storm | medium | 0.1 | 20% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0247 | 03:00 | last run | monsoon storm | high | 0.1 | 20% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0248 | 03:00 | last run | monsoon storm | ultra | 0.1 | 20% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0249 | 03:00 | last run | after rain | low | 0.1 | 20% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0250 | 03:00 | last run | after rain | medium | 0.1 | 20% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0251 | 03:00 | last run | after rain | high | 0.1 | 20% | 0.7 | 22.2 ms | night-first look holds |
| RB001-TWT-0252 | 03:00 | last run | after rain | ultra | 0.1 | 20% | 0.7 | 16.6 ms | night-first look holds |
| RB001-TWT-0253 | 03:00 | last run | sea fog | low | 0.1 | 20% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0254 | 03:00 | last run | sea fog | medium | 0.1 | 20% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0255 | 03:00 | last run | sea fog | high | 0.1 | 20% | 0.3 | 22.2 ms | night-first look holds |
| RB001-TWT-0256 | 03:00 | last run | sea fog | ultra | 0.1 | 20% | 0.3 | 16.6 ms | night-first look holds |
| RB001-TWT-0257 | 03:17 | last call | clear | low | 0.1 | 15% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0258 | 03:17 | last call | clear | medium | 0.1 | 15% | 0.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0259 | 03:17 | last call | clear | high | 0.1 | 15% | 0.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0260 | 03:17 | last call | clear | ultra | 0.1 | 15% | 0.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0261 | 03:17 | last call | humid haze | low | 0.1 | 15% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0262 | 03:17 | last call | humid haze | medium | 0.1 | 15% | 0.15 | 33.3 ms | night-first look holds |
| RB001-TWT-0263 | 03:17 | last call | humid haze | high | 0.1 | 15% | 0.15 | 22.2 ms | night-first look holds |
| RB001-TWT-0264 | 03:17 | last call | humid haze | ultra | 0.1 | 15% | 0.15 | 16.6 ms | night-first look holds |
| RB001-TWT-0265 | 03:17 | last call | drizzle | low | 0.1 | 15% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0266 | 03:17 | last call | drizzle | medium | 0.1 | 15% | 0.45 | 33.3 ms | night-first look holds |
| RB001-TWT-0267 | 03:17 | last call | drizzle | high | 0.1 | 15% | 0.45 | 22.2 ms | night-first look holds |
| RB001-TWT-0268 | 03:17 | last call | drizzle | ultra | 0.1 | 15% | 0.45 | 16.6 ms | night-first look holds |
| RB001-TWT-0269 | 03:17 | last call | steady rain | low | 0.1 | 15% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0270 | 03:17 | last call | steady rain | medium | 0.1 | 15% | 0.8 | 33.3 ms | night-first look holds |
| RB001-TWT-0271 | 03:17 | last call | steady rain | high | 0.1 | 15% | 0.8 | 22.2 ms | night-first look holds |
| RB001-TWT-0272 | 03:17 | last call | steady rain | ultra | 0.1 | 15% | 0.8 | 16.6 ms | night-first look holds |
| RB001-TWT-0273 | 03:17 | last call | heavy rain | low | 0.1 | 15% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0274 | 03:17 | last call | heavy rain | medium | 0.1 | 15% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0275 | 03:17 | last call | heavy rain | high | 0.1 | 15% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0276 | 03:17 | last call | heavy rain | ultra | 0.1 | 15% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0277 | 03:17 | last call | monsoon storm | low | 0.1 | 15% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0278 | 03:17 | last call | monsoon storm | medium | 0.1 | 15% | 1.0 | 33.3 ms | night-first look holds |
| RB001-TWT-0279 | 03:17 | last call | monsoon storm | high | 0.1 | 15% | 1.0 | 22.2 ms | night-first look holds |
| RB001-TWT-0280 | 03:17 | last call | monsoon storm | ultra | 0.1 | 15% | 1.0 | 16.6 ms | night-first look holds |
| RB001-TWT-0281 | 03:17 | last call | after rain | low | 0.1 | 15% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0282 | 03:17 | last call | after rain | medium | 0.1 | 15% | 0.7 | 33.3 ms | night-first look holds |
| RB001-TWT-0283 | 03:17 | last call | after rain | high | 0.1 | 15% | 0.7 | 22.2 ms | night-first look holds |
| RB001-TWT-0284 | 03:17 | last call | after rain | ultra | 0.1 | 15% | 0.7 | 16.6 ms | night-first look holds |
| RB001-TWT-0285 | 03:17 | last call | sea fog | low | 0.1 | 15% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0286 | 03:17 | last call | sea fog | medium | 0.1 | 15% | 0.3 | 33.3 ms | night-first look holds |
| RB001-TWT-0287 | 03:17 | last call | sea fog | high | 0.1 | 15% | 0.3 | 22.2 ms | night-first look holds |
| RB001-TWT-0288 | 03:17 | last call | sea fog | ultra | 0.1 | 15% | 0.3 | 16.6 ms | night-first look holds |
| RB001-TWT-0289 | 04:00 | dawn | clear | low | 2.0 | 20% | 0.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0290 | 04:00 | dawn | clear | medium | 2.0 | 20% | 0.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0291 | 04:00 | dawn | clear | high | 2.0 | 20% | 0.0 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0292 | 04:00 | dawn | clear | ultra | 2.0 | 20% | 0.0 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0293 | 04:00 | dawn | humid haze | low | 2.0 | 20% | 0.15 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0294 | 04:00 | dawn | humid haze | medium | 2.0 | 20% | 0.15 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0295 | 04:00 | dawn | humid haze | high | 2.0 | 20% | 0.15 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0296 | 04:00 | dawn | humid haze | ultra | 2.0 | 20% | 0.15 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0297 | 04:00 | dawn | drizzle | low | 2.0 | 20% | 0.45 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0298 | 04:00 | dawn | drizzle | medium | 2.0 | 20% | 0.45 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0299 | 04:00 | dawn | drizzle | high | 2.0 | 20% | 0.45 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0300 | 04:00 | dawn | drizzle | ultra | 2.0 | 20% | 0.45 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0301 | 04:00 | dawn | steady rain | low | 2.0 | 20% | 0.8 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0302 | 04:00 | dawn | steady rain | medium | 2.0 | 20% | 0.8 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0303 | 04:00 | dawn | steady rain | high | 2.0 | 20% | 0.8 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0304 | 04:00 | dawn | steady rain | ultra | 2.0 | 20% | 0.8 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0305 | 04:00 | dawn | heavy rain | low | 2.0 | 20% | 1.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0306 | 04:00 | dawn | heavy rain | medium | 2.0 | 20% | 1.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0307 | 04:00 | dawn | heavy rain | high | 2.0 | 20% | 1.0 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0308 | 04:00 | dawn | heavy rain | ultra | 2.0 | 20% | 1.0 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0309 | 04:00 | dawn | monsoon storm | low | 2.0 | 20% | 1.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0310 | 04:00 | dawn | monsoon storm | medium | 2.0 | 20% | 1.0 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0311 | 04:00 | dawn | monsoon storm | high | 2.0 | 20% | 1.0 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0312 | 04:00 | dawn | monsoon storm | ultra | 2.0 | 20% | 1.0 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0313 | 04:00 | dawn | after rain | low | 2.0 | 20% | 0.7 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0314 | 04:00 | dawn | after rain | medium | 2.0 | 20% | 0.7 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0315 | 04:00 | dawn | after rain | high | 2.0 | 20% | 0.7 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0316 | 04:00 | dawn | after rain | ultra | 2.0 | 20% | 0.7 | 16.6 ms | dusk/dawn look holds |
| RB001-TWT-0317 | 04:00 | dawn | sea fog | low | 2.0 | 20% | 0.3 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0318 | 04:00 | dawn | sea fog | medium | 2.0 | 20% | 0.3 | 33.3 ms | dusk/dawn look holds |
| RB001-TWT-0319 | 04:00 | dawn | sea fog | high | 2.0 | 20% | 0.3 | 22.2 ms | dusk/dawn look holds |
| RB001-TWT-0320 | 04:00 | dawn | sea fog | ultra | 2.0 | 20% | 0.3 | 16.6 ms | dusk/dawn look holds |

## A3. Surface × light × weather

Every surface under every city light in every weather.

| Test ID | Surface | Light | Weather | Wet albedo | Wet roughness | Light tint | Sound set | Reference |
|---|---|---|---|---|---|---|---|---|
| RB001-SLW-0001 | fresh asphalt | sodium streetlight | clear | 0.05 | 0.85 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0002 | fresh asphalt | sodium streetlight | humid haze | 0.048 | 0.78 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0003 | fresh asphalt | sodium streetlight | drizzle | 0.043 | 0.548 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0004 | fresh asphalt | sodium streetlight | steady rain | 0.038 | 0.275 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0005 | fresh asphalt | sodium streetlight | heavy rain | 0.035 | 0.118 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0006 | fresh asphalt | sodium streetlight | monsoon storm | 0.035 | 0.03 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0007 | fresh asphalt | sodium streetlight | after rain | 0.04 | 0.227 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0008 | fresh asphalt | sodium streetlight | sea fog | 0.046 | 0.641 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0009 | fresh asphalt | LED streetlight | clear | 0.05 | 0.85 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0010 | fresh asphalt | LED streetlight | humid haze | 0.048 | 0.78 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0011 | fresh asphalt | LED streetlight | drizzle | 0.043 | 0.548 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0012 | fresh asphalt | LED streetlight | steady rain | 0.038 | 0.275 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0013 | fresh asphalt | LED streetlight | heavy rain | 0.035 | 0.118 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0014 | fresh asphalt | LED streetlight | monsoon storm | 0.035 | 0.03 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0015 | fresh asphalt | LED streetlight | after rain | 0.04 | 0.227 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0016 | fresh asphalt | LED streetlight | sea fog | 0.046 | 0.641 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0017 | fresh asphalt | tube light | clear | 0.05 | 0.85 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0018 | fresh asphalt | tube light | humid haze | 0.048 | 0.78 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0019 | fresh asphalt | tube light | drizzle | 0.043 | 0.548 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0020 | fresh asphalt | tube light | steady rain | 0.038 | 0.275 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0021 | fresh asphalt | tube light | heavy rain | 0.035 | 0.118 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0022 | fresh asphalt | tube light | monsoon storm | 0.035 | 0.03 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0023 | fresh asphalt | tube light | after rain | 0.04 | 0.227 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0024 | fresh asphalt | tube light | sea fog | 0.046 | 0.641 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0025 | fresh asphalt | neon sign | clear | 0.05 | 0.85 | varies | asphalt | reference photo required |
| RB001-SLW-0026 | fresh asphalt | neon sign | humid haze | 0.048 | 0.78 | varies | asphalt | reference photo required |
| RB001-SLW-0027 | fresh asphalt | neon sign | drizzle | 0.043 | 0.548 | varies | asphalt | reference photo required |
| RB001-SLW-0028 | fresh asphalt | neon sign | steady rain | 0.038 | 0.275 | varies | asphalt | reference photo required |
| RB001-SLW-0029 | fresh asphalt | neon sign | heavy rain | 0.035 | 0.118 | varies | asphalt | reference photo required |
| RB001-SLW-0030 | fresh asphalt | neon sign | monsoon storm | 0.035 | 0.03 | varies | asphalt | reference photo required |
| RB001-SLW-0031 | fresh asphalt | neon sign | after rain | 0.04 | 0.227 | varies | asphalt | reference photo required |
| RB001-SLW-0032 | fresh asphalt | neon sign | sea fog | 0.046 | 0.641 | varies | asphalt | reference photo required |
| RB001-SLW-0033 | fresh asphalt | car headlight | clear | 0.05 | 0.85 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0034 | fresh asphalt | car headlight | humid haze | 0.048 | 0.78 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0035 | fresh asphalt | car headlight | drizzle | 0.043 | 0.548 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0036 | fresh asphalt | car headlight | steady rain | 0.038 | 0.275 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0037 | fresh asphalt | car headlight | heavy rain | 0.035 | 0.118 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0038 | fresh asphalt | car headlight | monsoon storm | 0.035 | 0.03 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0039 | fresh asphalt | car headlight | after rain | 0.04 | 0.227 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0040 | fresh asphalt | car headlight | sea fog | 0.046 | 0.641 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0041 | fresh asphalt | flashlight | clear | 0.05 | 0.85 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0042 | fresh asphalt | flashlight | humid haze | 0.048 | 0.78 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0043 | fresh asphalt | flashlight | drizzle | 0.043 | 0.548 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0044 | fresh asphalt | flashlight | steady rain | 0.038 | 0.275 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0045 | fresh asphalt | flashlight | heavy rain | 0.035 | 0.118 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0046 | fresh asphalt | flashlight | monsoon storm | 0.035 | 0.03 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0047 | fresh asphalt | flashlight | after rain | 0.04 | 0.227 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0048 | fresh asphalt | flashlight | sea fog | 0.046 | 0.641 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0049 | fresh asphalt | fire barrel | clear | 0.05 | 0.85 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0050 | fresh asphalt | fire barrel | humid haze | 0.048 | 0.78 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0051 | fresh asphalt | fire barrel | drizzle | 0.043 | 0.548 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0052 | fresh asphalt | fire barrel | steady rain | 0.038 | 0.275 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0053 | fresh asphalt | fire barrel | heavy rain | 0.035 | 0.118 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0054 | fresh asphalt | fire barrel | monsoon storm | 0.035 | 0.03 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0055 | fresh asphalt | fire barrel | after rain | 0.04 | 0.227 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0056 | fresh asphalt | fire barrel | sea fog | 0.046 | 0.641 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0057 | fresh asphalt | lightning | clear | 0.05 | 0.85 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0058 | fresh asphalt | lightning | humid haze | 0.048 | 0.78 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0059 | fresh asphalt | lightning | drizzle | 0.043 | 0.548 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0060 | fresh asphalt | lightning | steady rain | 0.038 | 0.275 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0061 | fresh asphalt | lightning | heavy rain | 0.035 | 0.118 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0062 | fresh asphalt | lightning | monsoon storm | 0.035 | 0.03 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0063 | fresh asphalt | lightning | after rain | 0.04 | 0.227 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0064 | fresh asphalt | lightning | sea fog | 0.046 | 0.641 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0065 | fresh asphalt | moonlight | clear | 0.05 | 0.85 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0066 | fresh asphalt | moonlight | humid haze | 0.048 | 0.78 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0067 | fresh asphalt | moonlight | drizzle | 0.043 | 0.548 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0068 | fresh asphalt | moonlight | steady rain | 0.038 | 0.275 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0069 | fresh asphalt | moonlight | heavy rain | 0.035 | 0.118 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0070 | fresh asphalt | moonlight | monsoon storm | 0.035 | 0.03 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0071 | fresh asphalt | moonlight | after rain | 0.04 | 0.227 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0072 | fresh asphalt | moonlight | sea fog | 0.046 | 0.641 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0073 | fresh asphalt | emissive window | clear | 0.05 | 0.85 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0074 | fresh asphalt | emissive window | humid haze | 0.048 | 0.78 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0075 | fresh asphalt | emissive window | drizzle | 0.043 | 0.548 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0076 | fresh asphalt | emissive window | steady rain | 0.038 | 0.275 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0077 | fresh asphalt | emissive window | heavy rain | 0.035 | 0.118 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0078 | fresh asphalt | emissive window | monsoon storm | 0.035 | 0.03 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0079 | fresh asphalt | emissive window | after rain | 0.04 | 0.227 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0080 | fresh asphalt | emissive window | sea fog | 0.046 | 0.641 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0081 | worn asphalt | sodium streetlight | clear | 0.11 | 0.8 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0082 | worn asphalt | sodium streetlight | humid haze | 0.105 | 0.733 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0083 | worn asphalt | sodium streetlight | drizzle | 0.096 | 0.513 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0084 | worn asphalt | sodium streetlight | steady rain | 0.086 | 0.256 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0085 | worn asphalt | sodium streetlight | heavy rain | 0.08 | 0.11 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0086 | worn asphalt | sodium streetlight | monsoon storm | 0.08 | 0.03 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0087 | worn asphalt | sodium streetlight | after rain | 0.089 | 0.212 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0088 | worn asphalt | sodium streetlight | sea fog | 0.101 | 0.602 | #FF8B14 | asphalt | reference photo required |
| RB001-SLW-0089 | worn asphalt | LED streetlight | clear | 0.11 | 0.8 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0090 | worn asphalt | LED streetlight | humid haze | 0.105 | 0.733 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0091 | worn asphalt | LED streetlight | drizzle | 0.096 | 0.513 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0092 | worn asphalt | LED streetlight | steady rain | 0.086 | 0.256 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0093 | worn asphalt | LED streetlight | heavy rain | 0.08 | 0.11 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0094 | worn asphalt | LED streetlight | monsoon storm | 0.08 | 0.03 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0095 | worn asphalt | LED streetlight | after rain | 0.089 | 0.212 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0096 | worn asphalt | LED streetlight | sea fog | 0.101 | 0.602 | #FFD9BB | asphalt | reference photo required |
| RB001-SLW-0097 | worn asphalt | tube light | clear | 0.11 | 0.8 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0098 | worn asphalt | tube light | humid haze | 0.105 | 0.733 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0099 | worn asphalt | tube light | drizzle | 0.096 | 0.513 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0100 | worn asphalt | tube light | steady rain | 0.086 | 0.256 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0101 | worn asphalt | tube light | heavy rain | 0.08 | 0.11 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0102 | worn asphalt | tube light | monsoon storm | 0.08 | 0.03 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0103 | worn asphalt | tube light | after rain | 0.089 | 0.212 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0104 | worn asphalt | tube light | sea fog | 0.101 | 0.602 | #FFFEFA | asphalt | reference photo required |
| RB001-SLW-0105 | worn asphalt | neon sign | clear | 0.11 | 0.8 | varies | asphalt | reference photo required |
| RB001-SLW-0106 | worn asphalt | neon sign | humid haze | 0.105 | 0.733 | varies | asphalt | reference photo required |
| RB001-SLW-0107 | worn asphalt | neon sign | drizzle | 0.096 | 0.513 | varies | asphalt | reference photo required |
| RB001-SLW-0108 | worn asphalt | neon sign | steady rain | 0.086 | 0.256 | varies | asphalt | reference photo required |
| RB001-SLW-0109 | worn asphalt | neon sign | heavy rain | 0.08 | 0.11 | varies | asphalt | reference photo required |
| RB001-SLW-0110 | worn asphalt | neon sign | monsoon storm | 0.08 | 0.03 | varies | asphalt | reference photo required |
| RB001-SLW-0111 | worn asphalt | neon sign | after rain | 0.089 | 0.212 | varies | asphalt | reference photo required |
| RB001-SLW-0112 | worn asphalt | neon sign | sea fog | 0.101 | 0.602 | varies | asphalt | reference photo required |
| RB001-SLW-0113 | worn asphalt | car headlight | clear | 0.11 | 0.8 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0114 | worn asphalt | car headlight | humid haze | 0.105 | 0.733 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0115 | worn asphalt | car headlight | drizzle | 0.096 | 0.513 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0116 | worn asphalt | car headlight | steady rain | 0.086 | 0.256 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0117 | worn asphalt | car headlight | heavy rain | 0.08 | 0.11 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0118 | worn asphalt | car headlight | monsoon storm | 0.08 | 0.03 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0119 | worn asphalt | car headlight | after rain | 0.089 | 0.212 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0120 | worn asphalt | car headlight | sea fog | 0.101 | 0.602 | #FFD5B3 | asphalt | reference photo required |
| RB001-SLW-0121 | worn asphalt | flashlight | clear | 0.11 | 0.8 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0122 | worn asphalt | flashlight | humid haze | 0.105 | 0.733 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0123 | worn asphalt | flashlight | drizzle | 0.096 | 0.513 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0124 | worn asphalt | flashlight | steady rain | 0.086 | 0.256 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0125 | worn asphalt | flashlight | heavy rain | 0.08 | 0.11 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0126 | worn asphalt | flashlight | monsoon storm | 0.08 | 0.03 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0127 | worn asphalt | flashlight | after rain | 0.089 | 0.212 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0128 | worn asphalt | flashlight | sea fog | 0.101 | 0.602 | #FFEDDE | asphalt | reference photo required |
| RB001-SLW-0129 | worn asphalt | fire barrel | clear | 0.11 | 0.8 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0130 | worn asphalt | fire barrel | humid haze | 0.105 | 0.733 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0131 | worn asphalt | fire barrel | drizzle | 0.096 | 0.513 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0132 | worn asphalt | fire barrel | steady rain | 0.086 | 0.256 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0133 | worn asphalt | fire barrel | heavy rain | 0.08 | 0.11 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0134 | worn asphalt | fire barrel | monsoon storm | 0.08 | 0.03 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0135 | worn asphalt | fire barrel | after rain | 0.089 | 0.212 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0136 | worn asphalt | fire barrel | sea fog | 0.101 | 0.602 | #FF8100 | asphalt | reference photo required |
| RB001-SLW-0137 | worn asphalt | lightning | clear | 0.11 | 0.8 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0138 | worn asphalt | lightning | humid haze | 0.105 | 0.733 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0139 | worn asphalt | lightning | drizzle | 0.096 | 0.513 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0140 | worn asphalt | lightning | steady rain | 0.086 | 0.256 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0141 | worn asphalt | lightning | heavy rain | 0.08 | 0.11 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0142 | worn asphalt | lightning | monsoon storm | 0.08 | 0.03 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0143 | worn asphalt | lightning | after rain | 0.089 | 0.212 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0144 | worn asphalt | lightning | sea fog | 0.101 | 0.602 | #E5EAFF | asphalt | reference photo required |
| RB001-SLW-0145 | worn asphalt | moonlight | clear | 0.11 | 0.8 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0146 | worn asphalt | moonlight | humid haze | 0.105 | 0.733 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0147 | worn asphalt | moonlight | drizzle | 0.096 | 0.513 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0148 | worn asphalt | moonlight | steady rain | 0.086 | 0.256 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0149 | worn asphalt | moonlight | heavy rain | 0.08 | 0.11 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0150 | worn asphalt | moonlight | monsoon storm | 0.08 | 0.03 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0151 | worn asphalt | moonlight | after rain | 0.089 | 0.212 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0152 | worn asphalt | moonlight | sea fog | 0.101 | 0.602 | #FFD0AA | asphalt | reference photo required |
| RB001-SLW-0153 | worn asphalt | emissive window | clear | 0.11 | 0.8 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0154 | worn asphalt | emissive window | humid haze | 0.105 | 0.733 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0155 | worn asphalt | emissive window | drizzle | 0.096 | 0.513 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0156 | worn asphalt | emissive window | steady rain | 0.086 | 0.256 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0157 | worn asphalt | emissive window | heavy rain | 0.08 | 0.11 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0158 | worn asphalt | emissive window | monsoon storm | 0.08 | 0.03 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0159 | worn asphalt | emissive window | after rain | 0.089 | 0.212 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0160 | worn asphalt | emissive window | sea fog | 0.101 | 0.602 | #FFB16D | asphalt | reference photo required |
| RB001-SLW-0161 | concrete | sodium streetlight | clear | 0.3 | 0.9 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0162 | concrete | sodium streetlight | humid haze | 0.289 | 0.819 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0163 | concrete | sodium streetlight | drizzle | 0.266 | 0.563 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0164 | concrete | sodium streetlight | steady rain | 0.24 | 0.271 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0165 | concrete | sodium streetlight | heavy rain | 0.225 | 0.113 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0166 | concrete | sodium streetlight | monsoon storm | 0.225 | 0.03 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0167 | concrete | sodium streetlight | after rain | 0.247 | 0.227 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0168 | concrete | sodium streetlight | sea fog | 0.278 | 0.667 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0169 | concrete | LED streetlight | clear | 0.3 | 0.9 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0170 | concrete | LED streetlight | humid haze | 0.289 | 0.819 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0171 | concrete | LED streetlight | drizzle | 0.266 | 0.563 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0172 | concrete | LED streetlight | steady rain | 0.24 | 0.271 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0173 | concrete | LED streetlight | heavy rain | 0.225 | 0.113 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0174 | concrete | LED streetlight | monsoon storm | 0.225 | 0.03 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0175 | concrete | LED streetlight | after rain | 0.247 | 0.227 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0176 | concrete | LED streetlight | sea fog | 0.278 | 0.667 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0177 | concrete | tube light | clear | 0.3 | 0.9 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0178 | concrete | tube light | humid haze | 0.289 | 0.819 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0179 | concrete | tube light | drizzle | 0.266 | 0.563 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0180 | concrete | tube light | steady rain | 0.24 | 0.271 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0181 | concrete | tube light | heavy rain | 0.225 | 0.113 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0182 | concrete | tube light | monsoon storm | 0.225 | 0.03 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0183 | concrete | tube light | after rain | 0.247 | 0.227 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0184 | concrete | tube light | sea fog | 0.278 | 0.667 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0185 | concrete | neon sign | clear | 0.3 | 0.9 | varies | concrete | reference photo required |
| RB001-SLW-0186 | concrete | neon sign | humid haze | 0.289 | 0.819 | varies | concrete | reference photo required |
| RB001-SLW-0187 | concrete | neon sign | drizzle | 0.266 | 0.563 | varies | concrete | reference photo required |
| RB001-SLW-0188 | concrete | neon sign | steady rain | 0.24 | 0.271 | varies | concrete | reference photo required |
| RB001-SLW-0189 | concrete | neon sign | heavy rain | 0.225 | 0.113 | varies | concrete | reference photo required |
| RB001-SLW-0190 | concrete | neon sign | monsoon storm | 0.225 | 0.03 | varies | concrete | reference photo required |
| RB001-SLW-0191 | concrete | neon sign | after rain | 0.247 | 0.227 | varies | concrete | reference photo required |
| RB001-SLW-0192 | concrete | neon sign | sea fog | 0.278 | 0.667 | varies | concrete | reference photo required |
| RB001-SLW-0193 | concrete | car headlight | clear | 0.3 | 0.9 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0194 | concrete | car headlight | humid haze | 0.289 | 0.819 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0195 | concrete | car headlight | drizzle | 0.266 | 0.563 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0196 | concrete | car headlight | steady rain | 0.24 | 0.271 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0197 | concrete | car headlight | heavy rain | 0.225 | 0.113 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0198 | concrete | car headlight | monsoon storm | 0.225 | 0.03 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0199 | concrete | car headlight | after rain | 0.247 | 0.227 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0200 | concrete | car headlight | sea fog | 0.278 | 0.667 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0201 | concrete | flashlight | clear | 0.3 | 0.9 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0202 | concrete | flashlight | humid haze | 0.289 | 0.819 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0203 | concrete | flashlight | drizzle | 0.266 | 0.563 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0204 | concrete | flashlight | steady rain | 0.24 | 0.271 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0205 | concrete | flashlight | heavy rain | 0.225 | 0.113 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0206 | concrete | flashlight | monsoon storm | 0.225 | 0.03 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0207 | concrete | flashlight | after rain | 0.247 | 0.227 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0208 | concrete | flashlight | sea fog | 0.278 | 0.667 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0209 | concrete | fire barrel | clear | 0.3 | 0.9 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0210 | concrete | fire barrel | humid haze | 0.289 | 0.819 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0211 | concrete | fire barrel | drizzle | 0.266 | 0.563 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0212 | concrete | fire barrel | steady rain | 0.24 | 0.271 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0213 | concrete | fire barrel | heavy rain | 0.225 | 0.113 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0214 | concrete | fire barrel | monsoon storm | 0.225 | 0.03 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0215 | concrete | fire barrel | after rain | 0.247 | 0.227 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0216 | concrete | fire barrel | sea fog | 0.278 | 0.667 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0217 | concrete | lightning | clear | 0.3 | 0.9 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0218 | concrete | lightning | humid haze | 0.289 | 0.819 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0219 | concrete | lightning | drizzle | 0.266 | 0.563 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0220 | concrete | lightning | steady rain | 0.24 | 0.271 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0221 | concrete | lightning | heavy rain | 0.225 | 0.113 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0222 | concrete | lightning | monsoon storm | 0.225 | 0.03 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0223 | concrete | lightning | after rain | 0.247 | 0.227 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0224 | concrete | lightning | sea fog | 0.278 | 0.667 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0225 | concrete | moonlight | clear | 0.3 | 0.9 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0226 | concrete | moonlight | humid haze | 0.289 | 0.819 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0227 | concrete | moonlight | drizzle | 0.266 | 0.563 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0228 | concrete | moonlight | steady rain | 0.24 | 0.271 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0229 | concrete | moonlight | heavy rain | 0.225 | 0.113 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0230 | concrete | moonlight | monsoon storm | 0.225 | 0.03 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0231 | concrete | moonlight | after rain | 0.247 | 0.227 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0232 | concrete | moonlight | sea fog | 0.278 | 0.667 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0233 | concrete | emissive window | clear | 0.3 | 0.9 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0234 | concrete | emissive window | humid haze | 0.289 | 0.819 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0235 | concrete | emissive window | drizzle | 0.266 | 0.563 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0236 | concrete | emissive window | steady rain | 0.24 | 0.271 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0237 | concrete | emissive window | heavy rain | 0.225 | 0.113 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0238 | concrete | emissive window | monsoon storm | 0.225 | 0.03 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0239 | concrete | emissive window | after rain | 0.247 | 0.227 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0240 | concrete | emissive window | sea fog | 0.278 | 0.667 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0241 | red brick | sodium streetlight | clear | 0.22 | 0.85 | #FF8B14 | brick | reference photo required |
| RB001-SLW-0242 | red brick | sodium streetlight | humid haze | 0.209 | 0.782 | #FF8B14 | brick | reference photo required |
| RB001-SLW-0243 | red brick | sodium streetlight | drizzle | 0.188 | 0.554 | #FF8B14 | brick | reference photo required |
| RB001-SLW-0244 | red brick | sodium streetlight | steady rain | 0.163 | 0.282 | #FF8B14 | brick | reference photo required |
| RB001-SLW-0245 | red brick | sodium streetlight | heavy rain | 0.149 | 0.122 | #FF8B14 | brick | reference photo required |
| RB001-SLW-0246 | red brick | sodium streetlight | monsoon storm | 0.149 | 0.03 | #FF8B14 | brick | reference photo required |
| RB001-SLW-0247 | red brick | sodium streetlight | after rain | 0.17 | 0.231 | #FF8B14 | brick | reference photo required |
| RB001-SLW-0248 | red brick | sodium streetlight | sea fog | 0.199 | 0.646 | #FF8B14 | brick | reference photo required |
| RB001-SLW-0249 | red brick | LED streetlight | clear | 0.22 | 0.85 | #FFD9BB | brick | reference photo required |
| RB001-SLW-0250 | red brick | LED streetlight | humid haze | 0.209 | 0.782 | #FFD9BB | brick | reference photo required |
| RB001-SLW-0251 | red brick | LED streetlight | drizzle | 0.188 | 0.554 | #FFD9BB | brick | reference photo required |
| RB001-SLW-0252 | red brick | LED streetlight | steady rain | 0.163 | 0.282 | #FFD9BB | brick | reference photo required |
| RB001-SLW-0253 | red brick | LED streetlight | heavy rain | 0.149 | 0.122 | #FFD9BB | brick | reference photo required |
| RB001-SLW-0254 | red brick | LED streetlight | monsoon storm | 0.149 | 0.03 | #FFD9BB | brick | reference photo required |
| RB001-SLW-0255 | red brick | LED streetlight | after rain | 0.17 | 0.231 | #FFD9BB | brick | reference photo required |
| RB001-SLW-0256 | red brick | LED streetlight | sea fog | 0.199 | 0.646 | #FFD9BB | brick | reference photo required |
| RB001-SLW-0257 | red brick | tube light | clear | 0.22 | 0.85 | #FFFEFA | brick | reference photo required |
| RB001-SLW-0258 | red brick | tube light | humid haze | 0.209 | 0.782 | #FFFEFA | brick | reference photo required |
| RB001-SLW-0259 | red brick | tube light | drizzle | 0.188 | 0.554 | #FFFEFA | brick | reference photo required |
| RB001-SLW-0260 | red brick | tube light | steady rain | 0.163 | 0.282 | #FFFEFA | brick | reference photo required |
| RB001-SLW-0261 | red brick | tube light | heavy rain | 0.149 | 0.122 | #FFFEFA | brick | reference photo required |
| RB001-SLW-0262 | red brick | tube light | monsoon storm | 0.149 | 0.03 | #FFFEFA | brick | reference photo required |
| RB001-SLW-0263 | red brick | tube light | after rain | 0.17 | 0.231 | #FFFEFA | brick | reference photo required |
| RB001-SLW-0264 | red brick | tube light | sea fog | 0.199 | 0.646 | #FFFEFA | brick | reference photo required |
| RB001-SLW-0265 | red brick | neon sign | clear | 0.22 | 0.85 | varies | brick | reference photo required |
| RB001-SLW-0266 | red brick | neon sign | humid haze | 0.209 | 0.782 | varies | brick | reference photo required |
| RB001-SLW-0267 | red brick | neon sign | drizzle | 0.188 | 0.554 | varies | brick | reference photo required |
| RB001-SLW-0268 | red brick | neon sign | steady rain | 0.163 | 0.282 | varies | brick | reference photo required |
| RB001-SLW-0269 | red brick | neon sign | heavy rain | 0.149 | 0.122 | varies | brick | reference photo required |
| RB001-SLW-0270 | red brick | neon sign | monsoon storm | 0.149 | 0.03 | varies | brick | reference photo required |
| RB001-SLW-0271 | red brick | neon sign | after rain | 0.17 | 0.231 | varies | brick | reference photo required |
| RB001-SLW-0272 | red brick | neon sign | sea fog | 0.199 | 0.646 | varies | brick | reference photo required |
| RB001-SLW-0273 | red brick | car headlight | clear | 0.22 | 0.85 | #FFD5B3 | brick | reference photo required |
| RB001-SLW-0274 | red brick | car headlight | humid haze | 0.209 | 0.782 | #FFD5B3 | brick | reference photo required |
| RB001-SLW-0275 | red brick | car headlight | drizzle | 0.188 | 0.554 | #FFD5B3 | brick | reference photo required |
| RB001-SLW-0276 | red brick | car headlight | steady rain | 0.163 | 0.282 | #FFD5B3 | brick | reference photo required |
| RB001-SLW-0277 | red brick | car headlight | heavy rain | 0.149 | 0.122 | #FFD5B3 | brick | reference photo required |
| RB001-SLW-0278 | red brick | car headlight | monsoon storm | 0.149 | 0.03 | #FFD5B3 | brick | reference photo required |
| RB001-SLW-0279 | red brick | car headlight | after rain | 0.17 | 0.231 | #FFD5B3 | brick | reference photo required |
| RB001-SLW-0280 | red brick | car headlight | sea fog | 0.199 | 0.646 | #FFD5B3 | brick | reference photo required |
| RB001-SLW-0281 | red brick | flashlight | clear | 0.22 | 0.85 | #FFEDDE | brick | reference photo required |
| RB001-SLW-0282 | red brick | flashlight | humid haze | 0.209 | 0.782 | #FFEDDE | brick | reference photo required |
| RB001-SLW-0283 | red brick | flashlight | drizzle | 0.188 | 0.554 | #FFEDDE | brick | reference photo required |
| RB001-SLW-0284 | red brick | flashlight | steady rain | 0.163 | 0.282 | #FFEDDE | brick | reference photo required |
| RB001-SLW-0285 | red brick | flashlight | heavy rain | 0.149 | 0.122 | #FFEDDE | brick | reference photo required |
| RB001-SLW-0286 | red brick | flashlight | monsoon storm | 0.149 | 0.03 | #FFEDDE | brick | reference photo required |
| RB001-SLW-0287 | red brick | flashlight | after rain | 0.17 | 0.231 | #FFEDDE | brick | reference photo required |
| RB001-SLW-0288 | red brick | flashlight | sea fog | 0.199 | 0.646 | #FFEDDE | brick | reference photo required |
| RB001-SLW-0289 | red brick | fire barrel | clear | 0.22 | 0.85 | #FF8100 | brick | reference photo required |
| RB001-SLW-0290 | red brick | fire barrel | humid haze | 0.209 | 0.782 | #FF8100 | brick | reference photo required |
| RB001-SLW-0291 | red brick | fire barrel | drizzle | 0.188 | 0.554 | #FF8100 | brick | reference photo required |
| RB001-SLW-0292 | red brick | fire barrel | steady rain | 0.163 | 0.282 | #FF8100 | brick | reference photo required |
| RB001-SLW-0293 | red brick | fire barrel | heavy rain | 0.149 | 0.122 | #FF8100 | brick | reference photo required |
| RB001-SLW-0294 | red brick | fire barrel | monsoon storm | 0.149 | 0.03 | #FF8100 | brick | reference photo required |
| RB001-SLW-0295 | red brick | fire barrel | after rain | 0.17 | 0.231 | #FF8100 | brick | reference photo required |
| RB001-SLW-0296 | red brick | fire barrel | sea fog | 0.199 | 0.646 | #FF8100 | brick | reference photo required |
| RB001-SLW-0297 | red brick | lightning | clear | 0.22 | 0.85 | #E5EAFF | brick | reference photo required |
| RB001-SLW-0298 | red brick | lightning | humid haze | 0.209 | 0.782 | #E5EAFF | brick | reference photo required |
| RB001-SLW-0299 | red brick | lightning | drizzle | 0.188 | 0.554 | #E5EAFF | brick | reference photo required |
| RB001-SLW-0300 | red brick | lightning | steady rain | 0.163 | 0.282 | #E5EAFF | brick | reference photo required |
| RB001-SLW-0301 | red brick | lightning | heavy rain | 0.149 | 0.122 | #E5EAFF | brick | reference photo required |
| RB001-SLW-0302 | red brick | lightning | monsoon storm | 0.149 | 0.03 | #E5EAFF | brick | reference photo required |
| RB001-SLW-0303 | red brick | lightning | after rain | 0.17 | 0.231 | #E5EAFF | brick | reference photo required |
| RB001-SLW-0304 | red brick | lightning | sea fog | 0.199 | 0.646 | #E5EAFF | brick | reference photo required |
| RB001-SLW-0305 | red brick | moonlight | clear | 0.22 | 0.85 | #FFD0AA | brick | reference photo required |
| RB001-SLW-0306 | red brick | moonlight | humid haze | 0.209 | 0.782 | #FFD0AA | brick | reference photo required |
| RB001-SLW-0307 | red brick | moonlight | drizzle | 0.188 | 0.554 | #FFD0AA | brick | reference photo required |
| RB001-SLW-0308 | red brick | moonlight | steady rain | 0.163 | 0.282 | #FFD0AA | brick | reference photo required |
| RB001-SLW-0309 | red brick | moonlight | heavy rain | 0.149 | 0.122 | #FFD0AA | brick | reference photo required |
| RB001-SLW-0310 | red brick | moonlight | monsoon storm | 0.149 | 0.03 | #FFD0AA | brick | reference photo required |
| RB001-SLW-0311 | red brick | moonlight | after rain | 0.17 | 0.231 | #FFD0AA | brick | reference photo required |
| RB001-SLW-0312 | red brick | moonlight | sea fog | 0.199 | 0.646 | #FFD0AA | brick | reference photo required |
| RB001-SLW-0313 | red brick | emissive window | clear | 0.22 | 0.85 | #FFB16D | brick | reference photo required |
| RB001-SLW-0314 | red brick | emissive window | humid haze | 0.209 | 0.782 | #FFB16D | brick | reference photo required |
| RB001-SLW-0315 | red brick | emissive window | drizzle | 0.188 | 0.554 | #FFB16D | brick | reference photo required |
| RB001-SLW-0316 | red brick | emissive window | steady rain | 0.163 | 0.282 | #FFB16D | brick | reference photo required |
| RB001-SLW-0317 | red brick | emissive window | heavy rain | 0.149 | 0.122 | #FFB16D | brick | reference photo required |
| RB001-SLW-0318 | red brick | emissive window | monsoon storm | 0.149 | 0.03 | #FFB16D | brick | reference photo required |
| RB001-SLW-0319 | red brick | emissive window | after rain | 0.17 | 0.231 | #FFB16D | brick | reference photo required |
| RB001-SLW-0320 | red brick | emissive window | sea fog | 0.199 | 0.646 | #FFB16D | brick | reference photo required |
| RB001-SLW-0321 | lime plaster | sodium streetlight | clear | 0.55 | 0.92 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0322 | lime plaster | sodium streetlight | humid haze | 0.521 | 0.848 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0323 | lime plaster | sodium streetlight | drizzle | 0.463 | 0.603 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0324 | lime plaster | sodium streetlight | steady rain | 0.396 | 0.308 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0325 | lime plaster | sodium streetlight | heavy rain | 0.358 | 0.132 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0326 | lime plaster | sodium streetlight | monsoon storm | 0.358 | 0.03 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0327 | lime plaster | sodium streetlight | after rain | 0.415 | 0.251 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0328 | lime plaster | sodium streetlight | sea fog | 0.492 | 0.701 | #FF8B14 | concrete | reference photo required |
| RB001-SLW-0329 | lime plaster | LED streetlight | clear | 0.55 | 0.92 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0330 | lime plaster | LED streetlight | humid haze | 0.521 | 0.848 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0331 | lime plaster | LED streetlight | drizzle | 0.463 | 0.603 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0332 | lime plaster | LED streetlight | steady rain | 0.396 | 0.308 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0333 | lime plaster | LED streetlight | heavy rain | 0.358 | 0.132 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0334 | lime plaster | LED streetlight | monsoon storm | 0.358 | 0.03 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0335 | lime plaster | LED streetlight | after rain | 0.415 | 0.251 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0336 | lime plaster | LED streetlight | sea fog | 0.492 | 0.701 | #FFD9BB | concrete | reference photo required |
| RB001-SLW-0337 | lime plaster | tube light | clear | 0.55 | 0.92 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0338 | lime plaster | tube light | humid haze | 0.521 | 0.848 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0339 | lime plaster | tube light | drizzle | 0.463 | 0.603 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0340 | lime plaster | tube light | steady rain | 0.396 | 0.308 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0341 | lime plaster | tube light | heavy rain | 0.358 | 0.132 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0342 | lime plaster | tube light | monsoon storm | 0.358 | 0.03 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0343 | lime plaster | tube light | after rain | 0.415 | 0.251 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0344 | lime plaster | tube light | sea fog | 0.492 | 0.701 | #FFFEFA | concrete | reference photo required |
| RB001-SLW-0345 | lime plaster | neon sign | clear | 0.55 | 0.92 | varies | concrete | reference photo required |
| RB001-SLW-0346 | lime plaster | neon sign | humid haze | 0.521 | 0.848 | varies | concrete | reference photo required |
| RB001-SLW-0347 | lime plaster | neon sign | drizzle | 0.463 | 0.603 | varies | concrete | reference photo required |
| RB001-SLW-0348 | lime plaster | neon sign | steady rain | 0.396 | 0.308 | varies | concrete | reference photo required |
| RB001-SLW-0349 | lime plaster | neon sign | heavy rain | 0.358 | 0.132 | varies | concrete | reference photo required |
| RB001-SLW-0350 | lime plaster | neon sign | monsoon storm | 0.358 | 0.03 | varies | concrete | reference photo required |
| RB001-SLW-0351 | lime plaster | neon sign | after rain | 0.415 | 0.251 | varies | concrete | reference photo required |
| RB001-SLW-0352 | lime plaster | neon sign | sea fog | 0.492 | 0.701 | varies | concrete | reference photo required |
| RB001-SLW-0353 | lime plaster | car headlight | clear | 0.55 | 0.92 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0354 | lime plaster | car headlight | humid haze | 0.521 | 0.848 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0355 | lime plaster | car headlight | drizzle | 0.463 | 0.603 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0356 | lime plaster | car headlight | steady rain | 0.396 | 0.308 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0357 | lime plaster | car headlight | heavy rain | 0.358 | 0.132 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0358 | lime plaster | car headlight | monsoon storm | 0.358 | 0.03 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0359 | lime plaster | car headlight | after rain | 0.415 | 0.251 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0360 | lime plaster | car headlight | sea fog | 0.492 | 0.701 | #FFD5B3 | concrete | reference photo required |
| RB001-SLW-0361 | lime plaster | flashlight | clear | 0.55 | 0.92 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0362 | lime plaster | flashlight | humid haze | 0.521 | 0.848 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0363 | lime plaster | flashlight | drizzle | 0.463 | 0.603 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0364 | lime plaster | flashlight | steady rain | 0.396 | 0.308 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0365 | lime plaster | flashlight | heavy rain | 0.358 | 0.132 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0366 | lime plaster | flashlight | monsoon storm | 0.358 | 0.03 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0367 | lime plaster | flashlight | after rain | 0.415 | 0.251 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0368 | lime plaster | flashlight | sea fog | 0.492 | 0.701 | #FFEDDE | concrete | reference photo required |
| RB001-SLW-0369 | lime plaster | fire barrel | clear | 0.55 | 0.92 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0370 | lime plaster | fire barrel | humid haze | 0.521 | 0.848 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0371 | lime plaster | fire barrel | drizzle | 0.463 | 0.603 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0372 | lime plaster | fire barrel | steady rain | 0.396 | 0.308 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0373 | lime plaster | fire barrel | heavy rain | 0.358 | 0.132 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0374 | lime plaster | fire barrel | monsoon storm | 0.358 | 0.03 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0375 | lime plaster | fire barrel | after rain | 0.415 | 0.251 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0376 | lime plaster | fire barrel | sea fog | 0.492 | 0.701 | #FF8100 | concrete | reference photo required |
| RB001-SLW-0377 | lime plaster | lightning | clear | 0.55 | 0.92 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0378 | lime plaster | lightning | humid haze | 0.521 | 0.848 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0379 | lime plaster | lightning | drizzle | 0.463 | 0.603 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0380 | lime plaster | lightning | steady rain | 0.396 | 0.308 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0381 | lime plaster | lightning | heavy rain | 0.358 | 0.132 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0382 | lime plaster | lightning | monsoon storm | 0.358 | 0.03 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0383 | lime plaster | lightning | after rain | 0.415 | 0.251 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0384 | lime plaster | lightning | sea fog | 0.492 | 0.701 | #E5EAFF | concrete | reference photo required |
| RB001-SLW-0385 | lime plaster | moonlight | clear | 0.55 | 0.92 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0386 | lime plaster | moonlight | humid haze | 0.521 | 0.848 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0387 | lime plaster | moonlight | drizzle | 0.463 | 0.603 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0388 | lime plaster | moonlight | steady rain | 0.396 | 0.308 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0389 | lime plaster | moonlight | heavy rain | 0.358 | 0.132 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0390 | lime plaster | moonlight | monsoon storm | 0.358 | 0.03 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0391 | lime plaster | moonlight | after rain | 0.415 | 0.251 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0392 | lime plaster | moonlight | sea fog | 0.492 | 0.701 | #FFD0AA | concrete | reference photo required |
| RB001-SLW-0393 | lime plaster | emissive window | clear | 0.55 | 0.92 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0394 | lime plaster | emissive window | humid haze | 0.521 | 0.848 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0395 | lime plaster | emissive window | drizzle | 0.463 | 0.603 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0396 | lime plaster | emissive window | steady rain | 0.396 | 0.308 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0397 | lime plaster | emissive window | heavy rain | 0.358 | 0.132 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0398 | lime plaster | emissive window | monsoon storm | 0.358 | 0.03 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0399 | lime plaster | emissive window | after rain | 0.415 | 0.251 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0400 | lime plaster | emissive window | sea fog | 0.492 | 0.701 | #FFB16D | concrete | reference photo required |
| RB001-SLW-0401 | corrugated tin | sodium streetlight | clear | 0.45 | 0.45 | #FF8B14 | tin | reference photo required |
| RB001-SLW-0402 | corrugated tin | sodium streetlight | humid haze | 0.45 | 0.41 | #FF8B14 | tin | reference photo required |
| RB001-SLW-0403 | corrugated tin | sodium streetlight | drizzle | 0.45 | 0.284 | #FF8B14 | tin | reference photo required |
| RB001-SLW-0404 | corrugated tin | sodium streetlight | steady rain | 0.45 | 0.142 | #FF8B14 | tin | reference photo required |
| RB001-SLW-0405 | corrugated tin | sodium streetlight | heavy rain | 0.45 | 0.068 | #FF8B14 | tin | reference photo required |
| RB001-SLW-0406 | corrugated tin | sodium streetlight | monsoon storm | 0.45 | 0.03 | #FF8B14 | tin | reference photo required |
| RB001-SLW-0407 | corrugated tin | sodium streetlight | after rain | 0.45 | 0.122 | #FF8B14 | tin | reference photo required |
| RB001-SLW-0408 | corrugated tin | sodium streetlight | sea fog | 0.45 | 0.335 | #FF8B14 | tin | reference photo required |
| RB001-SLW-0409 | corrugated tin | LED streetlight | clear | 0.45 | 0.45 | #FFD9BB | tin | reference photo required |
| RB001-SLW-0410 | corrugated tin | LED streetlight | humid haze | 0.45 | 0.41 | #FFD9BB | tin | reference photo required |
| RB001-SLW-0411 | corrugated tin | LED streetlight | drizzle | 0.45 | 0.284 | #FFD9BB | tin | reference photo required |
| RB001-SLW-0412 | corrugated tin | LED streetlight | steady rain | 0.45 | 0.142 | #FFD9BB | tin | reference photo required |
| RB001-SLW-0413 | corrugated tin | LED streetlight | heavy rain | 0.45 | 0.068 | #FFD9BB | tin | reference photo required |
| RB001-SLW-0414 | corrugated tin | LED streetlight | monsoon storm | 0.45 | 0.03 | #FFD9BB | tin | reference photo required |
| RB001-SLW-0415 | corrugated tin | LED streetlight | after rain | 0.45 | 0.122 | #FFD9BB | tin | reference photo required |
| RB001-SLW-0416 | corrugated tin | LED streetlight | sea fog | 0.45 | 0.335 | #FFD9BB | tin | reference photo required |
| RB001-SLW-0417 | corrugated tin | tube light | clear | 0.45 | 0.45 | #FFFEFA | tin | reference photo required |
| RB001-SLW-0418 | corrugated tin | tube light | humid haze | 0.45 | 0.41 | #FFFEFA | tin | reference photo required |
| RB001-SLW-0419 | corrugated tin | tube light | drizzle | 0.45 | 0.284 | #FFFEFA | tin | reference photo required |
| RB001-SLW-0420 | corrugated tin | tube light | steady rain | 0.45 | 0.142 | #FFFEFA | tin | reference photo required |
| RB001-SLW-0421 | corrugated tin | tube light | heavy rain | 0.45 | 0.068 | #FFFEFA | tin | reference photo required |
| RB001-SLW-0422 | corrugated tin | tube light | monsoon storm | 0.45 | 0.03 | #FFFEFA | tin | reference photo required |
| RB001-SLW-0423 | corrugated tin | tube light | after rain | 0.45 | 0.122 | #FFFEFA | tin | reference photo required |
| RB001-SLW-0424 | corrugated tin | tube light | sea fog | 0.45 | 0.335 | #FFFEFA | tin | reference photo required |
| RB001-SLW-0425 | corrugated tin | neon sign | clear | 0.45 | 0.45 | varies | tin | reference photo required |
| RB001-SLW-0426 | corrugated tin | neon sign | humid haze | 0.45 | 0.41 | varies | tin | reference photo required |
| RB001-SLW-0427 | corrugated tin | neon sign | drizzle | 0.45 | 0.284 | varies | tin | reference photo required |
| RB001-SLW-0428 | corrugated tin | neon sign | steady rain | 0.45 | 0.142 | varies | tin | reference photo required |
| RB001-SLW-0429 | corrugated tin | neon sign | heavy rain | 0.45 | 0.068 | varies | tin | reference photo required |
| RB001-SLW-0430 | corrugated tin | neon sign | monsoon storm | 0.45 | 0.03 | varies | tin | reference photo required |
| RB001-SLW-0431 | corrugated tin | neon sign | after rain | 0.45 | 0.122 | varies | tin | reference photo required |
| RB001-SLW-0432 | corrugated tin | neon sign | sea fog | 0.45 | 0.335 | varies | tin | reference photo required |
| RB001-SLW-0433 | corrugated tin | car headlight | clear | 0.45 | 0.45 | #FFD5B3 | tin | reference photo required |
| RB001-SLW-0434 | corrugated tin | car headlight | humid haze | 0.45 | 0.41 | #FFD5B3 | tin | reference photo required |
| RB001-SLW-0435 | corrugated tin | car headlight | drizzle | 0.45 | 0.284 | #FFD5B3 | tin | reference photo required |
| RB001-SLW-0436 | corrugated tin | car headlight | steady rain | 0.45 | 0.142 | #FFD5B3 | tin | reference photo required |
| RB001-SLW-0437 | corrugated tin | car headlight | heavy rain | 0.45 | 0.068 | #FFD5B3 | tin | reference photo required |
| RB001-SLW-0438 | corrugated tin | car headlight | monsoon storm | 0.45 | 0.03 | #FFD5B3 | tin | reference photo required |
| RB001-SLW-0439 | corrugated tin | car headlight | after rain | 0.45 | 0.122 | #FFD5B3 | tin | reference photo required |
| RB001-SLW-0440 | corrugated tin | car headlight | sea fog | 0.45 | 0.335 | #FFD5B3 | tin | reference photo required |
| RB001-SLW-0441 | corrugated tin | flashlight | clear | 0.45 | 0.45 | #FFEDDE | tin | reference photo required |
| RB001-SLW-0442 | corrugated tin | flashlight | humid haze | 0.45 | 0.41 | #FFEDDE | tin | reference photo required |
| RB001-SLW-0443 | corrugated tin | flashlight | drizzle | 0.45 | 0.284 | #FFEDDE | tin | reference photo required |
| RB001-SLW-0444 | corrugated tin | flashlight | steady rain | 0.45 | 0.142 | #FFEDDE | tin | reference photo required |
| RB001-SLW-0445 | corrugated tin | flashlight | heavy rain | 0.45 | 0.068 | #FFEDDE | tin | reference photo required |
| RB001-SLW-0446 | corrugated tin | flashlight | monsoon storm | 0.45 | 0.03 | #FFEDDE | tin | reference photo required |
| RB001-SLW-0447 | corrugated tin | flashlight | after rain | 0.45 | 0.122 | #FFEDDE | tin | reference photo required |
| RB001-SLW-0448 | corrugated tin | flashlight | sea fog | 0.45 | 0.335 | #FFEDDE | tin | reference photo required |
| RB001-SLW-0449 | corrugated tin | fire barrel | clear | 0.45 | 0.45 | #FF8100 | tin | reference photo required |
| RB001-SLW-0450 | corrugated tin | fire barrel | humid haze | 0.45 | 0.41 | #FF8100 | tin | reference photo required |
| RB001-SLW-0451 | corrugated tin | fire barrel | drizzle | 0.45 | 0.284 | #FF8100 | tin | reference photo required |
| RB001-SLW-0452 | corrugated tin | fire barrel | steady rain | 0.45 | 0.142 | #FF8100 | tin | reference photo required |
| RB001-SLW-0453 | corrugated tin | fire barrel | heavy rain | 0.45 | 0.068 | #FF8100 | tin | reference photo required |
| RB001-SLW-0454 | corrugated tin | fire barrel | monsoon storm | 0.45 | 0.03 | #FF8100 | tin | reference photo required |
| RB001-SLW-0455 | corrugated tin | fire barrel | after rain | 0.45 | 0.122 | #FF8100 | tin | reference photo required |
| RB001-SLW-0456 | corrugated tin | fire barrel | sea fog | 0.45 | 0.335 | #FF8100 | tin | reference photo required |
| RB001-SLW-0457 | corrugated tin | lightning | clear | 0.45 | 0.45 | #E5EAFF | tin | reference photo required |
| RB001-SLW-0458 | corrugated tin | lightning | humid haze | 0.45 | 0.41 | #E5EAFF | tin | reference photo required |
| RB001-SLW-0459 | corrugated tin | lightning | drizzle | 0.45 | 0.284 | #E5EAFF | tin | reference photo required |
| RB001-SLW-0460 | corrugated tin | lightning | steady rain | 0.45 | 0.142 | #E5EAFF | tin | reference photo required |
| RB001-SLW-0461 | corrugated tin | lightning | heavy rain | 0.45 | 0.068 | #E5EAFF | tin | reference photo required |
| RB001-SLW-0462 | corrugated tin | lightning | monsoon storm | 0.45 | 0.03 | #E5EAFF | tin | reference photo required |
| RB001-SLW-0463 | corrugated tin | lightning | after rain | 0.45 | 0.122 | #E5EAFF | tin | reference photo required |
| RB001-SLW-0464 | corrugated tin | lightning | sea fog | 0.45 | 0.335 | #E5EAFF | tin | reference photo required |
| RB001-SLW-0465 | corrugated tin | moonlight | clear | 0.45 | 0.45 | #FFD0AA | tin | reference photo required |
| RB001-SLW-0466 | corrugated tin | moonlight | humid haze | 0.45 | 0.41 | #FFD0AA | tin | reference photo required |
| RB001-SLW-0467 | corrugated tin | moonlight | drizzle | 0.45 | 0.284 | #FFD0AA | tin | reference photo required |
| RB001-SLW-0468 | corrugated tin | moonlight | steady rain | 0.45 | 0.142 | #FFD0AA | tin | reference photo required |
| RB001-SLW-0469 | corrugated tin | moonlight | heavy rain | 0.45 | 0.068 | #FFD0AA | tin | reference photo required |
| RB001-SLW-0470 | corrugated tin | moonlight | monsoon storm | 0.45 | 0.03 | #FFD0AA | tin | reference photo required |
| RB001-SLW-0471 | corrugated tin | moonlight | after rain | 0.45 | 0.122 | #FFD0AA | tin | reference photo required |
| RB001-SLW-0472 | corrugated tin | moonlight | sea fog | 0.45 | 0.335 | #FFD0AA | tin | reference photo required |
| RB001-SLW-0473 | corrugated tin | emissive window | clear | 0.45 | 0.45 | #FFB16D | tin | reference photo required |
| RB001-SLW-0474 | corrugated tin | emissive window | humid haze | 0.45 | 0.41 | #FFB16D | tin | reference photo required |
| RB001-SLW-0475 | corrugated tin | emissive window | drizzle | 0.45 | 0.284 | #FFB16D | tin | reference photo required |
| RB001-SLW-0476 | corrugated tin | emissive window | steady rain | 0.45 | 0.142 | #FFB16D | tin | reference photo required |
| RB001-SLW-0477 | corrugated tin | emissive window | heavy rain | 0.45 | 0.068 | #FFB16D | tin | reference photo required |
| RB001-SLW-0478 | corrugated tin | emissive window | monsoon storm | 0.45 | 0.03 | #FFB16D | tin | reference photo required |
| RB001-SLW-0479 | corrugated tin | emissive window | after rain | 0.45 | 0.122 | #FFB16D | tin | reference photo required |
| RB001-SLW-0480 | corrugated tin | emissive window | sea fog | 0.45 | 0.335 | #FFB16D | tin | reference photo required |
| RB001-SLW-0481 | rusted steel | sodium streetlight | clear | 0.25 | 0.75 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0482 | rusted steel | sodium streetlight | humid haze | 0.246 | 0.673 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0483 | rusted steel | sodium streetlight | drizzle | 0.239 | 0.446 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0484 | rusted steel | sodium streetlight | steady rain | 0.23 | 0.2 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0485 | rusted steel | sodium streetlight | heavy rain | 0.225 | 0.082 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0486 | rusted steel | sodium streetlight | monsoon storm | 0.225 | 0.03 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0487 | rusted steel | sodium streetlight | after rain | 0.233 | 0.174 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0488 | rusted steel | sodium streetlight | sea fog | 0.242 | 0.539 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0489 | rusted steel | LED streetlight | clear | 0.25 | 0.75 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0490 | rusted steel | LED streetlight | humid haze | 0.246 | 0.673 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0491 | rusted steel | LED streetlight | drizzle | 0.239 | 0.446 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0492 | rusted steel | LED streetlight | steady rain | 0.23 | 0.2 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0493 | rusted steel | LED streetlight | heavy rain | 0.225 | 0.082 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0494 | rusted steel | LED streetlight | monsoon storm | 0.225 | 0.03 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0495 | rusted steel | LED streetlight | after rain | 0.233 | 0.174 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0496 | rusted steel | LED streetlight | sea fog | 0.242 | 0.539 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0497 | rusted steel | tube light | clear | 0.25 | 0.75 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0498 | rusted steel | tube light | humid haze | 0.246 | 0.673 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0499 | rusted steel | tube light | drizzle | 0.239 | 0.446 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0500 | rusted steel | tube light | steady rain | 0.23 | 0.2 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0501 | rusted steel | tube light | heavy rain | 0.225 | 0.082 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0502 | rusted steel | tube light | monsoon storm | 0.225 | 0.03 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0503 | rusted steel | tube light | after rain | 0.233 | 0.174 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0504 | rusted steel | tube light | sea fog | 0.242 | 0.539 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0505 | rusted steel | neon sign | clear | 0.25 | 0.75 | varies | metal | reference photo required |
| RB001-SLW-0506 | rusted steel | neon sign | humid haze | 0.246 | 0.673 | varies | metal | reference photo required |
| RB001-SLW-0507 | rusted steel | neon sign | drizzle | 0.239 | 0.446 | varies | metal | reference photo required |
| RB001-SLW-0508 | rusted steel | neon sign | steady rain | 0.23 | 0.2 | varies | metal | reference photo required |
| RB001-SLW-0509 | rusted steel | neon sign | heavy rain | 0.225 | 0.082 | varies | metal | reference photo required |
| RB001-SLW-0510 | rusted steel | neon sign | monsoon storm | 0.225 | 0.03 | varies | metal | reference photo required |
| RB001-SLW-0511 | rusted steel | neon sign | after rain | 0.233 | 0.174 | varies | metal | reference photo required |
| RB001-SLW-0512 | rusted steel | neon sign | sea fog | 0.242 | 0.539 | varies | metal | reference photo required |
| RB001-SLW-0513 | rusted steel | car headlight | clear | 0.25 | 0.75 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0514 | rusted steel | car headlight | humid haze | 0.246 | 0.673 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0515 | rusted steel | car headlight | drizzle | 0.239 | 0.446 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0516 | rusted steel | car headlight | steady rain | 0.23 | 0.2 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0517 | rusted steel | car headlight | heavy rain | 0.225 | 0.082 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0518 | rusted steel | car headlight | monsoon storm | 0.225 | 0.03 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0519 | rusted steel | car headlight | after rain | 0.233 | 0.174 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0520 | rusted steel | car headlight | sea fog | 0.242 | 0.539 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0521 | rusted steel | flashlight | clear | 0.25 | 0.75 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0522 | rusted steel | flashlight | humid haze | 0.246 | 0.673 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0523 | rusted steel | flashlight | drizzle | 0.239 | 0.446 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0524 | rusted steel | flashlight | steady rain | 0.23 | 0.2 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0525 | rusted steel | flashlight | heavy rain | 0.225 | 0.082 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0526 | rusted steel | flashlight | monsoon storm | 0.225 | 0.03 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0527 | rusted steel | flashlight | after rain | 0.233 | 0.174 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0528 | rusted steel | flashlight | sea fog | 0.242 | 0.539 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0529 | rusted steel | fire barrel | clear | 0.25 | 0.75 | #FF8100 | metal | reference photo required |
| RB001-SLW-0530 | rusted steel | fire barrel | humid haze | 0.246 | 0.673 | #FF8100 | metal | reference photo required |
| RB001-SLW-0531 | rusted steel | fire barrel | drizzle | 0.239 | 0.446 | #FF8100 | metal | reference photo required |
| RB001-SLW-0532 | rusted steel | fire barrel | steady rain | 0.23 | 0.2 | #FF8100 | metal | reference photo required |
| RB001-SLW-0533 | rusted steel | fire barrel | heavy rain | 0.225 | 0.082 | #FF8100 | metal | reference photo required |
| RB001-SLW-0534 | rusted steel | fire barrel | monsoon storm | 0.225 | 0.03 | #FF8100 | metal | reference photo required |
| RB001-SLW-0535 | rusted steel | fire barrel | after rain | 0.233 | 0.174 | #FF8100 | metal | reference photo required |
| RB001-SLW-0536 | rusted steel | fire barrel | sea fog | 0.242 | 0.539 | #FF8100 | metal | reference photo required |
| RB001-SLW-0537 | rusted steel | lightning | clear | 0.25 | 0.75 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0538 | rusted steel | lightning | humid haze | 0.246 | 0.673 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0539 | rusted steel | lightning | drizzle | 0.239 | 0.446 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0540 | rusted steel | lightning | steady rain | 0.23 | 0.2 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0541 | rusted steel | lightning | heavy rain | 0.225 | 0.082 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0542 | rusted steel | lightning | monsoon storm | 0.225 | 0.03 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0543 | rusted steel | lightning | after rain | 0.233 | 0.174 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0544 | rusted steel | lightning | sea fog | 0.242 | 0.539 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0545 | rusted steel | moonlight | clear | 0.25 | 0.75 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0546 | rusted steel | moonlight | humid haze | 0.246 | 0.673 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0547 | rusted steel | moonlight | drizzle | 0.239 | 0.446 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0548 | rusted steel | moonlight | steady rain | 0.23 | 0.2 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0549 | rusted steel | moonlight | heavy rain | 0.225 | 0.082 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0550 | rusted steel | moonlight | monsoon storm | 0.225 | 0.03 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0551 | rusted steel | moonlight | after rain | 0.233 | 0.174 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0552 | rusted steel | moonlight | sea fog | 0.242 | 0.539 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0553 | rusted steel | emissive window | clear | 0.25 | 0.75 | #FFB16D | metal | reference photo required |
| RB001-SLW-0554 | rusted steel | emissive window | humid haze | 0.246 | 0.673 | #FFB16D | metal | reference photo required |
| RB001-SLW-0555 | rusted steel | emissive window | drizzle | 0.239 | 0.446 | #FFB16D | metal | reference photo required |
| RB001-SLW-0556 | rusted steel | emissive window | steady rain | 0.23 | 0.2 | #FFB16D | metal | reference photo required |
| RB001-SLW-0557 | rusted steel | emissive window | heavy rain | 0.225 | 0.082 | #FFB16D | metal | reference photo required |
| RB001-SLW-0558 | rusted steel | emissive window | monsoon storm | 0.225 | 0.03 | #FFB16D | metal | reference photo required |
| RB001-SLW-0559 | rusted steel | emissive window | after rain | 0.233 | 0.174 | #FFB16D | metal | reference photo required |
| RB001-SLW-0560 | rusted steel | emissive window | sea fog | 0.242 | 0.539 | #FFB16D | metal | reference photo required |
| RB001-SLW-0561 | painted steel | sodium streetlight | clear | 0.35 | 0.5 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0562 | painted steel | sodium streetlight | humid haze | 0.349 | 0.453 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0563 | painted steel | sodium streetlight | drizzle | 0.346 | 0.31 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0564 | painted steel | sodium streetlight | steady rain | 0.343 | 0.151 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0565 | painted steel | sodium streetlight | heavy rain | 0.341 | 0.07 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0566 | painted steel | sodium streetlight | monsoon storm | 0.341 | 0.03 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0567 | painted steel | sodium streetlight | after rain | 0.344 | 0.131 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0568 | painted steel | sodium streetlight | sea fog | 0.347 | 0.369 | #FF8B14 | metal | reference photo required |
| RB001-SLW-0569 | painted steel | LED streetlight | clear | 0.35 | 0.5 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0570 | painted steel | LED streetlight | humid haze | 0.349 | 0.453 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0571 | painted steel | LED streetlight | drizzle | 0.346 | 0.31 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0572 | painted steel | LED streetlight | steady rain | 0.343 | 0.151 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0573 | painted steel | LED streetlight | heavy rain | 0.341 | 0.07 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0574 | painted steel | LED streetlight | monsoon storm | 0.341 | 0.03 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0575 | painted steel | LED streetlight | after rain | 0.344 | 0.131 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0576 | painted steel | LED streetlight | sea fog | 0.347 | 0.369 | #FFD9BB | metal | reference photo required |
| RB001-SLW-0577 | painted steel | tube light | clear | 0.35 | 0.5 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0578 | painted steel | tube light | humid haze | 0.349 | 0.453 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0579 | painted steel | tube light | drizzle | 0.346 | 0.31 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0580 | painted steel | tube light | steady rain | 0.343 | 0.151 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0581 | painted steel | tube light | heavy rain | 0.341 | 0.07 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0582 | painted steel | tube light | monsoon storm | 0.341 | 0.03 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0583 | painted steel | tube light | after rain | 0.344 | 0.131 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0584 | painted steel | tube light | sea fog | 0.347 | 0.369 | #FFFEFA | metal | reference photo required |
| RB001-SLW-0585 | painted steel | neon sign | clear | 0.35 | 0.5 | varies | metal | reference photo required |
| RB001-SLW-0586 | painted steel | neon sign | humid haze | 0.349 | 0.453 | varies | metal | reference photo required |
| RB001-SLW-0587 | painted steel | neon sign | drizzle | 0.346 | 0.31 | varies | metal | reference photo required |
| RB001-SLW-0588 | painted steel | neon sign | steady rain | 0.343 | 0.151 | varies | metal | reference photo required |
| RB001-SLW-0589 | painted steel | neon sign | heavy rain | 0.341 | 0.07 | varies | metal | reference photo required |
| RB001-SLW-0590 | painted steel | neon sign | monsoon storm | 0.341 | 0.03 | varies | metal | reference photo required |
| RB001-SLW-0591 | painted steel | neon sign | after rain | 0.344 | 0.131 | varies | metal | reference photo required |
| RB001-SLW-0592 | painted steel | neon sign | sea fog | 0.347 | 0.369 | varies | metal | reference photo required |
| RB001-SLW-0593 | painted steel | car headlight | clear | 0.35 | 0.5 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0594 | painted steel | car headlight | humid haze | 0.349 | 0.453 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0595 | painted steel | car headlight | drizzle | 0.346 | 0.31 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0596 | painted steel | car headlight | steady rain | 0.343 | 0.151 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0597 | painted steel | car headlight | heavy rain | 0.341 | 0.07 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0598 | painted steel | car headlight | monsoon storm | 0.341 | 0.03 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0599 | painted steel | car headlight | after rain | 0.344 | 0.131 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0600 | painted steel | car headlight | sea fog | 0.347 | 0.369 | #FFD5B3 | metal | reference photo required |
| RB001-SLW-0601 | painted steel | flashlight | clear | 0.35 | 0.5 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0602 | painted steel | flashlight | humid haze | 0.349 | 0.453 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0603 | painted steel | flashlight | drizzle | 0.346 | 0.31 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0604 | painted steel | flashlight | steady rain | 0.343 | 0.151 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0605 | painted steel | flashlight | heavy rain | 0.341 | 0.07 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0606 | painted steel | flashlight | monsoon storm | 0.341 | 0.03 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0607 | painted steel | flashlight | after rain | 0.344 | 0.131 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0608 | painted steel | flashlight | sea fog | 0.347 | 0.369 | #FFEDDE | metal | reference photo required |
| RB001-SLW-0609 | painted steel | fire barrel | clear | 0.35 | 0.5 | #FF8100 | metal | reference photo required |
| RB001-SLW-0610 | painted steel | fire barrel | humid haze | 0.349 | 0.453 | #FF8100 | metal | reference photo required |
| RB001-SLW-0611 | painted steel | fire barrel | drizzle | 0.346 | 0.31 | #FF8100 | metal | reference photo required |
| RB001-SLW-0612 | painted steel | fire barrel | steady rain | 0.343 | 0.151 | #FF8100 | metal | reference photo required |
| RB001-SLW-0613 | painted steel | fire barrel | heavy rain | 0.341 | 0.07 | #FF8100 | metal | reference photo required |
| RB001-SLW-0614 | painted steel | fire barrel | monsoon storm | 0.341 | 0.03 | #FF8100 | metal | reference photo required |
| RB001-SLW-0615 | painted steel | fire barrel | after rain | 0.344 | 0.131 | #FF8100 | metal | reference photo required |
| RB001-SLW-0616 | painted steel | fire barrel | sea fog | 0.347 | 0.369 | #FF8100 | metal | reference photo required |
| RB001-SLW-0617 | painted steel | lightning | clear | 0.35 | 0.5 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0618 | painted steel | lightning | humid haze | 0.349 | 0.453 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0619 | painted steel | lightning | drizzle | 0.346 | 0.31 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0620 | painted steel | lightning | steady rain | 0.343 | 0.151 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0621 | painted steel | lightning | heavy rain | 0.341 | 0.07 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0622 | painted steel | lightning | monsoon storm | 0.341 | 0.03 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0623 | painted steel | lightning | after rain | 0.344 | 0.131 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0624 | painted steel | lightning | sea fog | 0.347 | 0.369 | #E5EAFF | metal | reference photo required |
| RB001-SLW-0625 | painted steel | moonlight | clear | 0.35 | 0.5 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0626 | painted steel | moonlight | humid haze | 0.349 | 0.453 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0627 | painted steel | moonlight | drizzle | 0.346 | 0.31 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0628 | painted steel | moonlight | steady rain | 0.343 | 0.151 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0629 | painted steel | moonlight | heavy rain | 0.341 | 0.07 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0630 | painted steel | moonlight | monsoon storm | 0.341 | 0.03 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0631 | painted steel | moonlight | after rain | 0.344 | 0.131 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0632 | painted steel | moonlight | sea fog | 0.347 | 0.369 | #FFD0AA | metal | reference photo required |
| RB001-SLW-0633 | painted steel | emissive window | clear | 0.35 | 0.5 | #FFB16D | metal | reference photo required |
| RB001-SLW-0634 | painted steel | emissive window | humid haze | 0.349 | 0.453 | #FFB16D | metal | reference photo required |
| RB001-SLW-0635 | painted steel | emissive window | drizzle | 0.346 | 0.31 | #FFB16D | metal | reference photo required |
| RB001-SLW-0636 | painted steel | emissive window | steady rain | 0.343 | 0.151 | #FFB16D | metal | reference photo required |
| RB001-SLW-0637 | painted steel | emissive window | heavy rain | 0.341 | 0.07 | #FFB16D | metal | reference photo required |
| RB001-SLW-0638 | painted steel | emissive window | monsoon storm | 0.341 | 0.03 | #FFB16D | metal | reference photo required |
| RB001-SLW-0639 | painted steel | emissive window | after rain | 0.344 | 0.131 | #FFB16D | metal | reference photo required |
| RB001-SLW-0640 | painted steel | emissive window | sea fog | 0.347 | 0.369 | #FFB16D | metal | reference photo required |
| RB001-SLW-0641 | glass | sodium streetlight | clear | 0.04 | 0.05 | #FF8B14 | glass | reference photo required |
| RB001-SLW-0642 | glass | sodium streetlight | humid haze | 0.04 | 0.07 | #FF8B14 | glass | reference photo required |
| RB001-SLW-0643 | glass | sodium streetlight | drizzle | 0.04 | 0.097 | #FF8B14 | glass | reference photo required |
| RB001-SLW-0644 | glass | sodium streetlight | steady rain | 0.04 | 0.098 | #FF8B14 | glass | reference photo required |
| RB001-SLW-0645 | glass | sodium streetlight | heavy rain | 0.04 | 0.068 | #FF8B14 | glass | reference photo required |
| RB001-SLW-0646 | glass | sodium streetlight | monsoon storm | 0.04 | 0.03 | #FF8B14 | glass | reference photo required |
| RB001-SLW-0647 | glass | sodium streetlight | after rain | 0.04 | 0.074 | #FF8B14 | glass | reference photo required |
| RB001-SLW-0648 | glass | sodium streetlight | sea fog | 0.04 | 0.083 | #FF8B14 | glass | reference photo required |
| RB001-SLW-0649 | glass | LED streetlight | clear | 0.04 | 0.05 | #FFD9BB | glass | reference photo required |
| RB001-SLW-0650 | glass | LED streetlight | humid haze | 0.04 | 0.07 | #FFD9BB | glass | reference photo required |
| RB001-SLW-0651 | glass | LED streetlight | drizzle | 0.04 | 0.097 | #FFD9BB | glass | reference photo required |
| RB001-SLW-0652 | glass | LED streetlight | steady rain | 0.04 | 0.098 | #FFD9BB | glass | reference photo required |
| RB001-SLW-0653 | glass | LED streetlight | heavy rain | 0.04 | 0.068 | #FFD9BB | glass | reference photo required |
| RB001-SLW-0654 | glass | LED streetlight | monsoon storm | 0.04 | 0.03 | #FFD9BB | glass | reference photo required |
| RB001-SLW-0655 | glass | LED streetlight | after rain | 0.04 | 0.074 | #FFD9BB | glass | reference photo required |
| RB001-SLW-0656 | glass | LED streetlight | sea fog | 0.04 | 0.083 | #FFD9BB | glass | reference photo required |
| RB001-SLW-0657 | glass | tube light | clear | 0.04 | 0.05 | #FFFEFA | glass | reference photo required |
| RB001-SLW-0658 | glass | tube light | humid haze | 0.04 | 0.07 | #FFFEFA | glass | reference photo required |
| RB001-SLW-0659 | glass | tube light | drizzle | 0.04 | 0.097 | #FFFEFA | glass | reference photo required |
| RB001-SLW-0660 | glass | tube light | steady rain | 0.04 | 0.098 | #FFFEFA | glass | reference photo required |
| RB001-SLW-0661 | glass | tube light | heavy rain | 0.04 | 0.068 | #FFFEFA | glass | reference photo required |
| RB001-SLW-0662 | glass | tube light | monsoon storm | 0.04 | 0.03 | #FFFEFA | glass | reference photo required |
| RB001-SLW-0663 | glass | tube light | after rain | 0.04 | 0.074 | #FFFEFA | glass | reference photo required |
| RB001-SLW-0664 | glass | tube light | sea fog | 0.04 | 0.083 | #FFFEFA | glass | reference photo required |
| RB001-SLW-0665 | glass | neon sign | clear | 0.04 | 0.05 | varies | glass | reference photo required |
| RB001-SLW-0666 | glass | neon sign | humid haze | 0.04 | 0.07 | varies | glass | reference photo required |
| RB001-SLW-0667 | glass | neon sign | drizzle | 0.04 | 0.097 | varies | glass | reference photo required |
| RB001-SLW-0668 | glass | neon sign | steady rain | 0.04 | 0.098 | varies | glass | reference photo required |
| RB001-SLW-0669 | glass | neon sign | heavy rain | 0.04 | 0.068 | varies | glass | reference photo required |
| RB001-SLW-0670 | glass | neon sign | monsoon storm | 0.04 | 0.03 | varies | glass | reference photo required |
| RB001-SLW-0671 | glass | neon sign | after rain | 0.04 | 0.074 | varies | glass | reference photo required |
| RB001-SLW-0672 | glass | neon sign | sea fog | 0.04 | 0.083 | varies | glass | reference photo required |
| RB001-SLW-0673 | glass | car headlight | clear | 0.04 | 0.05 | #FFD5B3 | glass | reference photo required |
| RB001-SLW-0674 | glass | car headlight | humid haze | 0.04 | 0.07 | #FFD5B3 | glass | reference photo required |
| RB001-SLW-0675 | glass | car headlight | drizzle | 0.04 | 0.097 | #FFD5B3 | glass | reference photo required |
| RB001-SLW-0676 | glass | car headlight | steady rain | 0.04 | 0.098 | #FFD5B3 | glass | reference photo required |
| RB001-SLW-0677 | glass | car headlight | heavy rain | 0.04 | 0.068 | #FFD5B3 | glass | reference photo required |
| RB001-SLW-0678 | glass | car headlight | monsoon storm | 0.04 | 0.03 | #FFD5B3 | glass | reference photo required |
| RB001-SLW-0679 | glass | car headlight | after rain | 0.04 | 0.074 | #FFD5B3 | glass | reference photo required |
| RB001-SLW-0680 | glass | car headlight | sea fog | 0.04 | 0.083 | #FFD5B3 | glass | reference photo required |
| RB001-SLW-0681 | glass | flashlight | clear | 0.04 | 0.05 | #FFEDDE | glass | reference photo required |
| RB001-SLW-0682 | glass | flashlight | humid haze | 0.04 | 0.07 | #FFEDDE | glass | reference photo required |
| RB001-SLW-0683 | glass | flashlight | drizzle | 0.04 | 0.097 | #FFEDDE | glass | reference photo required |
| RB001-SLW-0684 | glass | flashlight | steady rain | 0.04 | 0.098 | #FFEDDE | glass | reference photo required |
| RB001-SLW-0685 | glass | flashlight | heavy rain | 0.04 | 0.068 | #FFEDDE | glass | reference photo required |
| RB001-SLW-0686 | glass | flashlight | monsoon storm | 0.04 | 0.03 | #FFEDDE | glass | reference photo required |
| RB001-SLW-0687 | glass | flashlight | after rain | 0.04 | 0.074 | #FFEDDE | glass | reference photo required |
| RB001-SLW-0688 | glass | flashlight | sea fog | 0.04 | 0.083 | #FFEDDE | glass | reference photo required |
| RB001-SLW-0689 | glass | fire barrel | clear | 0.04 | 0.05 | #FF8100 | glass | reference photo required |
| RB001-SLW-0690 | glass | fire barrel | humid haze | 0.04 | 0.07 | #FF8100 | glass | reference photo required |
| RB001-SLW-0691 | glass | fire barrel | drizzle | 0.04 | 0.097 | #FF8100 | glass | reference photo required |
| RB001-SLW-0692 | glass | fire barrel | steady rain | 0.04 | 0.098 | #FF8100 | glass | reference photo required |
| RB001-SLW-0693 | glass | fire barrel | heavy rain | 0.04 | 0.068 | #FF8100 | glass | reference photo required |
| RB001-SLW-0694 | glass | fire barrel | monsoon storm | 0.04 | 0.03 | #FF8100 | glass | reference photo required |
| RB001-SLW-0695 | glass | fire barrel | after rain | 0.04 | 0.074 | #FF8100 | glass | reference photo required |
| RB001-SLW-0696 | glass | fire barrel | sea fog | 0.04 | 0.083 | #FF8100 | glass | reference photo required |
| RB001-SLW-0697 | glass | lightning | clear | 0.04 | 0.05 | #E5EAFF | glass | reference photo required |
| RB001-SLW-0698 | glass | lightning | humid haze | 0.04 | 0.07 | #E5EAFF | glass | reference photo required |
| RB001-SLW-0699 | glass | lightning | drizzle | 0.04 | 0.097 | #E5EAFF | glass | reference photo required |
| RB001-SLW-0700 | glass | lightning | steady rain | 0.04 | 0.098 | #E5EAFF | glass | reference photo required |
| RB001-SLW-0701 | glass | lightning | heavy rain | 0.04 | 0.068 | #E5EAFF | glass | reference photo required |
| RB001-SLW-0702 | glass | lightning | monsoon storm | 0.04 | 0.03 | #E5EAFF | glass | reference photo required |
| RB001-SLW-0703 | glass | lightning | after rain | 0.04 | 0.074 | #E5EAFF | glass | reference photo required |
| RB001-SLW-0704 | glass | lightning | sea fog | 0.04 | 0.083 | #E5EAFF | glass | reference photo required |
| RB001-SLW-0705 | glass | moonlight | clear | 0.04 | 0.05 | #FFD0AA | glass | reference photo required |
| RB001-SLW-0706 | glass | moonlight | humid haze | 0.04 | 0.07 | #FFD0AA | glass | reference photo required |
| RB001-SLW-0707 | glass | moonlight | drizzle | 0.04 | 0.097 | #FFD0AA | glass | reference photo required |
| RB001-SLW-0708 | glass | moonlight | steady rain | 0.04 | 0.098 | #FFD0AA | glass | reference photo required |
| RB001-SLW-0709 | glass | moonlight | heavy rain | 0.04 | 0.068 | #FFD0AA | glass | reference photo required |
| RB001-SLW-0710 | glass | moonlight | monsoon storm | 0.04 | 0.03 | #FFD0AA | glass | reference photo required |
| RB001-SLW-0711 | glass | moonlight | after rain | 0.04 | 0.074 | #FFD0AA | glass | reference photo required |
| RB001-SLW-0712 | glass | moonlight | sea fog | 0.04 | 0.083 | #FFD0AA | glass | reference photo required |
| RB001-SLW-0713 | glass | emissive window | clear | 0.04 | 0.05 | #FFB16D | glass | reference photo required |
| RB001-SLW-0714 | glass | emissive window | humid haze | 0.04 | 0.07 | #FFB16D | glass | reference photo required |
| RB001-SLW-0715 | glass | emissive window | drizzle | 0.04 | 0.097 | #FFB16D | glass | reference photo required |
| RB001-SLW-0716 | glass | emissive window | steady rain | 0.04 | 0.098 | #FFB16D | glass | reference photo required |
| RB001-SLW-0717 | glass | emissive window | heavy rain | 0.04 | 0.068 | #FFB16D | glass | reference photo required |
| RB001-SLW-0718 | glass | emissive window | monsoon storm | 0.04 | 0.03 | #FFB16D | glass | reference photo required |
| RB001-SLW-0719 | glass | emissive window | after rain | 0.04 | 0.074 | #FFB16D | glass | reference photo required |
| RB001-SLW-0720 | glass | emissive window | sea fog | 0.04 | 0.083 | #FFB16D | glass | reference photo required |
| RB001-SLW-0721 | old wood | sodium streetlight | clear | 0.18 | 0.8 | #FF8B14 | wood | reference photo required |
| RB001-SLW-0722 | old wood | sodium streetlight | humid haze | 0.172 | 0.735 | #FF8B14 | wood | reference photo required |
| RB001-SLW-0723 | old wood | sodium streetlight | drizzle | 0.156 | 0.518 | #FF8B14 | wood | reference photo required |
| RB001-SLW-0724 | old wood | sodium streetlight | steady rain | 0.137 | 0.263 | #FF8B14 | wood | reference photo required |
| RB001-SLW-0725 | old wood | sodium streetlight | heavy rain | 0.126 | 0.114 | #FF8B14 | wood | reference photo required |
| RB001-SLW-0726 | old wood | sodium streetlight | monsoon storm | 0.126 | 0.03 | #FF8B14 | wood | reference photo required |
| RB001-SLW-0727 | old wood | sodium streetlight | after rain | 0.142 | 0.216 | #FF8B14 | wood | reference photo required |
| RB001-SLW-0728 | old wood | sodium streetlight | sea fog | 0.164 | 0.606 | #FF8B14 | wood | reference photo required |
| RB001-SLW-0729 | old wood | LED streetlight | clear | 0.18 | 0.8 | #FFD9BB | wood | reference photo required |
| RB001-SLW-0730 | old wood | LED streetlight | humid haze | 0.172 | 0.735 | #FFD9BB | wood | reference photo required |
| RB001-SLW-0731 | old wood | LED streetlight | drizzle | 0.156 | 0.518 | #FFD9BB | wood | reference photo required |
| RB001-SLW-0732 | old wood | LED streetlight | steady rain | 0.137 | 0.263 | #FFD9BB | wood | reference photo required |
| RB001-SLW-0733 | old wood | LED streetlight | heavy rain | 0.126 | 0.114 | #FFD9BB | wood | reference photo required |
| RB001-SLW-0734 | old wood | LED streetlight | monsoon storm | 0.126 | 0.03 | #FFD9BB | wood | reference photo required |
| RB001-SLW-0735 | old wood | LED streetlight | after rain | 0.142 | 0.216 | #FFD9BB | wood | reference photo required |
| RB001-SLW-0736 | old wood | LED streetlight | sea fog | 0.164 | 0.606 | #FFD9BB | wood | reference photo required |
| RB001-SLW-0737 | old wood | tube light | clear | 0.18 | 0.8 | #FFFEFA | wood | reference photo required |
| RB001-SLW-0738 | old wood | tube light | humid haze | 0.172 | 0.735 | #FFFEFA | wood | reference photo required |
| RB001-SLW-0739 | old wood | tube light | drizzle | 0.156 | 0.518 | #FFFEFA | wood | reference photo required |
| RB001-SLW-0740 | old wood | tube light | steady rain | 0.137 | 0.263 | #FFFEFA | wood | reference photo required |
| RB001-SLW-0741 | old wood | tube light | heavy rain | 0.126 | 0.114 | #FFFEFA | wood | reference photo required |
| RB001-SLW-0742 | old wood | tube light | monsoon storm | 0.126 | 0.03 | #FFFEFA | wood | reference photo required |
| RB001-SLW-0743 | old wood | tube light | after rain | 0.142 | 0.216 | #FFFEFA | wood | reference photo required |
| RB001-SLW-0744 | old wood | tube light | sea fog | 0.164 | 0.606 | #FFFEFA | wood | reference photo required |
| RB001-SLW-0745 | old wood | neon sign | clear | 0.18 | 0.8 | varies | wood | reference photo required |
| RB001-SLW-0746 | old wood | neon sign | humid haze | 0.172 | 0.735 | varies | wood | reference photo required |
| RB001-SLW-0747 | old wood | neon sign | drizzle | 0.156 | 0.518 | varies | wood | reference photo required |
| RB001-SLW-0748 | old wood | neon sign | steady rain | 0.137 | 0.263 | varies | wood | reference photo required |
| RB001-SLW-0749 | old wood | neon sign | heavy rain | 0.126 | 0.114 | varies | wood | reference photo required |
| RB001-SLW-0750 | old wood | neon sign | monsoon storm | 0.126 | 0.03 | varies | wood | reference photo required |
| RB001-SLW-0751 | old wood | neon sign | after rain | 0.142 | 0.216 | varies | wood | reference photo required |
| RB001-SLW-0752 | old wood | neon sign | sea fog | 0.164 | 0.606 | varies | wood | reference photo required |
| RB001-SLW-0753 | old wood | car headlight | clear | 0.18 | 0.8 | #FFD5B3 | wood | reference photo required |
| RB001-SLW-0754 | old wood | car headlight | humid haze | 0.172 | 0.735 | #FFD5B3 | wood | reference photo required |
| RB001-SLW-0755 | old wood | car headlight | drizzle | 0.156 | 0.518 | #FFD5B3 | wood | reference photo required |
| RB001-SLW-0756 | old wood | car headlight | steady rain | 0.137 | 0.263 | #FFD5B3 | wood | reference photo required |
| RB001-SLW-0757 | old wood | car headlight | heavy rain | 0.126 | 0.114 | #FFD5B3 | wood | reference photo required |
| RB001-SLW-0758 | old wood | car headlight | monsoon storm | 0.126 | 0.03 | #FFD5B3 | wood | reference photo required |
| RB001-SLW-0759 | old wood | car headlight | after rain | 0.142 | 0.216 | #FFD5B3 | wood | reference photo required |
| RB001-SLW-0760 | old wood | car headlight | sea fog | 0.164 | 0.606 | #FFD5B3 | wood | reference photo required |
| RB001-SLW-0761 | old wood | flashlight | clear | 0.18 | 0.8 | #FFEDDE | wood | reference photo required |
| RB001-SLW-0762 | old wood | flashlight | humid haze | 0.172 | 0.735 | #FFEDDE | wood | reference photo required |
| RB001-SLW-0763 | old wood | flashlight | drizzle | 0.156 | 0.518 | #FFEDDE | wood | reference photo required |
| RB001-SLW-0764 | old wood | flashlight | steady rain | 0.137 | 0.263 | #FFEDDE | wood | reference photo required |
| RB001-SLW-0765 | old wood | flashlight | heavy rain | 0.126 | 0.114 | #FFEDDE | wood | reference photo required |
| RB001-SLW-0766 | old wood | flashlight | monsoon storm | 0.126 | 0.03 | #FFEDDE | wood | reference photo required |
| RB001-SLW-0767 | old wood | flashlight | after rain | 0.142 | 0.216 | #FFEDDE | wood | reference photo required |
| RB001-SLW-0768 | old wood | flashlight | sea fog | 0.164 | 0.606 | #FFEDDE | wood | reference photo required |
| RB001-SLW-0769 | old wood | fire barrel | clear | 0.18 | 0.8 | #FF8100 | wood | reference photo required |
| RB001-SLW-0770 | old wood | fire barrel | humid haze | 0.172 | 0.735 | #FF8100 | wood | reference photo required |
| RB001-SLW-0771 | old wood | fire barrel | drizzle | 0.156 | 0.518 | #FF8100 | wood | reference photo required |
| RB001-SLW-0772 | old wood | fire barrel | steady rain | 0.137 | 0.263 | #FF8100 | wood | reference photo required |
| RB001-SLW-0773 | old wood | fire barrel | heavy rain | 0.126 | 0.114 | #FF8100 | wood | reference photo required |
| RB001-SLW-0774 | old wood | fire barrel | monsoon storm | 0.126 | 0.03 | #FF8100 | wood | reference photo required |
| RB001-SLW-0775 | old wood | fire barrel | after rain | 0.142 | 0.216 | #FF8100 | wood | reference photo required |
| RB001-SLW-0776 | old wood | fire barrel | sea fog | 0.164 | 0.606 | #FF8100 | wood | reference photo required |
| RB001-SLW-0777 | old wood | lightning | clear | 0.18 | 0.8 | #E5EAFF | wood | reference photo required |
| RB001-SLW-0778 | old wood | lightning | humid haze | 0.172 | 0.735 | #E5EAFF | wood | reference photo required |
| RB001-SLW-0779 | old wood | lightning | drizzle | 0.156 | 0.518 | #E5EAFF | wood | reference photo required |
| RB001-SLW-0780 | old wood | lightning | steady rain | 0.137 | 0.263 | #E5EAFF | wood | reference photo required |
| RB001-SLW-0781 | old wood | lightning | heavy rain | 0.126 | 0.114 | #E5EAFF | wood | reference photo required |
| RB001-SLW-0782 | old wood | lightning | monsoon storm | 0.126 | 0.03 | #E5EAFF | wood | reference photo required |
| RB001-SLW-0783 | old wood | lightning | after rain | 0.142 | 0.216 | #E5EAFF | wood | reference photo required |
| RB001-SLW-0784 | old wood | lightning | sea fog | 0.164 | 0.606 | #E5EAFF | wood | reference photo required |
| RB001-SLW-0785 | old wood | moonlight | clear | 0.18 | 0.8 | #FFD0AA | wood | reference photo required |
| RB001-SLW-0786 | old wood | moonlight | humid haze | 0.172 | 0.735 | #FFD0AA | wood | reference photo required |
| RB001-SLW-0787 | old wood | moonlight | drizzle | 0.156 | 0.518 | #FFD0AA | wood | reference photo required |
| RB001-SLW-0788 | old wood | moonlight | steady rain | 0.137 | 0.263 | #FFD0AA | wood | reference photo required |
| RB001-SLW-0789 | old wood | moonlight | heavy rain | 0.126 | 0.114 | #FFD0AA | wood | reference photo required |
| RB001-SLW-0790 | old wood | moonlight | monsoon storm | 0.126 | 0.03 | #FFD0AA | wood | reference photo required |
| RB001-SLW-0791 | old wood | moonlight | after rain | 0.142 | 0.216 | #FFD0AA | wood | reference photo required |
| RB001-SLW-0792 | old wood | moonlight | sea fog | 0.164 | 0.606 | #FFD0AA | wood | reference photo required |
| RB001-SLW-0793 | old wood | emissive window | clear | 0.18 | 0.8 | #FFB16D | wood | reference photo required |
| RB001-SLW-0794 | old wood | emissive window | humid haze | 0.172 | 0.735 | #FFB16D | wood | reference photo required |
| RB001-SLW-0795 | old wood | emissive window | drizzle | 0.156 | 0.518 | #FFB16D | wood | reference photo required |
| RB001-SLW-0796 | old wood | emissive window | steady rain | 0.137 | 0.263 | #FFB16D | wood | reference photo required |
| RB001-SLW-0797 | old wood | emissive window | heavy rain | 0.126 | 0.114 | #FFB16D | wood | reference photo required |
| RB001-SLW-0798 | old wood | emissive window | monsoon storm | 0.126 | 0.03 | #FFB16D | wood | reference photo required |
| RB001-SLW-0799 | old wood | emissive window | after rain | 0.142 | 0.216 | #FFB16D | wood | reference photo required |
| RB001-SLW-0800 | old wood | emissive window | sea fog | 0.164 | 0.606 | #FFB16D | wood | reference photo required |
| RB001-SLW-0801 | mud | sodium streetlight | clear | 0.12 | 0.7 | #FF8B14 | mud | reference photo required |
| RB001-SLW-0802 | mud | sodium streetlight | humid haze | 0.112 | 0.657 | #FF8B14 | mud | reference photo required |
| RB001-SLW-0803 | mud | sodium streetlight | drizzle | 0.096 | 0.49 | #FF8B14 | mud | reference photo required |
| RB001-SLW-0804 | mud | sodium streetlight | steady rain | 0.077 | 0.273 | #FF8B14 | mud | reference photo required |
| RB001-SLW-0805 | mud | sodium streetlight | heavy rain | 0.066 | 0.126 | #FF8B14 | mud | reference photo required |
| RB001-SLW-0806 | mud | sodium streetlight | monsoon storm | 0.066 | 0.03 | #FF8B14 | mud | reference photo required |
| RB001-SLW-0807 | mud | sodium streetlight | after rain | 0.082 | 0.218 | #FF8B14 | mud | reference photo required |
| RB001-SLW-0808 | mud | sodium streetlight | sea fog | 0.104 | 0.556 | #FF8B14 | mud | reference photo required |
| RB001-SLW-0809 | mud | LED streetlight | clear | 0.12 | 0.7 | #FFD9BB | mud | reference photo required |
| RB001-SLW-0810 | mud | LED streetlight | humid haze | 0.112 | 0.657 | #FFD9BB | mud | reference photo required |
| RB001-SLW-0811 | mud | LED streetlight | drizzle | 0.096 | 0.49 | #FFD9BB | mud | reference photo required |
| RB001-SLW-0812 | mud | LED streetlight | steady rain | 0.077 | 0.273 | #FFD9BB | mud | reference photo required |
| RB001-SLW-0813 | mud | LED streetlight | heavy rain | 0.066 | 0.126 | #FFD9BB | mud | reference photo required |
| RB001-SLW-0814 | mud | LED streetlight | monsoon storm | 0.066 | 0.03 | #FFD9BB | mud | reference photo required |
| RB001-SLW-0815 | mud | LED streetlight | after rain | 0.082 | 0.218 | #FFD9BB | mud | reference photo required |
| RB001-SLW-0816 | mud | LED streetlight | sea fog | 0.104 | 0.556 | #FFD9BB | mud | reference photo required |
| RB001-SLW-0817 | mud | tube light | clear | 0.12 | 0.7 | #FFFEFA | mud | reference photo required |
| RB001-SLW-0818 | mud | tube light | humid haze | 0.112 | 0.657 | #FFFEFA | mud | reference photo required |
| RB001-SLW-0819 | mud | tube light | drizzle | 0.096 | 0.49 | #FFFEFA | mud | reference photo required |
| RB001-SLW-0820 | mud | tube light | steady rain | 0.077 | 0.273 | #FFFEFA | mud | reference photo required |
| RB001-SLW-0821 | mud | tube light | heavy rain | 0.066 | 0.126 | #FFFEFA | mud | reference photo required |
| RB001-SLW-0822 | mud | tube light | monsoon storm | 0.066 | 0.03 | #FFFEFA | mud | reference photo required |
| RB001-SLW-0823 | mud | tube light | after rain | 0.082 | 0.218 | #FFFEFA | mud | reference photo required |
| RB001-SLW-0824 | mud | tube light | sea fog | 0.104 | 0.556 | #FFFEFA | mud | reference photo required |
| RB001-SLW-0825 | mud | neon sign | clear | 0.12 | 0.7 | varies | mud | reference photo required |
| RB001-SLW-0826 | mud | neon sign | humid haze | 0.112 | 0.657 | varies | mud | reference photo required |
| RB001-SLW-0827 | mud | neon sign | drizzle | 0.096 | 0.49 | varies | mud | reference photo required |
| RB001-SLW-0828 | mud | neon sign | steady rain | 0.077 | 0.273 | varies | mud | reference photo required |
| RB001-SLW-0829 | mud | neon sign | heavy rain | 0.066 | 0.126 | varies | mud | reference photo required |
| RB001-SLW-0830 | mud | neon sign | monsoon storm | 0.066 | 0.03 | varies | mud | reference photo required |
| RB001-SLW-0831 | mud | neon sign | after rain | 0.082 | 0.218 | varies | mud | reference photo required |
| RB001-SLW-0832 | mud | neon sign | sea fog | 0.104 | 0.556 | varies | mud | reference photo required |
| RB001-SLW-0833 | mud | car headlight | clear | 0.12 | 0.7 | #FFD5B3 | mud | reference photo required |
| RB001-SLW-0834 | mud | car headlight | humid haze | 0.112 | 0.657 | #FFD5B3 | mud | reference photo required |
| RB001-SLW-0835 | mud | car headlight | drizzle | 0.096 | 0.49 | #FFD5B3 | mud | reference photo required |
| RB001-SLW-0836 | mud | car headlight | steady rain | 0.077 | 0.273 | #FFD5B3 | mud | reference photo required |
| RB001-SLW-0837 | mud | car headlight | heavy rain | 0.066 | 0.126 | #FFD5B3 | mud | reference photo required |
| RB001-SLW-0838 | mud | car headlight | monsoon storm | 0.066 | 0.03 | #FFD5B3 | mud | reference photo required |
| RB001-SLW-0839 | mud | car headlight | after rain | 0.082 | 0.218 | #FFD5B3 | mud | reference photo required |
| RB001-SLW-0840 | mud | car headlight | sea fog | 0.104 | 0.556 | #FFD5B3 | mud | reference photo required |
| RB001-SLW-0841 | mud | flashlight | clear | 0.12 | 0.7 | #FFEDDE | mud | reference photo required |
| RB001-SLW-0842 | mud | flashlight | humid haze | 0.112 | 0.657 | #FFEDDE | mud | reference photo required |
| RB001-SLW-0843 | mud | flashlight | drizzle | 0.096 | 0.49 | #FFEDDE | mud | reference photo required |
| RB001-SLW-0844 | mud | flashlight | steady rain | 0.077 | 0.273 | #FFEDDE | mud | reference photo required |
| RB001-SLW-0845 | mud | flashlight | heavy rain | 0.066 | 0.126 | #FFEDDE | mud | reference photo required |
| RB001-SLW-0846 | mud | flashlight | monsoon storm | 0.066 | 0.03 | #FFEDDE | mud | reference photo required |
| RB001-SLW-0847 | mud | flashlight | after rain | 0.082 | 0.218 | #FFEDDE | mud | reference photo required |
| RB001-SLW-0848 | mud | flashlight | sea fog | 0.104 | 0.556 | #FFEDDE | mud | reference photo required |
| RB001-SLW-0849 | mud | fire barrel | clear | 0.12 | 0.7 | #FF8100 | mud | reference photo required |
| RB001-SLW-0850 | mud | fire barrel | humid haze | 0.112 | 0.657 | #FF8100 | mud | reference photo required |
| RB001-SLW-0851 | mud | fire barrel | drizzle | 0.096 | 0.49 | #FF8100 | mud | reference photo required |
| RB001-SLW-0852 | mud | fire barrel | steady rain | 0.077 | 0.273 | #FF8100 | mud | reference photo required |
| RB001-SLW-0853 | mud | fire barrel | heavy rain | 0.066 | 0.126 | #FF8100 | mud | reference photo required |
| RB001-SLW-0854 | mud | fire barrel | monsoon storm | 0.066 | 0.03 | #FF8100 | mud | reference photo required |
| RB001-SLW-0855 | mud | fire barrel | after rain | 0.082 | 0.218 | #FF8100 | mud | reference photo required |
| RB001-SLW-0856 | mud | fire barrel | sea fog | 0.104 | 0.556 | #FF8100 | mud | reference photo required |
| RB001-SLW-0857 | mud | lightning | clear | 0.12 | 0.7 | #E5EAFF | mud | reference photo required |
| RB001-SLW-0858 | mud | lightning | humid haze | 0.112 | 0.657 | #E5EAFF | mud | reference photo required |
| RB001-SLW-0859 | mud | lightning | drizzle | 0.096 | 0.49 | #E5EAFF | mud | reference photo required |
| RB001-SLW-0860 | mud | lightning | steady rain | 0.077 | 0.273 | #E5EAFF | mud | reference photo required |
| RB001-SLW-0861 | mud | lightning | heavy rain | 0.066 | 0.126 | #E5EAFF | mud | reference photo required |
| RB001-SLW-0862 | mud | lightning | monsoon storm | 0.066 | 0.03 | #E5EAFF | mud | reference photo required |
| RB001-SLW-0863 | mud | lightning | after rain | 0.082 | 0.218 | #E5EAFF | mud | reference photo required |
| RB001-SLW-0864 | mud | lightning | sea fog | 0.104 | 0.556 | #E5EAFF | mud | reference photo required |
| RB001-SLW-0865 | mud | moonlight | clear | 0.12 | 0.7 | #FFD0AA | mud | reference photo required |
| RB001-SLW-0866 | mud | moonlight | humid haze | 0.112 | 0.657 | #FFD0AA | mud | reference photo required |
| RB001-SLW-0867 | mud | moonlight | drizzle | 0.096 | 0.49 | #FFD0AA | mud | reference photo required |
| RB001-SLW-0868 | mud | moonlight | steady rain | 0.077 | 0.273 | #FFD0AA | mud | reference photo required |
| RB001-SLW-0869 | mud | moonlight | heavy rain | 0.066 | 0.126 | #FFD0AA | mud | reference photo required |
| RB001-SLW-0870 | mud | moonlight | monsoon storm | 0.066 | 0.03 | #FFD0AA | mud | reference photo required |
| RB001-SLW-0871 | mud | moonlight | after rain | 0.082 | 0.218 | #FFD0AA | mud | reference photo required |
| RB001-SLW-0872 | mud | moonlight | sea fog | 0.104 | 0.556 | #FFD0AA | mud | reference photo required |
| RB001-SLW-0873 | mud | emissive window | clear | 0.12 | 0.7 | #FFB16D | mud | reference photo required |
| RB001-SLW-0874 | mud | emissive window | humid haze | 0.112 | 0.657 | #FFB16D | mud | reference photo required |
| RB001-SLW-0875 | mud | emissive window | drizzle | 0.096 | 0.49 | #FFB16D | mud | reference photo required |
| RB001-SLW-0876 | mud | emissive window | steady rain | 0.077 | 0.273 | #FFB16D | mud | reference photo required |
| RB001-SLW-0877 | mud | emissive window | heavy rain | 0.066 | 0.126 | #FFB16D | mud | reference photo required |
| RB001-SLW-0878 | mud | emissive window | monsoon storm | 0.066 | 0.03 | #FFB16D | mud | reference photo required |
| RB001-SLW-0879 | mud | emissive window | after rain | 0.082 | 0.218 | #FFB16D | mud | reference photo required |
| RB001-SLW-0880 | mud | emissive window | sea fog | 0.104 | 0.556 | #FFB16D | mud | reference photo required |
| RB001-SLW-0881 | sand | sodium streetlight | clear | 0.4 | 0.95 | #FF8B14 | sand | reference photo required |
| RB001-SLW-0882 | sand | sodium streetlight | humid haze | 0.376 | 0.881 | #FF8B14 | sand | reference photo required |
| RB001-SLW-0883 | sand | sodium streetlight | drizzle | 0.328 | 0.635 | #FF8B14 | sand | reference photo required |
| RB001-SLW-0884 | sand | sodium streetlight | steady rain | 0.272 | 0.333 | #FF8B14 | sand | reference photo required |
| RB001-SLW-0885 | sand | sodium streetlight | heavy rain | 0.24 | 0.145 | #FF8B14 | sand | reference photo required |
| RB001-SLW-0886 | sand | sodium streetlight | monsoon storm | 0.24 | 0.03 | #FF8B14 | sand | reference photo required |
| RB001-SLW-0887 | sand | sodium streetlight | after rain | 0.288 | 0.269 | #FF8B14 | sand | reference photo required |
| RB001-SLW-0888 | sand | sodium streetlight | sea fog | 0.352 | 0.733 | #FF8B14 | sand | reference photo required |
| RB001-SLW-0889 | sand | LED streetlight | clear | 0.4 | 0.95 | #FFD9BB | sand | reference photo required |
| RB001-SLW-0890 | sand | LED streetlight | humid haze | 0.376 | 0.881 | #FFD9BB | sand | reference photo required |
| RB001-SLW-0891 | sand | LED streetlight | drizzle | 0.328 | 0.635 | #FFD9BB | sand | reference photo required |
| RB001-SLW-0892 | sand | LED streetlight | steady rain | 0.272 | 0.333 | #FFD9BB | sand | reference photo required |
| RB001-SLW-0893 | sand | LED streetlight | heavy rain | 0.24 | 0.145 | #FFD9BB | sand | reference photo required |
| RB001-SLW-0894 | sand | LED streetlight | monsoon storm | 0.24 | 0.03 | #FFD9BB | sand | reference photo required |
| RB001-SLW-0895 | sand | LED streetlight | after rain | 0.288 | 0.269 | #FFD9BB | sand | reference photo required |
| RB001-SLW-0896 | sand | LED streetlight | sea fog | 0.352 | 0.733 | #FFD9BB | sand | reference photo required |
| RB001-SLW-0897 | sand | tube light | clear | 0.4 | 0.95 | #FFFEFA | sand | reference photo required |
| RB001-SLW-0898 | sand | tube light | humid haze | 0.376 | 0.881 | #FFFEFA | sand | reference photo required |
| RB001-SLW-0899 | sand | tube light | drizzle | 0.328 | 0.635 | #FFFEFA | sand | reference photo required |
| RB001-SLW-0900 | sand | tube light | steady rain | 0.272 | 0.333 | #FFFEFA | sand | reference photo required |
| RB001-SLW-0901 | sand | tube light | heavy rain | 0.24 | 0.145 | #FFFEFA | sand | reference photo required |
| RB001-SLW-0902 | sand | tube light | monsoon storm | 0.24 | 0.03 | #FFFEFA | sand | reference photo required |
| RB001-SLW-0903 | sand | tube light | after rain | 0.288 | 0.269 | #FFFEFA | sand | reference photo required |
| RB001-SLW-0904 | sand | tube light | sea fog | 0.352 | 0.733 | #FFFEFA | sand | reference photo required |
| RB001-SLW-0905 | sand | neon sign | clear | 0.4 | 0.95 | varies | sand | reference photo required |
| RB001-SLW-0906 | sand | neon sign | humid haze | 0.376 | 0.881 | varies | sand | reference photo required |
| RB001-SLW-0907 | sand | neon sign | drizzle | 0.328 | 0.635 | varies | sand | reference photo required |
| RB001-SLW-0908 | sand | neon sign | steady rain | 0.272 | 0.333 | varies | sand | reference photo required |
| RB001-SLW-0909 | sand | neon sign | heavy rain | 0.24 | 0.145 | varies | sand | reference photo required |
| RB001-SLW-0910 | sand | neon sign | monsoon storm | 0.24 | 0.03 | varies | sand | reference photo required |
| RB001-SLW-0911 | sand | neon sign | after rain | 0.288 | 0.269 | varies | sand | reference photo required |
| RB001-SLW-0912 | sand | neon sign | sea fog | 0.352 | 0.733 | varies | sand | reference photo required |
| RB001-SLW-0913 | sand | car headlight | clear | 0.4 | 0.95 | #FFD5B3 | sand | reference photo required |
| RB001-SLW-0914 | sand | car headlight | humid haze | 0.376 | 0.881 | #FFD5B3 | sand | reference photo required |
| RB001-SLW-0915 | sand | car headlight | drizzle | 0.328 | 0.635 | #FFD5B3 | sand | reference photo required |
| RB001-SLW-0916 | sand | car headlight | steady rain | 0.272 | 0.333 | #FFD5B3 | sand | reference photo required |
| RB001-SLW-0917 | sand | car headlight | heavy rain | 0.24 | 0.145 | #FFD5B3 | sand | reference photo required |
| RB001-SLW-0918 | sand | car headlight | monsoon storm | 0.24 | 0.03 | #FFD5B3 | sand | reference photo required |
| RB001-SLW-0919 | sand | car headlight | after rain | 0.288 | 0.269 | #FFD5B3 | sand | reference photo required |
| RB001-SLW-0920 | sand | car headlight | sea fog | 0.352 | 0.733 | #FFD5B3 | sand | reference photo required |
| RB001-SLW-0921 | sand | flashlight | clear | 0.4 | 0.95 | #FFEDDE | sand | reference photo required |
| RB001-SLW-0922 | sand | flashlight | humid haze | 0.376 | 0.881 | #FFEDDE | sand | reference photo required |
| RB001-SLW-0923 | sand | flashlight | drizzle | 0.328 | 0.635 | #FFEDDE | sand | reference photo required |
| RB001-SLW-0924 | sand | flashlight | steady rain | 0.272 | 0.333 | #FFEDDE | sand | reference photo required |
| RB001-SLW-0925 | sand | flashlight | heavy rain | 0.24 | 0.145 | #FFEDDE | sand | reference photo required |
| RB001-SLW-0926 | sand | flashlight | monsoon storm | 0.24 | 0.03 | #FFEDDE | sand | reference photo required |
| RB001-SLW-0927 | sand | flashlight | after rain | 0.288 | 0.269 | #FFEDDE | sand | reference photo required |
| RB001-SLW-0928 | sand | flashlight | sea fog | 0.352 | 0.733 | #FFEDDE | sand | reference photo required |
| RB001-SLW-0929 | sand | fire barrel | clear | 0.4 | 0.95 | #FF8100 | sand | reference photo required |
| RB001-SLW-0930 | sand | fire barrel | humid haze | 0.376 | 0.881 | #FF8100 | sand | reference photo required |
| RB001-SLW-0931 | sand | fire barrel | drizzle | 0.328 | 0.635 | #FF8100 | sand | reference photo required |
| RB001-SLW-0932 | sand | fire barrel | steady rain | 0.272 | 0.333 | #FF8100 | sand | reference photo required |
| RB001-SLW-0933 | sand | fire barrel | heavy rain | 0.24 | 0.145 | #FF8100 | sand | reference photo required |
| RB001-SLW-0934 | sand | fire barrel | monsoon storm | 0.24 | 0.03 | #FF8100 | sand | reference photo required |
| RB001-SLW-0935 | sand | fire barrel | after rain | 0.288 | 0.269 | #FF8100 | sand | reference photo required |
| RB001-SLW-0936 | sand | fire barrel | sea fog | 0.352 | 0.733 | #FF8100 | sand | reference photo required |
| RB001-SLW-0937 | sand | lightning | clear | 0.4 | 0.95 | #E5EAFF | sand | reference photo required |
| RB001-SLW-0938 | sand | lightning | humid haze | 0.376 | 0.881 | #E5EAFF | sand | reference photo required |
| RB001-SLW-0939 | sand | lightning | drizzle | 0.328 | 0.635 | #E5EAFF | sand | reference photo required |
| RB001-SLW-0940 | sand | lightning | steady rain | 0.272 | 0.333 | #E5EAFF | sand | reference photo required |
| RB001-SLW-0941 | sand | lightning | heavy rain | 0.24 | 0.145 | #E5EAFF | sand | reference photo required |
| RB001-SLW-0942 | sand | lightning | monsoon storm | 0.24 | 0.03 | #E5EAFF | sand | reference photo required |
| RB001-SLW-0943 | sand | lightning | after rain | 0.288 | 0.269 | #E5EAFF | sand | reference photo required |
| RB001-SLW-0944 | sand | lightning | sea fog | 0.352 | 0.733 | #E5EAFF | sand | reference photo required |
| RB001-SLW-0945 | sand | moonlight | clear | 0.4 | 0.95 | #FFD0AA | sand | reference photo required |
| RB001-SLW-0946 | sand | moonlight | humid haze | 0.376 | 0.881 | #FFD0AA | sand | reference photo required |
| RB001-SLW-0947 | sand | moonlight | drizzle | 0.328 | 0.635 | #FFD0AA | sand | reference photo required |
| RB001-SLW-0948 | sand | moonlight | steady rain | 0.272 | 0.333 | #FFD0AA | sand | reference photo required |
| RB001-SLW-0949 | sand | moonlight | heavy rain | 0.24 | 0.145 | #FFD0AA | sand | reference photo required |
| RB001-SLW-0950 | sand | moonlight | monsoon storm | 0.24 | 0.03 | #FFD0AA | sand | reference photo required |
| RB001-SLW-0951 | sand | moonlight | after rain | 0.288 | 0.269 | #FFD0AA | sand | reference photo required |
| RB001-SLW-0952 | sand | moonlight | sea fog | 0.352 | 0.733 | #FFD0AA | sand | reference photo required |
| RB001-SLW-0953 | sand | emissive window | clear | 0.4 | 0.95 | #FFB16D | sand | reference photo required |
| RB001-SLW-0954 | sand | emissive window | humid haze | 0.376 | 0.881 | #FFB16D | sand | reference photo required |
| RB001-SLW-0955 | sand | emissive window | drizzle | 0.328 | 0.635 | #FFB16D | sand | reference photo required |
| RB001-SLW-0956 | sand | emissive window | steady rain | 0.272 | 0.333 | #FFB16D | sand | reference photo required |
| RB001-SLW-0957 | sand | emissive window | heavy rain | 0.24 | 0.145 | #FFB16D | sand | reference photo required |
| RB001-SLW-0958 | sand | emissive window | monsoon storm | 0.24 | 0.03 | #FFB16D | sand | reference photo required |
| RB001-SLW-0959 | sand | emissive window | after rain | 0.288 | 0.269 | #FFB16D | sand | reference photo required |
| RB001-SLW-0960 | sand | emissive window | sea fog | 0.352 | 0.733 | #FFB16D | sand | reference photo required |
| RB001-SLW-0961 | ceramic tile | sodium streetlight | clear | 0.5 | 0.3 | #FF8B14 | tile | reference photo required |
| RB001-SLW-0962 | ceramic tile | sodium streetlight | humid haze | 0.498 | 0.282 | #FF8B14 | tile | reference photo required |
| RB001-SLW-0963 | ceramic tile | sodium streetlight | drizzle | 0.494 | 0.215 | #FF8B14 | tile | reference photo required |
| RB001-SLW-0964 | ceramic tile | sodium streetlight | steady rain | 0.49 | 0.127 | #FF8B14 | tile | reference photo required |
| RB001-SLW-0965 | ceramic tile | sodium streetlight | heavy rain | 0.487 | 0.068 | #FF8B14 | tile | reference photo required |
| RB001-SLW-0966 | ceramic tile | sodium streetlight | monsoon storm | 0.487 | 0.03 | #FF8B14 | tile | reference photo required |
| RB001-SLW-0967 | ceramic tile | sodium streetlight | after rain | 0.491 | 0.105 | #FF8B14 | tile | reference photo required |
| RB001-SLW-0968 | ceramic tile | sodium streetlight | sea fog | 0.496 | 0.241 | #FF8B14 | tile | reference photo required |
| RB001-SLW-0969 | ceramic tile | LED streetlight | clear | 0.5 | 0.3 | #FFD9BB | tile | reference photo required |
| RB001-SLW-0970 | ceramic tile | LED streetlight | humid haze | 0.498 | 0.282 | #FFD9BB | tile | reference photo required |
| RB001-SLW-0971 | ceramic tile | LED streetlight | drizzle | 0.494 | 0.215 | #FFD9BB | tile | reference photo required |
| RB001-SLW-0972 | ceramic tile | LED streetlight | steady rain | 0.49 | 0.127 | #FFD9BB | tile | reference photo required |
| RB001-SLW-0973 | ceramic tile | LED streetlight | heavy rain | 0.487 | 0.068 | #FFD9BB | tile | reference photo required |
| RB001-SLW-0974 | ceramic tile | LED streetlight | monsoon storm | 0.487 | 0.03 | #FFD9BB | tile | reference photo required |
| RB001-SLW-0975 | ceramic tile | LED streetlight | after rain | 0.491 | 0.105 | #FFD9BB | tile | reference photo required |
| RB001-SLW-0976 | ceramic tile | LED streetlight | sea fog | 0.496 | 0.241 | #FFD9BB | tile | reference photo required |
| RB001-SLW-0977 | ceramic tile | tube light | clear | 0.5 | 0.3 | #FFFEFA | tile | reference photo required |
| RB001-SLW-0978 | ceramic tile | tube light | humid haze | 0.498 | 0.282 | #FFFEFA | tile | reference photo required |
| RB001-SLW-0979 | ceramic tile | tube light | drizzle | 0.494 | 0.215 | #FFFEFA | tile | reference photo required |
| RB001-SLW-0980 | ceramic tile | tube light | steady rain | 0.49 | 0.127 | #FFFEFA | tile | reference photo required |
| RB001-SLW-0981 | ceramic tile | tube light | heavy rain | 0.487 | 0.068 | #FFFEFA | tile | reference photo required |
| RB001-SLW-0982 | ceramic tile | tube light | monsoon storm | 0.487 | 0.03 | #FFFEFA | tile | reference photo required |
| RB001-SLW-0983 | ceramic tile | tube light | after rain | 0.491 | 0.105 | #FFFEFA | tile | reference photo required |
| RB001-SLW-0984 | ceramic tile | tube light | sea fog | 0.496 | 0.241 | #FFFEFA | tile | reference photo required |
| RB001-SLW-0985 | ceramic tile | neon sign | clear | 0.5 | 0.3 | varies | tile | reference photo required |
| RB001-SLW-0986 | ceramic tile | neon sign | humid haze | 0.498 | 0.282 | varies | tile | reference photo required |
| RB001-SLW-0987 | ceramic tile | neon sign | drizzle | 0.494 | 0.215 | varies | tile | reference photo required |
| RB001-SLW-0988 | ceramic tile | neon sign | steady rain | 0.49 | 0.127 | varies | tile | reference photo required |
| RB001-SLW-0989 | ceramic tile | neon sign | heavy rain | 0.487 | 0.068 | varies | tile | reference photo required |
| RB001-SLW-0990 | ceramic tile | neon sign | monsoon storm | 0.487 | 0.03 | varies | tile | reference photo required |
| RB001-SLW-0991 | ceramic tile | neon sign | after rain | 0.491 | 0.105 | varies | tile | reference photo required |
| RB001-SLW-0992 | ceramic tile | neon sign | sea fog | 0.496 | 0.241 | varies | tile | reference photo required |
| RB001-SLW-0993 | ceramic tile | car headlight | clear | 0.5 | 0.3 | #FFD5B3 | tile | reference photo required |
| RB001-SLW-0994 | ceramic tile | car headlight | humid haze | 0.498 | 0.282 | #FFD5B3 | tile | reference photo required |
| RB001-SLW-0995 | ceramic tile | car headlight | drizzle | 0.494 | 0.215 | #FFD5B3 | tile | reference photo required |
| RB001-SLW-0996 | ceramic tile | car headlight | steady rain | 0.49 | 0.127 | #FFD5B3 | tile | reference photo required |
| RB001-SLW-0997 | ceramic tile | car headlight | heavy rain | 0.487 | 0.068 | #FFD5B3 | tile | reference photo required |
| RB001-SLW-0998 | ceramic tile | car headlight | monsoon storm | 0.487 | 0.03 | #FFD5B3 | tile | reference photo required |
| RB001-SLW-0999 | ceramic tile | car headlight | after rain | 0.491 | 0.105 | #FFD5B3 | tile | reference photo required |
| RB001-SLW-1000 | ceramic tile | car headlight | sea fog | 0.496 | 0.241 | #FFD5B3 | tile | reference photo required |
| RB001-SLW-1001 | ceramic tile | flashlight | clear | 0.5 | 0.3 | #FFEDDE | tile | reference photo required |
| RB001-SLW-1002 | ceramic tile | flashlight | humid haze | 0.498 | 0.282 | #FFEDDE | tile | reference photo required |
| RB001-SLW-1003 | ceramic tile | flashlight | drizzle | 0.494 | 0.215 | #FFEDDE | tile | reference photo required |
| RB001-SLW-1004 | ceramic tile | flashlight | steady rain | 0.49 | 0.127 | #FFEDDE | tile | reference photo required |
| RB001-SLW-1005 | ceramic tile | flashlight | heavy rain | 0.487 | 0.068 | #FFEDDE | tile | reference photo required |
| RB001-SLW-1006 | ceramic tile | flashlight | monsoon storm | 0.487 | 0.03 | #FFEDDE | tile | reference photo required |
| RB001-SLW-1007 | ceramic tile | flashlight | after rain | 0.491 | 0.105 | #FFEDDE | tile | reference photo required |
| RB001-SLW-1008 | ceramic tile | flashlight | sea fog | 0.496 | 0.241 | #FFEDDE | tile | reference photo required |
| RB001-SLW-1009 | ceramic tile | fire barrel | clear | 0.5 | 0.3 | #FF8100 | tile | reference photo required |
| RB001-SLW-1010 | ceramic tile | fire barrel | humid haze | 0.498 | 0.282 | #FF8100 | tile | reference photo required |
| RB001-SLW-1011 | ceramic tile | fire barrel | drizzle | 0.494 | 0.215 | #FF8100 | tile | reference photo required |
| RB001-SLW-1012 | ceramic tile | fire barrel | steady rain | 0.49 | 0.127 | #FF8100 | tile | reference photo required |
| RB001-SLW-1013 | ceramic tile | fire barrel | heavy rain | 0.487 | 0.068 | #FF8100 | tile | reference photo required |
| RB001-SLW-1014 | ceramic tile | fire barrel | monsoon storm | 0.487 | 0.03 | #FF8100 | tile | reference photo required |
| RB001-SLW-1015 | ceramic tile | fire barrel | after rain | 0.491 | 0.105 | #FF8100 | tile | reference photo required |
| RB001-SLW-1016 | ceramic tile | fire barrel | sea fog | 0.496 | 0.241 | #FF8100 | tile | reference photo required |
| RB001-SLW-1017 | ceramic tile | lightning | clear | 0.5 | 0.3 | #E5EAFF | tile | reference photo required |
| RB001-SLW-1018 | ceramic tile | lightning | humid haze | 0.498 | 0.282 | #E5EAFF | tile | reference photo required |
| RB001-SLW-1019 | ceramic tile | lightning | drizzle | 0.494 | 0.215 | #E5EAFF | tile | reference photo required |
| RB001-SLW-1020 | ceramic tile | lightning | steady rain | 0.49 | 0.127 | #E5EAFF | tile | reference photo required |
| RB001-SLW-1021 | ceramic tile | lightning | heavy rain | 0.487 | 0.068 | #E5EAFF | tile | reference photo required |
| RB001-SLW-1022 | ceramic tile | lightning | monsoon storm | 0.487 | 0.03 | #E5EAFF | tile | reference photo required |
| RB001-SLW-1023 | ceramic tile | lightning | after rain | 0.491 | 0.105 | #E5EAFF | tile | reference photo required |
| RB001-SLW-1024 | ceramic tile | lightning | sea fog | 0.496 | 0.241 | #E5EAFF | tile | reference photo required |
| RB001-SLW-1025 | ceramic tile | moonlight | clear | 0.5 | 0.3 | #FFD0AA | tile | reference photo required |
| RB001-SLW-1026 | ceramic tile | moonlight | humid haze | 0.498 | 0.282 | #FFD0AA | tile | reference photo required |
| RB001-SLW-1027 | ceramic tile | moonlight | drizzle | 0.494 | 0.215 | #FFD0AA | tile | reference photo required |
| RB001-SLW-1028 | ceramic tile | moonlight | steady rain | 0.49 | 0.127 | #FFD0AA | tile | reference photo required |
| RB001-SLW-1029 | ceramic tile | moonlight | heavy rain | 0.487 | 0.068 | #FFD0AA | tile | reference photo required |
| RB001-SLW-1030 | ceramic tile | moonlight | monsoon storm | 0.487 | 0.03 | #FFD0AA | tile | reference photo required |
| RB001-SLW-1031 | ceramic tile | moonlight | after rain | 0.491 | 0.105 | #FFD0AA | tile | reference photo required |
| RB001-SLW-1032 | ceramic tile | moonlight | sea fog | 0.496 | 0.241 | #FFD0AA | tile | reference photo required |
| RB001-SLW-1033 | ceramic tile | emissive window | clear | 0.5 | 0.3 | #FFB16D | tile | reference photo required |
| RB001-SLW-1034 | ceramic tile | emissive window | humid haze | 0.498 | 0.282 | #FFB16D | tile | reference photo required |
| RB001-SLW-1035 | ceramic tile | emissive window | drizzle | 0.494 | 0.215 | #FFB16D | tile | reference photo required |
| RB001-SLW-1036 | ceramic tile | emissive window | steady rain | 0.49 | 0.127 | #FFB16D | tile | reference photo required |
| RB001-SLW-1037 | ceramic tile | emissive window | heavy rain | 0.487 | 0.068 | #FFB16D | tile | reference photo required |
| RB001-SLW-1038 | ceramic tile | emissive window | monsoon storm | 0.487 | 0.03 | #FFB16D | tile | reference photo required |
| RB001-SLW-1039 | ceramic tile | emissive window | after rain | 0.491 | 0.105 | #FFB16D | tile | reference photo required |
| RB001-SLW-1040 | ceramic tile | emissive window | sea fog | 0.496 | 0.241 | #FFB16D | tile | reference photo required |
| RB001-SLW-1041 | cloth awning | sodium streetlight | clear | 0.4 | 0.95 | #FF8B14 | cloth | reference photo required |
| RB001-SLW-1042 | cloth awning | sodium streetlight | humid haze | 0.373 | 0.886 | #FF8B14 | cloth | reference photo required |
| RB001-SLW-1043 | cloth awning | sodium streetlight | drizzle | 0.319 | 0.65 | #FF8B14 | cloth | reference photo required |
| RB001-SLW-1044 | cloth awning | sodium streetlight | steady rain | 0.256 | 0.35 | #FF8B14 | cloth | reference photo required |
| RB001-SLW-1045 | cloth awning | sodium streetlight | heavy rain | 0.22 | 0.154 | #FF8B14 | cloth | reference photo required |
| RB001-SLW-1046 | cloth awning | sodium streetlight | monsoon storm | 0.22 | 0.03 | #FF8B14 | cloth | reference photo required |
| RB001-SLW-1047 | cloth awning | sodium streetlight | after rain | 0.274 | 0.279 | #FF8B14 | cloth | reference photo required |
| RB001-SLW-1048 | cloth awning | sodium streetlight | sea fog | 0.346 | 0.744 | #FF8B14 | cloth | reference photo required |
| RB001-SLW-1049 | cloth awning | LED streetlight | clear | 0.4 | 0.95 | #FFD9BB | cloth | reference photo required |
| RB001-SLW-1050 | cloth awning | LED streetlight | humid haze | 0.373 | 0.886 | #FFD9BB | cloth | reference photo required |
| RB001-SLW-1051 | cloth awning | LED streetlight | drizzle | 0.319 | 0.65 | #FFD9BB | cloth | reference photo required |
| RB001-SLW-1052 | cloth awning | LED streetlight | steady rain | 0.256 | 0.35 | #FFD9BB | cloth | reference photo required |
| RB001-SLW-1053 | cloth awning | LED streetlight | heavy rain | 0.22 | 0.154 | #FFD9BB | cloth | reference photo required |
| RB001-SLW-1054 | cloth awning | LED streetlight | monsoon storm | 0.22 | 0.03 | #FFD9BB | cloth | reference photo required |
| RB001-SLW-1055 | cloth awning | LED streetlight | after rain | 0.274 | 0.279 | #FFD9BB | cloth | reference photo required |
| RB001-SLW-1056 | cloth awning | LED streetlight | sea fog | 0.346 | 0.744 | #FFD9BB | cloth | reference photo required |
| RB001-SLW-1057 | cloth awning | tube light | clear | 0.4 | 0.95 | #FFFEFA | cloth | reference photo required |
| RB001-SLW-1058 | cloth awning | tube light | humid haze | 0.373 | 0.886 | #FFFEFA | cloth | reference photo required |
| RB001-SLW-1059 | cloth awning | tube light | drizzle | 0.319 | 0.65 | #FFFEFA | cloth | reference photo required |
| RB001-SLW-1060 | cloth awning | tube light | steady rain | 0.256 | 0.35 | #FFFEFA | cloth | reference photo required |
| RB001-SLW-1061 | cloth awning | tube light | heavy rain | 0.22 | 0.154 | #FFFEFA | cloth | reference photo required |
| RB001-SLW-1062 | cloth awning | tube light | monsoon storm | 0.22 | 0.03 | #FFFEFA | cloth | reference photo required |
| RB001-SLW-1063 | cloth awning | tube light | after rain | 0.274 | 0.279 | #FFFEFA | cloth | reference photo required |
| RB001-SLW-1064 | cloth awning | tube light | sea fog | 0.346 | 0.744 | #FFFEFA | cloth | reference photo required |
| RB001-SLW-1065 | cloth awning | neon sign | clear | 0.4 | 0.95 | varies | cloth | reference photo required |
| RB001-SLW-1066 | cloth awning | neon sign | humid haze | 0.373 | 0.886 | varies | cloth | reference photo required |
| RB001-SLW-1067 | cloth awning | neon sign | drizzle | 0.319 | 0.65 | varies | cloth | reference photo required |
| RB001-SLW-1068 | cloth awning | neon sign | steady rain | 0.256 | 0.35 | varies | cloth | reference photo required |
| RB001-SLW-1069 | cloth awning | neon sign | heavy rain | 0.22 | 0.154 | varies | cloth | reference photo required |
| RB001-SLW-1070 | cloth awning | neon sign | monsoon storm | 0.22 | 0.03 | varies | cloth | reference photo required |
| RB001-SLW-1071 | cloth awning | neon sign | after rain | 0.274 | 0.279 | varies | cloth | reference photo required |
| RB001-SLW-1072 | cloth awning | neon sign | sea fog | 0.346 | 0.744 | varies | cloth | reference photo required |
| RB001-SLW-1073 | cloth awning | car headlight | clear | 0.4 | 0.95 | #FFD5B3 | cloth | reference photo required |
| RB001-SLW-1074 | cloth awning | car headlight | humid haze | 0.373 | 0.886 | #FFD5B3 | cloth | reference photo required |
| RB001-SLW-1075 | cloth awning | car headlight | drizzle | 0.319 | 0.65 | #FFD5B3 | cloth | reference photo required |
| RB001-SLW-1076 | cloth awning | car headlight | steady rain | 0.256 | 0.35 | #FFD5B3 | cloth | reference photo required |
| RB001-SLW-1077 | cloth awning | car headlight | heavy rain | 0.22 | 0.154 | #FFD5B3 | cloth | reference photo required |
| RB001-SLW-1078 | cloth awning | car headlight | monsoon storm | 0.22 | 0.03 | #FFD5B3 | cloth | reference photo required |
| RB001-SLW-1079 | cloth awning | car headlight | after rain | 0.274 | 0.279 | #FFD5B3 | cloth | reference photo required |
| RB001-SLW-1080 | cloth awning | car headlight | sea fog | 0.346 | 0.744 | #FFD5B3 | cloth | reference photo required |
| RB001-SLW-1081 | cloth awning | flashlight | clear | 0.4 | 0.95 | #FFEDDE | cloth | reference photo required |
| RB001-SLW-1082 | cloth awning | flashlight | humid haze | 0.373 | 0.886 | #FFEDDE | cloth | reference photo required |
| RB001-SLW-1083 | cloth awning | flashlight | drizzle | 0.319 | 0.65 | #FFEDDE | cloth | reference photo required |
| RB001-SLW-1084 | cloth awning | flashlight | steady rain | 0.256 | 0.35 | #FFEDDE | cloth | reference photo required |
| RB001-SLW-1085 | cloth awning | flashlight | heavy rain | 0.22 | 0.154 | #FFEDDE | cloth | reference photo required |
| RB001-SLW-1086 | cloth awning | flashlight | monsoon storm | 0.22 | 0.03 | #FFEDDE | cloth | reference photo required |
| RB001-SLW-1087 | cloth awning | flashlight | after rain | 0.274 | 0.279 | #FFEDDE | cloth | reference photo required |
| RB001-SLW-1088 | cloth awning | flashlight | sea fog | 0.346 | 0.744 | #FFEDDE | cloth | reference photo required |
| RB001-SLW-1089 | cloth awning | fire barrel | clear | 0.4 | 0.95 | #FF8100 | cloth | reference photo required |
| RB001-SLW-1090 | cloth awning | fire barrel | humid haze | 0.373 | 0.886 | #FF8100 | cloth | reference photo required |
| RB001-SLW-1091 | cloth awning | fire barrel | drizzle | 0.319 | 0.65 | #FF8100 | cloth | reference photo required |
| RB001-SLW-1092 | cloth awning | fire barrel | steady rain | 0.256 | 0.35 | #FF8100 | cloth | reference photo required |
| RB001-SLW-1093 | cloth awning | fire barrel | heavy rain | 0.22 | 0.154 | #FF8100 | cloth | reference photo required |
| RB001-SLW-1094 | cloth awning | fire barrel | monsoon storm | 0.22 | 0.03 | #FF8100 | cloth | reference photo required |
| RB001-SLW-1095 | cloth awning | fire barrel | after rain | 0.274 | 0.279 | #FF8100 | cloth | reference photo required |
| RB001-SLW-1096 | cloth awning | fire barrel | sea fog | 0.346 | 0.744 | #FF8100 | cloth | reference photo required |
| RB001-SLW-1097 | cloth awning | lightning | clear | 0.4 | 0.95 | #E5EAFF | cloth | reference photo required |
| RB001-SLW-1098 | cloth awning | lightning | humid haze | 0.373 | 0.886 | #E5EAFF | cloth | reference photo required |
| RB001-SLW-1099 | cloth awning | lightning | drizzle | 0.319 | 0.65 | #E5EAFF | cloth | reference photo required |
| RB001-SLW-1100 | cloth awning | lightning | steady rain | 0.256 | 0.35 | #E5EAFF | cloth | reference photo required |
| RB001-SLW-1101 | cloth awning | lightning | heavy rain | 0.22 | 0.154 | #E5EAFF | cloth | reference photo required |
| RB001-SLW-1102 | cloth awning | lightning | monsoon storm | 0.22 | 0.03 | #E5EAFF | cloth | reference photo required |
| RB001-SLW-1103 | cloth awning | lightning | after rain | 0.274 | 0.279 | #E5EAFF | cloth | reference photo required |
| RB001-SLW-1104 | cloth awning | lightning | sea fog | 0.346 | 0.744 | #E5EAFF | cloth | reference photo required |
| RB001-SLW-1105 | cloth awning | moonlight | clear | 0.4 | 0.95 | #FFD0AA | cloth | reference photo required |
| RB001-SLW-1106 | cloth awning | moonlight | humid haze | 0.373 | 0.886 | #FFD0AA | cloth | reference photo required |
| RB001-SLW-1107 | cloth awning | moonlight | drizzle | 0.319 | 0.65 | #FFD0AA | cloth | reference photo required |
| RB001-SLW-1108 | cloth awning | moonlight | steady rain | 0.256 | 0.35 | #FFD0AA | cloth | reference photo required |
| RB001-SLW-1109 | cloth awning | moonlight | heavy rain | 0.22 | 0.154 | #FFD0AA | cloth | reference photo required |
| RB001-SLW-1110 | cloth awning | moonlight | monsoon storm | 0.22 | 0.03 | #FFD0AA | cloth | reference photo required |
| RB001-SLW-1111 | cloth awning | moonlight | after rain | 0.274 | 0.279 | #FFD0AA | cloth | reference photo required |
| RB001-SLW-1112 | cloth awning | moonlight | sea fog | 0.346 | 0.744 | #FFD0AA | cloth | reference photo required |
| RB001-SLW-1113 | cloth awning | emissive window | clear | 0.4 | 0.95 | #FFB16D | cloth | reference photo required |
| RB001-SLW-1114 | cloth awning | emissive window | humid haze | 0.373 | 0.886 | #FFB16D | cloth | reference photo required |
| RB001-SLW-1115 | cloth awning | emissive window | drizzle | 0.319 | 0.65 | #FFB16D | cloth | reference photo required |
| RB001-SLW-1116 | cloth awning | emissive window | steady rain | 0.256 | 0.35 | #FFB16D | cloth | reference photo required |
| RB001-SLW-1117 | cloth awning | emissive window | heavy rain | 0.22 | 0.154 | #FFB16D | cloth | reference photo required |
| RB001-SLW-1118 | cloth awning | emissive window | monsoon storm | 0.22 | 0.03 | #FFB16D | cloth | reference photo required |
| RB001-SLW-1119 | cloth awning | emissive window | after rain | 0.274 | 0.279 | #FFB16D | cloth | reference photo required |
| RB001-SLW-1120 | cloth awning | emissive window | sea fog | 0.346 | 0.744 | #FFB16D | cloth | reference photo required |
| RB001-SLW-1121 | plastic tarp | sodium streetlight | clear | 0.25 | 0.4 | #FF8B14 | plastic | reference photo required |
| RB001-SLW-1122 | plastic tarp | sodium streetlight | humid haze | 0.25 | 0.367 | #FF8B14 | plastic | reference photo required |
| RB001-SLW-1123 | plastic tarp | sodium streetlight | drizzle | 0.25 | 0.26 | #FF8B14 | plastic | reference photo required |
| RB001-SLW-1124 | plastic tarp | sodium streetlight | steady rain | 0.25 | 0.137 | #FF8B14 | plastic | reference photo required |
| RB001-SLW-1125 | plastic tarp | sodium streetlight | heavy rain | 0.25 | 0.068 | #FF8B14 | plastic | reference photo required |
| RB001-SLW-1126 | plastic tarp | sodium streetlight | monsoon storm | 0.25 | 0.03 | #FF8B14 | plastic | reference photo required |
| RB001-SLW-1127 | plastic tarp | sodium streetlight | after rain | 0.25 | 0.116 | #FF8B14 | plastic | reference photo required |
| RB001-SLW-1128 | plastic tarp | sodium streetlight | sea fog | 0.25 | 0.304 | #FF8B14 | plastic | reference photo required |
| RB001-SLW-1129 | plastic tarp | LED streetlight | clear | 0.25 | 0.4 | #FFD9BB | plastic | reference photo required |
| RB001-SLW-1130 | plastic tarp | LED streetlight | humid haze | 0.25 | 0.367 | #FFD9BB | plastic | reference photo required |
| RB001-SLW-1131 | plastic tarp | LED streetlight | drizzle | 0.25 | 0.26 | #FFD9BB | plastic | reference photo required |
| RB001-SLW-1132 | plastic tarp | LED streetlight | steady rain | 0.25 | 0.137 | #FFD9BB | plastic | reference photo required |
| RB001-SLW-1133 | plastic tarp | LED streetlight | heavy rain | 0.25 | 0.068 | #FFD9BB | plastic | reference photo required |
| RB001-SLW-1134 | plastic tarp | LED streetlight | monsoon storm | 0.25 | 0.03 | #FFD9BB | plastic | reference photo required |
| RB001-SLW-1135 | plastic tarp | LED streetlight | after rain | 0.25 | 0.116 | #FFD9BB | plastic | reference photo required |
| RB001-SLW-1136 | plastic tarp | LED streetlight | sea fog | 0.25 | 0.304 | #FFD9BB | plastic | reference photo required |
| RB001-SLW-1137 | plastic tarp | tube light | clear | 0.25 | 0.4 | #FFFEFA | plastic | reference photo required |
| RB001-SLW-1138 | plastic tarp | tube light | humid haze | 0.25 | 0.367 | #FFFEFA | plastic | reference photo required |
| RB001-SLW-1139 | plastic tarp | tube light | drizzle | 0.25 | 0.26 | #FFFEFA | plastic | reference photo required |
| RB001-SLW-1140 | plastic tarp | tube light | steady rain | 0.25 | 0.137 | #FFFEFA | plastic | reference photo required |
| RB001-SLW-1141 | plastic tarp | tube light | heavy rain | 0.25 | 0.068 | #FFFEFA | plastic | reference photo required |
| RB001-SLW-1142 | plastic tarp | tube light | monsoon storm | 0.25 | 0.03 | #FFFEFA | plastic | reference photo required |
| RB001-SLW-1143 | plastic tarp | tube light | after rain | 0.25 | 0.116 | #FFFEFA | plastic | reference photo required |
| RB001-SLW-1144 | plastic tarp | tube light | sea fog | 0.25 | 0.304 | #FFFEFA | plastic | reference photo required |
| RB001-SLW-1145 | plastic tarp | neon sign | clear | 0.25 | 0.4 | varies | plastic | reference photo required |
| RB001-SLW-1146 | plastic tarp | neon sign | humid haze | 0.25 | 0.367 | varies | plastic | reference photo required |
| RB001-SLW-1147 | plastic tarp | neon sign | drizzle | 0.25 | 0.26 | varies | plastic | reference photo required |
| RB001-SLW-1148 | plastic tarp | neon sign | steady rain | 0.25 | 0.137 | varies | plastic | reference photo required |
| RB001-SLW-1149 | plastic tarp | neon sign | heavy rain | 0.25 | 0.068 | varies | plastic | reference photo required |
| RB001-SLW-1150 | plastic tarp | neon sign | monsoon storm | 0.25 | 0.03 | varies | plastic | reference photo required |
| RB001-SLW-1151 | plastic tarp | neon sign | after rain | 0.25 | 0.116 | varies | plastic | reference photo required |
| RB001-SLW-1152 | plastic tarp | neon sign | sea fog | 0.25 | 0.304 | varies | plastic | reference photo required |
| RB001-SLW-1153 | plastic tarp | car headlight | clear | 0.25 | 0.4 | #FFD5B3 | plastic | reference photo required |
| RB001-SLW-1154 | plastic tarp | car headlight | humid haze | 0.25 | 0.367 | #FFD5B3 | plastic | reference photo required |
| RB001-SLW-1155 | plastic tarp | car headlight | drizzle | 0.25 | 0.26 | #FFD5B3 | plastic | reference photo required |
| RB001-SLW-1156 | plastic tarp | car headlight | steady rain | 0.25 | 0.137 | #FFD5B3 | plastic | reference photo required |
| RB001-SLW-1157 | plastic tarp | car headlight | heavy rain | 0.25 | 0.068 | #FFD5B3 | plastic | reference photo required |
| RB001-SLW-1158 | plastic tarp | car headlight | monsoon storm | 0.25 | 0.03 | #FFD5B3 | plastic | reference photo required |
| RB001-SLW-1159 | plastic tarp | car headlight | after rain | 0.25 | 0.116 | #FFD5B3 | plastic | reference photo required |
| RB001-SLW-1160 | plastic tarp | car headlight | sea fog | 0.25 | 0.304 | #FFD5B3 | plastic | reference photo required |
| RB001-SLW-1161 | plastic tarp | flashlight | clear | 0.25 | 0.4 | #FFEDDE | plastic | reference photo required |
| RB001-SLW-1162 | plastic tarp | flashlight | humid haze | 0.25 | 0.367 | #FFEDDE | plastic | reference photo required |
| RB001-SLW-1163 | plastic tarp | flashlight | drizzle | 0.25 | 0.26 | #FFEDDE | plastic | reference photo required |
| RB001-SLW-1164 | plastic tarp | flashlight | steady rain | 0.25 | 0.137 | #FFEDDE | plastic | reference photo required |
| RB001-SLW-1165 | plastic tarp | flashlight | heavy rain | 0.25 | 0.068 | #FFEDDE | plastic | reference photo required |
| RB001-SLW-1166 | plastic tarp | flashlight | monsoon storm | 0.25 | 0.03 | #FFEDDE | plastic | reference photo required |
| RB001-SLW-1167 | plastic tarp | flashlight | after rain | 0.25 | 0.116 | #FFEDDE | plastic | reference photo required |
| RB001-SLW-1168 | plastic tarp | flashlight | sea fog | 0.25 | 0.304 | #FFEDDE | plastic | reference photo required |
| RB001-SLW-1169 | plastic tarp | fire barrel | clear | 0.25 | 0.4 | #FF8100 | plastic | reference photo required |
| RB001-SLW-1170 | plastic tarp | fire barrel | humid haze | 0.25 | 0.367 | #FF8100 | plastic | reference photo required |
| RB001-SLW-1171 | plastic tarp | fire barrel | drizzle | 0.25 | 0.26 | #FF8100 | plastic | reference photo required |
| RB001-SLW-1172 | plastic tarp | fire barrel | steady rain | 0.25 | 0.137 | #FF8100 | plastic | reference photo required |
| RB001-SLW-1173 | plastic tarp | fire barrel | heavy rain | 0.25 | 0.068 | #FF8100 | plastic | reference photo required |
| RB001-SLW-1174 | plastic tarp | fire barrel | monsoon storm | 0.25 | 0.03 | #FF8100 | plastic | reference photo required |
| RB001-SLW-1175 | plastic tarp | fire barrel | after rain | 0.25 | 0.116 | #FF8100 | plastic | reference photo required |
| RB001-SLW-1176 | plastic tarp | fire barrel | sea fog | 0.25 | 0.304 | #FF8100 | plastic | reference photo required |
| RB001-SLW-1177 | plastic tarp | lightning | clear | 0.25 | 0.4 | #E5EAFF | plastic | reference photo required |
| RB001-SLW-1178 | plastic tarp | lightning | humid haze | 0.25 | 0.367 | #E5EAFF | plastic | reference photo required |
| RB001-SLW-1179 | plastic tarp | lightning | drizzle | 0.25 | 0.26 | #E5EAFF | plastic | reference photo required |
| RB001-SLW-1180 | plastic tarp | lightning | steady rain | 0.25 | 0.137 | #E5EAFF | plastic | reference photo required |
| RB001-SLW-1181 | plastic tarp | lightning | heavy rain | 0.25 | 0.068 | #E5EAFF | plastic | reference photo required |
| RB001-SLW-1182 | plastic tarp | lightning | monsoon storm | 0.25 | 0.03 | #E5EAFF | plastic | reference photo required |
| RB001-SLW-1183 | plastic tarp | lightning | after rain | 0.25 | 0.116 | #E5EAFF | plastic | reference photo required |
| RB001-SLW-1184 | plastic tarp | lightning | sea fog | 0.25 | 0.304 | #E5EAFF | plastic | reference photo required |
| RB001-SLW-1185 | plastic tarp | moonlight | clear | 0.25 | 0.4 | #FFD0AA | plastic | reference photo required |
| RB001-SLW-1186 | plastic tarp | moonlight | humid haze | 0.25 | 0.367 | #FFD0AA | plastic | reference photo required |
| RB001-SLW-1187 | plastic tarp | moonlight | drizzle | 0.25 | 0.26 | #FFD0AA | plastic | reference photo required |
| RB001-SLW-1188 | plastic tarp | moonlight | steady rain | 0.25 | 0.137 | #FFD0AA | plastic | reference photo required |
| RB001-SLW-1189 | plastic tarp | moonlight | heavy rain | 0.25 | 0.068 | #FFD0AA | plastic | reference photo required |
| RB001-SLW-1190 | plastic tarp | moonlight | monsoon storm | 0.25 | 0.03 | #FFD0AA | plastic | reference photo required |
| RB001-SLW-1191 | plastic tarp | moonlight | after rain | 0.25 | 0.116 | #FFD0AA | plastic | reference photo required |
| RB001-SLW-1192 | plastic tarp | moonlight | sea fog | 0.25 | 0.304 | #FFD0AA | plastic | reference photo required |
| RB001-SLW-1193 | plastic tarp | emissive window | clear | 0.25 | 0.4 | #FFB16D | plastic | reference photo required |
| RB001-SLW-1194 | plastic tarp | emissive window | humid haze | 0.25 | 0.367 | #FFB16D | plastic | reference photo required |
| RB001-SLW-1195 | plastic tarp | emissive window | drizzle | 0.25 | 0.26 | #FFB16D | plastic | reference photo required |
| RB001-SLW-1196 | plastic tarp | emissive window | steady rain | 0.25 | 0.137 | #FFB16D | plastic | reference photo required |
| RB001-SLW-1197 | plastic tarp | emissive window | heavy rain | 0.25 | 0.068 | #FFB16D | plastic | reference photo required |
| RB001-SLW-1198 | plastic tarp | emissive window | monsoon storm | 0.25 | 0.03 | #FFB16D | plastic | reference photo required |
| RB001-SLW-1199 | plastic tarp | emissive window | after rain | 0.25 | 0.116 | #FFB16D | plastic | reference photo required |
| RB001-SLW-1200 | plastic tarp | emissive window | sea fog | 0.25 | 0.304 | #FFB16D | plastic | reference photo required |
| RB001-SLW-1201 | water surface | sodium streetlight | clear | 0.02 | 0.02 | #FF8B14 | water | reference photo required |
| RB001-SLW-1202 | water surface | sodium streetlight | humid haze | 0.02 | 0.044 | #FF8B14 | water | reference photo required |
| RB001-SLW-1203 | water surface | sodium streetlight | drizzle | 0.02 | 0.083 | #FF8B14 | water | reference photo required |
| RB001-SLW-1204 | water surface | sodium streetlight | steady rain | 0.02 | 0.095 | #FF8B14 | water | reference photo required |
| RB001-SLW-1205 | water surface | sodium streetlight | heavy rain | 0.02 | 0.068 | #FF8B14 | water | reference photo required |
| RB001-SLW-1206 | water surface | sodium streetlight | monsoon storm | 0.02 | 0.03 | #FF8B14 | water | reference photo required |
| RB001-SLW-1207 | water surface | sodium streetlight | after rain | 0.02 | 0.071 | #FF8B14 | water | reference photo required |
| RB001-SLW-1208 | water surface | sodium streetlight | sea fog | 0.02 | 0.064 | #FF8B14 | water | reference photo required |
| RB001-SLW-1209 | water surface | LED streetlight | clear | 0.02 | 0.02 | #FFD9BB | water | reference photo required |
| RB001-SLW-1210 | water surface | LED streetlight | humid haze | 0.02 | 0.044 | #FFD9BB | water | reference photo required |
| RB001-SLW-1211 | water surface | LED streetlight | drizzle | 0.02 | 0.083 | #FFD9BB | water | reference photo required |
| RB001-SLW-1212 | water surface | LED streetlight | steady rain | 0.02 | 0.095 | #FFD9BB | water | reference photo required |
| RB001-SLW-1213 | water surface | LED streetlight | heavy rain | 0.02 | 0.068 | #FFD9BB | water | reference photo required |
| RB001-SLW-1214 | water surface | LED streetlight | monsoon storm | 0.02 | 0.03 | #FFD9BB | water | reference photo required |
| RB001-SLW-1215 | water surface | LED streetlight | after rain | 0.02 | 0.071 | #FFD9BB | water | reference photo required |
| RB001-SLW-1216 | water surface | LED streetlight | sea fog | 0.02 | 0.064 | #FFD9BB | water | reference photo required |
| RB001-SLW-1217 | water surface | tube light | clear | 0.02 | 0.02 | #FFFEFA | water | reference photo required |
| RB001-SLW-1218 | water surface | tube light | humid haze | 0.02 | 0.044 | #FFFEFA | water | reference photo required |
| RB001-SLW-1219 | water surface | tube light | drizzle | 0.02 | 0.083 | #FFFEFA | water | reference photo required |
| RB001-SLW-1220 | water surface | tube light | steady rain | 0.02 | 0.095 | #FFFEFA | water | reference photo required |
| RB001-SLW-1221 | water surface | tube light | heavy rain | 0.02 | 0.068 | #FFFEFA | water | reference photo required |
| RB001-SLW-1222 | water surface | tube light | monsoon storm | 0.02 | 0.03 | #FFFEFA | water | reference photo required |
| RB001-SLW-1223 | water surface | tube light | after rain | 0.02 | 0.071 | #FFFEFA | water | reference photo required |
| RB001-SLW-1224 | water surface | tube light | sea fog | 0.02 | 0.064 | #FFFEFA | water | reference photo required |
| RB001-SLW-1225 | water surface | neon sign | clear | 0.02 | 0.02 | varies | water | reference photo required |
| RB001-SLW-1226 | water surface | neon sign | humid haze | 0.02 | 0.044 | varies | water | reference photo required |
| RB001-SLW-1227 | water surface | neon sign | drizzle | 0.02 | 0.083 | varies | water | reference photo required |
| RB001-SLW-1228 | water surface | neon sign | steady rain | 0.02 | 0.095 | varies | water | reference photo required |
| RB001-SLW-1229 | water surface | neon sign | heavy rain | 0.02 | 0.068 | varies | water | reference photo required |
| RB001-SLW-1230 | water surface | neon sign | monsoon storm | 0.02 | 0.03 | varies | water | reference photo required |
| RB001-SLW-1231 | water surface | neon sign | after rain | 0.02 | 0.071 | varies | water | reference photo required |
| RB001-SLW-1232 | water surface | neon sign | sea fog | 0.02 | 0.064 | varies | water | reference photo required |
| RB001-SLW-1233 | water surface | car headlight | clear | 0.02 | 0.02 | #FFD5B3 | water | reference photo required |
| RB001-SLW-1234 | water surface | car headlight | humid haze | 0.02 | 0.044 | #FFD5B3 | water | reference photo required |
| RB001-SLW-1235 | water surface | car headlight | drizzle | 0.02 | 0.083 | #FFD5B3 | water | reference photo required |
| RB001-SLW-1236 | water surface | car headlight | steady rain | 0.02 | 0.095 | #FFD5B3 | water | reference photo required |
| RB001-SLW-1237 | water surface | car headlight | heavy rain | 0.02 | 0.068 | #FFD5B3 | water | reference photo required |
| RB001-SLW-1238 | water surface | car headlight | monsoon storm | 0.02 | 0.03 | #FFD5B3 | water | reference photo required |
| RB001-SLW-1239 | water surface | car headlight | after rain | 0.02 | 0.071 | #FFD5B3 | water | reference photo required |
| RB001-SLW-1240 | water surface | car headlight | sea fog | 0.02 | 0.064 | #FFD5B3 | water | reference photo required |
| RB001-SLW-1241 | water surface | flashlight | clear | 0.02 | 0.02 | #FFEDDE | water | reference photo required |
| RB001-SLW-1242 | water surface | flashlight | humid haze | 0.02 | 0.044 | #FFEDDE | water | reference photo required |
| RB001-SLW-1243 | water surface | flashlight | drizzle | 0.02 | 0.083 | #FFEDDE | water | reference photo required |
| RB001-SLW-1244 | water surface | flashlight | steady rain | 0.02 | 0.095 | #FFEDDE | water | reference photo required |
| RB001-SLW-1245 | water surface | flashlight | heavy rain | 0.02 | 0.068 | #FFEDDE | water | reference photo required |
| RB001-SLW-1246 | water surface | flashlight | monsoon storm | 0.02 | 0.03 | #FFEDDE | water | reference photo required |
| RB001-SLW-1247 | water surface | flashlight | after rain | 0.02 | 0.071 | #FFEDDE | water | reference photo required |
| RB001-SLW-1248 | water surface | flashlight | sea fog | 0.02 | 0.064 | #FFEDDE | water | reference photo required |
| RB001-SLW-1249 | water surface | fire barrel | clear | 0.02 | 0.02 | #FF8100 | water | reference photo required |
| RB001-SLW-1250 | water surface | fire barrel | humid haze | 0.02 | 0.044 | #FF8100 | water | reference photo required |
| RB001-SLW-1251 | water surface | fire barrel | drizzle | 0.02 | 0.083 | #FF8100 | water | reference photo required |
| RB001-SLW-1252 | water surface | fire barrel | steady rain | 0.02 | 0.095 | #FF8100 | water | reference photo required |
| RB001-SLW-1253 | water surface | fire barrel | heavy rain | 0.02 | 0.068 | #FF8100 | water | reference photo required |
| RB001-SLW-1254 | water surface | fire barrel | monsoon storm | 0.02 | 0.03 | #FF8100 | water | reference photo required |
| RB001-SLW-1255 | water surface | fire barrel | after rain | 0.02 | 0.071 | #FF8100 | water | reference photo required |
| RB001-SLW-1256 | water surface | fire barrel | sea fog | 0.02 | 0.064 | #FF8100 | water | reference photo required |
| RB001-SLW-1257 | water surface | lightning | clear | 0.02 | 0.02 | #E5EAFF | water | reference photo required |
| RB001-SLW-1258 | water surface | lightning | humid haze | 0.02 | 0.044 | #E5EAFF | water | reference photo required |
| RB001-SLW-1259 | water surface | lightning | drizzle | 0.02 | 0.083 | #E5EAFF | water | reference photo required |
| RB001-SLW-1260 | water surface | lightning | steady rain | 0.02 | 0.095 | #E5EAFF | water | reference photo required |
| RB001-SLW-1261 | water surface | lightning | heavy rain | 0.02 | 0.068 | #E5EAFF | water | reference photo required |
| RB001-SLW-1262 | water surface | lightning | monsoon storm | 0.02 | 0.03 | #E5EAFF | water | reference photo required |
| RB001-SLW-1263 | water surface | lightning | after rain | 0.02 | 0.071 | #E5EAFF | water | reference photo required |
| RB001-SLW-1264 | water surface | lightning | sea fog | 0.02 | 0.064 | #E5EAFF | water | reference photo required |
| RB001-SLW-1265 | water surface | moonlight | clear | 0.02 | 0.02 | #FFD0AA | water | reference photo required |
| RB001-SLW-1266 | water surface | moonlight | humid haze | 0.02 | 0.044 | #FFD0AA | water | reference photo required |
| RB001-SLW-1267 | water surface | moonlight | drizzle | 0.02 | 0.083 | #FFD0AA | water | reference photo required |
| RB001-SLW-1268 | water surface | moonlight | steady rain | 0.02 | 0.095 | #FFD0AA | water | reference photo required |
| RB001-SLW-1269 | water surface | moonlight | heavy rain | 0.02 | 0.068 | #FFD0AA | water | reference photo required |
| RB001-SLW-1270 | water surface | moonlight | monsoon storm | 0.02 | 0.03 | #FFD0AA | water | reference photo required |
| RB001-SLW-1271 | water surface | moonlight | after rain | 0.02 | 0.071 | #FFD0AA | water | reference photo required |
| RB001-SLW-1272 | water surface | moonlight | sea fog | 0.02 | 0.064 | #FFD0AA | water | reference photo required |
| RB001-SLW-1273 | water surface | emissive window | clear | 0.02 | 0.02 | #FFB16D | water | reference photo required |
| RB001-SLW-1274 | water surface | emissive window | humid haze | 0.02 | 0.044 | #FFB16D | water | reference photo required |
| RB001-SLW-1275 | water surface | emissive window | drizzle | 0.02 | 0.083 | #FFB16D | water | reference photo required |
| RB001-SLW-1276 | water surface | emissive window | steady rain | 0.02 | 0.095 | #FFB16D | water | reference photo required |
| RB001-SLW-1277 | water surface | emissive window | heavy rain | 0.02 | 0.068 | #FFB16D | water | reference photo required |
| RB001-SLW-1278 | water surface | emissive window | monsoon storm | 0.02 | 0.03 | #FFB16D | water | reference photo required |
| RB001-SLW-1279 | water surface | emissive window | after rain | 0.02 | 0.071 | #FFB16D | water | reference photo required |
| RB001-SLW-1280 | water surface | emissive window | sea fog | 0.02 | 0.064 | #FFB16D | water | reference photo required |

## A4. District × city time × tier

Per-district budgets and behaviour through the night.

| Test ID | District | Time | Tier | Crowd | Cars | Triangles | Draw calls | Density goal |
|---|---|---|---|---|---|---|---|---|
| RB001-DTT-0001 | Docks | 20:00 | low | 4 | 6 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0002 | Docks | 20:00 | medium | 12 | 14 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0003 | Docks | 20:00 | high | 24 | 24 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0004 | Docks | 20:00 | ultra | 48 | 40 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0005 | Docks | 21:00 | low | 4 | 5 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0006 | Docks | 21:00 | medium | 10 | 12 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0007 | Docks | 21:00 | high | 21 | 21 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0008 | Docks | 21:00 | ultra | 43 | 36 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0009 | Docks | 22:00 | low | 3 | 4 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0010 | Docks | 22:00 | medium | 9 | 11 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0011 | Docks | 22:00 | high | 18 | 19 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0012 | Docks | 22:00 | ultra | 36 | 32 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0013 | Docks | 23:00 | low | 2 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0014 | Docks | 23:00 | medium | 7 | 9 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0015 | Docks | 23:00 | high | 14 | 15 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0016 | Docks | 23:00 | ultra | 28 | 26 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0017 | Docks | 00:00 | low | 2 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0018 | Docks | 00:00 | medium | 6 | 7 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0019 | Docks | 00:00 | high | 12 | 12 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0020 | Docks | 00:00 | ultra | 24 | 20 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0021 | Docks | 01:00 | low | 1 | 2 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0022 | Docks | 01:00 | medium | 4 | 5 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0023 | Docks | 01:00 | high | 9 | 9 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0024 | Docks | 01:00 | ultra | 19 | 16 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0025 | Docks | 02:00 | low | 1 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0026 | Docks | 02:00 | medium | 3 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0027 | Docks | 02:00 | high | 7 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0028 | Docks | 02:00 | ultra | 14 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0029 | Docks | 03:00 | low | 1 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0030 | Docks | 03:00 | medium | 3 | 3 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0031 | Docks | 03:00 | high | 6 | 6 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0032 | Docks | 03:00 | ultra | 12 | 10 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0033 | Docks | 03:17 | low | 0 | 0 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0034 | Docks | 03:17 | medium | 1 | 2 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0035 | Docks | 03:17 | high | 3 | 3 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0036 | Docks | 03:17 | ultra | 7 | 6 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0037 | Docks | 04:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0038 | Docks | 04:00 | medium | 2 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0039 | Docks | 04:00 | high | 4 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0040 | Docks | 04:00 | ultra | 9 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0041 | Chawl Lanes | 20:00 | low | 12 | 6 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0042 | Chawl Lanes | 20:00 | medium | 30 | 14 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0043 | Chawl Lanes | 20:00 | high | 60 | 24 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0044 | Chawl Lanes | 20:00 | ultra | 120 | 40 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0045 | Chawl Lanes | 21:00 | low | 10 | 5 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0046 | Chawl Lanes | 21:00 | medium | 27 | 12 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0047 | Chawl Lanes | 21:00 | high | 54 | 21 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0048 | Chawl Lanes | 21:00 | ultra | 108 | 36 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0049 | Chawl Lanes | 22:00 | low | 9 | 4 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0050 | Chawl Lanes | 22:00 | medium | 22 | 11 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0051 | Chawl Lanes | 22:00 | high | 45 | 19 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0052 | Chawl Lanes | 22:00 | ultra | 90 | 32 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0053 | Chawl Lanes | 23:00 | low | 7 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0054 | Chawl Lanes | 23:00 | medium | 18 | 9 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0055 | Chawl Lanes | 23:00 | high | 36 | 15 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0056 | Chawl Lanes | 23:00 | ultra | 72 | 26 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0057 | Chawl Lanes | 00:00 | low | 6 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0058 | Chawl Lanes | 00:00 | medium | 15 | 7 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0059 | Chawl Lanes | 00:00 | high | 30 | 12 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0060 | Chawl Lanes | 00:00 | ultra | 60 | 20 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0061 | Chawl Lanes | 01:00 | low | 4 | 2 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0062 | Chawl Lanes | 01:00 | medium | 12 | 5 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0063 | Chawl Lanes | 01:00 | high | 24 | 9 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0064 | Chawl Lanes | 01:00 | ultra | 48 | 16 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0065 | Chawl Lanes | 02:00 | low | 3 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0066 | Chawl Lanes | 02:00 | medium | 9 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0067 | Chawl Lanes | 02:00 | high | 18 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0068 | Chawl Lanes | 02:00 | ultra | 36 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0069 | Chawl Lanes | 03:00 | low | 3 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0070 | Chawl Lanes | 03:00 | medium | 7 | 3 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0071 | Chawl Lanes | 03:00 | high | 15 | 6 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0072 | Chawl Lanes | 03:00 | ultra | 30 | 10 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0073 | Chawl Lanes | 03:17 | low | 1 | 0 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0074 | Chawl Lanes | 03:17 | medium | 4 | 2 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0075 | Chawl Lanes | 03:17 | high | 9 | 3 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0076 | Chawl Lanes | 03:17 | ultra | 18 | 6 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0077 | Chawl Lanes | 04:00 | low | 2 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0078 | Chawl Lanes | 04:00 | medium | 6 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0079 | Chawl Lanes | 04:00 | high | 12 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0080 | Chawl Lanes | 04:00 | ultra | 24 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0081 | Old City | 20:00 | low | 10 | 6 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0082 | Old City | 20:00 | medium | 27 | 14 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0083 | Old City | 20:00 | high | 54 | 24 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0084 | Old City | 20:00 | ultra | 108 | 40 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0085 | Old City | 21:00 | low | 9 | 5 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0086 | Old City | 21:00 | medium | 24 | 12 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0087 | Old City | 21:00 | high | 48 | 21 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0088 | Old City | 21:00 | ultra | 97 | 36 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0089 | Old City | 22:00 | low | 8 | 4 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0090 | Old City | 22:00 | medium | 20 | 11 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0091 | Old City | 22:00 | high | 40 | 19 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0092 | Old City | 22:00 | ultra | 81 | 32 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0093 | Old City | 23:00 | low | 6 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0094 | Old City | 23:00 | medium | 16 | 9 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0095 | Old City | 23:00 | high | 32 | 15 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0096 | Old City | 23:00 | ultra | 64 | 26 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0097 | Old City | 00:00 | low | 5 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0098 | Old City | 00:00 | medium | 13 | 7 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0099 | Old City | 00:00 | high | 27 | 12 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0100 | Old City | 00:00 | ultra | 54 | 20 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0101 | Old City | 01:00 | low | 4 | 2 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0102 | Old City | 01:00 | medium | 10 | 5 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0103 | Old City | 01:00 | high | 21 | 9 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0104 | Old City | 01:00 | ultra | 43 | 16 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0105 | Old City | 02:00 | low | 3 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0106 | Old City | 02:00 | medium | 8 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0107 | Old City | 02:00 | high | 16 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0108 | Old City | 02:00 | ultra | 32 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0109 | Old City | 03:00 | low | 2 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0110 | Old City | 03:00 | medium | 6 | 3 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0111 | Old City | 03:00 | high | 13 | 6 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0112 | Old City | 03:00 | ultra | 27 | 10 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0113 | Old City | 03:17 | low | 1 | 0 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0114 | Old City | 03:17 | medium | 4 | 2 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0115 | Old City | 03:17 | high | 8 | 3 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0116 | Old City | 03:17 | ultra | 16 | 6 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0117 | Old City | 04:00 | low | 2 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0118 | Old City | 04:00 | medium | 5 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0119 | Old City | 04:00 | high | 10 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0120 | Old City | 04:00 | ultra | 21 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0121 | Fort | 20:00 | low | 3 | 6 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0122 | Fort | 20:00 | medium | 9 | 14 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0123 | Fort | 20:00 | high | 18 | 24 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0124 | Fort | 20:00 | ultra | 36 | 40 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0125 | Fort | 21:00 | low | 3 | 5 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0126 | Fort | 21:00 | medium | 8 | 12 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0127 | Fort | 21:00 | high | 16 | 21 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0128 | Fort | 21:00 | ultra | 32 | 36 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0129 | Fort | 22:00 | low | 2 | 4 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0130 | Fort | 22:00 | medium | 6 | 11 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0131 | Fort | 22:00 | high | 13 | 19 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0132 | Fort | 22:00 | ultra | 27 | 32 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0133 | Fort | 23:00 | low | 2 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0134 | Fort | 23:00 | medium | 5 | 9 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0135 | Fort | 23:00 | high | 10 | 15 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0136 | Fort | 23:00 | ultra | 21 | 26 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0137 | Fort | 00:00 | low | 1 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0138 | Fort | 00:00 | medium | 4 | 7 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0139 | Fort | 00:00 | high | 9 | 12 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0140 | Fort | 00:00 | ultra | 18 | 20 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0141 | Fort | 01:00 | low | 1 | 2 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0142 | Fort | 01:00 | medium | 3 | 5 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0143 | Fort | 01:00 | high | 7 | 9 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0144 | Fort | 01:00 | ultra | 14 | 16 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0145 | Fort | 02:00 | low | 1 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0146 | Fort | 02:00 | medium | 2 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0147 | Fort | 02:00 | high | 5 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0148 | Fort | 02:00 | ultra | 10 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0149 | Fort | 03:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0150 | Fort | 03:00 | medium | 2 | 3 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0151 | Fort | 03:00 | high | 4 | 6 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0152 | Fort | 03:00 | ultra | 9 | 10 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0153 | Fort | 03:17 | low | 0 | 0 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0154 | Fort | 03:17 | medium | 1 | 2 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0155 | Fort | 03:17 | high | 2 | 3 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0156 | Fort | 03:17 | ultra | 5 | 6 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0157 | Fort | 04:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0158 | Fort | 04:00 | medium | 1 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0159 | Fort | 04:00 | high | 3 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0160 | Fort | 04:00 | ultra | 7 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0161 | Glass Towers | 20:00 | low | 7 | 6 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0162 | Glass Towers | 20:00 | medium | 18 | 14 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0163 | Glass Towers | 20:00 | high | 36 | 24 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0164 | Glass Towers | 20:00 | ultra | 72 | 40 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0165 | Glass Towers | 21:00 | low | 6 | 5 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0166 | Glass Towers | 21:00 | medium | 16 | 12 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0167 | Glass Towers | 21:00 | high | 32 | 21 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0168 | Glass Towers | 21:00 | ultra | 64 | 36 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0169 | Glass Towers | 22:00 | low | 5 | 4 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0170 | Glass Towers | 22:00 | medium | 13 | 11 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0171 | Glass Towers | 22:00 | high | 27 | 19 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0172 | Glass Towers | 22:00 | ultra | 54 | 32 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0173 | Glass Towers | 23:00 | low | 4 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0174 | Glass Towers | 23:00 | medium | 10 | 9 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0175 | Glass Towers | 23:00 | high | 21 | 15 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0176 | Glass Towers | 23:00 | ultra | 43 | 26 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0177 | Glass Towers | 00:00 | low | 3 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0178 | Glass Towers | 00:00 | medium | 9 | 7 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0179 | Glass Towers | 00:00 | high | 18 | 12 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0180 | Glass Towers | 00:00 | ultra | 36 | 20 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0181 | Glass Towers | 01:00 | low | 2 | 2 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0182 | Glass Towers | 01:00 | medium | 7 | 5 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0183 | Glass Towers | 01:00 | high | 14 | 9 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0184 | Glass Towers | 01:00 | ultra | 28 | 16 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0185 | Glass Towers | 02:00 | low | 2 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0186 | Glass Towers | 02:00 | medium | 5 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0187 | Glass Towers | 02:00 | high | 10 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0188 | Glass Towers | 02:00 | ultra | 21 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0189 | Glass Towers | 03:00 | low | 1 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0190 | Glass Towers | 03:00 | medium | 4 | 3 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0191 | Glass Towers | 03:00 | high | 9 | 6 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0192 | Glass Towers | 03:00 | ultra | 18 | 10 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0193 | Glass Towers | 03:17 | low | 1 | 0 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0194 | Glass Towers | 03:17 | medium | 2 | 2 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0195 | Glass Towers | 03:17 | high | 5 | 3 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0196 | Glass Towers | 03:17 | ultra | 10 | 6 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0197 | Glass Towers | 04:00 | low | 1 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0198 | Glass Towers | 04:00 | medium | 3 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0199 | Glass Towers | 04:00 | high | 7 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0200 | Glass Towers | 04:00 | ultra | 14 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0201 | Fish Market | 20:00 | low | 12 | 6 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0202 | Fish Market | 20:00 | medium | 30 | 14 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0203 | Fish Market | 20:00 | high | 60 | 24 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0204 | Fish Market | 20:00 | ultra | 120 | 40 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0205 | Fish Market | 21:00 | low | 10 | 5 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0206 | Fish Market | 21:00 | medium | 27 | 12 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0207 | Fish Market | 21:00 | high | 54 | 21 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0208 | Fish Market | 21:00 | ultra | 108 | 36 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0209 | Fish Market | 22:00 | low | 9 | 4 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0210 | Fish Market | 22:00 | medium | 22 | 11 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0211 | Fish Market | 22:00 | high | 45 | 19 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0212 | Fish Market | 22:00 | ultra | 90 | 32 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0213 | Fish Market | 23:00 | low | 7 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0214 | Fish Market | 23:00 | medium | 18 | 9 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0215 | Fish Market | 23:00 | high | 36 | 15 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0216 | Fish Market | 23:00 | ultra | 72 | 26 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0217 | Fish Market | 00:00 | low | 6 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0218 | Fish Market | 00:00 | medium | 15 | 7 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0219 | Fish Market | 00:00 | high | 30 | 12 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0220 | Fish Market | 00:00 | ultra | 60 | 20 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0221 | Fish Market | 01:00 | low | 4 | 2 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0222 | Fish Market | 01:00 | medium | 12 | 5 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0223 | Fish Market | 01:00 | high | 24 | 9 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0224 | Fish Market | 01:00 | ultra | 48 | 16 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0225 | Fish Market | 02:00 | low | 3 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0226 | Fish Market | 02:00 | medium | 9 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0227 | Fish Market | 02:00 | high | 18 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0228 | Fish Market | 02:00 | ultra | 36 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0229 | Fish Market | 03:00 | low | 3 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0230 | Fish Market | 03:00 | medium | 7 | 3 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0231 | Fish Market | 03:00 | high | 15 | 6 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0232 | Fish Market | 03:00 | ultra | 30 | 10 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0233 | Fish Market | 03:17 | low | 1 | 0 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0234 | Fish Market | 03:17 | medium | 4 | 2 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0235 | Fish Market | 03:17 | high | 9 | 3 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0236 | Fish Market | 03:17 | ultra | 18 | 6 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0237 | Fish Market | 04:00 | low | 2 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0238 | Fish Market | 04:00 | medium | 6 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0239 | Fish Market | 04:00 | high | 12 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0240 | Fish Market | 04:00 | ultra | 24 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0241 | Rail Yard | 20:00 | low | 3 | 6 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0242 | Rail Yard | 20:00 | medium | 9 | 14 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0243 | Rail Yard | 20:00 | high | 18 | 24 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0244 | Rail Yard | 20:00 | ultra | 36 | 40 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0245 | Rail Yard | 21:00 | low | 3 | 5 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0246 | Rail Yard | 21:00 | medium | 8 | 12 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0247 | Rail Yard | 21:00 | high | 16 | 21 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0248 | Rail Yard | 21:00 | ultra | 32 | 36 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0249 | Rail Yard | 22:00 | low | 2 | 4 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0250 | Rail Yard | 22:00 | medium | 6 | 11 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0251 | Rail Yard | 22:00 | high | 13 | 19 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0252 | Rail Yard | 22:00 | ultra | 27 | 32 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0253 | Rail Yard | 23:00 | low | 2 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0254 | Rail Yard | 23:00 | medium | 5 | 9 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0255 | Rail Yard | 23:00 | high | 10 | 15 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0256 | Rail Yard | 23:00 | ultra | 21 | 26 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0257 | Rail Yard | 00:00 | low | 1 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0258 | Rail Yard | 00:00 | medium | 4 | 7 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0259 | Rail Yard | 00:00 | high | 9 | 12 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0260 | Rail Yard | 00:00 | ultra | 18 | 20 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0261 | Rail Yard | 01:00 | low | 1 | 2 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0262 | Rail Yard | 01:00 | medium | 3 | 5 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0263 | Rail Yard | 01:00 | high | 7 | 9 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0264 | Rail Yard | 01:00 | ultra | 14 | 16 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0265 | Rail Yard | 02:00 | low | 1 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0266 | Rail Yard | 02:00 | medium | 2 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0267 | Rail Yard | 02:00 | high | 5 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0268 | Rail Yard | 02:00 | ultra | 10 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0269 | Rail Yard | 03:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0270 | Rail Yard | 03:00 | medium | 2 | 3 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0271 | Rail Yard | 03:00 | high | 4 | 6 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0272 | Rail Yard | 03:00 | ultra | 9 | 10 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0273 | Rail Yard | 03:17 | low | 0 | 0 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0274 | Rail Yard | 03:17 | medium | 1 | 2 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0275 | Rail Yard | 03:17 | high | 2 | 3 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0276 | Rail Yard | 03:17 | ultra | 5 | 6 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0277 | Rail Yard | 04:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0278 | Rail Yard | 04:00 | medium | 1 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0279 | Rail Yard | 04:00 | high | 3 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0280 | Rail Yard | 04:00 | ultra | 7 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0281 | Sea Face | 20:00 | low | 9 | 6 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0282 | Sea Face | 20:00 | medium | 24 | 14 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0283 | Sea Face | 20:00 | high | 48 | 24 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0284 | Sea Face | 20:00 | ultra | 96 | 40 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0285 | Sea Face | 21:00 | low | 8 | 5 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0286 | Sea Face | 21:00 | medium | 21 | 12 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0287 | Sea Face | 21:00 | high | 43 | 21 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0288 | Sea Face | 21:00 | ultra | 86 | 36 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0289 | Sea Face | 22:00 | low | 7 | 4 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0290 | Sea Face | 22:00 | medium | 18 | 11 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0291 | Sea Face | 22:00 | high | 36 | 19 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0292 | Sea Face | 22:00 | ultra | 72 | 32 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0293 | Sea Face | 23:00 | low | 5 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0294 | Sea Face | 23:00 | medium | 14 | 9 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0295 | Sea Face | 23:00 | high | 28 | 15 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0296 | Sea Face | 23:00 | ultra | 57 | 26 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0297 | Sea Face | 00:00 | low | 4 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0298 | Sea Face | 00:00 | medium | 12 | 7 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0299 | Sea Face | 00:00 | high | 24 | 12 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0300 | Sea Face | 00:00 | ultra | 48 | 20 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0301 | Sea Face | 01:00 | low | 3 | 2 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0302 | Sea Face | 01:00 | medium | 9 | 5 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0303 | Sea Face | 01:00 | high | 19 | 9 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0304 | Sea Face | 01:00 | ultra | 38 | 16 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0305 | Sea Face | 02:00 | low | 2 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0306 | Sea Face | 02:00 | medium | 7 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0307 | Sea Face | 02:00 | high | 14 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0308 | Sea Face | 02:00 | ultra | 28 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0309 | Sea Face | 03:00 | low | 2 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0310 | Sea Face | 03:00 | medium | 6 | 3 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0311 | Sea Face | 03:00 | high | 12 | 6 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0312 | Sea Face | 03:00 | ultra | 24 | 10 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0313 | Sea Face | 03:17 | low | 1 | 0 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0314 | Sea Face | 03:17 | medium | 3 | 2 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0315 | Sea Face | 03:17 | high | 7 | 3 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0316 | Sea Face | 03:17 | ultra | 14 | 6 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0317 | Sea Face | 04:00 | low | 1 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0318 | Sea Face | 04:00 | medium | 4 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0319 | Sea Face | 04:00 | high | 9 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0320 | Sea Face | 04:00 | ultra | 19 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0321 | Tunnels | 20:00 | low | 2 | 6 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0322 | Tunnels | 20:00 | medium | 6 | 14 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0323 | Tunnels | 20:00 | high | 12 | 24 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0324 | Tunnels | 20:00 | ultra | 24 | 40 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0325 | Tunnels | 21:00 | low | 2 | 5 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0326 | Tunnels | 21:00 | medium | 5 | 12 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0327 | Tunnels | 21:00 | high | 10 | 21 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0328 | Tunnels | 21:00 | ultra | 21 | 36 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0329 | Tunnels | 22:00 | low | 1 | 4 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0330 | Tunnels | 22:00 | medium | 4 | 11 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0331 | Tunnels | 22:00 | high | 9 | 19 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0332 | Tunnels | 22:00 | ultra | 18 | 32 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0333 | Tunnels | 23:00 | low | 1 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0334 | Tunnels | 23:00 | medium | 3 | 9 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0335 | Tunnels | 23:00 | high | 7 | 15 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0336 | Tunnels | 23:00 | ultra | 14 | 26 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0337 | Tunnels | 00:00 | low | 1 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0338 | Tunnels | 00:00 | medium | 3 | 7 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0339 | Tunnels | 00:00 | high | 6 | 12 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0340 | Tunnels | 00:00 | ultra | 12 | 20 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0341 | Tunnels | 01:00 | low | 0 | 2 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0342 | Tunnels | 01:00 | medium | 2 | 5 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0343 | Tunnels | 01:00 | high | 4 | 9 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0344 | Tunnels | 01:00 | ultra | 9 | 16 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0345 | Tunnels | 02:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0346 | Tunnels | 02:00 | medium | 1 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0347 | Tunnels | 02:00 | high | 3 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0348 | Tunnels | 02:00 | ultra | 7 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0349 | Tunnels | 03:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0350 | Tunnels | 03:00 | medium | 1 | 3 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0351 | Tunnels | 03:00 | high | 3 | 6 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0352 | Tunnels | 03:00 | ultra | 6 | 10 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0353 | Tunnels | 03:17 | low | 0 | 0 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0354 | Tunnels | 03:17 | medium | 0 | 2 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0355 | Tunnels | 03:17 | high | 1 | 3 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0356 | Tunnels | 03:17 | ultra | 3 | 6 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0357 | Tunnels | 04:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0358 | Tunnels | 04:00 | medium | 1 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0359 | Tunnels | 04:00 | high | 2 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0360 | Tunnels | 04:00 | ultra | 4 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0361 | Hills | 20:00 | low | 3 | 6 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0362 | Hills | 20:00 | medium | 7 | 14 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0363 | Hills | 20:00 | high | 15 | 24 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0364 | Hills | 20:00 | ultra | 30 | 40 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0365 | Hills | 21:00 | low | 2 | 5 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0366 | Hills | 21:00 | medium | 6 | 12 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0367 | Hills | 21:00 | high | 13 | 21 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0368 | Hills | 21:00 | ultra | 27 | 36 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0369 | Hills | 22:00 | low | 2 | 4 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0370 | Hills | 22:00 | medium | 5 | 11 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0371 | Hills | 22:00 | high | 11 | 19 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0372 | Hills | 22:00 | ultra | 22 | 32 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0373 | Hills | 23:00 | low | 1 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0374 | Hills | 23:00 | medium | 4 | 9 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0375 | Hills | 23:00 | high | 9 | 15 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0376 | Hills | 23:00 | ultra | 18 | 26 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0377 | Hills | 00:00 | low | 1 | 3 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0378 | Hills | 00:00 | medium | 3 | 7 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0379 | Hills | 00:00 | high | 7 | 12 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0380 | Hills | 00:00 | ultra | 15 | 20 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0381 | Hills | 01:00 | low | 1 | 2 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0382 | Hills | 01:00 | medium | 3 | 5 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0383 | Hills | 01:00 | high | 6 | 9 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0384 | Hills | 01:00 | ultra | 12 | 16 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0385 | Hills | 02:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0386 | Hills | 02:00 | medium | 2 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0387 | Hills | 02:00 | high | 4 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0388 | Hills | 02:00 | ultra | 9 | 12 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0389 | Hills | 03:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0390 | Hills | 03:00 | medium | 1 | 3 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0391 | Hills | 03:00 | high | 3 | 6 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0392 | Hills | 03:00 | ultra | 7 | 10 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0393 | Hills | 03:17 | low | 0 | 0 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0394 | Hills | 03:17 | medium | 1 | 2 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0395 | Hills | 03:17 | high | 2 | 3 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0396 | Hills | 03:17 | ultra | 4 | 6 | 900,000 | 650 | dense & lived-in |
| RB001-DTT-0397 | Hills | 04:00 | low | 0 | 1 | 150,000 | 150 | dense & lived-in |
| RB001-DTT-0398 | Hills | 04:00 | medium | 1 | 4 | 300,000 | 250 | dense & lived-in |
| RB001-DTT-0399 | Hills | 04:00 | high | 3 | 7 | 500,000 | 400 | dense & lived-in |
| RB001-DTT-0400 | Hills | 04:00 | ultra | 6 | 12 | 900,000 | 650 | dense & lived-in |

## A5. Surface × weather × tier

Surface response and its per-tier cost.

| Test ID | Surface | Weather | Tier | Wet roughness | Reflections | Max texture | Pass |
|---|---|---|---|---|---|---|---|
| RB001-SWT-0001 | fresh asphalt | clear | low | 0.85 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0002 | fresh asphalt | clear | medium | 0.85 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0003 | fresh asphalt | clear | high | 0.85 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0004 | fresh asphalt | clear | ultra | 0.85 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0005 | fresh asphalt | humid haze | low | 0.78 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0006 | fresh asphalt | humid haze | medium | 0.78 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0007 | fresh asphalt | humid haze | high | 0.78 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0008 | fresh asphalt | humid haze | ultra | 0.78 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0009 | fresh asphalt | drizzle | low | 0.548 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0010 | fresh asphalt | drizzle | medium | 0.548 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0011 | fresh asphalt | drizzle | high | 0.548 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0012 | fresh asphalt | drizzle | ultra | 0.548 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0013 | fresh asphalt | steady rain | low | 0.275 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0014 | fresh asphalt | steady rain | medium | 0.275 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0015 | fresh asphalt | steady rain | high | 0.275 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0016 | fresh asphalt | steady rain | ultra | 0.275 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0017 | fresh asphalt | heavy rain | low | 0.118 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0018 | fresh asphalt | heavy rain | medium | 0.118 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0019 | fresh asphalt | heavy rain | high | 0.118 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0020 | fresh asphalt | heavy rain | ultra | 0.118 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0021 | fresh asphalt | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0022 | fresh asphalt | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0023 | fresh asphalt | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0024 | fresh asphalt | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0025 | fresh asphalt | after rain | low | 0.227 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0026 | fresh asphalt | after rain | medium | 0.227 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0027 | fresh asphalt | after rain | high | 0.227 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0028 | fresh asphalt | after rain | ultra | 0.227 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0029 | fresh asphalt | sea fog | low | 0.641 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0030 | fresh asphalt | sea fog | medium | 0.641 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0031 | fresh asphalt | sea fog | high | 0.641 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0032 | fresh asphalt | sea fog | ultra | 0.641 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0033 | worn asphalt | clear | low | 0.8 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0034 | worn asphalt | clear | medium | 0.8 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0035 | worn asphalt | clear | high | 0.8 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0036 | worn asphalt | clear | ultra | 0.8 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0037 | worn asphalt | humid haze | low | 0.733 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0038 | worn asphalt | humid haze | medium | 0.733 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0039 | worn asphalt | humid haze | high | 0.733 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0040 | worn asphalt | humid haze | ultra | 0.733 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0041 | worn asphalt | drizzle | low | 0.513 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0042 | worn asphalt | drizzle | medium | 0.513 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0043 | worn asphalt | drizzle | high | 0.513 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0044 | worn asphalt | drizzle | ultra | 0.513 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0045 | worn asphalt | steady rain | low | 0.256 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0046 | worn asphalt | steady rain | medium | 0.256 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0047 | worn asphalt | steady rain | high | 0.256 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0048 | worn asphalt | steady rain | ultra | 0.256 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0049 | worn asphalt | heavy rain | low | 0.11 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0050 | worn asphalt | heavy rain | medium | 0.11 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0051 | worn asphalt | heavy rain | high | 0.11 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0052 | worn asphalt | heavy rain | ultra | 0.11 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0053 | worn asphalt | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0054 | worn asphalt | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0055 | worn asphalt | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0056 | worn asphalt | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0057 | worn asphalt | after rain | low | 0.212 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0058 | worn asphalt | after rain | medium | 0.212 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0059 | worn asphalt | after rain | high | 0.212 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0060 | worn asphalt | after rain | ultra | 0.212 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0061 | worn asphalt | sea fog | low | 0.602 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0062 | worn asphalt | sea fog | medium | 0.602 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0063 | worn asphalt | sea fog | high | 0.602 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0064 | worn asphalt | sea fog | ultra | 0.602 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0065 | concrete | clear | low | 0.9 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0066 | concrete | clear | medium | 0.9 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0067 | concrete | clear | high | 0.9 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0068 | concrete | clear | ultra | 0.9 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0069 | concrete | humid haze | low | 0.819 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0070 | concrete | humid haze | medium | 0.819 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0071 | concrete | humid haze | high | 0.819 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0072 | concrete | humid haze | ultra | 0.819 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0073 | concrete | drizzle | low | 0.563 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0074 | concrete | drizzle | medium | 0.563 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0075 | concrete | drizzle | high | 0.563 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0076 | concrete | drizzle | ultra | 0.563 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0077 | concrete | steady rain | low | 0.271 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0078 | concrete | steady rain | medium | 0.271 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0079 | concrete | steady rain | high | 0.271 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0080 | concrete | steady rain | ultra | 0.271 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0081 | concrete | heavy rain | low | 0.113 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0082 | concrete | heavy rain | medium | 0.113 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0083 | concrete | heavy rain | high | 0.113 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0084 | concrete | heavy rain | ultra | 0.113 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0085 | concrete | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0086 | concrete | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0087 | concrete | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0088 | concrete | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0089 | concrete | after rain | low | 0.227 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0090 | concrete | after rain | medium | 0.227 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0091 | concrete | after rain | high | 0.227 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0092 | concrete | after rain | ultra | 0.227 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0093 | concrete | sea fog | low | 0.667 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0094 | concrete | sea fog | medium | 0.667 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0095 | concrete | sea fog | high | 0.667 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0096 | concrete | sea fog | ultra | 0.667 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0097 | red brick | clear | low | 0.85 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0098 | red brick | clear | medium | 0.85 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0099 | red brick | clear | high | 0.85 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0100 | red brick | clear | ultra | 0.85 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0101 | red brick | humid haze | low | 0.782 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0102 | red brick | humid haze | medium | 0.782 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0103 | red brick | humid haze | high | 0.782 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0104 | red brick | humid haze | ultra | 0.782 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0105 | red brick | drizzle | low | 0.554 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0106 | red brick | drizzle | medium | 0.554 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0107 | red brick | drizzle | high | 0.554 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0108 | red brick | drizzle | ultra | 0.554 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0109 | red brick | steady rain | low | 0.282 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0110 | red brick | steady rain | medium | 0.282 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0111 | red brick | steady rain | high | 0.282 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0112 | red brick | steady rain | ultra | 0.282 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0113 | red brick | heavy rain | low | 0.122 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0114 | red brick | heavy rain | medium | 0.122 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0115 | red brick | heavy rain | high | 0.122 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0116 | red brick | heavy rain | ultra | 0.122 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0117 | red brick | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0118 | red brick | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0119 | red brick | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0120 | red brick | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0121 | red brick | after rain | low | 0.231 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0122 | red brick | after rain | medium | 0.231 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0123 | red brick | after rain | high | 0.231 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0124 | red brick | after rain | ultra | 0.231 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0125 | red brick | sea fog | low | 0.646 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0126 | red brick | sea fog | medium | 0.646 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0127 | red brick | sea fog | high | 0.646 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0128 | red brick | sea fog | ultra | 0.646 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0129 | lime plaster | clear | low | 0.92 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0130 | lime plaster | clear | medium | 0.92 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0131 | lime plaster | clear | high | 0.92 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0132 | lime plaster | clear | ultra | 0.92 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0133 | lime plaster | humid haze | low | 0.848 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0134 | lime plaster | humid haze | medium | 0.848 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0135 | lime plaster | humid haze | high | 0.848 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0136 | lime plaster | humid haze | ultra | 0.848 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0137 | lime plaster | drizzle | low | 0.603 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0138 | lime plaster | drizzle | medium | 0.603 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0139 | lime plaster | drizzle | high | 0.603 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0140 | lime plaster | drizzle | ultra | 0.603 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0141 | lime plaster | steady rain | low | 0.308 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0142 | lime plaster | steady rain | medium | 0.308 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0143 | lime plaster | steady rain | high | 0.308 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0144 | lime plaster | steady rain | ultra | 0.308 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0145 | lime plaster | heavy rain | low | 0.132 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0146 | lime plaster | heavy rain | medium | 0.132 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0147 | lime plaster | heavy rain | high | 0.132 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0148 | lime plaster | heavy rain | ultra | 0.132 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0149 | lime plaster | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0150 | lime plaster | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0151 | lime plaster | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0152 | lime plaster | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0153 | lime plaster | after rain | low | 0.251 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0154 | lime plaster | after rain | medium | 0.251 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0155 | lime plaster | after rain | high | 0.251 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0156 | lime plaster | after rain | ultra | 0.251 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0157 | lime plaster | sea fog | low | 0.701 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0158 | lime plaster | sea fog | medium | 0.701 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0159 | lime plaster | sea fog | high | 0.701 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0160 | lime plaster | sea fog | ultra | 0.701 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0161 | corrugated tin | clear | low | 0.45 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0162 | corrugated tin | clear | medium | 0.45 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0163 | corrugated tin | clear | high | 0.45 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0164 | corrugated tin | clear | ultra | 0.45 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0165 | corrugated tin | humid haze | low | 0.41 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0166 | corrugated tin | humid haze | medium | 0.41 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0167 | corrugated tin | humid haze | high | 0.41 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0168 | corrugated tin | humid haze | ultra | 0.41 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0169 | corrugated tin | drizzle | low | 0.284 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0170 | corrugated tin | drizzle | medium | 0.284 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0171 | corrugated tin | drizzle | high | 0.284 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0172 | corrugated tin | drizzle | ultra | 0.284 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0173 | corrugated tin | steady rain | low | 0.142 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0174 | corrugated tin | steady rain | medium | 0.142 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0175 | corrugated tin | steady rain | high | 0.142 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0176 | corrugated tin | steady rain | ultra | 0.142 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0177 | corrugated tin | heavy rain | low | 0.068 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0178 | corrugated tin | heavy rain | medium | 0.068 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0179 | corrugated tin | heavy rain | high | 0.068 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0180 | corrugated tin | heavy rain | ultra | 0.068 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0181 | corrugated tin | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0182 | corrugated tin | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0183 | corrugated tin | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0184 | corrugated tin | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0185 | corrugated tin | after rain | low | 0.122 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0186 | corrugated tin | after rain | medium | 0.122 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0187 | corrugated tin | after rain | high | 0.122 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0188 | corrugated tin | after rain | ultra | 0.122 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0189 | corrugated tin | sea fog | low | 0.335 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0190 | corrugated tin | sea fog | medium | 0.335 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0191 | corrugated tin | sea fog | high | 0.335 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0192 | corrugated tin | sea fog | ultra | 0.335 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0193 | rusted steel | clear | low | 0.75 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0194 | rusted steel | clear | medium | 0.75 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0195 | rusted steel | clear | high | 0.75 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0196 | rusted steel | clear | ultra | 0.75 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0197 | rusted steel | humid haze | low | 0.673 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0198 | rusted steel | humid haze | medium | 0.673 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0199 | rusted steel | humid haze | high | 0.673 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0200 | rusted steel | humid haze | ultra | 0.673 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0201 | rusted steel | drizzle | low | 0.446 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0202 | rusted steel | drizzle | medium | 0.446 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0203 | rusted steel | drizzle | high | 0.446 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0204 | rusted steel | drizzle | ultra | 0.446 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0205 | rusted steel | steady rain | low | 0.2 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0206 | rusted steel | steady rain | medium | 0.2 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0207 | rusted steel | steady rain | high | 0.2 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0208 | rusted steel | steady rain | ultra | 0.2 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0209 | rusted steel | heavy rain | low | 0.082 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0210 | rusted steel | heavy rain | medium | 0.082 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0211 | rusted steel | heavy rain | high | 0.082 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0212 | rusted steel | heavy rain | ultra | 0.082 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0213 | rusted steel | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0214 | rusted steel | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0215 | rusted steel | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0216 | rusted steel | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0217 | rusted steel | after rain | low | 0.174 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0218 | rusted steel | after rain | medium | 0.174 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0219 | rusted steel | after rain | high | 0.174 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0220 | rusted steel | after rain | ultra | 0.174 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0221 | rusted steel | sea fog | low | 0.539 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0222 | rusted steel | sea fog | medium | 0.539 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0223 | rusted steel | sea fog | high | 0.539 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0224 | rusted steel | sea fog | ultra | 0.539 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0225 | painted steel | clear | low | 0.5 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0226 | painted steel | clear | medium | 0.5 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0227 | painted steel | clear | high | 0.5 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0228 | painted steel | clear | ultra | 0.5 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0229 | painted steel | humid haze | low | 0.453 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0230 | painted steel | humid haze | medium | 0.453 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0231 | painted steel | humid haze | high | 0.453 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0232 | painted steel | humid haze | ultra | 0.453 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0233 | painted steel | drizzle | low | 0.31 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0234 | painted steel | drizzle | medium | 0.31 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0235 | painted steel | drizzle | high | 0.31 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0236 | painted steel | drizzle | ultra | 0.31 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0237 | painted steel | steady rain | low | 0.151 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0238 | painted steel | steady rain | medium | 0.151 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0239 | painted steel | steady rain | high | 0.151 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0240 | painted steel | steady rain | ultra | 0.151 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0241 | painted steel | heavy rain | low | 0.07 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0242 | painted steel | heavy rain | medium | 0.07 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0243 | painted steel | heavy rain | high | 0.07 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0244 | painted steel | heavy rain | ultra | 0.07 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0245 | painted steel | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0246 | painted steel | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0247 | painted steel | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0248 | painted steel | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0249 | painted steel | after rain | low | 0.131 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0250 | painted steel | after rain | medium | 0.131 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0251 | painted steel | after rain | high | 0.131 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0252 | painted steel | after rain | ultra | 0.131 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0253 | painted steel | sea fog | low | 0.369 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0254 | painted steel | sea fog | medium | 0.369 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0255 | painted steel | sea fog | high | 0.369 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0256 | painted steel | sea fog | ultra | 0.369 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0257 | glass | clear | low | 0.05 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0258 | glass | clear | medium | 0.05 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0259 | glass | clear | high | 0.05 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0260 | glass | clear | ultra | 0.05 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0261 | glass | humid haze | low | 0.07 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0262 | glass | humid haze | medium | 0.07 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0263 | glass | humid haze | high | 0.07 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0264 | glass | humid haze | ultra | 0.07 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0265 | glass | drizzle | low | 0.097 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0266 | glass | drizzle | medium | 0.097 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0267 | glass | drizzle | high | 0.097 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0268 | glass | drizzle | ultra | 0.097 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0269 | glass | steady rain | low | 0.098 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0270 | glass | steady rain | medium | 0.098 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0271 | glass | steady rain | high | 0.098 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0272 | glass | steady rain | ultra | 0.098 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0273 | glass | heavy rain | low | 0.068 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0274 | glass | heavy rain | medium | 0.068 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0275 | glass | heavy rain | high | 0.068 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0276 | glass | heavy rain | ultra | 0.068 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0277 | glass | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0278 | glass | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0279 | glass | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0280 | glass | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0281 | glass | after rain | low | 0.074 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0282 | glass | after rain | medium | 0.074 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0283 | glass | after rain | high | 0.074 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0284 | glass | after rain | ultra | 0.074 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0285 | glass | sea fog | low | 0.083 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0286 | glass | sea fog | medium | 0.083 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0287 | glass | sea fog | high | 0.083 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0288 | glass | sea fog | ultra | 0.083 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0289 | old wood | clear | low | 0.8 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0290 | old wood | clear | medium | 0.8 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0291 | old wood | clear | high | 0.8 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0292 | old wood | clear | ultra | 0.8 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0293 | old wood | humid haze | low | 0.735 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0294 | old wood | humid haze | medium | 0.735 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0295 | old wood | humid haze | high | 0.735 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0296 | old wood | humid haze | ultra | 0.735 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0297 | old wood | drizzle | low | 0.518 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0298 | old wood | drizzle | medium | 0.518 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0299 | old wood | drizzle | high | 0.518 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0300 | old wood | drizzle | ultra | 0.518 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0301 | old wood | steady rain | low | 0.263 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0302 | old wood | steady rain | medium | 0.263 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0303 | old wood | steady rain | high | 0.263 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0304 | old wood | steady rain | ultra | 0.263 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0305 | old wood | heavy rain | low | 0.114 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0306 | old wood | heavy rain | medium | 0.114 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0307 | old wood | heavy rain | high | 0.114 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0308 | old wood | heavy rain | ultra | 0.114 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0309 | old wood | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0310 | old wood | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0311 | old wood | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0312 | old wood | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0313 | old wood | after rain | low | 0.216 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0314 | old wood | after rain | medium | 0.216 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0315 | old wood | after rain | high | 0.216 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0316 | old wood | after rain | ultra | 0.216 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0317 | old wood | sea fog | low | 0.606 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0318 | old wood | sea fog | medium | 0.606 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0319 | old wood | sea fog | high | 0.606 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0320 | old wood | sea fog | ultra | 0.606 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0321 | mud | clear | low | 0.7 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0322 | mud | clear | medium | 0.7 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0323 | mud | clear | high | 0.7 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0324 | mud | clear | ultra | 0.7 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0325 | mud | humid haze | low | 0.657 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0326 | mud | humid haze | medium | 0.657 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0327 | mud | humid haze | high | 0.657 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0328 | mud | humid haze | ultra | 0.657 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0329 | mud | drizzle | low | 0.49 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0330 | mud | drizzle | medium | 0.49 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0331 | mud | drizzle | high | 0.49 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0332 | mud | drizzle | ultra | 0.49 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0333 | mud | steady rain | low | 0.273 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0334 | mud | steady rain | medium | 0.273 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0335 | mud | steady rain | high | 0.273 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0336 | mud | steady rain | ultra | 0.273 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0337 | mud | heavy rain | low | 0.126 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0338 | mud | heavy rain | medium | 0.126 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0339 | mud | heavy rain | high | 0.126 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0340 | mud | heavy rain | ultra | 0.126 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0341 | mud | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0342 | mud | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0343 | mud | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0344 | mud | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0345 | mud | after rain | low | 0.218 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0346 | mud | after rain | medium | 0.218 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0347 | mud | after rain | high | 0.218 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0348 | mud | after rain | ultra | 0.218 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0349 | mud | sea fog | low | 0.556 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0350 | mud | sea fog | medium | 0.556 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0351 | mud | sea fog | high | 0.556 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0352 | mud | sea fog | ultra | 0.556 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0353 | sand | clear | low | 0.95 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0354 | sand | clear | medium | 0.95 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0355 | sand | clear | high | 0.95 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0356 | sand | clear | ultra | 0.95 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0357 | sand | humid haze | low | 0.881 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0358 | sand | humid haze | medium | 0.881 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0359 | sand | humid haze | high | 0.881 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0360 | sand | humid haze | ultra | 0.881 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0361 | sand | drizzle | low | 0.635 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0362 | sand | drizzle | medium | 0.635 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0363 | sand | drizzle | high | 0.635 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0364 | sand | drizzle | ultra | 0.635 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0365 | sand | steady rain | low | 0.333 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0366 | sand | steady rain | medium | 0.333 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0367 | sand | steady rain | high | 0.333 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0368 | sand | steady rain | ultra | 0.333 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0369 | sand | heavy rain | low | 0.145 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0370 | sand | heavy rain | medium | 0.145 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0371 | sand | heavy rain | high | 0.145 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0372 | sand | heavy rain | ultra | 0.145 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0373 | sand | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0374 | sand | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0375 | sand | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0376 | sand | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0377 | sand | after rain | low | 0.269 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0378 | sand | after rain | medium | 0.269 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0379 | sand | after rain | high | 0.269 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0380 | sand | after rain | ultra | 0.269 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0381 | sand | sea fog | low | 0.733 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0382 | sand | sea fog | medium | 0.733 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0383 | sand | sea fog | high | 0.733 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0384 | sand | sea fog | ultra | 0.733 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0385 | ceramic tile | clear | low | 0.3 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0386 | ceramic tile | clear | medium | 0.3 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0387 | ceramic tile | clear | high | 0.3 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0388 | ceramic tile | clear | ultra | 0.3 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0389 | ceramic tile | humid haze | low | 0.282 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0390 | ceramic tile | humid haze | medium | 0.282 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0391 | ceramic tile | humid haze | high | 0.282 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0392 | ceramic tile | humid haze | ultra | 0.282 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0393 | ceramic tile | drizzle | low | 0.215 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0394 | ceramic tile | drizzle | medium | 0.215 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0395 | ceramic tile | drizzle | high | 0.215 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0396 | ceramic tile | drizzle | ultra | 0.215 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0397 | ceramic tile | steady rain | low | 0.127 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0398 | ceramic tile | steady rain | medium | 0.127 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0399 | ceramic tile | steady rain | high | 0.127 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0400 | ceramic tile | steady rain | ultra | 0.127 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0401 | ceramic tile | heavy rain | low | 0.068 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0402 | ceramic tile | heavy rain | medium | 0.068 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0403 | ceramic tile | heavy rain | high | 0.068 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0404 | ceramic tile | heavy rain | ultra | 0.068 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0405 | ceramic tile | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0406 | ceramic tile | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0407 | ceramic tile | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0408 | ceramic tile | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0409 | ceramic tile | after rain | low | 0.105 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0410 | ceramic tile | after rain | medium | 0.105 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0411 | ceramic tile | after rain | high | 0.105 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0412 | ceramic tile | after rain | ultra | 0.105 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0413 | ceramic tile | sea fog | low | 0.241 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0414 | ceramic tile | sea fog | medium | 0.241 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0415 | ceramic tile | sea fog | high | 0.241 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0416 | ceramic tile | sea fog | ultra | 0.241 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0417 | cloth awning | clear | low | 0.95 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0418 | cloth awning | clear | medium | 0.95 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0419 | cloth awning | clear | high | 0.95 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0420 | cloth awning | clear | ultra | 0.95 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0421 | cloth awning | humid haze | low | 0.886 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0422 | cloth awning | humid haze | medium | 0.886 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0423 | cloth awning | humid haze | high | 0.886 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0424 | cloth awning | humid haze | ultra | 0.886 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0425 | cloth awning | drizzle | low | 0.65 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0426 | cloth awning | drizzle | medium | 0.65 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0427 | cloth awning | drizzle | high | 0.65 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0428 | cloth awning | drizzle | ultra | 0.65 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0429 | cloth awning | steady rain | low | 0.35 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0430 | cloth awning | steady rain | medium | 0.35 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0431 | cloth awning | steady rain | high | 0.35 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0432 | cloth awning | steady rain | ultra | 0.35 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0433 | cloth awning | heavy rain | low | 0.154 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0434 | cloth awning | heavy rain | medium | 0.154 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0435 | cloth awning | heavy rain | high | 0.154 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0436 | cloth awning | heavy rain | ultra | 0.154 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0437 | cloth awning | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0438 | cloth awning | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0439 | cloth awning | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0440 | cloth awning | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0441 | cloth awning | after rain | low | 0.279 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0442 | cloth awning | after rain | medium | 0.279 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0443 | cloth awning | after rain | high | 0.279 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0444 | cloth awning | after rain | ultra | 0.279 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0445 | cloth awning | sea fog | low | 0.744 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0446 | cloth awning | sea fog | medium | 0.744 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0447 | cloth awning | sea fog | high | 0.744 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0448 | cloth awning | sea fog | ultra | 0.744 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0449 | plastic tarp | clear | low | 0.4 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0450 | plastic tarp | clear | medium | 0.4 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0451 | plastic tarp | clear | high | 0.4 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0452 | plastic tarp | clear | ultra | 0.4 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0453 | plastic tarp | humid haze | low | 0.367 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0454 | plastic tarp | humid haze | medium | 0.367 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0455 | plastic tarp | humid haze | high | 0.367 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0456 | plastic tarp | humid haze | ultra | 0.367 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0457 | plastic tarp | drizzle | low | 0.26 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0458 | plastic tarp | drizzle | medium | 0.26 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0459 | plastic tarp | drizzle | high | 0.26 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0460 | plastic tarp | drizzle | ultra | 0.26 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0461 | plastic tarp | steady rain | low | 0.137 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0462 | plastic tarp | steady rain | medium | 0.137 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0463 | plastic tarp | steady rain | high | 0.137 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0464 | plastic tarp | steady rain | ultra | 0.137 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0465 | plastic tarp | heavy rain | low | 0.068 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0466 | plastic tarp | heavy rain | medium | 0.068 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0467 | plastic tarp | heavy rain | high | 0.068 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0468 | plastic tarp | heavy rain | ultra | 0.068 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0469 | plastic tarp | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0470 | plastic tarp | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0471 | plastic tarp | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0472 | plastic tarp | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0473 | plastic tarp | after rain | low | 0.116 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0474 | plastic tarp | after rain | medium | 0.116 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0475 | plastic tarp | after rain | high | 0.116 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0476 | plastic tarp | after rain | ultra | 0.116 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0477 | plastic tarp | sea fog | low | 0.304 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0478 | plastic tarp | sea fog | medium | 0.304 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0479 | plastic tarp | sea fog | high | 0.304 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0480 | plastic tarp | sea fog | ultra | 0.304 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0481 | water surface | clear | low | 0.02 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0482 | water surface | clear | medium | 0.02 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0483 | water surface | clear | high | 0.02 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0484 | water surface | clear | ultra | 0.02 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0485 | water surface | humid haze | low | 0.044 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0486 | water surface | humid haze | medium | 0.044 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0487 | water surface | humid haze | high | 0.044 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0488 | water surface | humid haze | ultra | 0.044 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0489 | water surface | drizzle | low | 0.083 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0490 | water surface | drizzle | medium | 0.083 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0491 | water surface | drizzle | high | 0.083 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0492 | water surface | drizzle | ultra | 0.083 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0493 | water surface | steady rain | low | 0.095 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0494 | water surface | steady rain | medium | 0.095 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0495 | water surface | steady rain | high | 0.095 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0496 | water surface | steady rain | ultra | 0.095 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0497 | water surface | heavy rain | low | 0.068 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0498 | water surface | heavy rain | medium | 0.068 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0499 | water surface | heavy rain | high | 0.068 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0500 | water surface | heavy rain | ultra | 0.068 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0501 | water surface | monsoon storm | low | 0.03 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0502 | water surface | monsoon storm | medium | 0.03 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0503 | water surface | monsoon storm | high | 0.03 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0504 | water surface | monsoon storm | ultra | 0.03 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0505 | water surface | after rain | low | 0.071 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0506 | water surface | after rain | medium | 0.071 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0507 | water surface | after rain | high | 0.071 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0508 | water surface | after rain | ultra | 0.071 | reflections: probes+SSR | 4096 px | imperfection pass |
| RB001-SWT-0509 | water surface | sea fog | low | 0.064 | reflections: probes+planar wet trick | 512 px | imperfection pass |
| RB001-SWT-0510 | water surface | sea fog | medium | 0.064 | reflections: probes+planar wet trick | 1024 px | imperfection pass |
| RB001-SWT-0511 | water surface | sea fog | high | 0.064 | reflections: probes+planar wet trick | 2048 px | imperfection pass |
| RB001-SWT-0512 | water surface | sea fog | ultra | 0.064 | reflections: probes+SSR | 4096 px | imperfection pass |

## A6. Light × city time × district

Each city light source through the night in each district.

| Test ID | Light | Time | District | Colour temp | Tint | On level | Ground lux | Check |
|---|---|---|---|---|---|---|---|---|
| RB001-LTD-0001 | sodium streetlight | 20:00 | Docks | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0002 | sodium streetlight | 20:00 | Chawl Lanes | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0003 | sodium streetlight | 20:00 | Old City | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0004 | sodium streetlight | 20:00 | Fort | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0005 | sodium streetlight | 20:00 | Glass Towers | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0006 | sodium streetlight | 20:00 | Fish Market | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0007 | sodium streetlight | 20:00 | Rail Yard | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0008 | sodium streetlight | 20:00 | Sea Face | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0009 | sodium streetlight | 20:00 | Tunnels | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0010 | sodium streetlight | 20:00 | Hills | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0011 | sodium streetlight | 21:00 | Docks | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0012 | sodium streetlight | 21:00 | Chawl Lanes | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0013 | sodium streetlight | 21:00 | Old City | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0014 | sodium streetlight | 21:00 | Fort | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0015 | sodium streetlight | 21:00 | Glass Towers | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0016 | sodium streetlight | 21:00 | Fish Market | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0017 | sodium streetlight | 21:00 | Rail Yard | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0018 | sodium streetlight | 21:00 | Sea Face | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0019 | sodium streetlight | 21:00 | Tunnels | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0020 | sodium streetlight | 21:00 | Hills | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0021 | sodium streetlight | 22:00 | Docks | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0022 | sodium streetlight | 22:00 | Chawl Lanes | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0023 | sodium streetlight | 22:00 | Old City | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0024 | sodium streetlight | 22:00 | Fort | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0025 | sodium streetlight | 22:00 | Glass Towers | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0026 | sodium streetlight | 22:00 | Fish Market | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0027 | sodium streetlight | 22:00 | Rail Yard | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0028 | sodium streetlight | 22:00 | Sea Face | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0029 | sodium streetlight | 22:00 | Tunnels | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0030 | sodium streetlight | 22:00 | Hills | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0031 | sodium streetlight | 23:00 | Docks | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0032 | sodium streetlight | 23:00 | Chawl Lanes | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0033 | sodium streetlight | 23:00 | Old City | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0034 | sodium streetlight | 23:00 | Fort | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0035 | sodium streetlight | 23:00 | Glass Towers | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0036 | sodium streetlight | 23:00 | Fish Market | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0037 | sodium streetlight | 23:00 | Rail Yard | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0038 | sodium streetlight | 23:00 | Sea Face | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0039 | sodium streetlight | 23:00 | Tunnels | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0040 | sodium streetlight | 23:00 | Hills | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0041 | sodium streetlight | 00:00 | Docks | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0042 | sodium streetlight | 00:00 | Chawl Lanes | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0043 | sodium streetlight | 00:00 | Old City | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0044 | sodium streetlight | 00:00 | Fort | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0045 | sodium streetlight | 00:00 | Glass Towers | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0046 | sodium streetlight | 00:00 | Fish Market | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0047 | sodium streetlight | 00:00 | Rail Yard | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0048 | sodium streetlight | 00:00 | Sea Face | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0049 | sodium streetlight | 00:00 | Tunnels | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0050 | sodium streetlight | 00:00 | Hills | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0051 | sodium streetlight | 01:00 | Docks | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0052 | sodium streetlight | 01:00 | Chawl Lanes | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0053 | sodium streetlight | 01:00 | Old City | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0054 | sodium streetlight | 01:00 | Fort | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0055 | sodium streetlight | 01:00 | Glass Towers | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0056 | sodium streetlight | 01:00 | Fish Market | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0057 | sodium streetlight | 01:00 | Rail Yard | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0058 | sodium streetlight | 01:00 | Sea Face | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0059 | sodium streetlight | 01:00 | Tunnels | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0060 | sodium streetlight | 01:00 | Hills | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0061 | sodium streetlight | 02:00 | Docks | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0062 | sodium streetlight | 02:00 | Chawl Lanes | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0063 | sodium streetlight | 02:00 | Old City | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0064 | sodium streetlight | 02:00 | Fort | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0065 | sodium streetlight | 02:00 | Glass Towers | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0066 | sodium streetlight | 02:00 | Fish Market | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0067 | sodium streetlight | 02:00 | Rail Yard | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0068 | sodium streetlight | 02:00 | Sea Face | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0069 | sodium streetlight | 02:00 | Tunnels | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0070 | sodium streetlight | 02:00 | Hills | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0071 | sodium streetlight | 03:00 | Docks | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0072 | sodium streetlight | 03:00 | Chawl Lanes | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0073 | sodium streetlight | 03:00 | Old City | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0074 | sodium streetlight | 03:00 | Fort | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0075 | sodium streetlight | 03:00 | Glass Towers | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0076 | sodium streetlight | 03:00 | Fish Market | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0077 | sodium streetlight | 03:00 | Rail Yard | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0078 | sodium streetlight | 03:00 | Sea Face | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0079 | sodium streetlight | 03:00 | Tunnels | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0080 | sodium streetlight | 03:00 | Hills | 2050 K | #FF8B14 | 1.00 | 18 lux | colour mix check |
| RB001-LTD-0081 | sodium streetlight | 03:17 | Docks | 2050 K | #FF8B14 | 0.60 | 18 lux | colour mix check |
| RB001-LTD-0082 | sodium streetlight | 03:17 | Chawl Lanes | 2050 K | #FF8B14 | 0.60 | 18 lux | colour mix check |
| RB001-LTD-0083 | sodium streetlight | 03:17 | Old City | 2050 K | #FF8B14 | 0.60 | 18 lux | colour mix check |
| RB001-LTD-0084 | sodium streetlight | 03:17 | Fort | 2050 K | #FF8B14 | 0.60 | 18 lux | colour mix check |
| RB001-LTD-0085 | sodium streetlight | 03:17 | Glass Towers | 2050 K | #FF8B14 | 0.60 | 18 lux | colour mix check |
| RB001-LTD-0086 | sodium streetlight | 03:17 | Fish Market | 2050 K | #FF8B14 | 0.60 | 18 lux | colour mix check |
| RB001-LTD-0087 | sodium streetlight | 03:17 | Rail Yard | 2050 K | #FF8B14 | 0.60 | 18 lux | colour mix check |
| RB001-LTD-0088 | sodium streetlight | 03:17 | Sea Face | 2050 K | #FF8B14 | 0.60 | 18 lux | colour mix check |
| RB001-LTD-0089 | sodium streetlight | 03:17 | Tunnels | 2050 K | #FF8B14 | 0.60 | 18 lux | colour mix check |
| RB001-LTD-0090 | sodium streetlight | 03:17 | Hills | 2050 K | #FF8B14 | 0.60 | 18 lux | colour mix check |
| RB001-LTD-0091 | sodium streetlight | 04:00 | Docks | 2050 K | #FF8B14 | 0.80 | 18 lux | colour mix check |
| RB001-LTD-0092 | sodium streetlight | 04:00 | Chawl Lanes | 2050 K | #FF8B14 | 0.80 | 18 lux | colour mix check |
| RB001-LTD-0093 | sodium streetlight | 04:00 | Old City | 2050 K | #FF8B14 | 0.80 | 18 lux | colour mix check |
| RB001-LTD-0094 | sodium streetlight | 04:00 | Fort | 2050 K | #FF8B14 | 0.80 | 18 lux | colour mix check |
| RB001-LTD-0095 | sodium streetlight | 04:00 | Glass Towers | 2050 K | #FF8B14 | 0.80 | 18 lux | colour mix check |
| RB001-LTD-0096 | sodium streetlight | 04:00 | Fish Market | 2050 K | #FF8B14 | 0.80 | 18 lux | colour mix check |
| RB001-LTD-0097 | sodium streetlight | 04:00 | Rail Yard | 2050 K | #FF8B14 | 0.80 | 18 lux | colour mix check |
| RB001-LTD-0098 | sodium streetlight | 04:00 | Sea Face | 2050 K | #FF8B14 | 0.80 | 18 lux | colour mix check |
| RB001-LTD-0099 | sodium streetlight | 04:00 | Tunnels | 2050 K | #FF8B14 | 0.80 | 18 lux | colour mix check |
| RB001-LTD-0100 | sodium streetlight | 04:00 | Hills | 2050 K | #FF8B14 | 0.80 | 18 lux | colour mix check |
| RB001-LTD-0101 | LED streetlight | 20:00 | Docks | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0102 | LED streetlight | 20:00 | Chawl Lanes | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0103 | LED streetlight | 20:00 | Old City | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0104 | LED streetlight | 20:00 | Fort | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0105 | LED streetlight | 20:00 | Glass Towers | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0106 | LED streetlight | 20:00 | Fish Market | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0107 | LED streetlight | 20:00 | Rail Yard | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0108 | LED streetlight | 20:00 | Sea Face | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0109 | LED streetlight | 20:00 | Tunnels | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0110 | LED streetlight | 20:00 | Hills | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0111 | LED streetlight | 21:00 | Docks | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0112 | LED streetlight | 21:00 | Chawl Lanes | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0113 | LED streetlight | 21:00 | Old City | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0114 | LED streetlight | 21:00 | Fort | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0115 | LED streetlight | 21:00 | Glass Towers | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0116 | LED streetlight | 21:00 | Fish Market | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0117 | LED streetlight | 21:00 | Rail Yard | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0118 | LED streetlight | 21:00 | Sea Face | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0119 | LED streetlight | 21:00 | Tunnels | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0120 | LED streetlight | 21:00 | Hills | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0121 | LED streetlight | 22:00 | Docks | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0122 | LED streetlight | 22:00 | Chawl Lanes | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0123 | LED streetlight | 22:00 | Old City | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0124 | LED streetlight | 22:00 | Fort | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0125 | LED streetlight | 22:00 | Glass Towers | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0126 | LED streetlight | 22:00 | Fish Market | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0127 | LED streetlight | 22:00 | Rail Yard | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0128 | LED streetlight | 22:00 | Sea Face | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0129 | LED streetlight | 22:00 | Tunnels | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0130 | LED streetlight | 22:00 | Hills | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0131 | LED streetlight | 23:00 | Docks | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0132 | LED streetlight | 23:00 | Chawl Lanes | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0133 | LED streetlight | 23:00 | Old City | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0134 | LED streetlight | 23:00 | Fort | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0135 | LED streetlight | 23:00 | Glass Towers | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0136 | LED streetlight | 23:00 | Fish Market | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0137 | LED streetlight | 23:00 | Rail Yard | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0138 | LED streetlight | 23:00 | Sea Face | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0139 | LED streetlight | 23:00 | Tunnels | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0140 | LED streetlight | 23:00 | Hills | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0141 | LED streetlight | 00:00 | Docks | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0142 | LED streetlight | 00:00 | Chawl Lanes | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0143 | LED streetlight | 00:00 | Old City | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0144 | LED streetlight | 00:00 | Fort | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0145 | LED streetlight | 00:00 | Glass Towers | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0146 | LED streetlight | 00:00 | Fish Market | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0147 | LED streetlight | 00:00 | Rail Yard | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0148 | LED streetlight | 00:00 | Sea Face | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0149 | LED streetlight | 00:00 | Tunnels | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0150 | LED streetlight | 00:00 | Hills | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0151 | LED streetlight | 01:00 | Docks | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0152 | LED streetlight | 01:00 | Chawl Lanes | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0153 | LED streetlight | 01:00 | Old City | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0154 | LED streetlight | 01:00 | Fort | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0155 | LED streetlight | 01:00 | Glass Towers | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0156 | LED streetlight | 01:00 | Fish Market | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0157 | LED streetlight | 01:00 | Rail Yard | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0158 | LED streetlight | 01:00 | Sea Face | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0159 | LED streetlight | 01:00 | Tunnels | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0160 | LED streetlight | 01:00 | Hills | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0161 | LED streetlight | 02:00 | Docks | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0162 | LED streetlight | 02:00 | Chawl Lanes | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0163 | LED streetlight | 02:00 | Old City | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0164 | LED streetlight | 02:00 | Fort | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0165 | LED streetlight | 02:00 | Glass Towers | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0166 | LED streetlight | 02:00 | Fish Market | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0167 | LED streetlight | 02:00 | Rail Yard | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0168 | LED streetlight | 02:00 | Sea Face | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0169 | LED streetlight | 02:00 | Tunnels | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0170 | LED streetlight | 02:00 | Hills | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0171 | LED streetlight | 03:00 | Docks | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0172 | LED streetlight | 03:00 | Chawl Lanes | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0173 | LED streetlight | 03:00 | Old City | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0174 | LED streetlight | 03:00 | Fort | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0175 | LED streetlight | 03:00 | Glass Towers | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0176 | LED streetlight | 03:00 | Fish Market | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0177 | LED streetlight | 03:00 | Rail Yard | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0178 | LED streetlight | 03:00 | Sea Face | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0179 | LED streetlight | 03:00 | Tunnels | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0180 | LED streetlight | 03:00 | Hills | 4500 K | #FFD9BB | 1.00 | 25 lux | colour mix check |
| RB001-LTD-0181 | LED streetlight | 03:17 | Docks | 4500 K | #FFD9BB | 0.60 | 25 lux | colour mix check |
| RB001-LTD-0182 | LED streetlight | 03:17 | Chawl Lanes | 4500 K | #FFD9BB | 0.60 | 25 lux | colour mix check |
| RB001-LTD-0183 | LED streetlight | 03:17 | Old City | 4500 K | #FFD9BB | 0.60 | 25 lux | colour mix check |
| RB001-LTD-0184 | LED streetlight | 03:17 | Fort | 4500 K | #FFD9BB | 0.60 | 25 lux | colour mix check |
| RB001-LTD-0185 | LED streetlight | 03:17 | Glass Towers | 4500 K | #FFD9BB | 0.60 | 25 lux | colour mix check |
| RB001-LTD-0186 | LED streetlight | 03:17 | Fish Market | 4500 K | #FFD9BB | 0.60 | 25 lux | colour mix check |
| RB001-LTD-0187 | LED streetlight | 03:17 | Rail Yard | 4500 K | #FFD9BB | 0.60 | 25 lux | colour mix check |
| RB001-LTD-0188 | LED streetlight | 03:17 | Sea Face | 4500 K | #FFD9BB | 0.60 | 25 lux | colour mix check |
| RB001-LTD-0189 | LED streetlight | 03:17 | Tunnels | 4500 K | #FFD9BB | 0.60 | 25 lux | colour mix check |
| RB001-LTD-0190 | LED streetlight | 03:17 | Hills | 4500 K | #FFD9BB | 0.60 | 25 lux | colour mix check |
| RB001-LTD-0191 | LED streetlight | 04:00 | Docks | 4500 K | #FFD9BB | 0.80 | 25 lux | colour mix check |
| RB001-LTD-0192 | LED streetlight | 04:00 | Chawl Lanes | 4500 K | #FFD9BB | 0.80 | 25 lux | colour mix check |
| RB001-LTD-0193 | LED streetlight | 04:00 | Old City | 4500 K | #FFD9BB | 0.80 | 25 lux | colour mix check |
| RB001-LTD-0194 | LED streetlight | 04:00 | Fort | 4500 K | #FFD9BB | 0.80 | 25 lux | colour mix check |
| RB001-LTD-0195 | LED streetlight | 04:00 | Glass Towers | 4500 K | #FFD9BB | 0.80 | 25 lux | colour mix check |
| RB001-LTD-0196 | LED streetlight | 04:00 | Fish Market | 4500 K | #FFD9BB | 0.80 | 25 lux | colour mix check |
| RB001-LTD-0197 | LED streetlight | 04:00 | Rail Yard | 4500 K | #FFD9BB | 0.80 | 25 lux | colour mix check |
| RB001-LTD-0198 | LED streetlight | 04:00 | Sea Face | 4500 K | #FFD9BB | 0.80 | 25 lux | colour mix check |
| RB001-LTD-0199 | LED streetlight | 04:00 | Tunnels | 4500 K | #FFD9BB | 0.80 | 25 lux | colour mix check |
| RB001-LTD-0200 | LED streetlight | 04:00 | Hills | 4500 K | #FFD9BB | 0.80 | 25 lux | colour mix check |
| RB001-LTD-0201 | tube light | 20:00 | Docks | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0202 | tube light | 20:00 | Chawl Lanes | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0203 | tube light | 20:00 | Old City | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0204 | tube light | 20:00 | Fort | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0205 | tube light | 20:00 | Glass Towers | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0206 | tube light | 20:00 | Fish Market | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0207 | tube light | 20:00 | Rail Yard | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0208 | tube light | 20:00 | Sea Face | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0209 | tube light | 20:00 | Tunnels | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0210 | tube light | 20:00 | Hills | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0211 | tube light | 21:00 | Docks | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0212 | tube light | 21:00 | Chawl Lanes | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0213 | tube light | 21:00 | Old City | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0214 | tube light | 21:00 | Fort | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0215 | tube light | 21:00 | Glass Towers | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0216 | tube light | 21:00 | Fish Market | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0217 | tube light | 21:00 | Rail Yard | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0218 | tube light | 21:00 | Sea Face | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0219 | tube light | 21:00 | Tunnels | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0220 | tube light | 21:00 | Hills | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0221 | tube light | 22:00 | Docks | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0222 | tube light | 22:00 | Chawl Lanes | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0223 | tube light | 22:00 | Old City | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0224 | tube light | 22:00 | Fort | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0225 | tube light | 22:00 | Glass Towers | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0226 | tube light | 22:00 | Fish Market | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0227 | tube light | 22:00 | Rail Yard | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0228 | tube light | 22:00 | Sea Face | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0229 | tube light | 22:00 | Tunnels | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0230 | tube light | 22:00 | Hills | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0231 | tube light | 23:00 | Docks | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0232 | tube light | 23:00 | Chawl Lanes | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0233 | tube light | 23:00 | Old City | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0234 | tube light | 23:00 | Fort | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0235 | tube light | 23:00 | Glass Towers | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0236 | tube light | 23:00 | Fish Market | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0237 | tube light | 23:00 | Rail Yard | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0238 | tube light | 23:00 | Sea Face | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0239 | tube light | 23:00 | Tunnels | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0240 | tube light | 23:00 | Hills | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0241 | tube light | 00:00 | Docks | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0242 | tube light | 00:00 | Chawl Lanes | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0243 | tube light | 00:00 | Old City | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0244 | tube light | 00:00 | Fort | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0245 | tube light | 00:00 | Glass Towers | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0246 | tube light | 00:00 | Fish Market | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0247 | tube light | 00:00 | Rail Yard | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0248 | tube light | 00:00 | Sea Face | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0249 | tube light | 00:00 | Tunnels | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0250 | tube light | 00:00 | Hills | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0251 | tube light | 01:00 | Docks | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0252 | tube light | 01:00 | Chawl Lanes | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0253 | tube light | 01:00 | Old City | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0254 | tube light | 01:00 | Fort | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0255 | tube light | 01:00 | Glass Towers | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0256 | tube light | 01:00 | Fish Market | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0257 | tube light | 01:00 | Rail Yard | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0258 | tube light | 01:00 | Sea Face | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0259 | tube light | 01:00 | Tunnels | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0260 | tube light | 01:00 | Hills | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0261 | tube light | 02:00 | Docks | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0262 | tube light | 02:00 | Chawl Lanes | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0263 | tube light | 02:00 | Old City | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0264 | tube light | 02:00 | Fort | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0265 | tube light | 02:00 | Glass Towers | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0266 | tube light | 02:00 | Fish Market | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0267 | tube light | 02:00 | Rail Yard | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0268 | tube light | 02:00 | Sea Face | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0269 | tube light | 02:00 | Tunnels | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0270 | tube light | 02:00 | Hills | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0271 | tube light | 03:00 | Docks | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0272 | tube light | 03:00 | Chawl Lanes | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0273 | tube light | 03:00 | Old City | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0274 | tube light | 03:00 | Fort | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0275 | tube light | 03:00 | Glass Towers | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0276 | tube light | 03:00 | Fish Market | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0277 | tube light | 03:00 | Rail Yard | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0278 | tube light | 03:00 | Sea Face | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0279 | tube light | 03:00 | Tunnels | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0280 | tube light | 03:00 | Hills | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0281 | tube light | 03:17 | Docks | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0282 | tube light | 03:17 | Chawl Lanes | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0283 | tube light | 03:17 | Old City | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0284 | tube light | 03:17 | Fort | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0285 | tube light | 03:17 | Glass Towers | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0286 | tube light | 03:17 | Fish Market | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0287 | tube light | 03:17 | Rail Yard | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0288 | tube light | 03:17 | Sea Face | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0289 | tube light | 03:17 | Tunnels | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0290 | tube light | 03:17 | Hills | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0291 | tube light | 04:00 | Docks | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0292 | tube light | 04:00 | Chawl Lanes | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0293 | tube light | 04:00 | Old City | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0294 | tube light | 04:00 | Fort | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0295 | tube light | 04:00 | Glass Towers | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0296 | tube light | 04:00 | Fish Market | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0297 | tube light | 04:00 | Rail Yard | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0298 | tube light | 04:00 | Sea Face | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0299 | tube light | 04:00 | Tunnels | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0300 | tube light | 04:00 | Hills | 6500 K | #FFFEFA | 1.00 | 60 lux | colour mix check |
| RB001-LTD-0301 | neon sign | 20:00 | Docks | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0302 | neon sign | 20:00 | Chawl Lanes | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0303 | neon sign | 20:00 | Old City | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0304 | neon sign | 20:00 | Fort | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0305 | neon sign | 20:00 | Glass Towers | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0306 | neon sign | 20:00 | Fish Market | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0307 | neon sign | 20:00 | Rail Yard | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0308 | neon sign | 20:00 | Sea Face | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0309 | neon sign | 20:00 | Tunnels | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0310 | neon sign | 20:00 | Hills | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0311 | neon sign | 21:00 | Docks | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0312 | neon sign | 21:00 | Chawl Lanes | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0313 | neon sign | 21:00 | Old City | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0314 | neon sign | 21:00 | Fort | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0315 | neon sign | 21:00 | Glass Towers | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0316 | neon sign | 21:00 | Fish Market | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0317 | neon sign | 21:00 | Rail Yard | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0318 | neon sign | 21:00 | Sea Face | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0319 | neon sign | 21:00 | Tunnels | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0320 | neon sign | 21:00 | Hills | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0321 | neon sign | 22:00 | Docks | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0322 | neon sign | 22:00 | Chawl Lanes | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0323 | neon sign | 22:00 | Old City | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0324 | neon sign | 22:00 | Fort | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0325 | neon sign | 22:00 | Glass Towers | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0326 | neon sign | 22:00 | Fish Market | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0327 | neon sign | 22:00 | Rail Yard | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0328 | neon sign | 22:00 | Sea Face | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0329 | neon sign | 22:00 | Tunnels | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0330 | neon sign | 22:00 | Hills | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0331 | neon sign | 23:00 | Docks | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0332 | neon sign | 23:00 | Chawl Lanes | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0333 | neon sign | 23:00 | Old City | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0334 | neon sign | 23:00 | Fort | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0335 | neon sign | 23:00 | Glass Towers | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0336 | neon sign | 23:00 | Fish Market | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0337 | neon sign | 23:00 | Rail Yard | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0338 | neon sign | 23:00 | Sea Face | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0339 | neon sign | 23:00 | Tunnels | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0340 | neon sign | 23:00 | Hills | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0341 | neon sign | 00:00 | Docks | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0342 | neon sign | 00:00 | Chawl Lanes | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0343 | neon sign | 00:00 | Old City | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0344 | neon sign | 00:00 | Fort | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0345 | neon sign | 00:00 | Glass Towers | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0346 | neon sign | 00:00 | Fish Market | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0347 | neon sign | 00:00 | Rail Yard | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0348 | neon sign | 00:00 | Sea Face | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0349 | neon sign | 00:00 | Tunnels | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0350 | neon sign | 00:00 | Hills | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0351 | neon sign | 01:00 | Docks | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0352 | neon sign | 01:00 | Chawl Lanes | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0353 | neon sign | 01:00 | Old City | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0354 | neon sign | 01:00 | Fort | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0355 | neon sign | 01:00 | Glass Towers | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0356 | neon sign | 01:00 | Fish Market | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0357 | neon sign | 01:00 | Rail Yard | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0358 | neon sign | 01:00 | Sea Face | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0359 | neon sign | 01:00 | Tunnels | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0360 | neon sign | 01:00 | Hills | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0361 | neon sign | 02:00 | Docks | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0362 | neon sign | 02:00 | Chawl Lanes | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0363 | neon sign | 02:00 | Old City | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0364 | neon sign | 02:00 | Fort | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0365 | neon sign | 02:00 | Glass Towers | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0366 | neon sign | 02:00 | Fish Market | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0367 | neon sign | 02:00 | Rail Yard | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0368 | neon sign | 02:00 | Sea Face | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0369 | neon sign | 02:00 | Tunnels | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0370 | neon sign | 02:00 | Hills | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0371 | neon sign | 03:00 | Docks | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0372 | neon sign | 03:00 | Chawl Lanes | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0373 | neon sign | 03:00 | Old City | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0374 | neon sign | 03:00 | Fort | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0375 | neon sign | 03:00 | Glass Towers | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0376 | neon sign | 03:00 | Fish Market | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0377 | neon sign | 03:00 | Rail Yard | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0378 | neon sign | 03:00 | Sea Face | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0379 | neon sign | 03:00 | Tunnels | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0380 | neon sign | 03:00 | Hills | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0381 | neon sign | 03:17 | Docks | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0382 | neon sign | 03:17 | Chawl Lanes | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0383 | neon sign | 03:17 | Old City | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0384 | neon sign | 03:17 | Fort | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0385 | neon sign | 03:17 | Glass Towers | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0386 | neon sign | 03:17 | Fish Market | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0387 | neon sign | 03:17 | Rail Yard | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0388 | neon sign | 03:17 | Sea Face | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0389 | neon sign | 03:17 | Tunnels | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0390 | neon sign | 03:17 | Hills | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0391 | neon sign | 04:00 | Docks | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0392 | neon sign | 04:00 | Chawl Lanes | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0393 | neon sign | 04:00 | Old City | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0394 | neon sign | 04:00 | Fort | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0395 | neon sign | 04:00 | Glass Towers | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0396 | neon sign | 04:00 | Fish Market | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0397 | neon sign | 04:00 | Rail Yard | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0398 | neon sign | 04:00 | Sea Face | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0399 | neon sign | 04:00 | Tunnels | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0400 | neon sign | 04:00 | Hills | 0 K | varies | 1.00 | 4 lux | colour mix check |
| RB001-LTD-0401 | car headlight | 20:00 | Docks | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0402 | car headlight | 20:00 | Chawl Lanes | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0403 | car headlight | 20:00 | Old City | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0404 | car headlight | 20:00 | Fort | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0405 | car headlight | 20:00 | Glass Towers | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0406 | car headlight | 20:00 | Fish Market | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0407 | car headlight | 20:00 | Rail Yard | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0408 | car headlight | 20:00 | Sea Face | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0409 | car headlight | 20:00 | Tunnels | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0410 | car headlight | 20:00 | Hills | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0411 | car headlight | 21:00 | Docks | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0412 | car headlight | 21:00 | Chawl Lanes | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0413 | car headlight | 21:00 | Old City | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0414 | car headlight | 21:00 | Fort | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0415 | car headlight | 21:00 | Glass Towers | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0416 | car headlight | 21:00 | Fish Market | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0417 | car headlight | 21:00 | Rail Yard | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0418 | car headlight | 21:00 | Sea Face | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0419 | car headlight | 21:00 | Tunnels | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0420 | car headlight | 21:00 | Hills | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0421 | car headlight | 22:00 | Docks | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0422 | car headlight | 22:00 | Chawl Lanes | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0423 | car headlight | 22:00 | Old City | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0424 | car headlight | 22:00 | Fort | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0425 | car headlight | 22:00 | Glass Towers | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0426 | car headlight | 22:00 | Fish Market | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0427 | car headlight | 22:00 | Rail Yard | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0428 | car headlight | 22:00 | Sea Face | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0429 | car headlight | 22:00 | Tunnels | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0430 | car headlight | 22:00 | Hills | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0431 | car headlight | 23:00 | Docks | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0432 | car headlight | 23:00 | Chawl Lanes | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0433 | car headlight | 23:00 | Old City | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0434 | car headlight | 23:00 | Fort | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0435 | car headlight | 23:00 | Glass Towers | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0436 | car headlight | 23:00 | Fish Market | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0437 | car headlight | 23:00 | Rail Yard | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0438 | car headlight | 23:00 | Sea Face | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0439 | car headlight | 23:00 | Tunnels | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0440 | car headlight | 23:00 | Hills | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0441 | car headlight | 00:00 | Docks | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0442 | car headlight | 00:00 | Chawl Lanes | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0443 | car headlight | 00:00 | Old City | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0444 | car headlight | 00:00 | Fort | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0445 | car headlight | 00:00 | Glass Towers | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0446 | car headlight | 00:00 | Fish Market | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0447 | car headlight | 00:00 | Rail Yard | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0448 | car headlight | 00:00 | Sea Face | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0449 | car headlight | 00:00 | Tunnels | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0450 | car headlight | 00:00 | Hills | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0451 | car headlight | 01:00 | Docks | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0452 | car headlight | 01:00 | Chawl Lanes | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0453 | car headlight | 01:00 | Old City | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0454 | car headlight | 01:00 | Fort | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0455 | car headlight | 01:00 | Glass Towers | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0456 | car headlight | 01:00 | Fish Market | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0457 | car headlight | 01:00 | Rail Yard | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0458 | car headlight | 01:00 | Sea Face | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0459 | car headlight | 01:00 | Tunnels | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0460 | car headlight | 01:00 | Hills | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0461 | car headlight | 02:00 | Docks | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0462 | car headlight | 02:00 | Chawl Lanes | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0463 | car headlight | 02:00 | Old City | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0464 | car headlight | 02:00 | Fort | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0465 | car headlight | 02:00 | Glass Towers | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0466 | car headlight | 02:00 | Fish Market | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0467 | car headlight | 02:00 | Rail Yard | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0468 | car headlight | 02:00 | Sea Face | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0469 | car headlight | 02:00 | Tunnels | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0470 | car headlight | 02:00 | Hills | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0471 | car headlight | 03:00 | Docks | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0472 | car headlight | 03:00 | Chawl Lanes | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0473 | car headlight | 03:00 | Old City | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0474 | car headlight | 03:00 | Fort | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0475 | car headlight | 03:00 | Glass Towers | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0476 | car headlight | 03:00 | Fish Market | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0477 | car headlight | 03:00 | Rail Yard | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0478 | car headlight | 03:00 | Sea Face | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0479 | car headlight | 03:00 | Tunnels | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0480 | car headlight | 03:00 | Hills | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0481 | car headlight | 03:17 | Docks | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0482 | car headlight | 03:17 | Chawl Lanes | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0483 | car headlight | 03:17 | Old City | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0484 | car headlight | 03:17 | Fort | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0485 | car headlight | 03:17 | Glass Towers | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0486 | car headlight | 03:17 | Fish Market | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0487 | car headlight | 03:17 | Rail Yard | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0488 | car headlight | 03:17 | Sea Face | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0489 | car headlight | 03:17 | Tunnels | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0490 | car headlight | 03:17 | Hills | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0491 | car headlight | 04:00 | Docks | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0492 | car headlight | 04:00 | Chawl Lanes | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0493 | car headlight | 04:00 | Old City | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0494 | car headlight | 04:00 | Fort | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0495 | car headlight | 04:00 | Glass Towers | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0496 | car headlight | 04:00 | Fish Market | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0497 | car headlight | 04:00 | Rail Yard | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0498 | car headlight | 04:00 | Sea Face | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0499 | car headlight | 04:00 | Tunnels | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0500 | car headlight | 04:00 | Hills | 4300 K | #FFD5B3 | 1.00 | 40 lux | colour mix check |
| RB001-LTD-0501 | flashlight | 20:00 | Docks | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0502 | flashlight | 20:00 | Chawl Lanes | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0503 | flashlight | 20:00 | Old City | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0504 | flashlight | 20:00 | Fort | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0505 | flashlight | 20:00 | Glass Towers | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0506 | flashlight | 20:00 | Fish Market | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0507 | flashlight | 20:00 | Rail Yard | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0508 | flashlight | 20:00 | Sea Face | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0509 | flashlight | 20:00 | Tunnels | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0510 | flashlight | 20:00 | Hills | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0511 | flashlight | 21:00 | Docks | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0512 | flashlight | 21:00 | Chawl Lanes | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0513 | flashlight | 21:00 | Old City | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0514 | flashlight | 21:00 | Fort | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0515 | flashlight | 21:00 | Glass Towers | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0516 | flashlight | 21:00 | Fish Market | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0517 | flashlight | 21:00 | Rail Yard | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0518 | flashlight | 21:00 | Sea Face | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0519 | flashlight | 21:00 | Tunnels | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0520 | flashlight | 21:00 | Hills | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0521 | flashlight | 22:00 | Docks | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0522 | flashlight | 22:00 | Chawl Lanes | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0523 | flashlight | 22:00 | Old City | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0524 | flashlight | 22:00 | Fort | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0525 | flashlight | 22:00 | Glass Towers | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0526 | flashlight | 22:00 | Fish Market | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0527 | flashlight | 22:00 | Rail Yard | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0528 | flashlight | 22:00 | Sea Face | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0529 | flashlight | 22:00 | Tunnels | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0530 | flashlight | 22:00 | Hills | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0531 | flashlight | 23:00 | Docks | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0532 | flashlight | 23:00 | Chawl Lanes | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0533 | flashlight | 23:00 | Old City | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0534 | flashlight | 23:00 | Fort | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0535 | flashlight | 23:00 | Glass Towers | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0536 | flashlight | 23:00 | Fish Market | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0537 | flashlight | 23:00 | Rail Yard | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0538 | flashlight | 23:00 | Sea Face | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0539 | flashlight | 23:00 | Tunnels | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0540 | flashlight | 23:00 | Hills | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0541 | flashlight | 00:00 | Docks | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0542 | flashlight | 00:00 | Chawl Lanes | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0543 | flashlight | 00:00 | Old City | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0544 | flashlight | 00:00 | Fort | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0545 | flashlight | 00:00 | Glass Towers | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0546 | flashlight | 00:00 | Fish Market | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0547 | flashlight | 00:00 | Rail Yard | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0548 | flashlight | 00:00 | Sea Face | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0549 | flashlight | 00:00 | Tunnels | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0550 | flashlight | 00:00 | Hills | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0551 | flashlight | 01:00 | Docks | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0552 | flashlight | 01:00 | Chawl Lanes | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0553 | flashlight | 01:00 | Old City | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0554 | flashlight | 01:00 | Fort | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0555 | flashlight | 01:00 | Glass Towers | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0556 | flashlight | 01:00 | Fish Market | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0557 | flashlight | 01:00 | Rail Yard | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0558 | flashlight | 01:00 | Sea Face | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0559 | flashlight | 01:00 | Tunnels | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0560 | flashlight | 01:00 | Hills | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0561 | flashlight | 02:00 | Docks | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0562 | flashlight | 02:00 | Chawl Lanes | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0563 | flashlight | 02:00 | Old City | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0564 | flashlight | 02:00 | Fort | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0565 | flashlight | 02:00 | Glass Towers | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0566 | flashlight | 02:00 | Fish Market | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0567 | flashlight | 02:00 | Rail Yard | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0568 | flashlight | 02:00 | Sea Face | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0569 | flashlight | 02:00 | Tunnels | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0570 | flashlight | 02:00 | Hills | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0571 | flashlight | 03:00 | Docks | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0572 | flashlight | 03:00 | Chawl Lanes | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0573 | flashlight | 03:00 | Old City | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0574 | flashlight | 03:00 | Fort | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0575 | flashlight | 03:00 | Glass Towers | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0576 | flashlight | 03:00 | Fish Market | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0577 | flashlight | 03:00 | Rail Yard | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0578 | flashlight | 03:00 | Sea Face | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0579 | flashlight | 03:00 | Tunnels | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0580 | flashlight | 03:00 | Hills | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0581 | flashlight | 03:17 | Docks | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0582 | flashlight | 03:17 | Chawl Lanes | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0583 | flashlight | 03:17 | Old City | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0584 | flashlight | 03:17 | Fort | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0585 | flashlight | 03:17 | Glass Towers | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0586 | flashlight | 03:17 | Fish Market | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0587 | flashlight | 03:17 | Rail Yard | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0588 | flashlight | 03:17 | Sea Face | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0589 | flashlight | 03:17 | Tunnels | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0590 | flashlight | 03:17 | Hills | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0591 | flashlight | 04:00 | Docks | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0592 | flashlight | 04:00 | Chawl Lanes | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0593 | flashlight | 04:00 | Old City | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0594 | flashlight | 04:00 | Fort | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0595 | flashlight | 04:00 | Glass Towers | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0596 | flashlight | 04:00 | Fish Market | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0597 | flashlight | 04:00 | Rail Yard | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0598 | flashlight | 04:00 | Sea Face | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0599 | flashlight | 04:00 | Tunnels | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0600 | flashlight | 04:00 | Hills | 5500 K | #FFEDDE | 1.00 | 150 lux | colour mix check |
| RB001-LTD-0601 | fire barrel | 20:00 | Docks | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0602 | fire barrel | 20:00 | Chawl Lanes | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0603 | fire barrel | 20:00 | Old City | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0604 | fire barrel | 20:00 | Fort | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0605 | fire barrel | 20:00 | Glass Towers | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0606 | fire barrel | 20:00 | Fish Market | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0607 | fire barrel | 20:00 | Rail Yard | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0608 | fire barrel | 20:00 | Sea Face | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0609 | fire barrel | 20:00 | Tunnels | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0610 | fire barrel | 20:00 | Hills | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0611 | fire barrel | 21:00 | Docks | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0612 | fire barrel | 21:00 | Chawl Lanes | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0613 | fire barrel | 21:00 | Old City | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0614 | fire barrel | 21:00 | Fort | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0615 | fire barrel | 21:00 | Glass Towers | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0616 | fire barrel | 21:00 | Fish Market | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0617 | fire barrel | 21:00 | Rail Yard | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0618 | fire barrel | 21:00 | Sea Face | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0619 | fire barrel | 21:00 | Tunnels | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0620 | fire barrel | 21:00 | Hills | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0621 | fire barrel | 22:00 | Docks | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0622 | fire barrel | 22:00 | Chawl Lanes | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0623 | fire barrel | 22:00 | Old City | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0624 | fire barrel | 22:00 | Fort | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0625 | fire barrel | 22:00 | Glass Towers | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0626 | fire barrel | 22:00 | Fish Market | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0627 | fire barrel | 22:00 | Rail Yard | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0628 | fire barrel | 22:00 | Sea Face | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0629 | fire barrel | 22:00 | Tunnels | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0630 | fire barrel | 22:00 | Hills | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0631 | fire barrel | 23:00 | Docks | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0632 | fire barrel | 23:00 | Chawl Lanes | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0633 | fire barrel | 23:00 | Old City | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0634 | fire barrel | 23:00 | Fort | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0635 | fire barrel | 23:00 | Glass Towers | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0636 | fire barrel | 23:00 | Fish Market | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0637 | fire barrel | 23:00 | Rail Yard | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0638 | fire barrel | 23:00 | Sea Face | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0639 | fire barrel | 23:00 | Tunnels | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0640 | fire barrel | 23:00 | Hills | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0641 | fire barrel | 00:00 | Docks | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0642 | fire barrel | 00:00 | Chawl Lanes | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0643 | fire barrel | 00:00 | Old City | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0644 | fire barrel | 00:00 | Fort | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0645 | fire barrel | 00:00 | Glass Towers | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0646 | fire barrel | 00:00 | Fish Market | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0647 | fire barrel | 00:00 | Rail Yard | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0648 | fire barrel | 00:00 | Sea Face | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0649 | fire barrel | 00:00 | Tunnels | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0650 | fire barrel | 00:00 | Hills | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0651 | fire barrel | 01:00 | Docks | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0652 | fire barrel | 01:00 | Chawl Lanes | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0653 | fire barrel | 01:00 | Old City | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0654 | fire barrel | 01:00 | Fort | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0655 | fire barrel | 01:00 | Glass Towers | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0656 | fire barrel | 01:00 | Fish Market | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0657 | fire barrel | 01:00 | Rail Yard | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0658 | fire barrel | 01:00 | Sea Face | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0659 | fire barrel | 01:00 | Tunnels | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0660 | fire barrel | 01:00 | Hills | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0661 | fire barrel | 02:00 | Docks | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0662 | fire barrel | 02:00 | Chawl Lanes | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0663 | fire barrel | 02:00 | Old City | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0664 | fire barrel | 02:00 | Fort | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0665 | fire barrel | 02:00 | Glass Towers | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0666 | fire barrel | 02:00 | Fish Market | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0667 | fire barrel | 02:00 | Rail Yard | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0668 | fire barrel | 02:00 | Sea Face | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0669 | fire barrel | 02:00 | Tunnels | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0670 | fire barrel | 02:00 | Hills | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0671 | fire barrel | 03:00 | Docks | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0672 | fire barrel | 03:00 | Chawl Lanes | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0673 | fire barrel | 03:00 | Old City | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0674 | fire barrel | 03:00 | Fort | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0675 | fire barrel | 03:00 | Glass Towers | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0676 | fire barrel | 03:00 | Fish Market | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0677 | fire barrel | 03:00 | Rail Yard | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0678 | fire barrel | 03:00 | Sea Face | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0679 | fire barrel | 03:00 | Tunnels | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0680 | fire barrel | 03:00 | Hills | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0681 | fire barrel | 03:17 | Docks | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0682 | fire barrel | 03:17 | Chawl Lanes | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0683 | fire barrel | 03:17 | Old City | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0684 | fire barrel | 03:17 | Fort | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0685 | fire barrel | 03:17 | Glass Towers | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0686 | fire barrel | 03:17 | Fish Market | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0687 | fire barrel | 03:17 | Rail Yard | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0688 | fire barrel | 03:17 | Sea Face | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0689 | fire barrel | 03:17 | Tunnels | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0690 | fire barrel | 03:17 | Hills | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0691 | fire barrel | 04:00 | Docks | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0692 | fire barrel | 04:00 | Chawl Lanes | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0693 | fire barrel | 04:00 | Old City | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0694 | fire barrel | 04:00 | Fort | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0695 | fire barrel | 04:00 | Glass Towers | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0696 | fire barrel | 04:00 | Fish Market | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0697 | fire barrel | 04:00 | Rail Yard | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0698 | fire barrel | 04:00 | Sea Face | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0699 | fire barrel | 04:00 | Tunnels | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0700 | fire barrel | 04:00 | Hills | 1850 K | #FF8100 | 1.00 | 12 lux | colour mix check |
| RB001-LTD-0701 | lightning | 20:00 | Docks | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0702 | lightning | 20:00 | Chawl Lanes | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0703 | lightning | 20:00 | Old City | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0704 | lightning | 20:00 | Fort | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0705 | lightning | 20:00 | Glass Towers | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0706 | lightning | 20:00 | Fish Market | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0707 | lightning | 20:00 | Rail Yard | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0708 | lightning | 20:00 | Sea Face | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0709 | lightning | 20:00 | Tunnels | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0710 | lightning | 20:00 | Hills | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0711 | lightning | 21:00 | Docks | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0712 | lightning | 21:00 | Chawl Lanes | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0713 | lightning | 21:00 | Old City | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0714 | lightning | 21:00 | Fort | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0715 | lightning | 21:00 | Glass Towers | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0716 | lightning | 21:00 | Fish Market | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0717 | lightning | 21:00 | Rail Yard | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0718 | lightning | 21:00 | Sea Face | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0719 | lightning | 21:00 | Tunnels | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0720 | lightning | 21:00 | Hills | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0721 | lightning | 22:00 | Docks | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0722 | lightning | 22:00 | Chawl Lanes | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0723 | lightning | 22:00 | Old City | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0724 | lightning | 22:00 | Fort | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0725 | lightning | 22:00 | Glass Towers | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0726 | lightning | 22:00 | Fish Market | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0727 | lightning | 22:00 | Rail Yard | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0728 | lightning | 22:00 | Sea Face | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0729 | lightning | 22:00 | Tunnels | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0730 | lightning | 22:00 | Hills | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0731 | lightning | 23:00 | Docks | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0732 | lightning | 23:00 | Chawl Lanes | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0733 | lightning | 23:00 | Old City | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0734 | lightning | 23:00 | Fort | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0735 | lightning | 23:00 | Glass Towers | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0736 | lightning | 23:00 | Fish Market | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0737 | lightning | 23:00 | Rail Yard | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0738 | lightning | 23:00 | Sea Face | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0739 | lightning | 23:00 | Tunnels | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0740 | lightning | 23:00 | Hills | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0741 | lightning | 00:00 | Docks | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0742 | lightning | 00:00 | Chawl Lanes | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0743 | lightning | 00:00 | Old City | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0744 | lightning | 00:00 | Fort | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0745 | lightning | 00:00 | Glass Towers | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0746 | lightning | 00:00 | Fish Market | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0747 | lightning | 00:00 | Rail Yard | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0748 | lightning | 00:00 | Sea Face | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0749 | lightning | 00:00 | Tunnels | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0750 | lightning | 00:00 | Hills | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0751 | lightning | 01:00 | Docks | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0752 | lightning | 01:00 | Chawl Lanes | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0753 | lightning | 01:00 | Old City | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0754 | lightning | 01:00 | Fort | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0755 | lightning | 01:00 | Glass Towers | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0756 | lightning | 01:00 | Fish Market | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0757 | lightning | 01:00 | Rail Yard | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0758 | lightning | 01:00 | Sea Face | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0759 | lightning | 01:00 | Tunnels | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0760 | lightning | 01:00 | Hills | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0761 | lightning | 02:00 | Docks | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0762 | lightning | 02:00 | Chawl Lanes | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0763 | lightning | 02:00 | Old City | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0764 | lightning | 02:00 | Fort | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0765 | lightning | 02:00 | Glass Towers | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0766 | lightning | 02:00 | Fish Market | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0767 | lightning | 02:00 | Rail Yard | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0768 | lightning | 02:00 | Sea Face | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0769 | lightning | 02:00 | Tunnels | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0770 | lightning | 02:00 | Hills | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0771 | lightning | 03:00 | Docks | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0772 | lightning | 03:00 | Chawl Lanes | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0773 | lightning | 03:00 | Old City | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0774 | lightning | 03:00 | Fort | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0775 | lightning | 03:00 | Glass Towers | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0776 | lightning | 03:00 | Fish Market | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0777 | lightning | 03:00 | Rail Yard | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0778 | lightning | 03:00 | Sea Face | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0779 | lightning | 03:00 | Tunnels | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0780 | lightning | 03:00 | Hills | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0781 | lightning | 03:17 | Docks | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0782 | lightning | 03:17 | Chawl Lanes | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0783 | lightning | 03:17 | Old City | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0784 | lightning | 03:17 | Fort | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0785 | lightning | 03:17 | Glass Towers | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0786 | lightning | 03:17 | Fish Market | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0787 | lightning | 03:17 | Rail Yard | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0788 | lightning | 03:17 | Sea Face | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0789 | lightning | 03:17 | Tunnels | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0790 | lightning | 03:17 | Hills | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0791 | lightning | 04:00 | Docks | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0792 | lightning | 04:00 | Chawl Lanes | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0793 | lightning | 04:00 | Old City | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0794 | lightning | 04:00 | Fort | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0795 | lightning | 04:00 | Glass Towers | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0796 | lightning | 04:00 | Fish Market | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0797 | lightning | 04:00 | Rail Yard | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0798 | lightning | 04:00 | Sea Face | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0799 | lightning | 04:00 | Tunnels | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0800 | lightning | 04:00 | Hills | 7500 K | #E5EAFF | 1.00 | 2000 lux | colour mix check |
| RB001-LTD-0801 | moonlight | 20:00 | Docks | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0802 | moonlight | 20:00 | Chawl Lanes | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0803 | moonlight | 20:00 | Old City | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0804 | moonlight | 20:00 | Fort | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0805 | moonlight | 20:00 | Glass Towers | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0806 | moonlight | 20:00 | Fish Market | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0807 | moonlight | 20:00 | Rail Yard | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0808 | moonlight | 20:00 | Sea Face | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0809 | moonlight | 20:00 | Tunnels | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0810 | moonlight | 20:00 | Hills | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0811 | moonlight | 21:00 | Docks | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0812 | moonlight | 21:00 | Chawl Lanes | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0813 | moonlight | 21:00 | Old City | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0814 | moonlight | 21:00 | Fort | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0815 | moonlight | 21:00 | Glass Towers | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0816 | moonlight | 21:00 | Fish Market | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0817 | moonlight | 21:00 | Rail Yard | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0818 | moonlight | 21:00 | Sea Face | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0819 | moonlight | 21:00 | Tunnels | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0820 | moonlight | 21:00 | Hills | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0821 | moonlight | 22:00 | Docks | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0822 | moonlight | 22:00 | Chawl Lanes | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0823 | moonlight | 22:00 | Old City | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0824 | moonlight | 22:00 | Fort | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0825 | moonlight | 22:00 | Glass Towers | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0826 | moonlight | 22:00 | Fish Market | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0827 | moonlight | 22:00 | Rail Yard | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0828 | moonlight | 22:00 | Sea Face | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0829 | moonlight | 22:00 | Tunnels | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0830 | moonlight | 22:00 | Hills | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0831 | moonlight | 23:00 | Docks | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0832 | moonlight | 23:00 | Chawl Lanes | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0833 | moonlight | 23:00 | Old City | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0834 | moonlight | 23:00 | Fort | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0835 | moonlight | 23:00 | Glass Towers | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0836 | moonlight | 23:00 | Fish Market | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0837 | moonlight | 23:00 | Rail Yard | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0838 | moonlight | 23:00 | Sea Face | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0839 | moonlight | 23:00 | Tunnels | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0840 | moonlight | 23:00 | Hills | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0841 | moonlight | 00:00 | Docks | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0842 | moonlight | 00:00 | Chawl Lanes | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0843 | moonlight | 00:00 | Old City | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0844 | moonlight | 00:00 | Fort | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0845 | moonlight | 00:00 | Glass Towers | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0846 | moonlight | 00:00 | Fish Market | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0847 | moonlight | 00:00 | Rail Yard | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0848 | moonlight | 00:00 | Sea Face | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0849 | moonlight | 00:00 | Tunnels | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0850 | moonlight | 00:00 | Hills | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0851 | moonlight | 01:00 | Docks | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0852 | moonlight | 01:00 | Chawl Lanes | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0853 | moonlight | 01:00 | Old City | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0854 | moonlight | 01:00 | Fort | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0855 | moonlight | 01:00 | Glass Towers | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0856 | moonlight | 01:00 | Fish Market | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0857 | moonlight | 01:00 | Rail Yard | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0858 | moonlight | 01:00 | Sea Face | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0859 | moonlight | 01:00 | Tunnels | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0860 | moonlight | 01:00 | Hills | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0861 | moonlight | 02:00 | Docks | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0862 | moonlight | 02:00 | Chawl Lanes | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0863 | moonlight | 02:00 | Old City | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0864 | moonlight | 02:00 | Fort | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0865 | moonlight | 02:00 | Glass Towers | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0866 | moonlight | 02:00 | Fish Market | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0867 | moonlight | 02:00 | Rail Yard | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0868 | moonlight | 02:00 | Sea Face | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0869 | moonlight | 02:00 | Tunnels | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0870 | moonlight | 02:00 | Hills | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0871 | moonlight | 03:00 | Docks | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0872 | moonlight | 03:00 | Chawl Lanes | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0873 | moonlight | 03:00 | Old City | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0874 | moonlight | 03:00 | Fort | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0875 | moonlight | 03:00 | Glass Towers | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0876 | moonlight | 03:00 | Fish Market | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0877 | moonlight | 03:00 | Rail Yard | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0878 | moonlight | 03:00 | Sea Face | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0879 | moonlight | 03:00 | Tunnels | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0880 | moonlight | 03:00 | Hills | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0881 | moonlight | 03:17 | Docks | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0882 | moonlight | 03:17 | Chawl Lanes | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0883 | moonlight | 03:17 | Old City | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0884 | moonlight | 03:17 | Fort | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0885 | moonlight | 03:17 | Glass Towers | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0886 | moonlight | 03:17 | Fish Market | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0887 | moonlight | 03:17 | Rail Yard | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0888 | moonlight | 03:17 | Sea Face | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0889 | moonlight | 03:17 | Tunnels | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0890 | moonlight | 03:17 | Hills | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0891 | moonlight | 04:00 | Docks | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0892 | moonlight | 04:00 | Chawl Lanes | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0893 | moonlight | 04:00 | Old City | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0894 | moonlight | 04:00 | Fort | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0895 | moonlight | 04:00 | Glass Towers | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0896 | moonlight | 04:00 | Fish Market | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0897 | moonlight | 04:00 | Rail Yard | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0898 | moonlight | 04:00 | Sea Face | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0899 | moonlight | 04:00 | Tunnels | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0900 | moonlight | 04:00 | Hills | 4100 K | #FFD0AA | 1.00 | 0.2 lux | colour mix check |
| RB001-LTD-0901 | emissive window | 20:00 | Docks | 3000 K | #FFB16D | 0.85 | 1 lux | colour mix check |
| RB001-LTD-0902 | emissive window | 20:00 | Chawl Lanes | 3000 K | #FFB16D | 0.85 | 1 lux | colour mix check |
| RB001-LTD-0903 | emissive window | 20:00 | Old City | 3000 K | #FFB16D | 0.85 | 1 lux | colour mix check |
| RB001-LTD-0904 | emissive window | 20:00 | Fort | 3000 K | #FFB16D | 0.85 | 1 lux | colour mix check |
| RB001-LTD-0905 | emissive window | 20:00 | Glass Towers | 3000 K | #FFB16D | 0.85 | 1 lux | colour mix check |
| RB001-LTD-0906 | emissive window | 20:00 | Fish Market | 3000 K | #FFB16D | 0.85 | 1 lux | colour mix check |
| RB001-LTD-0907 | emissive window | 20:00 | Rail Yard | 3000 K | #FFB16D | 0.85 | 1 lux | colour mix check |
| RB001-LTD-0908 | emissive window | 20:00 | Sea Face | 3000 K | #FFB16D | 0.85 | 1 lux | colour mix check |
| RB001-LTD-0909 | emissive window | 20:00 | Tunnels | 3000 K | #FFB16D | 0.85 | 1 lux | colour mix check |
| RB001-LTD-0910 | emissive window | 20:00 | Hills | 3000 K | #FFB16D | 0.85 | 1 lux | colour mix check |
| RB001-LTD-0911 | emissive window | 21:00 | Docks | 3000 K | #FFB16D | 0.80 | 1 lux | colour mix check |
| RB001-LTD-0912 | emissive window | 21:00 | Chawl Lanes | 3000 K | #FFB16D | 0.80 | 1 lux | colour mix check |
| RB001-LTD-0913 | emissive window | 21:00 | Old City | 3000 K | #FFB16D | 0.80 | 1 lux | colour mix check |
| RB001-LTD-0914 | emissive window | 21:00 | Fort | 3000 K | #FFB16D | 0.80 | 1 lux | colour mix check |
| RB001-LTD-0915 | emissive window | 21:00 | Glass Towers | 3000 K | #FFB16D | 0.80 | 1 lux | colour mix check |
| RB001-LTD-0916 | emissive window | 21:00 | Fish Market | 3000 K | #FFB16D | 0.80 | 1 lux | colour mix check |
| RB001-LTD-0917 | emissive window | 21:00 | Rail Yard | 3000 K | #FFB16D | 0.80 | 1 lux | colour mix check |
| RB001-LTD-0918 | emissive window | 21:00 | Sea Face | 3000 K | #FFB16D | 0.80 | 1 lux | colour mix check |
| RB001-LTD-0919 | emissive window | 21:00 | Tunnels | 3000 K | #FFB16D | 0.80 | 1 lux | colour mix check |
| RB001-LTD-0920 | emissive window | 21:00 | Hills | 3000 K | #FFB16D | 0.80 | 1 lux | colour mix check |
| RB001-LTD-0921 | emissive window | 22:00 | Docks | 3000 K | #FFB16D | 0.70 | 1 lux | colour mix check |
| RB001-LTD-0922 | emissive window | 22:00 | Chawl Lanes | 3000 K | #FFB16D | 0.70 | 1 lux | colour mix check |
| RB001-LTD-0923 | emissive window | 22:00 | Old City | 3000 K | #FFB16D | 0.70 | 1 lux | colour mix check |
| RB001-LTD-0924 | emissive window | 22:00 | Fort | 3000 K | #FFB16D | 0.70 | 1 lux | colour mix check |
| RB001-LTD-0925 | emissive window | 22:00 | Glass Towers | 3000 K | #FFB16D | 0.70 | 1 lux | colour mix check |
| RB001-LTD-0926 | emissive window | 22:00 | Fish Market | 3000 K | #FFB16D | 0.70 | 1 lux | colour mix check |
| RB001-LTD-0927 | emissive window | 22:00 | Rail Yard | 3000 K | #FFB16D | 0.70 | 1 lux | colour mix check |
| RB001-LTD-0928 | emissive window | 22:00 | Sea Face | 3000 K | #FFB16D | 0.70 | 1 lux | colour mix check |
| RB001-LTD-0929 | emissive window | 22:00 | Tunnels | 3000 K | #FFB16D | 0.70 | 1 lux | colour mix check |
| RB001-LTD-0930 | emissive window | 22:00 | Hills | 3000 K | #FFB16D | 0.70 | 1 lux | colour mix check |
| RB001-LTD-0931 | emissive window | 23:00 | Docks | 3000 K | #FFB16D | 0.55 | 1 lux | colour mix check |
| RB001-LTD-0932 | emissive window | 23:00 | Chawl Lanes | 3000 K | #FFB16D | 0.55 | 1 lux | colour mix check |
| RB001-LTD-0933 | emissive window | 23:00 | Old City | 3000 K | #FFB16D | 0.55 | 1 lux | colour mix check |
| RB001-LTD-0934 | emissive window | 23:00 | Fort | 3000 K | #FFB16D | 0.55 | 1 lux | colour mix check |
| RB001-LTD-0935 | emissive window | 23:00 | Glass Towers | 3000 K | #FFB16D | 0.55 | 1 lux | colour mix check |
| RB001-LTD-0936 | emissive window | 23:00 | Fish Market | 3000 K | #FFB16D | 0.55 | 1 lux | colour mix check |
| RB001-LTD-0937 | emissive window | 23:00 | Rail Yard | 3000 K | #FFB16D | 0.55 | 1 lux | colour mix check |
| RB001-LTD-0938 | emissive window | 23:00 | Sea Face | 3000 K | #FFB16D | 0.55 | 1 lux | colour mix check |
| RB001-LTD-0939 | emissive window | 23:00 | Tunnels | 3000 K | #FFB16D | 0.55 | 1 lux | colour mix check |
| RB001-LTD-0940 | emissive window | 23:00 | Hills | 3000 K | #FFB16D | 0.55 | 1 lux | colour mix check |
| RB001-LTD-0941 | emissive window | 00:00 | Docks | 3000 K | #FFB16D | 0.45 | 1 lux | colour mix check |
| RB001-LTD-0942 | emissive window | 00:00 | Chawl Lanes | 3000 K | #FFB16D | 0.45 | 1 lux | colour mix check |
| RB001-LTD-0943 | emissive window | 00:00 | Old City | 3000 K | #FFB16D | 0.45 | 1 lux | colour mix check |
| RB001-LTD-0944 | emissive window | 00:00 | Fort | 3000 K | #FFB16D | 0.45 | 1 lux | colour mix check |
| RB001-LTD-0945 | emissive window | 00:00 | Glass Towers | 3000 K | #FFB16D | 0.45 | 1 lux | colour mix check |
| RB001-LTD-0946 | emissive window | 00:00 | Fish Market | 3000 K | #FFB16D | 0.45 | 1 lux | colour mix check |
| RB001-LTD-0947 | emissive window | 00:00 | Rail Yard | 3000 K | #FFB16D | 0.45 | 1 lux | colour mix check |
| RB001-LTD-0948 | emissive window | 00:00 | Sea Face | 3000 K | #FFB16D | 0.45 | 1 lux | colour mix check |
| RB001-LTD-0949 | emissive window | 00:00 | Tunnels | 3000 K | #FFB16D | 0.45 | 1 lux | colour mix check |
| RB001-LTD-0950 | emissive window | 00:00 | Hills | 3000 K | #FFB16D | 0.45 | 1 lux | colour mix check |
| RB001-LTD-0951 | emissive window | 01:00 | Docks | 3000 K | #FFB16D | 0.35 | 1 lux | colour mix check |
| RB001-LTD-0952 | emissive window | 01:00 | Chawl Lanes | 3000 K | #FFB16D | 0.35 | 1 lux | colour mix check |
| RB001-LTD-0953 | emissive window | 01:00 | Old City | 3000 K | #FFB16D | 0.35 | 1 lux | colour mix check |
| RB001-LTD-0954 | emissive window | 01:00 | Fort | 3000 K | #FFB16D | 0.35 | 1 lux | colour mix check |
| RB001-LTD-0955 | emissive window | 01:00 | Glass Towers | 3000 K | #FFB16D | 0.35 | 1 lux | colour mix check |
| RB001-LTD-0956 | emissive window | 01:00 | Fish Market | 3000 K | #FFB16D | 0.35 | 1 lux | colour mix check |
| RB001-LTD-0957 | emissive window | 01:00 | Rail Yard | 3000 K | #FFB16D | 0.35 | 1 lux | colour mix check |
| RB001-LTD-0958 | emissive window | 01:00 | Sea Face | 3000 K | #FFB16D | 0.35 | 1 lux | colour mix check |
| RB001-LTD-0959 | emissive window | 01:00 | Tunnels | 3000 K | #FFB16D | 0.35 | 1 lux | colour mix check |
| RB001-LTD-0960 | emissive window | 01:00 | Hills | 3000 K | #FFB16D | 0.35 | 1 lux | colour mix check |
| RB001-LTD-0961 | emissive window | 02:00 | Docks | 3000 K | #FFB16D | 0.25 | 1 lux | colour mix check |
| RB001-LTD-0962 | emissive window | 02:00 | Chawl Lanes | 3000 K | #FFB16D | 0.25 | 1 lux | colour mix check |
| RB001-LTD-0963 | emissive window | 02:00 | Old City | 3000 K | #FFB16D | 0.25 | 1 lux | colour mix check |
| RB001-LTD-0964 | emissive window | 02:00 | Fort | 3000 K | #FFB16D | 0.25 | 1 lux | colour mix check |
| RB001-LTD-0965 | emissive window | 02:00 | Glass Towers | 3000 K | #FFB16D | 0.25 | 1 lux | colour mix check |
| RB001-LTD-0966 | emissive window | 02:00 | Fish Market | 3000 K | #FFB16D | 0.25 | 1 lux | colour mix check |
| RB001-LTD-0967 | emissive window | 02:00 | Rail Yard | 3000 K | #FFB16D | 0.25 | 1 lux | colour mix check |
| RB001-LTD-0968 | emissive window | 02:00 | Sea Face | 3000 K | #FFB16D | 0.25 | 1 lux | colour mix check |
| RB001-LTD-0969 | emissive window | 02:00 | Tunnels | 3000 K | #FFB16D | 0.25 | 1 lux | colour mix check |
| RB001-LTD-0970 | emissive window | 02:00 | Hills | 3000 K | #FFB16D | 0.25 | 1 lux | colour mix check |
| RB001-LTD-0971 | emissive window | 03:00 | Docks | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0972 | emissive window | 03:00 | Chawl Lanes | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0973 | emissive window | 03:00 | Old City | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0974 | emissive window | 03:00 | Fort | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0975 | emissive window | 03:00 | Glass Towers | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0976 | emissive window | 03:00 | Fish Market | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0977 | emissive window | 03:00 | Rail Yard | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0978 | emissive window | 03:00 | Sea Face | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0979 | emissive window | 03:00 | Tunnels | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0980 | emissive window | 03:00 | Hills | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0981 | emissive window | 03:17 | Docks | 3000 K | #FFB16D | 0.15 | 1 lux | colour mix check |
| RB001-LTD-0982 | emissive window | 03:17 | Chawl Lanes | 3000 K | #FFB16D | 0.15 | 1 lux | colour mix check |
| RB001-LTD-0983 | emissive window | 03:17 | Old City | 3000 K | #FFB16D | 0.15 | 1 lux | colour mix check |
| RB001-LTD-0984 | emissive window | 03:17 | Fort | 3000 K | #FFB16D | 0.15 | 1 lux | colour mix check |
| RB001-LTD-0985 | emissive window | 03:17 | Glass Towers | 3000 K | #FFB16D | 0.15 | 1 lux | colour mix check |
| RB001-LTD-0986 | emissive window | 03:17 | Fish Market | 3000 K | #FFB16D | 0.15 | 1 lux | colour mix check |
| RB001-LTD-0987 | emissive window | 03:17 | Rail Yard | 3000 K | #FFB16D | 0.15 | 1 lux | colour mix check |
| RB001-LTD-0988 | emissive window | 03:17 | Sea Face | 3000 K | #FFB16D | 0.15 | 1 lux | colour mix check |
| RB001-LTD-0989 | emissive window | 03:17 | Tunnels | 3000 K | #FFB16D | 0.15 | 1 lux | colour mix check |
| RB001-LTD-0990 | emissive window | 03:17 | Hills | 3000 K | #FFB16D | 0.15 | 1 lux | colour mix check |
| RB001-LTD-0991 | emissive window | 04:00 | Docks | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0992 | emissive window | 04:00 | Chawl Lanes | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0993 | emissive window | 04:00 | Old City | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0994 | emissive window | 04:00 | Fort | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0995 | emissive window | 04:00 | Glass Towers | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0996 | emissive window | 04:00 | Fish Market | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0997 | emissive window | 04:00 | Rail Yard | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0998 | emissive window | 04:00 | Sea Face | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-0999 | emissive window | 04:00 | Tunnels | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |
| RB001-LTD-1000 | emissive window | 04:00 | Hills | 3000 K | #FFB16D | 0.20 | 1 lux | colour mix check |

## A9. Weapon × surface × tier

Every fictional weapon against every surface on every tier.

| Test ID | Weapon | Surface | Tier | Muzzle velocity | Impact | Impact sound | Decal | Principle |
|---|---|---|---|---|---|---|---|---|
| RB001-WST-0001 | Kestrel 9 | fresh asphalt | low | 360 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0002 | Kestrel 9 | fresh asphalt | medium | 360 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0003 | Kestrel 9 | fresh asphalt | high | 360 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0004 | Kestrel 9 | fresh asphalt | ultra | 360 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0005 | Kestrel 9 | worn asphalt | low | 360 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0006 | Kestrel 9 | worn asphalt | medium | 360 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0007 | Kestrel 9 | worn asphalt | high | 360 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0008 | Kestrel 9 | worn asphalt | ultra | 360 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0009 | Kestrel 9 | concrete | low | 360 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0010 | Kestrel 9 | concrete | medium | 360 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0011 | Kestrel 9 | concrete | high | 360 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0012 | Kestrel 9 | concrete | ultra | 360 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0013 | Kestrel 9 | red brick | low | 360 m/s | dust+chip | brick | decal (short life) | feel before look |
| RB001-WST-0014 | Kestrel 9 | red brick | medium | 360 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0015 | Kestrel 9 | red brick | high | 360 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0016 | Kestrel 9 | red brick | ultra | 360 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0017 | Kestrel 9 | lime plaster | low | 360 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0018 | Kestrel 9 | lime plaster | medium | 360 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0019 | Kestrel 9 | lime plaster | high | 360 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0020 | Kestrel 9 | lime plaster | ultra | 360 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0021 | Kestrel 9 | corrugated tin | low | 360 m/s | spark+chip | tin | decal (short life) | feel before look |
| RB001-WST-0022 | Kestrel 9 | corrugated tin | medium | 360 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0023 | Kestrel 9 | corrugated tin | high | 360 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0024 | Kestrel 9 | corrugated tin | ultra | 360 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0025 | Kestrel 9 | rusted steel | low | 360 m/s | spark+chip | metal | decal (short life) | feel before look |
| RB001-WST-0026 | Kestrel 9 | rusted steel | medium | 360 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0027 | Kestrel 9 | rusted steel | high | 360 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0028 | Kestrel 9 | rusted steel | ultra | 360 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0029 | Kestrel 9 | painted steel | low | 360 m/s | crack/splash | metal | decal (short life) | feel before look |
| RB001-WST-0030 | Kestrel 9 | painted steel | medium | 360 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0031 | Kestrel 9 | painted steel | high | 360 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0032 | Kestrel 9 | painted steel | ultra | 360 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0033 | Kestrel 9 | glass | low | 360 m/s | crack/splash | glass | decal (short life) | feel before look |
| RB001-WST-0034 | Kestrel 9 | glass | medium | 360 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0035 | Kestrel 9 | glass | high | 360 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0036 | Kestrel 9 | glass | ultra | 360 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0037 | Kestrel 9 | old wood | low | 360 m/s | dust+chip | wood | decal (short life) | feel before look |
| RB001-WST-0038 | Kestrel 9 | old wood | medium | 360 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0039 | Kestrel 9 | old wood | high | 360 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0040 | Kestrel 9 | old wood | ultra | 360 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0041 | Kestrel 9 | mud | low | 360 m/s | dust+chip | mud | decal (short life) | feel before look |
| RB001-WST-0042 | Kestrel 9 | mud | medium | 360 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0043 | Kestrel 9 | mud | high | 360 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0044 | Kestrel 9 | mud | ultra | 360 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0045 | Kestrel 9 | sand | low | 360 m/s | dust+chip | sand | decal (short life) | feel before look |
| RB001-WST-0046 | Kestrel 9 | sand | medium | 360 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0047 | Kestrel 9 | sand | high | 360 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0048 | Kestrel 9 | sand | ultra | 360 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0049 | Kestrel 9 | ceramic tile | low | 360 m/s | crack/splash | tile | decal (short life) | feel before look |
| RB001-WST-0050 | Kestrel 9 | ceramic tile | medium | 360 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0051 | Kestrel 9 | ceramic tile | high | 360 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0052 | Kestrel 9 | ceramic tile | ultra | 360 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0053 | Kestrel 9 | cloth awning | low | 360 m/s | dust+chip | cloth | decal (short life) | feel before look |
| RB001-WST-0054 | Kestrel 9 | cloth awning | medium | 360 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0055 | Kestrel 9 | cloth awning | high | 360 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0056 | Kestrel 9 | cloth awning | ultra | 360 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0057 | Kestrel 9 | plastic tarp | low | 360 m/s | crack/splash | plastic | decal (short life) | feel before look |
| RB001-WST-0058 | Kestrel 9 | plastic tarp | medium | 360 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0059 | Kestrel 9 | plastic tarp | high | 360 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0060 | Kestrel 9 | plastic tarp | ultra | 360 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0061 | Kestrel 9 | water surface | low | 360 m/s | crack/splash | water | decal (short life) | feel before look |
| RB001-WST-0062 | Kestrel 9 | water surface | medium | 360 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0063 | Kestrel 9 | water surface | high | 360 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0064 | Kestrel 9 | water surface | ultra | 360 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0065 | Bastion .45 | fresh asphalt | low | 260 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0066 | Bastion .45 | fresh asphalt | medium | 260 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0067 | Bastion .45 | fresh asphalt | high | 260 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0068 | Bastion .45 | fresh asphalt | ultra | 260 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0069 | Bastion .45 | worn asphalt | low | 260 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0070 | Bastion .45 | worn asphalt | medium | 260 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0071 | Bastion .45 | worn asphalt | high | 260 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0072 | Bastion .45 | worn asphalt | ultra | 260 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0073 | Bastion .45 | concrete | low | 260 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0074 | Bastion .45 | concrete | medium | 260 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0075 | Bastion .45 | concrete | high | 260 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0076 | Bastion .45 | concrete | ultra | 260 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0077 | Bastion .45 | red brick | low | 260 m/s | dust+chip | brick | decal (short life) | feel before look |
| RB001-WST-0078 | Bastion .45 | red brick | medium | 260 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0079 | Bastion .45 | red brick | high | 260 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0080 | Bastion .45 | red brick | ultra | 260 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0081 | Bastion .45 | lime plaster | low | 260 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0082 | Bastion .45 | lime plaster | medium | 260 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0083 | Bastion .45 | lime plaster | high | 260 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0084 | Bastion .45 | lime plaster | ultra | 260 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0085 | Bastion .45 | corrugated tin | low | 260 m/s | spark+chip | tin | decal (short life) | feel before look |
| RB001-WST-0086 | Bastion .45 | corrugated tin | medium | 260 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0087 | Bastion .45 | corrugated tin | high | 260 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0088 | Bastion .45 | corrugated tin | ultra | 260 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0089 | Bastion .45 | rusted steel | low | 260 m/s | spark+chip | metal | decal (short life) | feel before look |
| RB001-WST-0090 | Bastion .45 | rusted steel | medium | 260 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0091 | Bastion .45 | rusted steel | high | 260 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0092 | Bastion .45 | rusted steel | ultra | 260 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0093 | Bastion .45 | painted steel | low | 260 m/s | crack/splash | metal | decal (short life) | feel before look |
| RB001-WST-0094 | Bastion .45 | painted steel | medium | 260 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0095 | Bastion .45 | painted steel | high | 260 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0096 | Bastion .45 | painted steel | ultra | 260 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0097 | Bastion .45 | glass | low | 260 m/s | crack/splash | glass | decal (short life) | feel before look |
| RB001-WST-0098 | Bastion .45 | glass | medium | 260 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0099 | Bastion .45 | glass | high | 260 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0100 | Bastion .45 | glass | ultra | 260 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0101 | Bastion .45 | old wood | low | 260 m/s | dust+chip | wood | decal (short life) | feel before look |
| RB001-WST-0102 | Bastion .45 | old wood | medium | 260 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0103 | Bastion .45 | old wood | high | 260 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0104 | Bastion .45 | old wood | ultra | 260 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0105 | Bastion .45 | mud | low | 260 m/s | dust+chip | mud | decal (short life) | feel before look |
| RB001-WST-0106 | Bastion .45 | mud | medium | 260 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0107 | Bastion .45 | mud | high | 260 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0108 | Bastion .45 | mud | ultra | 260 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0109 | Bastion .45 | sand | low | 260 m/s | dust+chip | sand | decal (short life) | feel before look |
| RB001-WST-0110 | Bastion .45 | sand | medium | 260 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0111 | Bastion .45 | sand | high | 260 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0112 | Bastion .45 | sand | ultra | 260 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0113 | Bastion .45 | ceramic tile | low | 260 m/s | crack/splash | tile | decal (short life) | feel before look |
| RB001-WST-0114 | Bastion .45 | ceramic tile | medium | 260 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0115 | Bastion .45 | ceramic tile | high | 260 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0116 | Bastion .45 | ceramic tile | ultra | 260 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0117 | Bastion .45 | cloth awning | low | 260 m/s | dust+chip | cloth | decal (short life) | feel before look |
| RB001-WST-0118 | Bastion .45 | cloth awning | medium | 260 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0119 | Bastion .45 | cloth awning | high | 260 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0120 | Bastion .45 | cloth awning | ultra | 260 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0121 | Bastion .45 | plastic tarp | low | 260 m/s | crack/splash | plastic | decal (short life) | feel before look |
| RB001-WST-0122 | Bastion .45 | plastic tarp | medium | 260 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0123 | Bastion .45 | plastic tarp | high | 260 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0124 | Bastion .45 | plastic tarp | ultra | 260 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0125 | Bastion .45 | water surface | low | 260 m/s | crack/splash | water | decal (short life) | feel before look |
| RB001-WST-0126 | Bastion .45 | water surface | medium | 260 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0127 | Bastion .45 | water surface | high | 260 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0128 | Bastion .45 | water surface | ultra | 260 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0129 | Viper SMG | fresh asphalt | low | 400 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0130 | Viper SMG | fresh asphalt | medium | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0131 | Viper SMG | fresh asphalt | high | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0132 | Viper SMG | fresh asphalt | ultra | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0133 | Viper SMG | worn asphalt | low | 400 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0134 | Viper SMG | worn asphalt | medium | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0135 | Viper SMG | worn asphalt | high | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0136 | Viper SMG | worn asphalt | ultra | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0137 | Viper SMG | concrete | low | 400 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0138 | Viper SMG | concrete | medium | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0139 | Viper SMG | concrete | high | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0140 | Viper SMG | concrete | ultra | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0141 | Viper SMG | red brick | low | 400 m/s | dust+chip | brick | decal (short life) | feel before look |
| RB001-WST-0142 | Viper SMG | red brick | medium | 400 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0143 | Viper SMG | red brick | high | 400 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0144 | Viper SMG | red brick | ultra | 400 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0145 | Viper SMG | lime plaster | low | 400 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0146 | Viper SMG | lime plaster | medium | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0147 | Viper SMG | lime plaster | high | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0148 | Viper SMG | lime plaster | ultra | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0149 | Viper SMG | corrugated tin | low | 400 m/s | spark+chip | tin | decal (short life) | feel before look |
| RB001-WST-0150 | Viper SMG | corrugated tin | medium | 400 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0151 | Viper SMG | corrugated tin | high | 400 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0152 | Viper SMG | corrugated tin | ultra | 400 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0153 | Viper SMG | rusted steel | low | 400 m/s | spark+chip | metal | decal (short life) | feel before look |
| RB001-WST-0154 | Viper SMG | rusted steel | medium | 400 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0155 | Viper SMG | rusted steel | high | 400 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0156 | Viper SMG | rusted steel | ultra | 400 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0157 | Viper SMG | painted steel | low | 400 m/s | crack/splash | metal | decal (short life) | feel before look |
| RB001-WST-0158 | Viper SMG | painted steel | medium | 400 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0159 | Viper SMG | painted steel | high | 400 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0160 | Viper SMG | painted steel | ultra | 400 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0161 | Viper SMG | glass | low | 400 m/s | crack/splash | glass | decal (short life) | feel before look |
| RB001-WST-0162 | Viper SMG | glass | medium | 400 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0163 | Viper SMG | glass | high | 400 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0164 | Viper SMG | glass | ultra | 400 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0165 | Viper SMG | old wood | low | 400 m/s | dust+chip | wood | decal (short life) | feel before look |
| RB001-WST-0166 | Viper SMG | old wood | medium | 400 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0167 | Viper SMG | old wood | high | 400 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0168 | Viper SMG | old wood | ultra | 400 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0169 | Viper SMG | mud | low | 400 m/s | dust+chip | mud | decal (short life) | feel before look |
| RB001-WST-0170 | Viper SMG | mud | medium | 400 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0171 | Viper SMG | mud | high | 400 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0172 | Viper SMG | mud | ultra | 400 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0173 | Viper SMG | sand | low | 400 m/s | dust+chip | sand | decal (short life) | feel before look |
| RB001-WST-0174 | Viper SMG | sand | medium | 400 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0175 | Viper SMG | sand | high | 400 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0176 | Viper SMG | sand | ultra | 400 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0177 | Viper SMG | ceramic tile | low | 400 m/s | crack/splash | tile | decal (short life) | feel before look |
| RB001-WST-0178 | Viper SMG | ceramic tile | medium | 400 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0179 | Viper SMG | ceramic tile | high | 400 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0180 | Viper SMG | ceramic tile | ultra | 400 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0181 | Viper SMG | cloth awning | low | 400 m/s | dust+chip | cloth | decal (short life) | feel before look |
| RB001-WST-0182 | Viper SMG | cloth awning | medium | 400 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0183 | Viper SMG | cloth awning | high | 400 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0184 | Viper SMG | cloth awning | ultra | 400 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0185 | Viper SMG | plastic tarp | low | 400 m/s | crack/splash | plastic | decal (short life) | feel before look |
| RB001-WST-0186 | Viper SMG | plastic tarp | medium | 400 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0187 | Viper SMG | plastic tarp | high | 400 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0188 | Viper SMG | plastic tarp | ultra | 400 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0189 | Viper SMG | water surface | low | 400 m/s | crack/splash | water | decal (short life) | feel before look |
| RB001-WST-0190 | Viper SMG | water surface | medium | 400 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0191 | Viper SMG | water surface | high | 400 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0192 | Viper SMG | water surface | ultra | 400 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0193 | Monsoon SMG | fresh asphalt | low | 280 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0194 | Monsoon SMG | fresh asphalt | medium | 280 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0195 | Monsoon SMG | fresh asphalt | high | 280 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0196 | Monsoon SMG | fresh asphalt | ultra | 280 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0197 | Monsoon SMG | worn asphalt | low | 280 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0198 | Monsoon SMG | worn asphalt | medium | 280 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0199 | Monsoon SMG | worn asphalt | high | 280 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0200 | Monsoon SMG | worn asphalt | ultra | 280 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0201 | Monsoon SMG | concrete | low | 280 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0202 | Monsoon SMG | concrete | medium | 280 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0203 | Monsoon SMG | concrete | high | 280 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0204 | Monsoon SMG | concrete | ultra | 280 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0205 | Monsoon SMG | red brick | low | 280 m/s | dust+chip | brick | decal (short life) | feel before look |
| RB001-WST-0206 | Monsoon SMG | red brick | medium | 280 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0207 | Monsoon SMG | red brick | high | 280 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0208 | Monsoon SMG | red brick | ultra | 280 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0209 | Monsoon SMG | lime plaster | low | 280 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0210 | Monsoon SMG | lime plaster | medium | 280 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0211 | Monsoon SMG | lime plaster | high | 280 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0212 | Monsoon SMG | lime plaster | ultra | 280 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0213 | Monsoon SMG | corrugated tin | low | 280 m/s | spark+chip | tin | decal (short life) | feel before look |
| RB001-WST-0214 | Monsoon SMG | corrugated tin | medium | 280 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0215 | Monsoon SMG | corrugated tin | high | 280 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0216 | Monsoon SMG | corrugated tin | ultra | 280 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0217 | Monsoon SMG | rusted steel | low | 280 m/s | spark+chip | metal | decal (short life) | feel before look |
| RB001-WST-0218 | Monsoon SMG | rusted steel | medium | 280 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0219 | Monsoon SMG | rusted steel | high | 280 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0220 | Monsoon SMG | rusted steel | ultra | 280 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0221 | Monsoon SMG | painted steel | low | 280 m/s | crack/splash | metal | decal (short life) | feel before look |
| RB001-WST-0222 | Monsoon SMG | painted steel | medium | 280 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0223 | Monsoon SMG | painted steel | high | 280 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0224 | Monsoon SMG | painted steel | ultra | 280 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0225 | Monsoon SMG | glass | low | 280 m/s | crack/splash | glass | decal (short life) | feel before look |
| RB001-WST-0226 | Monsoon SMG | glass | medium | 280 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0227 | Monsoon SMG | glass | high | 280 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0228 | Monsoon SMG | glass | ultra | 280 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0229 | Monsoon SMG | old wood | low | 280 m/s | dust+chip | wood | decal (short life) | feel before look |
| RB001-WST-0230 | Monsoon SMG | old wood | medium | 280 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0231 | Monsoon SMG | old wood | high | 280 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0232 | Monsoon SMG | old wood | ultra | 280 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0233 | Monsoon SMG | mud | low | 280 m/s | dust+chip | mud | decal (short life) | feel before look |
| RB001-WST-0234 | Monsoon SMG | mud | medium | 280 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0235 | Monsoon SMG | mud | high | 280 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0236 | Monsoon SMG | mud | ultra | 280 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0237 | Monsoon SMG | sand | low | 280 m/s | dust+chip | sand | decal (short life) | feel before look |
| RB001-WST-0238 | Monsoon SMG | sand | medium | 280 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0239 | Monsoon SMG | sand | high | 280 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0240 | Monsoon SMG | sand | ultra | 280 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0241 | Monsoon SMG | ceramic tile | low | 280 m/s | crack/splash | tile | decal (short life) | feel before look |
| RB001-WST-0242 | Monsoon SMG | ceramic tile | medium | 280 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0243 | Monsoon SMG | ceramic tile | high | 280 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0244 | Monsoon SMG | ceramic tile | ultra | 280 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0245 | Monsoon SMG | cloth awning | low | 280 m/s | dust+chip | cloth | decal (short life) | feel before look |
| RB001-WST-0246 | Monsoon SMG | cloth awning | medium | 280 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0247 | Monsoon SMG | cloth awning | high | 280 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0248 | Monsoon SMG | cloth awning | ultra | 280 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0249 | Monsoon SMG | plastic tarp | low | 280 m/s | crack/splash | plastic | decal (short life) | feel before look |
| RB001-WST-0250 | Monsoon SMG | plastic tarp | medium | 280 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0251 | Monsoon SMG | plastic tarp | high | 280 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0252 | Monsoon SMG | plastic tarp | ultra | 280 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0253 | Monsoon SMG | water surface | low | 280 m/s | crack/splash | water | decal (short life) | feel before look |
| RB001-WST-0254 | Monsoon SMG | water surface | medium | 280 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0255 | Monsoon SMG | water surface | high | 280 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0256 | Monsoon SMG | water surface | ultra | 280 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0257 | Raptor AR | fresh asphalt | low | 920 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0258 | Raptor AR | fresh asphalt | medium | 920 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0259 | Raptor AR | fresh asphalt | high | 920 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0260 | Raptor AR | fresh asphalt | ultra | 920 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0261 | Raptor AR | worn asphalt | low | 920 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0262 | Raptor AR | worn asphalt | medium | 920 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0263 | Raptor AR | worn asphalt | high | 920 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0264 | Raptor AR | worn asphalt | ultra | 920 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0265 | Raptor AR | concrete | low | 920 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0266 | Raptor AR | concrete | medium | 920 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0267 | Raptor AR | concrete | high | 920 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0268 | Raptor AR | concrete | ultra | 920 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0269 | Raptor AR | red brick | low | 920 m/s | dust+chip | brick | decal (short life) | feel before look |
| RB001-WST-0270 | Raptor AR | red brick | medium | 920 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0271 | Raptor AR | red brick | high | 920 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0272 | Raptor AR | red brick | ultra | 920 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0273 | Raptor AR | lime plaster | low | 920 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0274 | Raptor AR | lime plaster | medium | 920 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0275 | Raptor AR | lime plaster | high | 920 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0276 | Raptor AR | lime plaster | ultra | 920 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0277 | Raptor AR | corrugated tin | low | 920 m/s | spark+chip | tin | decal (short life) | feel before look |
| RB001-WST-0278 | Raptor AR | corrugated tin | medium | 920 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0279 | Raptor AR | corrugated tin | high | 920 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0280 | Raptor AR | corrugated tin | ultra | 920 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0281 | Raptor AR | rusted steel | low | 920 m/s | spark+chip | metal | decal (short life) | feel before look |
| RB001-WST-0282 | Raptor AR | rusted steel | medium | 920 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0283 | Raptor AR | rusted steel | high | 920 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0284 | Raptor AR | rusted steel | ultra | 920 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0285 | Raptor AR | painted steel | low | 920 m/s | crack/splash | metal | decal (short life) | feel before look |
| RB001-WST-0286 | Raptor AR | painted steel | medium | 920 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0287 | Raptor AR | painted steel | high | 920 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0288 | Raptor AR | painted steel | ultra | 920 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0289 | Raptor AR | glass | low | 920 m/s | crack/splash | glass | decal (short life) | feel before look |
| RB001-WST-0290 | Raptor AR | glass | medium | 920 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0291 | Raptor AR | glass | high | 920 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0292 | Raptor AR | glass | ultra | 920 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0293 | Raptor AR | old wood | low | 920 m/s | dust+chip | wood | decal (short life) | feel before look |
| RB001-WST-0294 | Raptor AR | old wood | medium | 920 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0295 | Raptor AR | old wood | high | 920 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0296 | Raptor AR | old wood | ultra | 920 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0297 | Raptor AR | mud | low | 920 m/s | dust+chip | mud | decal (short life) | feel before look |
| RB001-WST-0298 | Raptor AR | mud | medium | 920 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0299 | Raptor AR | mud | high | 920 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0300 | Raptor AR | mud | ultra | 920 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0301 | Raptor AR | sand | low | 920 m/s | dust+chip | sand | decal (short life) | feel before look |
| RB001-WST-0302 | Raptor AR | sand | medium | 920 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0303 | Raptor AR | sand | high | 920 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0304 | Raptor AR | sand | ultra | 920 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0305 | Raptor AR | ceramic tile | low | 920 m/s | crack/splash | tile | decal (short life) | feel before look |
| RB001-WST-0306 | Raptor AR | ceramic tile | medium | 920 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0307 | Raptor AR | ceramic tile | high | 920 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0308 | Raptor AR | ceramic tile | ultra | 920 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0309 | Raptor AR | cloth awning | low | 920 m/s | dust+chip | cloth | decal (short life) | feel before look |
| RB001-WST-0310 | Raptor AR | cloth awning | medium | 920 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0311 | Raptor AR | cloth awning | high | 920 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0312 | Raptor AR | cloth awning | ultra | 920 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0313 | Raptor AR | plastic tarp | low | 920 m/s | crack/splash | plastic | decal (short life) | feel before look |
| RB001-WST-0314 | Raptor AR | plastic tarp | medium | 920 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0315 | Raptor AR | plastic tarp | high | 920 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0316 | Raptor AR | plastic tarp | ultra | 920 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0317 | Raptor AR | water surface | low | 920 m/s | crack/splash | water | decal (short life) | feel before look |
| RB001-WST-0318 | Raptor AR | water surface | medium | 920 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0319 | Raptor AR | water surface | high | 920 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0320 | Raptor AR | water surface | ultra | 920 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0321 | Ironwood AR | fresh asphalt | low | 715 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0322 | Ironwood AR | fresh asphalt | medium | 715 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0323 | Ironwood AR | fresh asphalt | high | 715 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0324 | Ironwood AR | fresh asphalt | ultra | 715 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0325 | Ironwood AR | worn asphalt | low | 715 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0326 | Ironwood AR | worn asphalt | medium | 715 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0327 | Ironwood AR | worn asphalt | high | 715 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0328 | Ironwood AR | worn asphalt | ultra | 715 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0329 | Ironwood AR | concrete | low | 715 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0330 | Ironwood AR | concrete | medium | 715 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0331 | Ironwood AR | concrete | high | 715 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0332 | Ironwood AR | concrete | ultra | 715 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0333 | Ironwood AR | red brick | low | 715 m/s | dust+chip | brick | decal (short life) | feel before look |
| RB001-WST-0334 | Ironwood AR | red brick | medium | 715 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0335 | Ironwood AR | red brick | high | 715 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0336 | Ironwood AR | red brick | ultra | 715 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0337 | Ironwood AR | lime plaster | low | 715 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0338 | Ironwood AR | lime plaster | medium | 715 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0339 | Ironwood AR | lime plaster | high | 715 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0340 | Ironwood AR | lime plaster | ultra | 715 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0341 | Ironwood AR | corrugated tin | low | 715 m/s | spark+chip | tin | decal (short life) | feel before look |
| RB001-WST-0342 | Ironwood AR | corrugated tin | medium | 715 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0343 | Ironwood AR | corrugated tin | high | 715 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0344 | Ironwood AR | corrugated tin | ultra | 715 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0345 | Ironwood AR | rusted steel | low | 715 m/s | spark+chip | metal | decal (short life) | feel before look |
| RB001-WST-0346 | Ironwood AR | rusted steel | medium | 715 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0347 | Ironwood AR | rusted steel | high | 715 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0348 | Ironwood AR | rusted steel | ultra | 715 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0349 | Ironwood AR | painted steel | low | 715 m/s | crack/splash | metal | decal (short life) | feel before look |
| RB001-WST-0350 | Ironwood AR | painted steel | medium | 715 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0351 | Ironwood AR | painted steel | high | 715 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0352 | Ironwood AR | painted steel | ultra | 715 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0353 | Ironwood AR | glass | low | 715 m/s | crack/splash | glass | decal (short life) | feel before look |
| RB001-WST-0354 | Ironwood AR | glass | medium | 715 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0355 | Ironwood AR | glass | high | 715 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0356 | Ironwood AR | glass | ultra | 715 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0357 | Ironwood AR | old wood | low | 715 m/s | dust+chip | wood | decal (short life) | feel before look |
| RB001-WST-0358 | Ironwood AR | old wood | medium | 715 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0359 | Ironwood AR | old wood | high | 715 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0360 | Ironwood AR | old wood | ultra | 715 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0361 | Ironwood AR | mud | low | 715 m/s | dust+chip | mud | decal (short life) | feel before look |
| RB001-WST-0362 | Ironwood AR | mud | medium | 715 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0363 | Ironwood AR | mud | high | 715 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0364 | Ironwood AR | mud | ultra | 715 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0365 | Ironwood AR | sand | low | 715 m/s | dust+chip | sand | decal (short life) | feel before look |
| RB001-WST-0366 | Ironwood AR | sand | medium | 715 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0367 | Ironwood AR | sand | high | 715 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0368 | Ironwood AR | sand | ultra | 715 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0369 | Ironwood AR | ceramic tile | low | 715 m/s | crack/splash | tile | decal (short life) | feel before look |
| RB001-WST-0370 | Ironwood AR | ceramic tile | medium | 715 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0371 | Ironwood AR | ceramic tile | high | 715 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0372 | Ironwood AR | ceramic tile | ultra | 715 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0373 | Ironwood AR | cloth awning | low | 715 m/s | dust+chip | cloth | decal (short life) | feel before look |
| RB001-WST-0374 | Ironwood AR | cloth awning | medium | 715 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0375 | Ironwood AR | cloth awning | high | 715 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0376 | Ironwood AR | cloth awning | ultra | 715 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0377 | Ironwood AR | plastic tarp | low | 715 m/s | crack/splash | plastic | decal (short life) | feel before look |
| RB001-WST-0378 | Ironwood AR | plastic tarp | medium | 715 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0379 | Ironwood AR | plastic tarp | high | 715 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0380 | Ironwood AR | plastic tarp | ultra | 715 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0381 | Ironwood AR | water surface | low | 715 m/s | crack/splash | water | decal (short life) | feel before look |
| RB001-WST-0382 | Ironwood AR | water surface | medium | 715 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0383 | Ironwood AR | water surface | high | 715 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0384 | Ironwood AR | water surface | ultra | 715 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0385 | Harbor DMR | fresh asphalt | low | 840 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0386 | Harbor DMR | fresh asphalt | medium | 840 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0387 | Harbor DMR | fresh asphalt | high | 840 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0388 | Harbor DMR | fresh asphalt | ultra | 840 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0389 | Harbor DMR | worn asphalt | low | 840 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0390 | Harbor DMR | worn asphalt | medium | 840 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0391 | Harbor DMR | worn asphalt | high | 840 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0392 | Harbor DMR | worn asphalt | ultra | 840 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0393 | Harbor DMR | concrete | low | 840 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0394 | Harbor DMR | concrete | medium | 840 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0395 | Harbor DMR | concrete | high | 840 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0396 | Harbor DMR | concrete | ultra | 840 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0397 | Harbor DMR | red brick | low | 840 m/s | dust+chip | brick | decal (short life) | feel before look |
| RB001-WST-0398 | Harbor DMR | red brick | medium | 840 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0399 | Harbor DMR | red brick | high | 840 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0400 | Harbor DMR | red brick | ultra | 840 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0401 | Harbor DMR | lime plaster | low | 840 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0402 | Harbor DMR | lime plaster | medium | 840 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0403 | Harbor DMR | lime plaster | high | 840 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0404 | Harbor DMR | lime plaster | ultra | 840 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0405 | Harbor DMR | corrugated tin | low | 840 m/s | spark+chip | tin | decal (short life) | feel before look |
| RB001-WST-0406 | Harbor DMR | corrugated tin | medium | 840 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0407 | Harbor DMR | corrugated tin | high | 840 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0408 | Harbor DMR | corrugated tin | ultra | 840 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0409 | Harbor DMR | rusted steel | low | 840 m/s | spark+chip | metal | decal (short life) | feel before look |
| RB001-WST-0410 | Harbor DMR | rusted steel | medium | 840 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0411 | Harbor DMR | rusted steel | high | 840 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0412 | Harbor DMR | rusted steel | ultra | 840 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0413 | Harbor DMR | painted steel | low | 840 m/s | crack/splash | metal | decal (short life) | feel before look |
| RB001-WST-0414 | Harbor DMR | painted steel | medium | 840 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0415 | Harbor DMR | painted steel | high | 840 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0416 | Harbor DMR | painted steel | ultra | 840 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0417 | Harbor DMR | glass | low | 840 m/s | crack/splash | glass | decal (short life) | feel before look |
| RB001-WST-0418 | Harbor DMR | glass | medium | 840 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0419 | Harbor DMR | glass | high | 840 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0420 | Harbor DMR | glass | ultra | 840 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0421 | Harbor DMR | old wood | low | 840 m/s | dust+chip | wood | decal (short life) | feel before look |
| RB001-WST-0422 | Harbor DMR | old wood | medium | 840 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0423 | Harbor DMR | old wood | high | 840 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0424 | Harbor DMR | old wood | ultra | 840 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0425 | Harbor DMR | mud | low | 840 m/s | dust+chip | mud | decal (short life) | feel before look |
| RB001-WST-0426 | Harbor DMR | mud | medium | 840 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0427 | Harbor DMR | mud | high | 840 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0428 | Harbor DMR | mud | ultra | 840 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0429 | Harbor DMR | sand | low | 840 m/s | dust+chip | sand | decal (short life) | feel before look |
| RB001-WST-0430 | Harbor DMR | sand | medium | 840 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0431 | Harbor DMR | sand | high | 840 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0432 | Harbor DMR | sand | ultra | 840 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0433 | Harbor DMR | ceramic tile | low | 840 m/s | crack/splash | tile | decal (short life) | feel before look |
| RB001-WST-0434 | Harbor DMR | ceramic tile | medium | 840 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0435 | Harbor DMR | ceramic tile | high | 840 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0436 | Harbor DMR | ceramic tile | ultra | 840 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0437 | Harbor DMR | cloth awning | low | 840 m/s | dust+chip | cloth | decal (short life) | feel before look |
| RB001-WST-0438 | Harbor DMR | cloth awning | medium | 840 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0439 | Harbor DMR | cloth awning | high | 840 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0440 | Harbor DMR | cloth awning | ultra | 840 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0441 | Harbor DMR | plastic tarp | low | 840 m/s | crack/splash | plastic | decal (short life) | feel before look |
| RB001-WST-0442 | Harbor DMR | plastic tarp | medium | 840 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0443 | Harbor DMR | plastic tarp | high | 840 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0444 | Harbor DMR | plastic tarp | ultra | 840 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0445 | Harbor DMR | water surface | low | 840 m/s | crack/splash | water | decal (short life) | feel before look |
| RB001-WST-0446 | Harbor DMR | water surface | medium | 840 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0447 | Harbor DMR | water surface | high | 840 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0448 | Harbor DMR | water surface | ultra | 840 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0449 | Longwatch | fresh asphalt | low | 900 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0450 | Longwatch | fresh asphalt | medium | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0451 | Longwatch | fresh asphalt | high | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0452 | Longwatch | fresh asphalt | ultra | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0453 | Longwatch | worn asphalt | low | 900 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0454 | Longwatch | worn asphalt | medium | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0455 | Longwatch | worn asphalt | high | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0456 | Longwatch | worn asphalt | ultra | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0457 | Longwatch | concrete | low | 900 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0458 | Longwatch | concrete | medium | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0459 | Longwatch | concrete | high | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0460 | Longwatch | concrete | ultra | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0461 | Longwatch | red brick | low | 900 m/s | dust+chip | brick | decal (short life) | feel before look |
| RB001-WST-0462 | Longwatch | red brick | medium | 900 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0463 | Longwatch | red brick | high | 900 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0464 | Longwatch | red brick | ultra | 900 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0465 | Longwatch | lime plaster | low | 900 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0466 | Longwatch | lime plaster | medium | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0467 | Longwatch | lime plaster | high | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0468 | Longwatch | lime plaster | ultra | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0469 | Longwatch | corrugated tin | low | 900 m/s | spark+chip | tin | decal (short life) | feel before look |
| RB001-WST-0470 | Longwatch | corrugated tin | medium | 900 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0471 | Longwatch | corrugated tin | high | 900 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0472 | Longwatch | corrugated tin | ultra | 900 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0473 | Longwatch | rusted steel | low | 900 m/s | spark+chip | metal | decal (short life) | feel before look |
| RB001-WST-0474 | Longwatch | rusted steel | medium | 900 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0475 | Longwatch | rusted steel | high | 900 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0476 | Longwatch | rusted steel | ultra | 900 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0477 | Longwatch | painted steel | low | 900 m/s | crack/splash | metal | decal (short life) | feel before look |
| RB001-WST-0478 | Longwatch | painted steel | medium | 900 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0479 | Longwatch | painted steel | high | 900 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0480 | Longwatch | painted steel | ultra | 900 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0481 | Longwatch | glass | low | 900 m/s | crack/splash | glass | decal (short life) | feel before look |
| RB001-WST-0482 | Longwatch | glass | medium | 900 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0483 | Longwatch | glass | high | 900 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0484 | Longwatch | glass | ultra | 900 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0485 | Longwatch | old wood | low | 900 m/s | dust+chip | wood | decal (short life) | feel before look |
| RB001-WST-0486 | Longwatch | old wood | medium | 900 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0487 | Longwatch | old wood | high | 900 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0488 | Longwatch | old wood | ultra | 900 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0489 | Longwatch | mud | low | 900 m/s | dust+chip | mud | decal (short life) | feel before look |
| RB001-WST-0490 | Longwatch | mud | medium | 900 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0491 | Longwatch | mud | high | 900 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0492 | Longwatch | mud | ultra | 900 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0493 | Longwatch | sand | low | 900 m/s | dust+chip | sand | decal (short life) | feel before look |
| RB001-WST-0494 | Longwatch | sand | medium | 900 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0495 | Longwatch | sand | high | 900 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0496 | Longwatch | sand | ultra | 900 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0497 | Longwatch | ceramic tile | low | 900 m/s | crack/splash | tile | decal (short life) | feel before look |
| RB001-WST-0498 | Longwatch | ceramic tile | medium | 900 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0499 | Longwatch | ceramic tile | high | 900 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0500 | Longwatch | ceramic tile | ultra | 900 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0501 | Longwatch | cloth awning | low | 900 m/s | dust+chip | cloth | decal (short life) | feel before look |
| RB001-WST-0502 | Longwatch | cloth awning | medium | 900 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0503 | Longwatch | cloth awning | high | 900 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0504 | Longwatch | cloth awning | ultra | 900 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0505 | Longwatch | plastic tarp | low | 900 m/s | crack/splash | plastic | decal (short life) | feel before look |
| RB001-WST-0506 | Longwatch | plastic tarp | medium | 900 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0507 | Longwatch | plastic tarp | high | 900 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0508 | Longwatch | plastic tarp | ultra | 900 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0509 | Longwatch | water surface | low | 900 m/s | crack/splash | water | decal (short life) | feel before look |
| RB001-WST-0510 | Longwatch | water surface | medium | 900 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0511 | Longwatch | water surface | high | 900 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0512 | Longwatch | water surface | ultra | 900 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0513 | Breaker 12 | fresh asphalt | low | 400 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0514 | Breaker 12 | fresh asphalt | medium | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0515 | Breaker 12 | fresh asphalt | high | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0516 | Breaker 12 | fresh asphalt | ultra | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0517 | Breaker 12 | worn asphalt | low | 400 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0518 | Breaker 12 | worn asphalt | medium | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0519 | Breaker 12 | worn asphalt | high | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0520 | Breaker 12 | worn asphalt | ultra | 400 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0521 | Breaker 12 | concrete | low | 400 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0522 | Breaker 12 | concrete | medium | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0523 | Breaker 12 | concrete | high | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0524 | Breaker 12 | concrete | ultra | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0525 | Breaker 12 | red brick | low | 400 m/s | dust+chip | brick | decal (short life) | feel before look |
| RB001-WST-0526 | Breaker 12 | red brick | medium | 400 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0527 | Breaker 12 | red brick | high | 400 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0528 | Breaker 12 | red brick | ultra | 400 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0529 | Breaker 12 | lime plaster | low | 400 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0530 | Breaker 12 | lime plaster | medium | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0531 | Breaker 12 | lime plaster | high | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0532 | Breaker 12 | lime plaster | ultra | 400 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0533 | Breaker 12 | corrugated tin | low | 400 m/s | spark+chip | tin | decal (short life) | feel before look |
| RB001-WST-0534 | Breaker 12 | corrugated tin | medium | 400 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0535 | Breaker 12 | corrugated tin | high | 400 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0536 | Breaker 12 | corrugated tin | ultra | 400 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0537 | Breaker 12 | rusted steel | low | 400 m/s | spark+chip | metal | decal (short life) | feel before look |
| RB001-WST-0538 | Breaker 12 | rusted steel | medium | 400 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0539 | Breaker 12 | rusted steel | high | 400 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0540 | Breaker 12 | rusted steel | ultra | 400 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0541 | Breaker 12 | painted steel | low | 400 m/s | crack/splash | metal | decal (short life) | feel before look |
| RB001-WST-0542 | Breaker 12 | painted steel | medium | 400 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0543 | Breaker 12 | painted steel | high | 400 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0544 | Breaker 12 | painted steel | ultra | 400 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0545 | Breaker 12 | glass | low | 400 m/s | crack/splash | glass | decal (short life) | feel before look |
| RB001-WST-0546 | Breaker 12 | glass | medium | 400 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0547 | Breaker 12 | glass | high | 400 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0548 | Breaker 12 | glass | ultra | 400 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0549 | Breaker 12 | old wood | low | 400 m/s | dust+chip | wood | decal (short life) | feel before look |
| RB001-WST-0550 | Breaker 12 | old wood | medium | 400 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0551 | Breaker 12 | old wood | high | 400 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0552 | Breaker 12 | old wood | ultra | 400 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0553 | Breaker 12 | mud | low | 400 m/s | dust+chip | mud | decal (short life) | feel before look |
| RB001-WST-0554 | Breaker 12 | mud | medium | 400 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0555 | Breaker 12 | mud | high | 400 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0556 | Breaker 12 | mud | ultra | 400 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0557 | Breaker 12 | sand | low | 400 m/s | dust+chip | sand | decal (short life) | feel before look |
| RB001-WST-0558 | Breaker 12 | sand | medium | 400 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0559 | Breaker 12 | sand | high | 400 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0560 | Breaker 12 | sand | ultra | 400 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0561 | Breaker 12 | ceramic tile | low | 400 m/s | crack/splash | tile | decal (short life) | feel before look |
| RB001-WST-0562 | Breaker 12 | ceramic tile | medium | 400 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0563 | Breaker 12 | ceramic tile | high | 400 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0564 | Breaker 12 | ceramic tile | ultra | 400 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0565 | Breaker 12 | cloth awning | low | 400 m/s | dust+chip | cloth | decal (short life) | feel before look |
| RB001-WST-0566 | Breaker 12 | cloth awning | medium | 400 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0567 | Breaker 12 | cloth awning | high | 400 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0568 | Breaker 12 | cloth awning | ultra | 400 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0569 | Breaker 12 | plastic tarp | low | 400 m/s | crack/splash | plastic | decal (short life) | feel before look |
| RB001-WST-0570 | Breaker 12 | plastic tarp | medium | 400 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0571 | Breaker 12 | plastic tarp | high | 400 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0572 | Breaker 12 | plastic tarp | ultra | 400 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0573 | Breaker 12 | water surface | low | 400 m/s | crack/splash | water | decal (short life) | feel before look |
| RB001-WST-0574 | Breaker 12 | water surface | medium | 400 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0575 | Breaker 12 | water surface | high | 400 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0576 | Breaker 12 | water surface | ultra | 400 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0577 | Anvil LMG | fresh asphalt | low | 900 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0578 | Anvil LMG | fresh asphalt | medium | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0579 | Anvil LMG | fresh asphalt | high | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0580 | Anvil LMG | fresh asphalt | ultra | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0581 | Anvil LMG | worn asphalt | low | 900 m/s | dust+chip | asphalt | decal (short life) | feel before look |
| RB001-WST-0582 | Anvil LMG | worn asphalt | medium | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0583 | Anvil LMG | worn asphalt | high | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0584 | Anvil LMG | worn asphalt | ultra | 900 m/s | dust+chip | asphalt | decal | feel before look |
| RB001-WST-0585 | Anvil LMG | concrete | low | 900 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0586 | Anvil LMG | concrete | medium | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0587 | Anvil LMG | concrete | high | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0588 | Anvil LMG | concrete | ultra | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0589 | Anvil LMG | red brick | low | 900 m/s | dust+chip | brick | decal (short life) | feel before look |
| RB001-WST-0590 | Anvil LMG | red brick | medium | 900 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0591 | Anvil LMG | red brick | high | 900 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0592 | Anvil LMG | red brick | ultra | 900 m/s | dust+chip | brick | decal | feel before look |
| RB001-WST-0593 | Anvil LMG | lime plaster | low | 900 m/s | dust+chip | concrete | decal (short life) | feel before look |
| RB001-WST-0594 | Anvil LMG | lime plaster | medium | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0595 | Anvil LMG | lime plaster | high | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0596 | Anvil LMG | lime plaster | ultra | 900 m/s | dust+chip | concrete | decal | feel before look |
| RB001-WST-0597 | Anvil LMG | corrugated tin | low | 900 m/s | spark+chip | tin | decal (short life) | feel before look |
| RB001-WST-0598 | Anvil LMG | corrugated tin | medium | 900 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0599 | Anvil LMG | corrugated tin | high | 900 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0600 | Anvil LMG | corrugated tin | ultra | 900 m/s | spark+chip | tin | decal | feel before look |
| RB001-WST-0601 | Anvil LMG | rusted steel | low | 900 m/s | spark+chip | metal | decal (short life) | feel before look |
| RB001-WST-0602 | Anvil LMG | rusted steel | medium | 900 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0603 | Anvil LMG | rusted steel | high | 900 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0604 | Anvil LMG | rusted steel | ultra | 900 m/s | spark+chip | metal | decal | feel before look |
| RB001-WST-0605 | Anvil LMG | painted steel | low | 900 m/s | crack/splash | metal | decal (short life) | feel before look |
| RB001-WST-0606 | Anvil LMG | painted steel | medium | 900 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0607 | Anvil LMG | painted steel | high | 900 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0608 | Anvil LMG | painted steel | ultra | 900 m/s | crack/splash | metal | decal | feel before look |
| RB001-WST-0609 | Anvil LMG | glass | low | 900 m/s | crack/splash | glass | decal (short life) | feel before look |
| RB001-WST-0610 | Anvil LMG | glass | medium | 900 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0611 | Anvil LMG | glass | high | 900 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0612 | Anvil LMG | glass | ultra | 900 m/s | crack/splash | glass | decal | feel before look |
| RB001-WST-0613 | Anvil LMG | old wood | low | 900 m/s | dust+chip | wood | decal (short life) | feel before look |
| RB001-WST-0614 | Anvil LMG | old wood | medium | 900 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0615 | Anvil LMG | old wood | high | 900 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0616 | Anvil LMG | old wood | ultra | 900 m/s | dust+chip | wood | decal | feel before look |
| RB001-WST-0617 | Anvil LMG | mud | low | 900 m/s | dust+chip | mud | decal (short life) | feel before look |
| RB001-WST-0618 | Anvil LMG | mud | medium | 900 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0619 | Anvil LMG | mud | high | 900 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0620 | Anvil LMG | mud | ultra | 900 m/s | dust+chip | mud | decal | feel before look |
| RB001-WST-0621 | Anvil LMG | sand | low | 900 m/s | dust+chip | sand | decal (short life) | feel before look |
| RB001-WST-0622 | Anvil LMG | sand | medium | 900 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0623 | Anvil LMG | sand | high | 900 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0624 | Anvil LMG | sand | ultra | 900 m/s | dust+chip | sand | decal | feel before look |
| RB001-WST-0625 | Anvil LMG | ceramic tile | low | 900 m/s | crack/splash | tile | decal (short life) | feel before look |
| RB001-WST-0626 | Anvil LMG | ceramic tile | medium | 900 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0627 | Anvil LMG | ceramic tile | high | 900 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0628 | Anvil LMG | ceramic tile | ultra | 900 m/s | crack/splash | tile | decal | feel before look |
| RB001-WST-0629 | Anvil LMG | cloth awning | low | 900 m/s | dust+chip | cloth | decal (short life) | feel before look |
| RB001-WST-0630 | Anvil LMG | cloth awning | medium | 900 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0631 | Anvil LMG | cloth awning | high | 900 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0632 | Anvil LMG | cloth awning | ultra | 900 m/s | dust+chip | cloth | decal | feel before look |
| RB001-WST-0633 | Anvil LMG | plastic tarp | low | 900 m/s | crack/splash | plastic | decal (short life) | feel before look |
| RB001-WST-0634 | Anvil LMG | plastic tarp | medium | 900 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0635 | Anvil LMG | plastic tarp | high | 900 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0636 | Anvil LMG | plastic tarp | ultra | 900 m/s | crack/splash | plastic | decal | feel before look |
| RB001-WST-0637 | Anvil LMG | water surface | low | 900 m/s | crack/splash | water | decal (short life) | feel before look |
| RB001-WST-0638 | Anvil LMG | water surface | medium | 900 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0639 | Anvil LMG | water surface | high | 900 m/s | crack/splash | water | decal | feel before look |
| RB001-WST-0640 | Anvil LMG | water surface | ultra | 900 m/s | crack/splash | water | decal | feel before look |

## A10. Character × light × weather

Reference body types under every light and weather.

| Test ID | Character | Light | Weather | Height | Wetness | Light tint | Fairness | Check |
|---|---|---|---|---|---|---|---|---|
| RB001-CLW-0001 | adult man, average build | sodium streetlight | clear | 1.66 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0002 | adult man, average build | sodium streetlight | humid haze | 1.66 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0003 | adult man, average build | sodium streetlight | drizzle | 1.66 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0004 | adult man, average build | sodium streetlight | steady rain | 1.66 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0005 | adult man, average build | sodium streetlight | heavy rain | 1.66 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0006 | adult man, average build | sodium streetlight | monsoon storm | 1.66 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0007 | adult man, average build | sodium streetlight | after rain | 1.66 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0008 | adult man, average build | sodium streetlight | sea fog | 1.66 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0009 | adult man, average build | LED streetlight | clear | 1.66 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0010 | adult man, average build | LED streetlight | humid haze | 1.66 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0011 | adult man, average build | LED streetlight | drizzle | 1.66 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0012 | adult man, average build | LED streetlight | steady rain | 1.66 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0013 | adult man, average build | LED streetlight | heavy rain | 1.66 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0014 | adult man, average build | LED streetlight | monsoon storm | 1.66 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0015 | adult man, average build | LED streetlight | after rain | 1.66 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0016 | adult man, average build | LED streetlight | sea fog | 1.66 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0017 | adult man, average build | tube light | clear | 1.66 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0018 | adult man, average build | tube light | humid haze | 1.66 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0019 | adult man, average build | tube light | drizzle | 1.66 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0020 | adult man, average build | tube light | steady rain | 1.66 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0021 | adult man, average build | tube light | heavy rain | 1.66 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0022 | adult man, average build | tube light | monsoon storm | 1.66 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0023 | adult man, average build | tube light | after rain | 1.66 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0024 | adult man, average build | tube light | sea fog | 1.66 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0025 | adult man, average build | neon sign | clear | 1.66 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0026 | adult man, average build | neon sign | humid haze | 1.66 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0027 | adult man, average build | neon sign | drizzle | 1.66 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0028 | adult man, average build | neon sign | steady rain | 1.66 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0029 | adult man, average build | neon sign | heavy rain | 1.66 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0030 | adult man, average build | neon sign | monsoon storm | 1.66 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0031 | adult man, average build | neon sign | after rain | 1.66 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0032 | adult man, average build | neon sign | sea fog | 1.66 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0033 | adult man, average build | car headlight | clear | 1.66 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0034 | adult man, average build | car headlight | humid haze | 1.66 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0035 | adult man, average build | car headlight | drizzle | 1.66 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0036 | adult man, average build | car headlight | steady rain | 1.66 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0037 | adult man, average build | car headlight | heavy rain | 1.66 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0038 | adult man, average build | car headlight | monsoon storm | 1.66 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0039 | adult man, average build | car headlight | after rain | 1.66 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0040 | adult man, average build | car headlight | sea fog | 1.66 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0041 | adult man, average build | flashlight | clear | 1.66 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0042 | adult man, average build | flashlight | humid haze | 1.66 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0043 | adult man, average build | flashlight | drizzle | 1.66 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0044 | adult man, average build | flashlight | steady rain | 1.66 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0045 | adult man, average build | flashlight | heavy rain | 1.66 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0046 | adult man, average build | flashlight | monsoon storm | 1.66 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0047 | adult man, average build | flashlight | after rain | 1.66 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0048 | adult man, average build | flashlight | sea fog | 1.66 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0049 | adult man, average build | fire barrel | clear | 1.66 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0050 | adult man, average build | fire barrel | humid haze | 1.66 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0051 | adult man, average build | fire barrel | drizzle | 1.66 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0052 | adult man, average build | fire barrel | steady rain | 1.66 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0053 | adult man, average build | fire barrel | heavy rain | 1.66 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0054 | adult man, average build | fire barrel | monsoon storm | 1.66 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0055 | adult man, average build | fire barrel | after rain | 1.66 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0056 | adult man, average build | fire barrel | sea fog | 1.66 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0057 | adult man, average build | lightning | clear | 1.66 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0058 | adult man, average build | lightning | humid haze | 1.66 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0059 | adult man, average build | lightning | drizzle | 1.66 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0060 | adult man, average build | lightning | steady rain | 1.66 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0061 | adult man, average build | lightning | heavy rain | 1.66 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0062 | adult man, average build | lightning | monsoon storm | 1.66 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0063 | adult man, average build | lightning | after rain | 1.66 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0064 | adult man, average build | lightning | sea fog | 1.66 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0065 | adult man, average build | moonlight | clear | 1.66 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0066 | adult man, average build | moonlight | humid haze | 1.66 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0067 | adult man, average build | moonlight | drizzle | 1.66 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0068 | adult man, average build | moonlight | steady rain | 1.66 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0069 | adult man, average build | moonlight | heavy rain | 1.66 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0070 | adult man, average build | moonlight | monsoon storm | 1.66 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0071 | adult man, average build | moonlight | after rain | 1.66 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0072 | adult man, average build | moonlight | sea fog | 1.66 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0073 | adult man, average build | emissive window | clear | 1.66 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0074 | adult man, average build | emissive window | humid haze | 1.66 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0075 | adult man, average build | emissive window | drizzle | 1.66 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0076 | adult man, average build | emissive window | steady rain | 1.66 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0077 | adult man, average build | emissive window | heavy rain | 1.66 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0078 | adult man, average build | emissive window | monsoon storm | 1.66 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0079 | adult man, average build | emissive window | after rain | 1.66 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0080 | adult man, average build | emissive window | sea fog | 1.66 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0081 | adult woman, average build | sodium streetlight | clear | 1.53 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0082 | adult woman, average build | sodium streetlight | humid haze | 1.53 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0083 | adult woman, average build | sodium streetlight | drizzle | 1.53 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0084 | adult woman, average build | sodium streetlight | steady rain | 1.53 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0085 | adult woman, average build | sodium streetlight | heavy rain | 1.53 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0086 | adult woman, average build | sodium streetlight | monsoon storm | 1.53 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0087 | adult woman, average build | sodium streetlight | after rain | 1.53 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0088 | adult woman, average build | sodium streetlight | sea fog | 1.53 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0089 | adult woman, average build | LED streetlight | clear | 1.53 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0090 | adult woman, average build | LED streetlight | humid haze | 1.53 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0091 | adult woman, average build | LED streetlight | drizzle | 1.53 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0092 | adult woman, average build | LED streetlight | steady rain | 1.53 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0093 | adult woman, average build | LED streetlight | heavy rain | 1.53 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0094 | adult woman, average build | LED streetlight | monsoon storm | 1.53 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0095 | adult woman, average build | LED streetlight | after rain | 1.53 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0096 | adult woman, average build | LED streetlight | sea fog | 1.53 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0097 | adult woman, average build | tube light | clear | 1.53 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0098 | adult woman, average build | tube light | humid haze | 1.53 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0099 | adult woman, average build | tube light | drizzle | 1.53 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0100 | adult woman, average build | tube light | steady rain | 1.53 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0101 | adult woman, average build | tube light | heavy rain | 1.53 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0102 | adult woman, average build | tube light | monsoon storm | 1.53 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0103 | adult woman, average build | tube light | after rain | 1.53 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0104 | adult woman, average build | tube light | sea fog | 1.53 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0105 | adult woman, average build | neon sign | clear | 1.53 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0106 | adult woman, average build | neon sign | humid haze | 1.53 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0107 | adult woman, average build | neon sign | drizzle | 1.53 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0108 | adult woman, average build | neon sign | steady rain | 1.53 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0109 | adult woman, average build | neon sign | heavy rain | 1.53 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0110 | adult woman, average build | neon sign | monsoon storm | 1.53 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0111 | adult woman, average build | neon sign | after rain | 1.53 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0112 | adult woman, average build | neon sign | sea fog | 1.53 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0113 | adult woman, average build | car headlight | clear | 1.53 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0114 | adult woman, average build | car headlight | humid haze | 1.53 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0115 | adult woman, average build | car headlight | drizzle | 1.53 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0116 | adult woman, average build | car headlight | steady rain | 1.53 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0117 | adult woman, average build | car headlight | heavy rain | 1.53 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0118 | adult woman, average build | car headlight | monsoon storm | 1.53 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0119 | adult woman, average build | car headlight | after rain | 1.53 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0120 | adult woman, average build | car headlight | sea fog | 1.53 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0121 | adult woman, average build | flashlight | clear | 1.53 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0122 | adult woman, average build | flashlight | humid haze | 1.53 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0123 | adult woman, average build | flashlight | drizzle | 1.53 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0124 | adult woman, average build | flashlight | steady rain | 1.53 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0125 | adult woman, average build | flashlight | heavy rain | 1.53 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0126 | adult woman, average build | flashlight | monsoon storm | 1.53 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0127 | adult woman, average build | flashlight | after rain | 1.53 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0128 | adult woman, average build | flashlight | sea fog | 1.53 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0129 | adult woman, average build | fire barrel | clear | 1.53 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0130 | adult woman, average build | fire barrel | humid haze | 1.53 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0131 | adult woman, average build | fire barrel | drizzle | 1.53 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0132 | adult woman, average build | fire barrel | steady rain | 1.53 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0133 | adult woman, average build | fire barrel | heavy rain | 1.53 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0134 | adult woman, average build | fire barrel | monsoon storm | 1.53 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0135 | adult woman, average build | fire barrel | after rain | 1.53 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0136 | adult woman, average build | fire barrel | sea fog | 1.53 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0137 | adult woman, average build | lightning | clear | 1.53 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0138 | adult woman, average build | lightning | humid haze | 1.53 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0139 | adult woman, average build | lightning | drizzle | 1.53 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0140 | adult woman, average build | lightning | steady rain | 1.53 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0141 | adult woman, average build | lightning | heavy rain | 1.53 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0142 | adult woman, average build | lightning | monsoon storm | 1.53 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0143 | adult woman, average build | lightning | after rain | 1.53 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0144 | adult woman, average build | lightning | sea fog | 1.53 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0145 | adult woman, average build | moonlight | clear | 1.53 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0146 | adult woman, average build | moonlight | humid haze | 1.53 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0147 | adult woman, average build | moonlight | drizzle | 1.53 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0148 | adult woman, average build | moonlight | steady rain | 1.53 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0149 | adult woman, average build | moonlight | heavy rain | 1.53 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0150 | adult woman, average build | moonlight | monsoon storm | 1.53 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0151 | adult woman, average build | moonlight | after rain | 1.53 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0152 | adult woman, average build | moonlight | sea fog | 1.53 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0153 | adult woman, average build | emissive window | clear | 1.53 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0154 | adult woman, average build | emissive window | humid haze | 1.53 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0155 | adult woman, average build | emissive window | drizzle | 1.53 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0156 | adult woman, average build | emissive window | steady rain | 1.53 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0157 | adult woman, average build | emissive window | heavy rain | 1.53 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0158 | adult woman, average build | emissive window | monsoon storm | 1.53 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0159 | adult woman, average build | emissive window | after rain | 1.53 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0160 | adult woman, average build | emissive window | sea fog | 1.53 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0161 | tall man, athletic | sodium streetlight | clear | 1.82 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0162 | tall man, athletic | sodium streetlight | humid haze | 1.82 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0163 | tall man, athletic | sodium streetlight | drizzle | 1.82 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0164 | tall man, athletic | sodium streetlight | steady rain | 1.82 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0165 | tall man, athletic | sodium streetlight | heavy rain | 1.82 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0166 | tall man, athletic | sodium streetlight | monsoon storm | 1.82 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0167 | tall man, athletic | sodium streetlight | after rain | 1.82 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0168 | tall man, athletic | sodium streetlight | sea fog | 1.82 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0169 | tall man, athletic | LED streetlight | clear | 1.82 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0170 | tall man, athletic | LED streetlight | humid haze | 1.82 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0171 | tall man, athletic | LED streetlight | drizzle | 1.82 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0172 | tall man, athletic | LED streetlight | steady rain | 1.82 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0173 | tall man, athletic | LED streetlight | heavy rain | 1.82 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0174 | tall man, athletic | LED streetlight | monsoon storm | 1.82 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0175 | tall man, athletic | LED streetlight | after rain | 1.82 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0176 | tall man, athletic | LED streetlight | sea fog | 1.82 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0177 | tall man, athletic | tube light | clear | 1.82 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0178 | tall man, athletic | tube light | humid haze | 1.82 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0179 | tall man, athletic | tube light | drizzle | 1.82 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0180 | tall man, athletic | tube light | steady rain | 1.82 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0181 | tall man, athletic | tube light | heavy rain | 1.82 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0182 | tall man, athletic | tube light | monsoon storm | 1.82 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0183 | tall man, athletic | tube light | after rain | 1.82 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0184 | tall man, athletic | tube light | sea fog | 1.82 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0185 | tall man, athletic | neon sign | clear | 1.82 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0186 | tall man, athletic | neon sign | humid haze | 1.82 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0187 | tall man, athletic | neon sign | drizzle | 1.82 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0188 | tall man, athletic | neon sign | steady rain | 1.82 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0189 | tall man, athletic | neon sign | heavy rain | 1.82 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0190 | tall man, athletic | neon sign | monsoon storm | 1.82 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0191 | tall man, athletic | neon sign | after rain | 1.82 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0192 | tall man, athletic | neon sign | sea fog | 1.82 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0193 | tall man, athletic | car headlight | clear | 1.82 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0194 | tall man, athletic | car headlight | humid haze | 1.82 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0195 | tall man, athletic | car headlight | drizzle | 1.82 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0196 | tall man, athletic | car headlight | steady rain | 1.82 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0197 | tall man, athletic | car headlight | heavy rain | 1.82 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0198 | tall man, athletic | car headlight | monsoon storm | 1.82 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0199 | tall man, athletic | car headlight | after rain | 1.82 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0200 | tall man, athletic | car headlight | sea fog | 1.82 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0201 | tall man, athletic | flashlight | clear | 1.82 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0202 | tall man, athletic | flashlight | humid haze | 1.82 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0203 | tall man, athletic | flashlight | drizzle | 1.82 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0204 | tall man, athletic | flashlight | steady rain | 1.82 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0205 | tall man, athletic | flashlight | heavy rain | 1.82 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0206 | tall man, athletic | flashlight | monsoon storm | 1.82 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0207 | tall man, athletic | flashlight | after rain | 1.82 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0208 | tall man, athletic | flashlight | sea fog | 1.82 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0209 | tall man, athletic | fire barrel | clear | 1.82 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0210 | tall man, athletic | fire barrel | humid haze | 1.82 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0211 | tall man, athletic | fire barrel | drizzle | 1.82 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0212 | tall man, athletic | fire barrel | steady rain | 1.82 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0213 | tall man, athletic | fire barrel | heavy rain | 1.82 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0214 | tall man, athletic | fire barrel | monsoon storm | 1.82 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0215 | tall man, athletic | fire barrel | after rain | 1.82 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0216 | tall man, athletic | fire barrel | sea fog | 1.82 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0217 | tall man, athletic | lightning | clear | 1.82 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0218 | tall man, athletic | lightning | humid haze | 1.82 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0219 | tall man, athletic | lightning | drizzle | 1.82 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0220 | tall man, athletic | lightning | steady rain | 1.82 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0221 | tall man, athletic | lightning | heavy rain | 1.82 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0222 | tall man, athletic | lightning | monsoon storm | 1.82 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0223 | tall man, athletic | lightning | after rain | 1.82 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0224 | tall man, athletic | lightning | sea fog | 1.82 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0225 | tall man, athletic | moonlight | clear | 1.82 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0226 | tall man, athletic | moonlight | humid haze | 1.82 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0227 | tall man, athletic | moonlight | drizzle | 1.82 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0228 | tall man, athletic | moonlight | steady rain | 1.82 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0229 | tall man, athletic | moonlight | heavy rain | 1.82 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0230 | tall man, athletic | moonlight | monsoon storm | 1.82 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0231 | tall man, athletic | moonlight | after rain | 1.82 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0232 | tall man, athletic | moonlight | sea fog | 1.82 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0233 | tall man, athletic | emissive window | clear | 1.82 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0234 | tall man, athletic | emissive window | humid haze | 1.82 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0235 | tall man, athletic | emissive window | drizzle | 1.82 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0236 | tall man, athletic | emissive window | steady rain | 1.82 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0237 | tall man, athletic | emissive window | heavy rain | 1.82 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0238 | tall man, athletic | emissive window | monsoon storm | 1.82 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0239 | tall man, athletic | emissive window | after rain | 1.82 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0240 | tall man, athletic | emissive window | sea fog | 1.82 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0241 | short woman, slim | sodium streetlight | clear | 1.48 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0242 | short woman, slim | sodium streetlight | humid haze | 1.48 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0243 | short woman, slim | sodium streetlight | drizzle | 1.48 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0244 | short woman, slim | sodium streetlight | steady rain | 1.48 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0245 | short woman, slim | sodium streetlight | heavy rain | 1.48 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0246 | short woman, slim | sodium streetlight | monsoon storm | 1.48 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0247 | short woman, slim | sodium streetlight | after rain | 1.48 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0248 | short woman, slim | sodium streetlight | sea fog | 1.48 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0249 | short woman, slim | LED streetlight | clear | 1.48 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0250 | short woman, slim | LED streetlight | humid haze | 1.48 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0251 | short woman, slim | LED streetlight | drizzle | 1.48 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0252 | short woman, slim | LED streetlight | steady rain | 1.48 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0253 | short woman, slim | LED streetlight | heavy rain | 1.48 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0254 | short woman, slim | LED streetlight | monsoon storm | 1.48 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0255 | short woman, slim | LED streetlight | after rain | 1.48 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0256 | short woman, slim | LED streetlight | sea fog | 1.48 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0257 | short woman, slim | tube light | clear | 1.48 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0258 | short woman, slim | tube light | humid haze | 1.48 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0259 | short woman, slim | tube light | drizzle | 1.48 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0260 | short woman, slim | tube light | steady rain | 1.48 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0261 | short woman, slim | tube light | heavy rain | 1.48 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0262 | short woman, slim | tube light | monsoon storm | 1.48 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0263 | short woman, slim | tube light | after rain | 1.48 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0264 | short woman, slim | tube light | sea fog | 1.48 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0265 | short woman, slim | neon sign | clear | 1.48 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0266 | short woman, slim | neon sign | humid haze | 1.48 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0267 | short woman, slim | neon sign | drizzle | 1.48 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0268 | short woman, slim | neon sign | steady rain | 1.48 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0269 | short woman, slim | neon sign | heavy rain | 1.48 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0270 | short woman, slim | neon sign | monsoon storm | 1.48 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0271 | short woman, slim | neon sign | after rain | 1.48 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0272 | short woman, slim | neon sign | sea fog | 1.48 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0273 | short woman, slim | car headlight | clear | 1.48 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0274 | short woman, slim | car headlight | humid haze | 1.48 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0275 | short woman, slim | car headlight | drizzle | 1.48 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0276 | short woman, slim | car headlight | steady rain | 1.48 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0277 | short woman, slim | car headlight | heavy rain | 1.48 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0278 | short woman, slim | car headlight | monsoon storm | 1.48 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0279 | short woman, slim | car headlight | after rain | 1.48 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0280 | short woman, slim | car headlight | sea fog | 1.48 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0281 | short woman, slim | flashlight | clear | 1.48 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0282 | short woman, slim | flashlight | humid haze | 1.48 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0283 | short woman, slim | flashlight | drizzle | 1.48 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0284 | short woman, slim | flashlight | steady rain | 1.48 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0285 | short woman, slim | flashlight | heavy rain | 1.48 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0286 | short woman, slim | flashlight | monsoon storm | 1.48 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0287 | short woman, slim | flashlight | after rain | 1.48 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0288 | short woman, slim | flashlight | sea fog | 1.48 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0289 | short woman, slim | fire barrel | clear | 1.48 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0290 | short woman, slim | fire barrel | humid haze | 1.48 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0291 | short woman, slim | fire barrel | drizzle | 1.48 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0292 | short woman, slim | fire barrel | steady rain | 1.48 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0293 | short woman, slim | fire barrel | heavy rain | 1.48 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0294 | short woman, slim | fire barrel | monsoon storm | 1.48 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0295 | short woman, slim | fire barrel | after rain | 1.48 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0296 | short woman, slim | fire barrel | sea fog | 1.48 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0297 | short woman, slim | lightning | clear | 1.48 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0298 | short woman, slim | lightning | humid haze | 1.48 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0299 | short woman, slim | lightning | drizzle | 1.48 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0300 | short woman, slim | lightning | steady rain | 1.48 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0301 | short woman, slim | lightning | heavy rain | 1.48 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0302 | short woman, slim | lightning | monsoon storm | 1.48 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0303 | short woman, slim | lightning | after rain | 1.48 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0304 | short woman, slim | lightning | sea fog | 1.48 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0305 | short woman, slim | moonlight | clear | 1.48 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0306 | short woman, slim | moonlight | humid haze | 1.48 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0307 | short woman, slim | moonlight | drizzle | 1.48 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0308 | short woman, slim | moonlight | steady rain | 1.48 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0309 | short woman, slim | moonlight | heavy rain | 1.48 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0310 | short woman, slim | moonlight | monsoon storm | 1.48 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0311 | short woman, slim | moonlight | after rain | 1.48 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0312 | short woman, slim | moonlight | sea fog | 1.48 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0313 | short woman, slim | emissive window | clear | 1.48 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0314 | short woman, slim | emissive window | humid haze | 1.48 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0315 | short woman, slim | emissive window | drizzle | 1.48 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0316 | short woman, slim | emissive window | steady rain | 1.48 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0317 | short woman, slim | emissive window | heavy rain | 1.48 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0318 | short woman, slim | emissive window | monsoon storm | 1.48 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0319 | short woman, slim | emissive window | after rain | 1.48 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0320 | short woman, slim | emissive window | sea fog | 1.48 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0321 | heavy man | sodium streetlight | clear | 1.7 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0322 | heavy man | sodium streetlight | humid haze | 1.7 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0323 | heavy man | sodium streetlight | drizzle | 1.7 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0324 | heavy man | sodium streetlight | steady rain | 1.7 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0325 | heavy man | sodium streetlight | heavy rain | 1.7 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0326 | heavy man | sodium streetlight | monsoon storm | 1.7 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0327 | heavy man | sodium streetlight | after rain | 1.7 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0328 | heavy man | sodium streetlight | sea fog | 1.7 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0329 | heavy man | LED streetlight | clear | 1.7 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0330 | heavy man | LED streetlight | humid haze | 1.7 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0331 | heavy man | LED streetlight | drizzle | 1.7 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0332 | heavy man | LED streetlight | steady rain | 1.7 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0333 | heavy man | LED streetlight | heavy rain | 1.7 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0334 | heavy man | LED streetlight | monsoon storm | 1.7 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0335 | heavy man | LED streetlight | after rain | 1.7 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0336 | heavy man | LED streetlight | sea fog | 1.7 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0337 | heavy man | tube light | clear | 1.7 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0338 | heavy man | tube light | humid haze | 1.7 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0339 | heavy man | tube light | drizzle | 1.7 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0340 | heavy man | tube light | steady rain | 1.7 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0341 | heavy man | tube light | heavy rain | 1.7 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0342 | heavy man | tube light | monsoon storm | 1.7 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0343 | heavy man | tube light | after rain | 1.7 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0344 | heavy man | tube light | sea fog | 1.7 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0345 | heavy man | neon sign | clear | 1.7 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0346 | heavy man | neon sign | humid haze | 1.7 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0347 | heavy man | neon sign | drizzle | 1.7 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0348 | heavy man | neon sign | steady rain | 1.7 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0349 | heavy man | neon sign | heavy rain | 1.7 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0350 | heavy man | neon sign | monsoon storm | 1.7 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0351 | heavy man | neon sign | after rain | 1.7 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0352 | heavy man | neon sign | sea fog | 1.7 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0353 | heavy man | car headlight | clear | 1.7 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0354 | heavy man | car headlight | humid haze | 1.7 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0355 | heavy man | car headlight | drizzle | 1.7 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0356 | heavy man | car headlight | steady rain | 1.7 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0357 | heavy man | car headlight | heavy rain | 1.7 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0358 | heavy man | car headlight | monsoon storm | 1.7 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0359 | heavy man | car headlight | after rain | 1.7 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0360 | heavy man | car headlight | sea fog | 1.7 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0361 | heavy man | flashlight | clear | 1.7 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0362 | heavy man | flashlight | humid haze | 1.7 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0363 | heavy man | flashlight | drizzle | 1.7 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0364 | heavy man | flashlight | steady rain | 1.7 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0365 | heavy man | flashlight | heavy rain | 1.7 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0366 | heavy man | flashlight | monsoon storm | 1.7 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0367 | heavy man | flashlight | after rain | 1.7 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0368 | heavy man | flashlight | sea fog | 1.7 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0369 | heavy man | fire barrel | clear | 1.7 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0370 | heavy man | fire barrel | humid haze | 1.7 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0371 | heavy man | fire barrel | drizzle | 1.7 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0372 | heavy man | fire barrel | steady rain | 1.7 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0373 | heavy man | fire barrel | heavy rain | 1.7 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0374 | heavy man | fire barrel | monsoon storm | 1.7 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0375 | heavy man | fire barrel | after rain | 1.7 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0376 | heavy man | fire barrel | sea fog | 1.7 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0377 | heavy man | lightning | clear | 1.7 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0378 | heavy man | lightning | humid haze | 1.7 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0379 | heavy man | lightning | drizzle | 1.7 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0380 | heavy man | lightning | steady rain | 1.7 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0381 | heavy man | lightning | heavy rain | 1.7 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0382 | heavy man | lightning | monsoon storm | 1.7 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0383 | heavy man | lightning | after rain | 1.7 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0384 | heavy man | lightning | sea fog | 1.7 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0385 | heavy man | moonlight | clear | 1.7 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0386 | heavy man | moonlight | humid haze | 1.7 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0387 | heavy man | moonlight | drizzle | 1.7 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0388 | heavy man | moonlight | steady rain | 1.7 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0389 | heavy man | moonlight | heavy rain | 1.7 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0390 | heavy man | moonlight | monsoon storm | 1.7 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0391 | heavy man | moonlight | after rain | 1.7 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0392 | heavy man | moonlight | sea fog | 1.7 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0393 | heavy man | emissive window | clear | 1.7 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0394 | heavy man | emissive window | humid haze | 1.7 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0395 | heavy man | emissive window | drizzle | 1.7 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0396 | heavy man | emissive window | steady rain | 1.7 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0397 | heavy man | emissive window | heavy rain | 1.7 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0398 | heavy man | emissive window | monsoon storm | 1.7 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0399 | heavy man | emissive window | after rain | 1.7 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0400 | heavy man | emissive window | sea fog | 1.7 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0401 | older woman | sodium streetlight | clear | 1.5 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0402 | older woman | sodium streetlight | humid haze | 1.5 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0403 | older woman | sodium streetlight | drizzle | 1.5 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0404 | older woman | sodium streetlight | steady rain | 1.5 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0405 | older woman | sodium streetlight | heavy rain | 1.5 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0406 | older woman | sodium streetlight | monsoon storm | 1.5 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0407 | older woman | sodium streetlight | after rain | 1.5 m | wet clothes + hair | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0408 | older woman | sodium streetlight | sea fog | 1.5 m | dry/damp | #FF8B14 | silhouette readable | human realism check |
| RB001-CLW-0409 | older woman | LED streetlight | clear | 1.5 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0410 | older woman | LED streetlight | humid haze | 1.5 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0411 | older woman | LED streetlight | drizzle | 1.5 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0412 | older woman | LED streetlight | steady rain | 1.5 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0413 | older woman | LED streetlight | heavy rain | 1.5 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0414 | older woman | LED streetlight | monsoon storm | 1.5 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0415 | older woman | LED streetlight | after rain | 1.5 m | wet clothes + hair | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0416 | older woman | LED streetlight | sea fog | 1.5 m | dry/damp | #FFD9BB | silhouette readable | human realism check |
| RB001-CLW-0417 | older woman | tube light | clear | 1.5 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0418 | older woman | tube light | humid haze | 1.5 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0419 | older woman | tube light | drizzle | 1.5 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0420 | older woman | tube light | steady rain | 1.5 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0421 | older woman | tube light | heavy rain | 1.5 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0422 | older woman | tube light | monsoon storm | 1.5 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0423 | older woman | tube light | after rain | 1.5 m | wet clothes + hair | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0424 | older woman | tube light | sea fog | 1.5 m | dry/damp | #FFFEFA | silhouette readable | human realism check |
| RB001-CLW-0425 | older woman | neon sign | clear | 1.5 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0426 | older woman | neon sign | humid haze | 1.5 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0427 | older woman | neon sign | drizzle | 1.5 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0428 | older woman | neon sign | steady rain | 1.5 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0429 | older woman | neon sign | heavy rain | 1.5 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0430 | older woman | neon sign | monsoon storm | 1.5 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0431 | older woman | neon sign | after rain | 1.5 m | wet clothes + hair | varies | silhouette readable | human realism check |
| RB001-CLW-0432 | older woman | neon sign | sea fog | 1.5 m | dry/damp | varies | silhouette readable | human realism check |
| RB001-CLW-0433 | older woman | car headlight | clear | 1.5 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0434 | older woman | car headlight | humid haze | 1.5 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0435 | older woman | car headlight | drizzle | 1.5 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0436 | older woman | car headlight | steady rain | 1.5 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0437 | older woman | car headlight | heavy rain | 1.5 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0438 | older woman | car headlight | monsoon storm | 1.5 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0439 | older woman | car headlight | after rain | 1.5 m | wet clothes + hair | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0440 | older woman | car headlight | sea fog | 1.5 m | dry/damp | #FFD5B3 | silhouette readable | human realism check |
| RB001-CLW-0441 | older woman | flashlight | clear | 1.5 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0442 | older woman | flashlight | humid haze | 1.5 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0443 | older woman | flashlight | drizzle | 1.5 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0444 | older woman | flashlight | steady rain | 1.5 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0445 | older woman | flashlight | heavy rain | 1.5 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0446 | older woman | flashlight | monsoon storm | 1.5 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0447 | older woman | flashlight | after rain | 1.5 m | wet clothes + hair | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0448 | older woman | flashlight | sea fog | 1.5 m | dry/damp | #FFEDDE | silhouette readable | human realism check |
| RB001-CLW-0449 | older woman | fire barrel | clear | 1.5 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0450 | older woman | fire barrel | humid haze | 1.5 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0451 | older woman | fire barrel | drizzle | 1.5 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0452 | older woman | fire barrel | steady rain | 1.5 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0453 | older woman | fire barrel | heavy rain | 1.5 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0454 | older woman | fire barrel | monsoon storm | 1.5 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0455 | older woman | fire barrel | after rain | 1.5 m | wet clothes + hair | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0456 | older woman | fire barrel | sea fog | 1.5 m | dry/damp | #FF8100 | silhouette readable | human realism check |
| RB001-CLW-0457 | older woman | lightning | clear | 1.5 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0458 | older woman | lightning | humid haze | 1.5 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0459 | older woman | lightning | drizzle | 1.5 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0460 | older woman | lightning | steady rain | 1.5 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0461 | older woman | lightning | heavy rain | 1.5 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0462 | older woman | lightning | monsoon storm | 1.5 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0463 | older woman | lightning | after rain | 1.5 m | wet clothes + hair | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0464 | older woman | lightning | sea fog | 1.5 m | dry/damp | #E5EAFF | silhouette readable | human realism check |
| RB001-CLW-0465 | older woman | moonlight | clear | 1.5 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0466 | older woman | moonlight | humid haze | 1.5 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0467 | older woman | moonlight | drizzle | 1.5 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0468 | older woman | moonlight | steady rain | 1.5 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0469 | older woman | moonlight | heavy rain | 1.5 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0470 | older woman | moonlight | monsoon storm | 1.5 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0471 | older woman | moonlight | after rain | 1.5 m | wet clothes + hair | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0472 | older woman | moonlight | sea fog | 1.5 m | dry/damp | #FFD0AA | silhouette readable | human realism check |
| RB001-CLW-0473 | older woman | emissive window | clear | 1.5 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0474 | older woman | emissive window | humid haze | 1.5 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0475 | older woman | emissive window | drizzle | 1.5 m | dry/damp | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0476 | older woman | emissive window | steady rain | 1.5 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0477 | older woman | emissive window | heavy rain | 1.5 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0478 | older woman | emissive window | monsoon storm | 1.5 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0479 | older woman | emissive window | after rain | 1.5 m | wet clothes + hair | #FFB16D | silhouette readable | human realism check |
| RB001-CLW-0480 | older woman | emissive window | sea fog | 1.5 m | dry/damp | #FFB16D | silhouette readable | human realism check |

## A7. Device test cases

One hands-on test per reference phone class per district.

#### RB001-DEV-0001 — Docks on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0002 — Chawl Lanes on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0003 — Old City on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0004 — Fort on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0005 — Glass Towers on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0006 — Fish Market on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0007 — Rail Yard on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0008 — Sea Face on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0009 — Tunnels on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0010 — Hills on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0011 — Docks on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0012 — Chawl Lanes on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0013 — Old City on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0014 — Fort on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0015 — Glass Towers on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0016 — Fish Market on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0017 — Rail Yard on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0018 — Sea Face on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0019 — Tunnels on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0020 — Hills on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Build on tier 'low', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0021 — Docks on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0022 — Chawl Lanes on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0023 — Old City on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0024 — Fort on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0025 — Glass Towers on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0026 — Fish Market on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0027 — Rail Yard on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0028 — Sea Face on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0029 — Tunnels on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0030 — Hills on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0031 — Docks on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0032 — Chawl Lanes on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0033 — Old City on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0034 — Fort on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0035 — Glass Towers on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0036 — Fish Market on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0037 — Rail Yard on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0038 — Sea Face on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0039 — Tunnels on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0040 — Hills on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Build on tier 'medium', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0041 — Docks on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Build on tier 'high', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0042 — Chawl Lanes on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Build on tier 'high', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0043 — Old City on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Build on tier 'high', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0044 — Fort on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Build on tier 'high', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0045 — Glass Towers on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Build on tier 'high', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0046 — Fish Market on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Build on tier 'high', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0047 — Rail Yard on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Build on tier 'high', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0048 — Sea Face on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Build on tier 'high', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0049 — Tunnels on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Build on tier 'high', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0050 — Hills on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Build on tier 'high', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0051 — Docks on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0052 — Chawl Lanes on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0053 — Old City on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0054 — Fort on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0055 — Glass Towers on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0056 — Fish Market on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0057 — Rail Yard on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0058 — Sea Face on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0059 — Tunnels on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0060 — Hills on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0061 — Docks on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0062 — Chawl Lanes on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0063 — Old City on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0064 — Fort on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0065 — Glass Towers on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0066 — Fish Market on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0067 — Rail Yard on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0068 — Sea Face on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0069 — Tunnels on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.

#### RB001-DEV-0070 — Hills on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Build on tier 'ultra', heavy rain, 01:30, two players and bots.
- **Steps:**
  1. Walk the main street end to end
  2. Fight behind cover for 60 s
  3. Throw a smoke and a frag
  4. Look at the brightest light and the darkest corner
  5. Record fps, temperature and a screenshot
- **Expected:** The five realism signals hold (1.1); fps ≥ tier target; the scene reads wet, orange, dangerous and alive.


## A8. How this chapter applies to each DRIFT story

| Story | Title | What this chapter requires |
|---|---|---|
| DR-001 | The incoming call and the window | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-002 | First-launch bootstrap: guest session, device profile, language, intro progress | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-003 | Run, the reveal and ENTER THE NIGHT | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-004 | Enter the Night: the door, the table, the mirror, the wall and the jacket | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-005 | Age, consent and street-name records with live checks | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-006 | Character record: appearance storage, selfie privacy and moderation | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-007 | The lane and the garage: learning to move and fight inside the story | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-008 | Tutorial progress, rewards and Meera's state on the server | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-009 | Meera, Container 3-17, the blackout and the last boat | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-010 | The hideout, the first life and the first live job | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-011 | Choosing a World: recommended, friends, new | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-012 | The Kalapur Times nightly recap and the 8 PM wake-up | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-013 | The crew HQ: a real place we upgrade and defend | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-014 | Crew offers and the trial job | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-015 | Tonight's plan and the role call | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-016 | The crew's first big night: the multi-stage heist match | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-017 | Heat, the wanted board and bounties | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-018 | Crew bank, loot payout and HQ upgrades | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-019 | Fight clubs and street races | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-020 | Lives: ranks and missions per life | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-021 | Siege of the Fort, every week | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-022 | The Drift night: the cataclysm set piece | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-023 | The final accusation: seeded truth, time-locks, escalating hints | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-024 | World history: hall of fame, statues, street names | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-025 | Climbing and ropes | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-026 | Crossing state: routes, camps, convoys, guides | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-027 | Survival: cold, oxygen, injuries, weather and avalanches | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-028 | Arrival in Al Sahra: desert, sandstorms, highways and the land rush on the ground | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-029 | The land rush: claims, holding and limits | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-030 | What carries over, and caravans between islands | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-031 | Two islands, one World: travel, the mountain forts and streaming regions | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-032 | Elections and bounded powers | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-033 | Kalapur after the Drift: changed districts and legends | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-034 | "While you were gone" and the guided Crossing | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-035 | Catch-up XP, newcomer protection and re-gear | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-036 | Mentorship | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-037 | Lava, gas and eruptions: the Ashfall Rift | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-038 | Truces and difficulty that scales | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-039 | Syndicate squads with real tactics | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-040 | Port Verona: boats, canals and masked-ball infiltration | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-041 | Family reputation and the hidden faction choice | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-042 | New clue types: art, music, family trees, tides | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-043 | Tides, diving and fights in water: the Drowned Shelf | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-044 | Cross-World arenas: registry, slots and results | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-045 | Shinrai, the vertical city: grapple, wall-run and zip-lines | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-046 | The Final Night | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-047 | The World's choice: the ending vote and outcome | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-048 | Legend Worlds and the new Chain carry-over | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-049 | The night clock on screen: sky, phases, the bell and the night report | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-050 | Phase engine, midnight events and the night report | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-051 | The contracts board and the Last Run | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-052 | The siege match: up to 100 players, engineering and fair spawns | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-053 | War board: declaration, score, treaties, fatigue | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-054 | Mercenaries and alliances | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-055 | The heist match: scouting nights, approaches, twists and the getaway | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-056 | Heist generator and solvability checker | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-057 | Hacking mini-games and the hacker life | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-058 | Police life: academy, patrol, arrest and crime scenes | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-059 | Evidence, warrants and case files | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-060 | The courtroom: trial flow, jury, verdict, appeal | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-061 | The prison: life inside | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-062 | Sentences, fines, bail and the redemption path | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-063 | Prison escapes and the manhunt | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-064 | Living as an Insider, and catching one | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-065 | Handlers, information items, traces and marked plans | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-066 | The accusation vote and the traitor mark | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-067 | The Night of Ten Thousand Lamps | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-068 | Event calendar, district states and rebuild rights | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-069 | The Grand Run, the Blackout, the Flood and the Purge | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-070 | Owning a property: fortify it, run it, defend it in a raid | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-071 | Business service: staff, upkeep, laundering, audits | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-072 | Economy monitor: caps, sinks, bankruptcy, market events | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-073 | The newspaper: investigate, write, publish | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-074 | Tip feed, rumours and the fame score | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-075 | Pirate radio and triangulation | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-076 | The shared safehouse and duo missions | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-077 | Partner status, two-key vault and shared Memory Book | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-078 | Partner safety: clean endings, blocks, controlling behaviour | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-079 | Syndicate life: codenames, cells and the operation planner | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-080 | Ranks, cells, influence map and the Board | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-081 | Villain bosses from real players | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-082 | Vanagiri: a new biome, rafting the gorge and new lives | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-083 | Chain types and the Drift vote | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-084 | Chain carry-over and the seeded cipher language | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-085 | League ruleset matches and referee tools | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-086 | Ladders, ratings and qualifiers | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-087 | Heist Race and Mystery Race | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-088 | The Last Job | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-089 | Houses, dossiers and apprentices | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |
| DR-090 | Iron Worlds and retired legends as mentors | Meets the 'done' definition (1.9) for every visual, audio and motion feature it adds |

