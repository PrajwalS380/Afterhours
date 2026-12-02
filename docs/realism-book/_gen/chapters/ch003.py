from common import standard
from dims import kelvin_rgb, wet_rough

NUM, SLUG, TITLE = 3, "measuring-realism", "Measuring realism: look tests, blind tests, screenshot comparisons"

CORE = r"""
## 3.1 Why we measure
"More realistic" is an opinion until it is measured. We measure realism with four instruments, from cheapest to most
expensive, and every realism change must improve at least one score without lowering another.

## 3.2 Instrument 1 — Automated screenshot tests (every PR that touches visuals)
- Tool: `tests/tools/screenshot.tscn` (built) extended into a **look-test harness**: fixed cameras ("shots") at the
  north-star scene and each district's hero spot, at fixed city times and weathers, on the four tiers.
- Run headless with Mesa software Vulkan in CI (`VK_ICD_FILENAMES=.../lvp_icd.json`).
- Each shot is compared to its **approved golden image** using:
  - **SSIM** (structural similarity) ≥ 0.92 unless the PR intends a visual change;
  - **luminance histogram distance** ≤ 0.08 (catches lighting regressions);
  - **mean colour temperature** of the frame within ±250 K of the golden (catches white-balance drift).
- Intentional changes update the golden with a note: what changed and why (the PR description).

## 3.3 Instrument 2 — Physical plausibility checks (every PR)
Automatic checks on scene data, not pixels:
| Check | Rule | Source chapter |
|---|---|---|
| Albedo range | Linear albedo 0.02–0.85 (no pure black or white surfaces) except emissive | Ch 21 |
| Roughness sanity | Metals ≤ 0.6 unless rusted; puddles ≤ 0.05 | Ch 21, 25 |
| Light intensity | Each light's lumen/lux within ±30% of its reference in `dims.py` | Ch 11 |
| Colour temperature | Light kelvin within ±150 K of its type | Ch 11 |
| Scale | Doors 2.0–2.2 m, steps 0.15–0.19 m, character heights within body-type ranges | Ch 8 |
| Texel density | 5.12 px/cm (512 px per metre) ±25% at high tier for walkable surfaces | Ch 10 |
| Wet response | Every surface material has a wet variant parameter | Ch 25 |
| Sound | Every physics material maps to a footstep/impact sound set | Ch 90 |

## 3.4 Instrument 3 — Side-by-side look tests (each milestone R1–R7)
- A fixed **shot list** of 24 frames: 10 districts at 01:30 heavy rain, 6 character close-ups, 4 combat moments, 4 vehicle shots.
- Each frame is scored by the Lead (and later testers) against the reference descriptions on six criteria, 0–10:
  light, materials, density, humans, motion (for video clips), sound (for clips).
- **Target per milestone:** R3 average ≥ 7 for world shots; R4 ≥ 7 for humans; R7 ≥ 8 overall.
- Comparisons against BGMI are done **by description and by the players' own memory** in tests with friends; we never
  copy or ship BGMI assets or screenshots.

## 3.5 Instrument 4 — Blind tests with players (from the friends playtest onward)
- Players see short clips (8–12 s) of two versions in random order and pick "which looks more real" and "which feels
  better to shoot".
- Minimum 20 testers per comparison; a change is accepted if ≥ 60% pick it (or if neutral but cheaper).
- Testers are 18+, consent to the test, and clips contain no personal data.

## 3.6 Performance is part of realism
Every look test records fps, frame-time p95, GPU time and device temperature after 10 minutes. A realism gain that
breaks the tier budget (Ch 5) is rejected or moved to a higher tier with an automatic fallback.

## 3.7 The realism scorecard (kept in `docs/realism-book/scorecard.md` once R0 starts)
| Signal | Metric | Today | R3 | R7 |
|---|---|---|---|---|
| Light | Look score | 4 | 7 | 9 |
| Materials | Look score | 3 | 7 | 8 |
| Density | Look score + props/100 m² | 2 | 7 | 8 |
| Humans | Look score | 2 | 4 | 7 |
| Gunplay | Blind-test preference vs old | — | — | ≥ 70% |
| Sound | Blind-test preference vs old | — | — | ≥ 70% |
| Performance | % of shots inside tier budget | — | 100% | 100% |

## 3.8 Regressions
A screenshot test failure blocks merge unless the PR says the change is intended. A performance regression > 10% on any
tier blocks merge. A plausibility check failure blocks merge.

## 3.9 Agent B's part
Agent B's simulation changes (crowds, traffic, events) are measured by **density metrics** (people and cars visible per
shot, events per hour) and by server cost; B reads 3.6 for the budget rules.
"""


def appendices(ctx):
    def tdw(t, d, w):
        return ("SSIM ≥ 0.92", "hist ≤ 0.08", "±250 K", f"fps ≥ {t['fps']}", f"golden/{t['name']}/{d['name']}/{w['name']}")
    def twt(c, w, t):
        return ("shot set A", f"{c['sky_k']} K ±250", f"{t['ms']} ms p95", "look score ≥ 7 (R3)")
    def slw(s, l, w):
        return (f"albedo {s['albedo']} in 0.02–0.85", f"rough {wet_rough(s['rough'], s['porosity'], w['wet'], w['puddle'])}",
                f"{l['kelvin']} K ±150", "plausibility pass required")
    def dtt(d, c, t):
        return (f"{d['props_per_100m2']} props/100 m²", f"{int(t['crowd'] * d['people'] * c['crowd'])} people",
                f"{int(t['cars'] * c['traffic'])} cars", "density metric")
    def swt(s, w, t):
        return ("wet variant present", "sound set present", f"texel 512 px/m ±25% ({t['name']})", "plausibility")
    def ltd(l, c, d):
        return (f"lumen {l['lumen']} ±30%", f"{l['kelvin']} K ±150", "light check", d["name"])
    def wst(a, s, t):
        return ("blind test clip", "impact readable", s["sound"], "≥ 60% preference")
    def clw(c, l, w):
        return ("close-up shot", "look score humans", kelvin_rgb(l["kelvin"]), "height in range")
    def device_case(dv, d):
        return (f"Look-test capture: {d['name']} on {dv['name']}", "Release build; 10-minute warm-up; 01:30 heavy rain.",
                ["Run the shot list for this district", "Record fps, p95, GPU ms and temperature",
                 "Score the six criteria 0–10", "Attach screenshots to the milestone report"],
                "All shots inside the tier budget; scores recorded in the scorecard.")
    def story(sid, title):
        return "Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks"
    return standard(ctx, dict(
        tdw=(["SSIM", "Histogram", "White balance", "FPS", "Golden"], tdw),
        twt=(["Shots", "Sky K", "Frame time", "Score target"], twt),
        slw=(["Albedo check", "Roughness", "Kelvin check", "Gate"], slw),
        dtt=(["Props", "People", "Cars", "Metric"], dtt),
        swt=(["Wet", "Sound", "Texel", "Gate"], swt),
        ltd=(["Lumen", "Kelvin", "Check", "Where"], ltd),
        wst=(["Test", "Readability", "Sound", "Accept"], wst),
        clw=(["Shot", "Score", "Tint", "Scale"], clw),
        device_case=device_case, story=story))
