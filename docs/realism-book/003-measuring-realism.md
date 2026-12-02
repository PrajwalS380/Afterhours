# Chapter 3 — Measuring realism: look tests, blind tests, screenshot comparisons

> Part of the AFTERHOURS Realism Book (`docs/realism-book/README.md`). Hand-written core first; the
> appendices after it are **generated** by `_gen/build.py` from this chapter's rules and `_gen/dims.py`,
> and serve as the QA scenario catalogue. Edit the rules, not the generated tables.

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

---

# Generated appendices (QA scenario catalogue)

## A1. Tier × district × weather

Every device tier in every district in every weather state.

| Test ID | Tier | District | Weather | SSIM | Histogram | White balance | FPS | Golden |
|---|---|---|---|---|---|---|---|---|
| RB003-TDW-0001 | low | Docks | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Docks/clear |
| RB003-TDW-0002 | low | Docks | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Docks/humid haze |
| RB003-TDW-0003 | low | Docks | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Docks/drizzle |
| RB003-TDW-0004 | low | Docks | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Docks/steady rain |
| RB003-TDW-0005 | low | Docks | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Docks/heavy rain |
| RB003-TDW-0006 | low | Docks | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Docks/monsoon storm |
| RB003-TDW-0007 | low | Docks | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Docks/after rain |
| RB003-TDW-0008 | low | Docks | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Docks/sea fog |
| RB003-TDW-0009 | low | Chawl Lanes | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Chawl Lanes/clear |
| RB003-TDW-0010 | low | Chawl Lanes | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Chawl Lanes/humid haze |
| RB003-TDW-0011 | low | Chawl Lanes | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Chawl Lanes/drizzle |
| RB003-TDW-0012 | low | Chawl Lanes | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Chawl Lanes/steady rain |
| RB003-TDW-0013 | low | Chawl Lanes | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Chawl Lanes/heavy rain |
| RB003-TDW-0014 | low | Chawl Lanes | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Chawl Lanes/monsoon storm |
| RB003-TDW-0015 | low | Chawl Lanes | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Chawl Lanes/after rain |
| RB003-TDW-0016 | low | Chawl Lanes | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Chawl Lanes/sea fog |
| RB003-TDW-0017 | low | Old City | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Old City/clear |
| RB003-TDW-0018 | low | Old City | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Old City/humid haze |
| RB003-TDW-0019 | low | Old City | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Old City/drizzle |
| RB003-TDW-0020 | low | Old City | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Old City/steady rain |
| RB003-TDW-0021 | low | Old City | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Old City/heavy rain |
| RB003-TDW-0022 | low | Old City | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Old City/monsoon storm |
| RB003-TDW-0023 | low | Old City | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Old City/after rain |
| RB003-TDW-0024 | low | Old City | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Old City/sea fog |
| RB003-TDW-0025 | low | Fort | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fort/clear |
| RB003-TDW-0026 | low | Fort | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fort/humid haze |
| RB003-TDW-0027 | low | Fort | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fort/drizzle |
| RB003-TDW-0028 | low | Fort | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fort/steady rain |
| RB003-TDW-0029 | low | Fort | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fort/heavy rain |
| RB003-TDW-0030 | low | Fort | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fort/monsoon storm |
| RB003-TDW-0031 | low | Fort | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fort/after rain |
| RB003-TDW-0032 | low | Fort | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fort/sea fog |
| RB003-TDW-0033 | low | Glass Towers | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Glass Towers/clear |
| RB003-TDW-0034 | low | Glass Towers | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Glass Towers/humid haze |
| RB003-TDW-0035 | low | Glass Towers | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Glass Towers/drizzle |
| RB003-TDW-0036 | low | Glass Towers | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Glass Towers/steady rain |
| RB003-TDW-0037 | low | Glass Towers | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Glass Towers/heavy rain |
| RB003-TDW-0038 | low | Glass Towers | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Glass Towers/monsoon storm |
| RB003-TDW-0039 | low | Glass Towers | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Glass Towers/after rain |
| RB003-TDW-0040 | low | Glass Towers | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Glass Towers/sea fog |
| RB003-TDW-0041 | low | Fish Market | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fish Market/clear |
| RB003-TDW-0042 | low | Fish Market | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fish Market/humid haze |
| RB003-TDW-0043 | low | Fish Market | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fish Market/drizzle |
| RB003-TDW-0044 | low | Fish Market | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fish Market/steady rain |
| RB003-TDW-0045 | low | Fish Market | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fish Market/heavy rain |
| RB003-TDW-0046 | low | Fish Market | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fish Market/monsoon storm |
| RB003-TDW-0047 | low | Fish Market | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fish Market/after rain |
| RB003-TDW-0048 | low | Fish Market | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Fish Market/sea fog |
| RB003-TDW-0049 | low | Rail Yard | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Rail Yard/clear |
| RB003-TDW-0050 | low | Rail Yard | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Rail Yard/humid haze |
| RB003-TDW-0051 | low | Rail Yard | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Rail Yard/drizzle |
| RB003-TDW-0052 | low | Rail Yard | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Rail Yard/steady rain |
| RB003-TDW-0053 | low | Rail Yard | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Rail Yard/heavy rain |
| RB003-TDW-0054 | low | Rail Yard | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Rail Yard/monsoon storm |
| RB003-TDW-0055 | low | Rail Yard | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Rail Yard/after rain |
| RB003-TDW-0056 | low | Rail Yard | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Rail Yard/sea fog |
| RB003-TDW-0057 | low | Sea Face | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Sea Face/clear |
| RB003-TDW-0058 | low | Sea Face | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Sea Face/humid haze |
| RB003-TDW-0059 | low | Sea Face | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Sea Face/drizzle |
| RB003-TDW-0060 | low | Sea Face | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Sea Face/steady rain |
| RB003-TDW-0061 | low | Sea Face | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Sea Face/heavy rain |
| RB003-TDW-0062 | low | Sea Face | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Sea Face/monsoon storm |
| RB003-TDW-0063 | low | Sea Face | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Sea Face/after rain |
| RB003-TDW-0064 | low | Sea Face | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Sea Face/sea fog |
| RB003-TDW-0065 | low | Tunnels | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Tunnels/clear |
| RB003-TDW-0066 | low | Tunnels | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Tunnels/humid haze |
| RB003-TDW-0067 | low | Tunnels | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Tunnels/drizzle |
| RB003-TDW-0068 | low | Tunnels | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Tunnels/steady rain |
| RB003-TDW-0069 | low | Tunnels | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Tunnels/heavy rain |
| RB003-TDW-0070 | low | Tunnels | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Tunnels/monsoon storm |
| RB003-TDW-0071 | low | Tunnels | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Tunnels/after rain |
| RB003-TDW-0072 | low | Tunnels | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Tunnels/sea fog |
| RB003-TDW-0073 | low | Hills | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Hills/clear |
| RB003-TDW-0074 | low | Hills | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Hills/humid haze |
| RB003-TDW-0075 | low | Hills | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Hills/drizzle |
| RB003-TDW-0076 | low | Hills | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Hills/steady rain |
| RB003-TDW-0077 | low | Hills | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Hills/heavy rain |
| RB003-TDW-0078 | low | Hills | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Hills/monsoon storm |
| RB003-TDW-0079 | low | Hills | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Hills/after rain |
| RB003-TDW-0080 | low | Hills | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/low/Hills/sea fog |
| RB003-TDW-0081 | medium | Docks | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Docks/clear |
| RB003-TDW-0082 | medium | Docks | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Docks/humid haze |
| RB003-TDW-0083 | medium | Docks | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Docks/drizzle |
| RB003-TDW-0084 | medium | Docks | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Docks/steady rain |
| RB003-TDW-0085 | medium | Docks | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Docks/heavy rain |
| RB003-TDW-0086 | medium | Docks | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Docks/monsoon storm |
| RB003-TDW-0087 | medium | Docks | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Docks/after rain |
| RB003-TDW-0088 | medium | Docks | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Docks/sea fog |
| RB003-TDW-0089 | medium | Chawl Lanes | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Chawl Lanes/clear |
| RB003-TDW-0090 | medium | Chawl Lanes | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Chawl Lanes/humid haze |
| RB003-TDW-0091 | medium | Chawl Lanes | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Chawl Lanes/drizzle |
| RB003-TDW-0092 | medium | Chawl Lanes | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Chawl Lanes/steady rain |
| RB003-TDW-0093 | medium | Chawl Lanes | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Chawl Lanes/heavy rain |
| RB003-TDW-0094 | medium | Chawl Lanes | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Chawl Lanes/monsoon storm |
| RB003-TDW-0095 | medium | Chawl Lanes | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Chawl Lanes/after rain |
| RB003-TDW-0096 | medium | Chawl Lanes | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Chawl Lanes/sea fog |
| RB003-TDW-0097 | medium | Old City | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Old City/clear |
| RB003-TDW-0098 | medium | Old City | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Old City/humid haze |
| RB003-TDW-0099 | medium | Old City | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Old City/drizzle |
| RB003-TDW-0100 | medium | Old City | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Old City/steady rain |
| RB003-TDW-0101 | medium | Old City | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Old City/heavy rain |
| RB003-TDW-0102 | medium | Old City | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Old City/monsoon storm |
| RB003-TDW-0103 | medium | Old City | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Old City/after rain |
| RB003-TDW-0104 | medium | Old City | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Old City/sea fog |
| RB003-TDW-0105 | medium | Fort | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fort/clear |
| RB003-TDW-0106 | medium | Fort | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fort/humid haze |
| RB003-TDW-0107 | medium | Fort | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fort/drizzle |
| RB003-TDW-0108 | medium | Fort | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fort/steady rain |
| RB003-TDW-0109 | medium | Fort | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fort/heavy rain |
| RB003-TDW-0110 | medium | Fort | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fort/monsoon storm |
| RB003-TDW-0111 | medium | Fort | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fort/after rain |
| RB003-TDW-0112 | medium | Fort | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fort/sea fog |
| RB003-TDW-0113 | medium | Glass Towers | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Glass Towers/clear |
| RB003-TDW-0114 | medium | Glass Towers | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Glass Towers/humid haze |
| RB003-TDW-0115 | medium | Glass Towers | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Glass Towers/drizzle |
| RB003-TDW-0116 | medium | Glass Towers | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Glass Towers/steady rain |
| RB003-TDW-0117 | medium | Glass Towers | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Glass Towers/heavy rain |
| RB003-TDW-0118 | medium | Glass Towers | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Glass Towers/monsoon storm |
| RB003-TDW-0119 | medium | Glass Towers | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Glass Towers/after rain |
| RB003-TDW-0120 | medium | Glass Towers | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Glass Towers/sea fog |
| RB003-TDW-0121 | medium | Fish Market | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fish Market/clear |
| RB003-TDW-0122 | medium | Fish Market | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fish Market/humid haze |
| RB003-TDW-0123 | medium | Fish Market | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fish Market/drizzle |
| RB003-TDW-0124 | medium | Fish Market | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fish Market/steady rain |
| RB003-TDW-0125 | medium | Fish Market | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fish Market/heavy rain |
| RB003-TDW-0126 | medium | Fish Market | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fish Market/monsoon storm |
| RB003-TDW-0127 | medium | Fish Market | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fish Market/after rain |
| RB003-TDW-0128 | medium | Fish Market | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Fish Market/sea fog |
| RB003-TDW-0129 | medium | Rail Yard | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Rail Yard/clear |
| RB003-TDW-0130 | medium | Rail Yard | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Rail Yard/humid haze |
| RB003-TDW-0131 | medium | Rail Yard | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Rail Yard/drizzle |
| RB003-TDW-0132 | medium | Rail Yard | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Rail Yard/steady rain |
| RB003-TDW-0133 | medium | Rail Yard | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Rail Yard/heavy rain |
| RB003-TDW-0134 | medium | Rail Yard | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Rail Yard/monsoon storm |
| RB003-TDW-0135 | medium | Rail Yard | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Rail Yard/after rain |
| RB003-TDW-0136 | medium | Rail Yard | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Rail Yard/sea fog |
| RB003-TDW-0137 | medium | Sea Face | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Sea Face/clear |
| RB003-TDW-0138 | medium | Sea Face | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Sea Face/humid haze |
| RB003-TDW-0139 | medium | Sea Face | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Sea Face/drizzle |
| RB003-TDW-0140 | medium | Sea Face | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Sea Face/steady rain |
| RB003-TDW-0141 | medium | Sea Face | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Sea Face/heavy rain |
| RB003-TDW-0142 | medium | Sea Face | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Sea Face/monsoon storm |
| RB003-TDW-0143 | medium | Sea Face | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Sea Face/after rain |
| RB003-TDW-0144 | medium | Sea Face | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Sea Face/sea fog |
| RB003-TDW-0145 | medium | Tunnels | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Tunnels/clear |
| RB003-TDW-0146 | medium | Tunnels | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Tunnels/humid haze |
| RB003-TDW-0147 | medium | Tunnels | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Tunnels/drizzle |
| RB003-TDW-0148 | medium | Tunnels | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Tunnels/steady rain |
| RB003-TDW-0149 | medium | Tunnels | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Tunnels/heavy rain |
| RB003-TDW-0150 | medium | Tunnels | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Tunnels/monsoon storm |
| RB003-TDW-0151 | medium | Tunnels | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Tunnels/after rain |
| RB003-TDW-0152 | medium | Tunnels | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Tunnels/sea fog |
| RB003-TDW-0153 | medium | Hills | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Hills/clear |
| RB003-TDW-0154 | medium | Hills | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Hills/humid haze |
| RB003-TDW-0155 | medium | Hills | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Hills/drizzle |
| RB003-TDW-0156 | medium | Hills | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Hills/steady rain |
| RB003-TDW-0157 | medium | Hills | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Hills/heavy rain |
| RB003-TDW-0158 | medium | Hills | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Hills/monsoon storm |
| RB003-TDW-0159 | medium | Hills | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Hills/after rain |
| RB003-TDW-0160 | medium | Hills | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 30 | golden/medium/Hills/sea fog |
| RB003-TDW-0161 | high | Docks | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Docks/clear |
| RB003-TDW-0162 | high | Docks | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Docks/humid haze |
| RB003-TDW-0163 | high | Docks | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Docks/drizzle |
| RB003-TDW-0164 | high | Docks | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Docks/steady rain |
| RB003-TDW-0165 | high | Docks | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Docks/heavy rain |
| RB003-TDW-0166 | high | Docks | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Docks/monsoon storm |
| RB003-TDW-0167 | high | Docks | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Docks/after rain |
| RB003-TDW-0168 | high | Docks | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Docks/sea fog |
| RB003-TDW-0169 | high | Chawl Lanes | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Chawl Lanes/clear |
| RB003-TDW-0170 | high | Chawl Lanes | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Chawl Lanes/humid haze |
| RB003-TDW-0171 | high | Chawl Lanes | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Chawl Lanes/drizzle |
| RB003-TDW-0172 | high | Chawl Lanes | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Chawl Lanes/steady rain |
| RB003-TDW-0173 | high | Chawl Lanes | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Chawl Lanes/heavy rain |
| RB003-TDW-0174 | high | Chawl Lanes | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Chawl Lanes/monsoon storm |
| RB003-TDW-0175 | high | Chawl Lanes | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Chawl Lanes/after rain |
| RB003-TDW-0176 | high | Chawl Lanes | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Chawl Lanes/sea fog |
| RB003-TDW-0177 | high | Old City | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Old City/clear |
| RB003-TDW-0178 | high | Old City | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Old City/humid haze |
| RB003-TDW-0179 | high | Old City | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Old City/drizzle |
| RB003-TDW-0180 | high | Old City | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Old City/steady rain |
| RB003-TDW-0181 | high | Old City | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Old City/heavy rain |
| RB003-TDW-0182 | high | Old City | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Old City/monsoon storm |
| RB003-TDW-0183 | high | Old City | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Old City/after rain |
| RB003-TDW-0184 | high | Old City | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Old City/sea fog |
| RB003-TDW-0185 | high | Fort | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fort/clear |
| RB003-TDW-0186 | high | Fort | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fort/humid haze |
| RB003-TDW-0187 | high | Fort | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fort/drizzle |
| RB003-TDW-0188 | high | Fort | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fort/steady rain |
| RB003-TDW-0189 | high | Fort | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fort/heavy rain |
| RB003-TDW-0190 | high | Fort | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fort/monsoon storm |
| RB003-TDW-0191 | high | Fort | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fort/after rain |
| RB003-TDW-0192 | high | Fort | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fort/sea fog |
| RB003-TDW-0193 | high | Glass Towers | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Glass Towers/clear |
| RB003-TDW-0194 | high | Glass Towers | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Glass Towers/humid haze |
| RB003-TDW-0195 | high | Glass Towers | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Glass Towers/drizzle |
| RB003-TDW-0196 | high | Glass Towers | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Glass Towers/steady rain |
| RB003-TDW-0197 | high | Glass Towers | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Glass Towers/heavy rain |
| RB003-TDW-0198 | high | Glass Towers | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Glass Towers/monsoon storm |
| RB003-TDW-0199 | high | Glass Towers | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Glass Towers/after rain |
| RB003-TDW-0200 | high | Glass Towers | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Glass Towers/sea fog |
| RB003-TDW-0201 | high | Fish Market | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fish Market/clear |
| RB003-TDW-0202 | high | Fish Market | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fish Market/humid haze |
| RB003-TDW-0203 | high | Fish Market | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fish Market/drizzle |
| RB003-TDW-0204 | high | Fish Market | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fish Market/steady rain |
| RB003-TDW-0205 | high | Fish Market | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fish Market/heavy rain |
| RB003-TDW-0206 | high | Fish Market | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fish Market/monsoon storm |
| RB003-TDW-0207 | high | Fish Market | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fish Market/after rain |
| RB003-TDW-0208 | high | Fish Market | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Fish Market/sea fog |
| RB003-TDW-0209 | high | Rail Yard | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Rail Yard/clear |
| RB003-TDW-0210 | high | Rail Yard | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Rail Yard/humid haze |
| RB003-TDW-0211 | high | Rail Yard | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Rail Yard/drizzle |
| RB003-TDW-0212 | high | Rail Yard | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Rail Yard/steady rain |
| RB003-TDW-0213 | high | Rail Yard | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Rail Yard/heavy rain |
| RB003-TDW-0214 | high | Rail Yard | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Rail Yard/monsoon storm |
| RB003-TDW-0215 | high | Rail Yard | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Rail Yard/after rain |
| RB003-TDW-0216 | high | Rail Yard | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Rail Yard/sea fog |
| RB003-TDW-0217 | high | Sea Face | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Sea Face/clear |
| RB003-TDW-0218 | high | Sea Face | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Sea Face/humid haze |
| RB003-TDW-0219 | high | Sea Face | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Sea Face/drizzle |
| RB003-TDW-0220 | high | Sea Face | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Sea Face/steady rain |
| RB003-TDW-0221 | high | Sea Face | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Sea Face/heavy rain |
| RB003-TDW-0222 | high | Sea Face | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Sea Face/monsoon storm |
| RB003-TDW-0223 | high | Sea Face | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Sea Face/after rain |
| RB003-TDW-0224 | high | Sea Face | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Sea Face/sea fog |
| RB003-TDW-0225 | high | Tunnels | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Tunnels/clear |
| RB003-TDW-0226 | high | Tunnels | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Tunnels/humid haze |
| RB003-TDW-0227 | high | Tunnels | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Tunnels/drizzle |
| RB003-TDW-0228 | high | Tunnels | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Tunnels/steady rain |
| RB003-TDW-0229 | high | Tunnels | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Tunnels/heavy rain |
| RB003-TDW-0230 | high | Tunnels | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Tunnels/monsoon storm |
| RB003-TDW-0231 | high | Tunnels | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Tunnels/after rain |
| RB003-TDW-0232 | high | Tunnels | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Tunnels/sea fog |
| RB003-TDW-0233 | high | Hills | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Hills/clear |
| RB003-TDW-0234 | high | Hills | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Hills/humid haze |
| RB003-TDW-0235 | high | Hills | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Hills/drizzle |
| RB003-TDW-0236 | high | Hills | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Hills/steady rain |
| RB003-TDW-0237 | high | Hills | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Hills/heavy rain |
| RB003-TDW-0238 | high | Hills | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Hills/monsoon storm |
| RB003-TDW-0239 | high | Hills | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Hills/after rain |
| RB003-TDW-0240 | high | Hills | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 45 | golden/high/Hills/sea fog |
| RB003-TDW-0241 | ultra | Docks | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Docks/clear |
| RB003-TDW-0242 | ultra | Docks | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Docks/humid haze |
| RB003-TDW-0243 | ultra | Docks | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Docks/drizzle |
| RB003-TDW-0244 | ultra | Docks | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Docks/steady rain |
| RB003-TDW-0245 | ultra | Docks | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Docks/heavy rain |
| RB003-TDW-0246 | ultra | Docks | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Docks/monsoon storm |
| RB003-TDW-0247 | ultra | Docks | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Docks/after rain |
| RB003-TDW-0248 | ultra | Docks | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Docks/sea fog |
| RB003-TDW-0249 | ultra | Chawl Lanes | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Chawl Lanes/clear |
| RB003-TDW-0250 | ultra | Chawl Lanes | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Chawl Lanes/humid haze |
| RB003-TDW-0251 | ultra | Chawl Lanes | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Chawl Lanes/drizzle |
| RB003-TDW-0252 | ultra | Chawl Lanes | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Chawl Lanes/steady rain |
| RB003-TDW-0253 | ultra | Chawl Lanes | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Chawl Lanes/heavy rain |
| RB003-TDW-0254 | ultra | Chawl Lanes | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Chawl Lanes/monsoon storm |
| RB003-TDW-0255 | ultra | Chawl Lanes | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Chawl Lanes/after rain |
| RB003-TDW-0256 | ultra | Chawl Lanes | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Chawl Lanes/sea fog |
| RB003-TDW-0257 | ultra | Old City | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Old City/clear |
| RB003-TDW-0258 | ultra | Old City | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Old City/humid haze |
| RB003-TDW-0259 | ultra | Old City | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Old City/drizzle |
| RB003-TDW-0260 | ultra | Old City | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Old City/steady rain |
| RB003-TDW-0261 | ultra | Old City | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Old City/heavy rain |
| RB003-TDW-0262 | ultra | Old City | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Old City/monsoon storm |
| RB003-TDW-0263 | ultra | Old City | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Old City/after rain |
| RB003-TDW-0264 | ultra | Old City | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Old City/sea fog |
| RB003-TDW-0265 | ultra | Fort | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fort/clear |
| RB003-TDW-0266 | ultra | Fort | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fort/humid haze |
| RB003-TDW-0267 | ultra | Fort | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fort/drizzle |
| RB003-TDW-0268 | ultra | Fort | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fort/steady rain |
| RB003-TDW-0269 | ultra | Fort | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fort/heavy rain |
| RB003-TDW-0270 | ultra | Fort | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fort/monsoon storm |
| RB003-TDW-0271 | ultra | Fort | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fort/after rain |
| RB003-TDW-0272 | ultra | Fort | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fort/sea fog |
| RB003-TDW-0273 | ultra | Glass Towers | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Glass Towers/clear |
| RB003-TDW-0274 | ultra | Glass Towers | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Glass Towers/humid haze |
| RB003-TDW-0275 | ultra | Glass Towers | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Glass Towers/drizzle |
| RB003-TDW-0276 | ultra | Glass Towers | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Glass Towers/steady rain |
| RB003-TDW-0277 | ultra | Glass Towers | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Glass Towers/heavy rain |
| RB003-TDW-0278 | ultra | Glass Towers | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Glass Towers/monsoon storm |
| RB003-TDW-0279 | ultra | Glass Towers | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Glass Towers/after rain |
| RB003-TDW-0280 | ultra | Glass Towers | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Glass Towers/sea fog |
| RB003-TDW-0281 | ultra | Fish Market | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fish Market/clear |
| RB003-TDW-0282 | ultra | Fish Market | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fish Market/humid haze |
| RB003-TDW-0283 | ultra | Fish Market | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fish Market/drizzle |
| RB003-TDW-0284 | ultra | Fish Market | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fish Market/steady rain |
| RB003-TDW-0285 | ultra | Fish Market | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fish Market/heavy rain |
| RB003-TDW-0286 | ultra | Fish Market | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fish Market/monsoon storm |
| RB003-TDW-0287 | ultra | Fish Market | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fish Market/after rain |
| RB003-TDW-0288 | ultra | Fish Market | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Fish Market/sea fog |
| RB003-TDW-0289 | ultra | Rail Yard | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Rail Yard/clear |
| RB003-TDW-0290 | ultra | Rail Yard | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Rail Yard/humid haze |
| RB003-TDW-0291 | ultra | Rail Yard | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Rail Yard/drizzle |
| RB003-TDW-0292 | ultra | Rail Yard | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Rail Yard/steady rain |
| RB003-TDW-0293 | ultra | Rail Yard | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Rail Yard/heavy rain |
| RB003-TDW-0294 | ultra | Rail Yard | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Rail Yard/monsoon storm |
| RB003-TDW-0295 | ultra | Rail Yard | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Rail Yard/after rain |
| RB003-TDW-0296 | ultra | Rail Yard | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Rail Yard/sea fog |
| RB003-TDW-0297 | ultra | Sea Face | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Sea Face/clear |
| RB003-TDW-0298 | ultra | Sea Face | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Sea Face/humid haze |
| RB003-TDW-0299 | ultra | Sea Face | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Sea Face/drizzle |
| RB003-TDW-0300 | ultra | Sea Face | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Sea Face/steady rain |
| RB003-TDW-0301 | ultra | Sea Face | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Sea Face/heavy rain |
| RB003-TDW-0302 | ultra | Sea Face | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Sea Face/monsoon storm |
| RB003-TDW-0303 | ultra | Sea Face | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Sea Face/after rain |
| RB003-TDW-0304 | ultra | Sea Face | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Sea Face/sea fog |
| RB003-TDW-0305 | ultra | Tunnels | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Tunnels/clear |
| RB003-TDW-0306 | ultra | Tunnels | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Tunnels/humid haze |
| RB003-TDW-0307 | ultra | Tunnels | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Tunnels/drizzle |
| RB003-TDW-0308 | ultra | Tunnels | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Tunnels/steady rain |
| RB003-TDW-0309 | ultra | Tunnels | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Tunnels/heavy rain |
| RB003-TDW-0310 | ultra | Tunnels | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Tunnels/monsoon storm |
| RB003-TDW-0311 | ultra | Tunnels | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Tunnels/after rain |
| RB003-TDW-0312 | ultra | Tunnels | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Tunnels/sea fog |
| RB003-TDW-0313 | ultra | Hills | clear | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Hills/clear |
| RB003-TDW-0314 | ultra | Hills | humid haze | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Hills/humid haze |
| RB003-TDW-0315 | ultra | Hills | drizzle | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Hills/drizzle |
| RB003-TDW-0316 | ultra | Hills | steady rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Hills/steady rain |
| RB003-TDW-0317 | ultra | Hills | heavy rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Hills/heavy rain |
| RB003-TDW-0318 | ultra | Hills | monsoon storm | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Hills/monsoon storm |
| RB003-TDW-0319 | ultra | Hills | after rain | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Hills/after rain |
| RB003-TDW-0320 | ultra | Hills | sea fog | SSIM ≥ 0.92 | hist ≤ 0.08 | ±250 K | fps ≥ 60 | golden/ultra/Hills/sea fog |

## A2. City time × weather × tier

How the topic changes through the night (D-83) and the weather.

| Test ID | Time | Phase | Weather | Tier | Shots | Sky K | Frame time | Score target |
|---|---|---|---|---|---|---|---|---|
| RB003-TWT-0001 | 20:00 | wake-up | clear | low | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0002 | 20:00 | wake-up | clear | medium | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0003 | 20:00 | wake-up | clear | high | shot set A | 9000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0004 | 20:00 | wake-up | clear | ultra | shot set A | 9000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0005 | 20:00 | wake-up | humid haze | low | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0006 | 20:00 | wake-up | humid haze | medium | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0007 | 20:00 | wake-up | humid haze | high | shot set A | 9000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0008 | 20:00 | wake-up | humid haze | ultra | shot set A | 9000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0009 | 20:00 | wake-up | drizzle | low | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0010 | 20:00 | wake-up | drizzle | medium | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0011 | 20:00 | wake-up | drizzle | high | shot set A | 9000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0012 | 20:00 | wake-up | drizzle | ultra | shot set A | 9000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0013 | 20:00 | wake-up | steady rain | low | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0014 | 20:00 | wake-up | steady rain | medium | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0015 | 20:00 | wake-up | steady rain | high | shot set A | 9000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0016 | 20:00 | wake-up | steady rain | ultra | shot set A | 9000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0017 | 20:00 | wake-up | heavy rain | low | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0018 | 20:00 | wake-up | heavy rain | medium | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0019 | 20:00 | wake-up | heavy rain | high | shot set A | 9000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0020 | 20:00 | wake-up | heavy rain | ultra | shot set A | 9000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0021 | 20:00 | wake-up | monsoon storm | low | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0022 | 20:00 | wake-up | monsoon storm | medium | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0023 | 20:00 | wake-up | monsoon storm | high | shot set A | 9000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0024 | 20:00 | wake-up | monsoon storm | ultra | shot set A | 9000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0025 | 20:00 | wake-up | after rain | low | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0026 | 20:00 | wake-up | after rain | medium | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0027 | 20:00 | wake-up | after rain | high | shot set A | 9000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0028 | 20:00 | wake-up | after rain | ultra | shot set A | 9000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0029 | 20:00 | wake-up | sea fog | low | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0030 | 20:00 | wake-up | sea fog | medium | shot set A | 9000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0031 | 20:00 | wake-up | sea fog | high | shot set A | 9000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0032 | 20:00 | wake-up | sea fog | ultra | shot set A | 9000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0033 | 21:00 | working night | clear | low | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0034 | 21:00 | working night | clear | medium | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0035 | 21:00 | working night | clear | high | shot set A | 8000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0036 | 21:00 | working night | clear | ultra | shot set A | 8000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0037 | 21:00 | working night | humid haze | low | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0038 | 21:00 | working night | humid haze | medium | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0039 | 21:00 | working night | humid haze | high | shot set A | 8000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0040 | 21:00 | working night | humid haze | ultra | shot set A | 8000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0041 | 21:00 | working night | drizzle | low | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0042 | 21:00 | working night | drizzle | medium | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0043 | 21:00 | working night | drizzle | high | shot set A | 8000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0044 | 21:00 | working night | drizzle | ultra | shot set A | 8000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0045 | 21:00 | working night | steady rain | low | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0046 | 21:00 | working night | steady rain | medium | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0047 | 21:00 | working night | steady rain | high | shot set A | 8000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0048 | 21:00 | working night | steady rain | ultra | shot set A | 8000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0049 | 21:00 | working night | heavy rain | low | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0050 | 21:00 | working night | heavy rain | medium | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0051 | 21:00 | working night | heavy rain | high | shot set A | 8000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0052 | 21:00 | working night | heavy rain | ultra | shot set A | 8000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0053 | 21:00 | working night | monsoon storm | low | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0054 | 21:00 | working night | monsoon storm | medium | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0055 | 21:00 | working night | monsoon storm | high | shot set A | 8000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0056 | 21:00 | working night | monsoon storm | ultra | shot set A | 8000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0057 | 21:00 | working night | after rain | low | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0058 | 21:00 | working night | after rain | medium | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0059 | 21:00 | working night | after rain | high | shot set A | 8000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0060 | 21:00 | working night | after rain | ultra | shot set A | 8000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0061 | 21:00 | working night | sea fog | low | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0062 | 21:00 | working night | sea fog | medium | shot set A | 8000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0063 | 21:00 | working night | sea fog | high | shot set A | 8000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0064 | 21:00 | working night | sea fog | ultra | shot set A | 8000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0065 | 22:00 | working night | clear | low | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0066 | 22:00 | working night | clear | medium | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0067 | 22:00 | working night | clear | high | shot set A | 7500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0068 | 22:00 | working night | clear | ultra | shot set A | 7500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0069 | 22:00 | working night | humid haze | low | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0070 | 22:00 | working night | humid haze | medium | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0071 | 22:00 | working night | humid haze | high | shot set A | 7500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0072 | 22:00 | working night | humid haze | ultra | shot set A | 7500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0073 | 22:00 | working night | drizzle | low | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0074 | 22:00 | working night | drizzle | medium | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0075 | 22:00 | working night | drizzle | high | shot set A | 7500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0076 | 22:00 | working night | drizzle | ultra | shot set A | 7500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0077 | 22:00 | working night | steady rain | low | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0078 | 22:00 | working night | steady rain | medium | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0079 | 22:00 | working night | steady rain | high | shot set A | 7500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0080 | 22:00 | working night | steady rain | ultra | shot set A | 7500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0081 | 22:00 | working night | heavy rain | low | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0082 | 22:00 | working night | heavy rain | medium | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0083 | 22:00 | working night | heavy rain | high | shot set A | 7500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0084 | 22:00 | working night | heavy rain | ultra | shot set A | 7500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0085 | 22:00 | working night | monsoon storm | low | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0086 | 22:00 | working night | monsoon storm | medium | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0087 | 22:00 | working night | monsoon storm | high | shot set A | 7500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0088 | 22:00 | working night | monsoon storm | ultra | shot set A | 7500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0089 | 22:00 | working night | after rain | low | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0090 | 22:00 | working night | after rain | medium | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0091 | 22:00 | working night | after rain | high | shot set A | 7500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0092 | 22:00 | working night | after rain | ultra | shot set A | 7500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0093 | 22:00 | working night | sea fog | low | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0094 | 22:00 | working night | sea fog | medium | shot set A | 7500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0095 | 22:00 | working night | sea fog | high | shot set A | 7500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0096 | 22:00 | working night | sea fog | ultra | shot set A | 7500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0097 | 23:00 | working night | clear | low | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0098 | 23:00 | working night | clear | medium | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0099 | 23:00 | working night | clear | high | shot set A | 7000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0100 | 23:00 | working night | clear | ultra | shot set A | 7000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0101 | 23:00 | working night | humid haze | low | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0102 | 23:00 | working night | humid haze | medium | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0103 | 23:00 | working night | humid haze | high | shot set A | 7000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0104 | 23:00 | working night | humid haze | ultra | shot set A | 7000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0105 | 23:00 | working night | drizzle | low | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0106 | 23:00 | working night | drizzle | medium | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0107 | 23:00 | working night | drizzle | high | shot set A | 7000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0108 | 23:00 | working night | drizzle | ultra | shot set A | 7000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0109 | 23:00 | working night | steady rain | low | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0110 | 23:00 | working night | steady rain | medium | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0111 | 23:00 | working night | steady rain | high | shot set A | 7000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0112 | 23:00 | working night | steady rain | ultra | shot set A | 7000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0113 | 23:00 | working night | heavy rain | low | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0114 | 23:00 | working night | heavy rain | medium | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0115 | 23:00 | working night | heavy rain | high | shot set A | 7000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0116 | 23:00 | working night | heavy rain | ultra | shot set A | 7000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0117 | 23:00 | working night | monsoon storm | low | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0118 | 23:00 | working night | monsoon storm | medium | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0119 | 23:00 | working night | monsoon storm | high | shot set A | 7000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0120 | 23:00 | working night | monsoon storm | ultra | shot set A | 7000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0121 | 23:00 | working night | after rain | low | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0122 | 23:00 | working night | after rain | medium | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0123 | 23:00 | working night | after rain | high | shot set A | 7000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0124 | 23:00 | working night | after rain | ultra | shot set A | 7000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0125 | 23:00 | working night | sea fog | low | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0126 | 23:00 | working night | sea fog | medium | shot set A | 7000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0127 | 23:00 | working night | sea fog | high | shot set A | 7000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0128 | 23:00 | working night | sea fog | ultra | shot set A | 7000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0129 | 00:00 | midnight event | clear | low | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0130 | 00:00 | midnight event | clear | medium | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0131 | 00:00 | midnight event | clear | high | shot set A | 6800 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0132 | 00:00 | midnight event | clear | ultra | shot set A | 6800 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0133 | 00:00 | midnight event | humid haze | low | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0134 | 00:00 | midnight event | humid haze | medium | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0135 | 00:00 | midnight event | humid haze | high | shot set A | 6800 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0136 | 00:00 | midnight event | humid haze | ultra | shot set A | 6800 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0137 | 00:00 | midnight event | drizzle | low | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0138 | 00:00 | midnight event | drizzle | medium | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0139 | 00:00 | midnight event | drizzle | high | shot set A | 6800 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0140 | 00:00 | midnight event | drizzle | ultra | shot set A | 6800 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0141 | 00:00 | midnight event | steady rain | low | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0142 | 00:00 | midnight event | steady rain | medium | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0143 | 00:00 | midnight event | steady rain | high | shot set A | 6800 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0144 | 00:00 | midnight event | steady rain | ultra | shot set A | 6800 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0145 | 00:00 | midnight event | heavy rain | low | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0146 | 00:00 | midnight event | heavy rain | medium | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0147 | 00:00 | midnight event | heavy rain | high | shot set A | 6800 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0148 | 00:00 | midnight event | heavy rain | ultra | shot set A | 6800 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0149 | 00:00 | midnight event | monsoon storm | low | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0150 | 00:00 | midnight event | monsoon storm | medium | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0151 | 00:00 | midnight event | monsoon storm | high | shot set A | 6800 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0152 | 00:00 | midnight event | monsoon storm | ultra | shot set A | 6800 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0153 | 00:00 | midnight event | after rain | low | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0154 | 00:00 | midnight event | after rain | medium | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0155 | 00:00 | midnight event | after rain | high | shot set A | 6800 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0156 | 00:00 | midnight event | after rain | ultra | shot set A | 6800 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0157 | 00:00 | midnight event | sea fog | low | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0158 | 00:00 | midnight event | sea fog | medium | shot set A | 6800 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0159 | 00:00 | midnight event | sea fog | high | shot set A | 6800 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0160 | 00:00 | midnight event | sea fog | ultra | shot set A | 6800 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0161 | 01:00 | peak hours | clear | low | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0162 | 01:00 | peak hours | clear | medium | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0163 | 01:00 | peak hours | clear | high | shot set A | 6600 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0164 | 01:00 | peak hours | clear | ultra | shot set A | 6600 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0165 | 01:00 | peak hours | humid haze | low | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0166 | 01:00 | peak hours | humid haze | medium | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0167 | 01:00 | peak hours | humid haze | high | shot set A | 6600 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0168 | 01:00 | peak hours | humid haze | ultra | shot set A | 6600 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0169 | 01:00 | peak hours | drizzle | low | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0170 | 01:00 | peak hours | drizzle | medium | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0171 | 01:00 | peak hours | drizzle | high | shot set A | 6600 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0172 | 01:00 | peak hours | drizzle | ultra | shot set A | 6600 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0173 | 01:00 | peak hours | steady rain | low | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0174 | 01:00 | peak hours | steady rain | medium | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0175 | 01:00 | peak hours | steady rain | high | shot set A | 6600 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0176 | 01:00 | peak hours | steady rain | ultra | shot set A | 6600 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0177 | 01:00 | peak hours | heavy rain | low | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0178 | 01:00 | peak hours | heavy rain | medium | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0179 | 01:00 | peak hours | heavy rain | high | shot set A | 6600 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0180 | 01:00 | peak hours | heavy rain | ultra | shot set A | 6600 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0181 | 01:00 | peak hours | monsoon storm | low | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0182 | 01:00 | peak hours | monsoon storm | medium | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0183 | 01:00 | peak hours | monsoon storm | high | shot set A | 6600 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0184 | 01:00 | peak hours | monsoon storm | ultra | shot set A | 6600 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0185 | 01:00 | peak hours | after rain | low | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0186 | 01:00 | peak hours | after rain | medium | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0187 | 01:00 | peak hours | after rain | high | shot set A | 6600 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0188 | 01:00 | peak hours | after rain | ultra | shot set A | 6600 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0189 | 01:00 | peak hours | sea fog | low | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0190 | 01:00 | peak hours | sea fog | medium | shot set A | 6600 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0191 | 01:00 | peak hours | sea fog | high | shot set A | 6600 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0192 | 01:00 | peak hours | sea fog | ultra | shot set A | 6600 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0193 | 02:00 | peak hours | clear | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0194 | 02:00 | peak hours | clear | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0195 | 02:00 | peak hours | clear | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0196 | 02:00 | peak hours | clear | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0197 | 02:00 | peak hours | humid haze | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0198 | 02:00 | peak hours | humid haze | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0199 | 02:00 | peak hours | humid haze | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0200 | 02:00 | peak hours | humid haze | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0201 | 02:00 | peak hours | drizzle | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0202 | 02:00 | peak hours | drizzle | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0203 | 02:00 | peak hours | drizzle | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0204 | 02:00 | peak hours | drizzle | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0205 | 02:00 | peak hours | steady rain | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0206 | 02:00 | peak hours | steady rain | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0207 | 02:00 | peak hours | steady rain | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0208 | 02:00 | peak hours | steady rain | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0209 | 02:00 | peak hours | heavy rain | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0210 | 02:00 | peak hours | heavy rain | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0211 | 02:00 | peak hours | heavy rain | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0212 | 02:00 | peak hours | heavy rain | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0213 | 02:00 | peak hours | monsoon storm | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0214 | 02:00 | peak hours | monsoon storm | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0215 | 02:00 | peak hours | monsoon storm | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0216 | 02:00 | peak hours | monsoon storm | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0217 | 02:00 | peak hours | after rain | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0218 | 02:00 | peak hours | after rain | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0219 | 02:00 | peak hours | after rain | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0220 | 02:00 | peak hours | after rain | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0221 | 02:00 | peak hours | sea fog | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0222 | 02:00 | peak hours | sea fog | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0223 | 02:00 | peak hours | sea fog | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0224 | 02:00 | peak hours | sea fog | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0225 | 03:00 | last run | clear | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0226 | 03:00 | last run | clear | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0227 | 03:00 | last run | clear | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0228 | 03:00 | last run | clear | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0229 | 03:00 | last run | humid haze | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0230 | 03:00 | last run | humid haze | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0231 | 03:00 | last run | humid haze | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0232 | 03:00 | last run | humid haze | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0233 | 03:00 | last run | drizzle | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0234 | 03:00 | last run | drizzle | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0235 | 03:00 | last run | drizzle | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0236 | 03:00 | last run | drizzle | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0237 | 03:00 | last run | steady rain | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0238 | 03:00 | last run | steady rain | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0239 | 03:00 | last run | steady rain | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0240 | 03:00 | last run | steady rain | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0241 | 03:00 | last run | heavy rain | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0242 | 03:00 | last run | heavy rain | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0243 | 03:00 | last run | heavy rain | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0244 | 03:00 | last run | heavy rain | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0245 | 03:00 | last run | monsoon storm | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0246 | 03:00 | last run | monsoon storm | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0247 | 03:00 | last run | monsoon storm | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0248 | 03:00 | last run | monsoon storm | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0249 | 03:00 | last run | after rain | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0250 | 03:00 | last run | after rain | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0251 | 03:00 | last run | after rain | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0252 | 03:00 | last run | after rain | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0253 | 03:00 | last run | sea fog | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0254 | 03:00 | last run | sea fog | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0255 | 03:00 | last run | sea fog | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0256 | 03:00 | last run | sea fog | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0257 | 03:17 | last call | clear | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0258 | 03:17 | last call | clear | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0259 | 03:17 | last call | clear | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0260 | 03:17 | last call | clear | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0261 | 03:17 | last call | humid haze | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0262 | 03:17 | last call | humid haze | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0263 | 03:17 | last call | humid haze | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0264 | 03:17 | last call | humid haze | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0265 | 03:17 | last call | drizzle | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0266 | 03:17 | last call | drizzle | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0267 | 03:17 | last call | drizzle | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0268 | 03:17 | last call | drizzle | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0269 | 03:17 | last call | steady rain | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0270 | 03:17 | last call | steady rain | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0271 | 03:17 | last call | steady rain | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0272 | 03:17 | last call | steady rain | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0273 | 03:17 | last call | heavy rain | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0274 | 03:17 | last call | heavy rain | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0275 | 03:17 | last call | heavy rain | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0276 | 03:17 | last call | heavy rain | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0277 | 03:17 | last call | monsoon storm | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0278 | 03:17 | last call | monsoon storm | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0279 | 03:17 | last call | monsoon storm | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0280 | 03:17 | last call | monsoon storm | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0281 | 03:17 | last call | after rain | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0282 | 03:17 | last call | after rain | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0283 | 03:17 | last call | after rain | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0284 | 03:17 | last call | after rain | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0285 | 03:17 | last call | sea fog | low | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0286 | 03:17 | last call | sea fog | medium | shot set A | 6500 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0287 | 03:17 | last call | sea fog | high | shot set A | 6500 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0288 | 03:17 | last call | sea fog | ultra | shot set A | 6500 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0289 | 04:00 | dawn | clear | low | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0290 | 04:00 | dawn | clear | medium | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0291 | 04:00 | dawn | clear | high | shot set A | 12000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0292 | 04:00 | dawn | clear | ultra | shot set A | 12000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0293 | 04:00 | dawn | humid haze | low | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0294 | 04:00 | dawn | humid haze | medium | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0295 | 04:00 | dawn | humid haze | high | shot set A | 12000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0296 | 04:00 | dawn | humid haze | ultra | shot set A | 12000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0297 | 04:00 | dawn | drizzle | low | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0298 | 04:00 | dawn | drizzle | medium | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0299 | 04:00 | dawn | drizzle | high | shot set A | 12000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0300 | 04:00 | dawn | drizzle | ultra | shot set A | 12000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0301 | 04:00 | dawn | steady rain | low | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0302 | 04:00 | dawn | steady rain | medium | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0303 | 04:00 | dawn | steady rain | high | shot set A | 12000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0304 | 04:00 | dawn | steady rain | ultra | shot set A | 12000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0305 | 04:00 | dawn | heavy rain | low | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0306 | 04:00 | dawn | heavy rain | medium | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0307 | 04:00 | dawn | heavy rain | high | shot set A | 12000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0308 | 04:00 | dawn | heavy rain | ultra | shot set A | 12000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0309 | 04:00 | dawn | monsoon storm | low | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0310 | 04:00 | dawn | monsoon storm | medium | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0311 | 04:00 | dawn | monsoon storm | high | shot set A | 12000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0312 | 04:00 | dawn | monsoon storm | ultra | shot set A | 12000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0313 | 04:00 | dawn | after rain | low | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0314 | 04:00 | dawn | after rain | medium | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0315 | 04:00 | dawn | after rain | high | shot set A | 12000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0316 | 04:00 | dawn | after rain | ultra | shot set A | 12000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0317 | 04:00 | dawn | sea fog | low | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0318 | 04:00 | dawn | sea fog | medium | shot set A | 12000 K ±250 | 33.3 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0319 | 04:00 | dawn | sea fog | high | shot set A | 12000 K ±250 | 22.2 ms p95 | look score ≥ 7 (R3) |
| RB003-TWT-0320 | 04:00 | dawn | sea fog | ultra | shot set A | 12000 K ±250 | 16.6 ms p95 | look score ≥ 7 (R3) |

## A3. Surface × light × weather

Every surface under every city light in every weather.

| Test ID | Surface | Light | Weather | Albedo check | Roughness | Kelvin check | Gate |
|---|---|---|---|---|---|---|---|
| RB003-SLW-0001 | fresh asphalt | sodium streetlight | clear | albedo 0.05 in 0.02–0.85 | rough 0.85 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0002 | fresh asphalt | sodium streetlight | humid haze | albedo 0.05 in 0.02–0.85 | rough 0.78 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0003 | fresh asphalt | sodium streetlight | drizzle | albedo 0.05 in 0.02–0.85 | rough 0.548 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0004 | fresh asphalt | sodium streetlight | steady rain | albedo 0.05 in 0.02–0.85 | rough 0.275 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0005 | fresh asphalt | sodium streetlight | heavy rain | albedo 0.05 in 0.02–0.85 | rough 0.118 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0006 | fresh asphalt | sodium streetlight | monsoon storm | albedo 0.05 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0007 | fresh asphalt | sodium streetlight | after rain | albedo 0.05 in 0.02–0.85 | rough 0.227 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0008 | fresh asphalt | sodium streetlight | sea fog | albedo 0.05 in 0.02–0.85 | rough 0.641 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0009 | fresh asphalt | LED streetlight | clear | albedo 0.05 in 0.02–0.85 | rough 0.85 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0010 | fresh asphalt | LED streetlight | humid haze | albedo 0.05 in 0.02–0.85 | rough 0.78 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0011 | fresh asphalt | LED streetlight | drizzle | albedo 0.05 in 0.02–0.85 | rough 0.548 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0012 | fresh asphalt | LED streetlight | steady rain | albedo 0.05 in 0.02–0.85 | rough 0.275 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0013 | fresh asphalt | LED streetlight | heavy rain | albedo 0.05 in 0.02–0.85 | rough 0.118 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0014 | fresh asphalt | LED streetlight | monsoon storm | albedo 0.05 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0015 | fresh asphalt | LED streetlight | after rain | albedo 0.05 in 0.02–0.85 | rough 0.227 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0016 | fresh asphalt | LED streetlight | sea fog | albedo 0.05 in 0.02–0.85 | rough 0.641 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0017 | fresh asphalt | tube light | clear | albedo 0.05 in 0.02–0.85 | rough 0.85 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0018 | fresh asphalt | tube light | humid haze | albedo 0.05 in 0.02–0.85 | rough 0.78 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0019 | fresh asphalt | tube light | drizzle | albedo 0.05 in 0.02–0.85 | rough 0.548 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0020 | fresh asphalt | tube light | steady rain | albedo 0.05 in 0.02–0.85 | rough 0.275 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0021 | fresh asphalt | tube light | heavy rain | albedo 0.05 in 0.02–0.85 | rough 0.118 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0022 | fresh asphalt | tube light | monsoon storm | albedo 0.05 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0023 | fresh asphalt | tube light | after rain | albedo 0.05 in 0.02–0.85 | rough 0.227 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0024 | fresh asphalt | tube light | sea fog | albedo 0.05 in 0.02–0.85 | rough 0.641 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0025 | fresh asphalt | neon sign | clear | albedo 0.05 in 0.02–0.85 | rough 0.85 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0026 | fresh asphalt | neon sign | humid haze | albedo 0.05 in 0.02–0.85 | rough 0.78 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0027 | fresh asphalt | neon sign | drizzle | albedo 0.05 in 0.02–0.85 | rough 0.548 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0028 | fresh asphalt | neon sign | steady rain | albedo 0.05 in 0.02–0.85 | rough 0.275 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0029 | fresh asphalt | neon sign | heavy rain | albedo 0.05 in 0.02–0.85 | rough 0.118 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0030 | fresh asphalt | neon sign | monsoon storm | albedo 0.05 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0031 | fresh asphalt | neon sign | after rain | albedo 0.05 in 0.02–0.85 | rough 0.227 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0032 | fresh asphalt | neon sign | sea fog | albedo 0.05 in 0.02–0.85 | rough 0.641 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0033 | fresh asphalt | car headlight | clear | albedo 0.05 in 0.02–0.85 | rough 0.85 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0034 | fresh asphalt | car headlight | humid haze | albedo 0.05 in 0.02–0.85 | rough 0.78 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0035 | fresh asphalt | car headlight | drizzle | albedo 0.05 in 0.02–0.85 | rough 0.548 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0036 | fresh asphalt | car headlight | steady rain | albedo 0.05 in 0.02–0.85 | rough 0.275 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0037 | fresh asphalt | car headlight | heavy rain | albedo 0.05 in 0.02–0.85 | rough 0.118 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0038 | fresh asphalt | car headlight | monsoon storm | albedo 0.05 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0039 | fresh asphalt | car headlight | after rain | albedo 0.05 in 0.02–0.85 | rough 0.227 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0040 | fresh asphalt | car headlight | sea fog | albedo 0.05 in 0.02–0.85 | rough 0.641 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0041 | fresh asphalt | flashlight | clear | albedo 0.05 in 0.02–0.85 | rough 0.85 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0042 | fresh asphalt | flashlight | humid haze | albedo 0.05 in 0.02–0.85 | rough 0.78 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0043 | fresh asphalt | flashlight | drizzle | albedo 0.05 in 0.02–0.85 | rough 0.548 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0044 | fresh asphalt | flashlight | steady rain | albedo 0.05 in 0.02–0.85 | rough 0.275 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0045 | fresh asphalt | flashlight | heavy rain | albedo 0.05 in 0.02–0.85 | rough 0.118 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0046 | fresh asphalt | flashlight | monsoon storm | albedo 0.05 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0047 | fresh asphalt | flashlight | after rain | albedo 0.05 in 0.02–0.85 | rough 0.227 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0048 | fresh asphalt | flashlight | sea fog | albedo 0.05 in 0.02–0.85 | rough 0.641 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0049 | fresh asphalt | fire barrel | clear | albedo 0.05 in 0.02–0.85 | rough 0.85 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0050 | fresh asphalt | fire barrel | humid haze | albedo 0.05 in 0.02–0.85 | rough 0.78 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0051 | fresh asphalt | fire barrel | drizzle | albedo 0.05 in 0.02–0.85 | rough 0.548 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0052 | fresh asphalt | fire barrel | steady rain | albedo 0.05 in 0.02–0.85 | rough 0.275 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0053 | fresh asphalt | fire barrel | heavy rain | albedo 0.05 in 0.02–0.85 | rough 0.118 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0054 | fresh asphalt | fire barrel | monsoon storm | albedo 0.05 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0055 | fresh asphalt | fire barrel | after rain | albedo 0.05 in 0.02–0.85 | rough 0.227 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0056 | fresh asphalt | fire barrel | sea fog | albedo 0.05 in 0.02–0.85 | rough 0.641 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0057 | fresh asphalt | lightning | clear | albedo 0.05 in 0.02–0.85 | rough 0.85 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0058 | fresh asphalt | lightning | humid haze | albedo 0.05 in 0.02–0.85 | rough 0.78 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0059 | fresh asphalt | lightning | drizzle | albedo 0.05 in 0.02–0.85 | rough 0.548 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0060 | fresh asphalt | lightning | steady rain | albedo 0.05 in 0.02–0.85 | rough 0.275 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0061 | fresh asphalt | lightning | heavy rain | albedo 0.05 in 0.02–0.85 | rough 0.118 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0062 | fresh asphalt | lightning | monsoon storm | albedo 0.05 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0063 | fresh asphalt | lightning | after rain | albedo 0.05 in 0.02–0.85 | rough 0.227 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0064 | fresh asphalt | lightning | sea fog | albedo 0.05 in 0.02–0.85 | rough 0.641 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0065 | fresh asphalt | moonlight | clear | albedo 0.05 in 0.02–0.85 | rough 0.85 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0066 | fresh asphalt | moonlight | humid haze | albedo 0.05 in 0.02–0.85 | rough 0.78 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0067 | fresh asphalt | moonlight | drizzle | albedo 0.05 in 0.02–0.85 | rough 0.548 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0068 | fresh asphalt | moonlight | steady rain | albedo 0.05 in 0.02–0.85 | rough 0.275 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0069 | fresh asphalt | moonlight | heavy rain | albedo 0.05 in 0.02–0.85 | rough 0.118 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0070 | fresh asphalt | moonlight | monsoon storm | albedo 0.05 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0071 | fresh asphalt | moonlight | after rain | albedo 0.05 in 0.02–0.85 | rough 0.227 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0072 | fresh asphalt | moonlight | sea fog | albedo 0.05 in 0.02–0.85 | rough 0.641 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0073 | fresh asphalt | emissive window | clear | albedo 0.05 in 0.02–0.85 | rough 0.85 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0074 | fresh asphalt | emissive window | humid haze | albedo 0.05 in 0.02–0.85 | rough 0.78 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0075 | fresh asphalt | emissive window | drizzle | albedo 0.05 in 0.02–0.85 | rough 0.548 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0076 | fresh asphalt | emissive window | steady rain | albedo 0.05 in 0.02–0.85 | rough 0.275 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0077 | fresh asphalt | emissive window | heavy rain | albedo 0.05 in 0.02–0.85 | rough 0.118 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0078 | fresh asphalt | emissive window | monsoon storm | albedo 0.05 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0079 | fresh asphalt | emissive window | after rain | albedo 0.05 in 0.02–0.85 | rough 0.227 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0080 | fresh asphalt | emissive window | sea fog | albedo 0.05 in 0.02–0.85 | rough 0.641 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0081 | worn asphalt | sodium streetlight | clear | albedo 0.11 in 0.02–0.85 | rough 0.8 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0082 | worn asphalt | sodium streetlight | humid haze | albedo 0.11 in 0.02–0.85 | rough 0.733 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0083 | worn asphalt | sodium streetlight | drizzle | albedo 0.11 in 0.02–0.85 | rough 0.513 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0084 | worn asphalt | sodium streetlight | steady rain | albedo 0.11 in 0.02–0.85 | rough 0.256 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0085 | worn asphalt | sodium streetlight | heavy rain | albedo 0.11 in 0.02–0.85 | rough 0.11 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0086 | worn asphalt | sodium streetlight | monsoon storm | albedo 0.11 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0087 | worn asphalt | sodium streetlight | after rain | albedo 0.11 in 0.02–0.85 | rough 0.212 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0088 | worn asphalt | sodium streetlight | sea fog | albedo 0.11 in 0.02–0.85 | rough 0.602 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0089 | worn asphalt | LED streetlight | clear | albedo 0.11 in 0.02–0.85 | rough 0.8 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0090 | worn asphalt | LED streetlight | humid haze | albedo 0.11 in 0.02–0.85 | rough 0.733 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0091 | worn asphalt | LED streetlight | drizzle | albedo 0.11 in 0.02–0.85 | rough 0.513 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0092 | worn asphalt | LED streetlight | steady rain | albedo 0.11 in 0.02–0.85 | rough 0.256 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0093 | worn asphalt | LED streetlight | heavy rain | albedo 0.11 in 0.02–0.85 | rough 0.11 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0094 | worn asphalt | LED streetlight | monsoon storm | albedo 0.11 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0095 | worn asphalt | LED streetlight | after rain | albedo 0.11 in 0.02–0.85 | rough 0.212 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0096 | worn asphalt | LED streetlight | sea fog | albedo 0.11 in 0.02–0.85 | rough 0.602 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0097 | worn asphalt | tube light | clear | albedo 0.11 in 0.02–0.85 | rough 0.8 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0098 | worn asphalt | tube light | humid haze | albedo 0.11 in 0.02–0.85 | rough 0.733 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0099 | worn asphalt | tube light | drizzle | albedo 0.11 in 0.02–0.85 | rough 0.513 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0100 | worn asphalt | tube light | steady rain | albedo 0.11 in 0.02–0.85 | rough 0.256 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0101 | worn asphalt | tube light | heavy rain | albedo 0.11 in 0.02–0.85 | rough 0.11 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0102 | worn asphalt | tube light | monsoon storm | albedo 0.11 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0103 | worn asphalt | tube light | after rain | albedo 0.11 in 0.02–0.85 | rough 0.212 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0104 | worn asphalt | tube light | sea fog | albedo 0.11 in 0.02–0.85 | rough 0.602 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0105 | worn asphalt | neon sign | clear | albedo 0.11 in 0.02–0.85 | rough 0.8 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0106 | worn asphalt | neon sign | humid haze | albedo 0.11 in 0.02–0.85 | rough 0.733 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0107 | worn asphalt | neon sign | drizzle | albedo 0.11 in 0.02–0.85 | rough 0.513 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0108 | worn asphalt | neon sign | steady rain | albedo 0.11 in 0.02–0.85 | rough 0.256 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0109 | worn asphalt | neon sign | heavy rain | albedo 0.11 in 0.02–0.85 | rough 0.11 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0110 | worn asphalt | neon sign | monsoon storm | albedo 0.11 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0111 | worn asphalt | neon sign | after rain | albedo 0.11 in 0.02–0.85 | rough 0.212 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0112 | worn asphalt | neon sign | sea fog | albedo 0.11 in 0.02–0.85 | rough 0.602 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0113 | worn asphalt | car headlight | clear | albedo 0.11 in 0.02–0.85 | rough 0.8 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0114 | worn asphalt | car headlight | humid haze | albedo 0.11 in 0.02–0.85 | rough 0.733 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0115 | worn asphalt | car headlight | drizzle | albedo 0.11 in 0.02–0.85 | rough 0.513 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0116 | worn asphalt | car headlight | steady rain | albedo 0.11 in 0.02–0.85 | rough 0.256 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0117 | worn asphalt | car headlight | heavy rain | albedo 0.11 in 0.02–0.85 | rough 0.11 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0118 | worn asphalt | car headlight | monsoon storm | albedo 0.11 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0119 | worn asphalt | car headlight | after rain | albedo 0.11 in 0.02–0.85 | rough 0.212 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0120 | worn asphalt | car headlight | sea fog | albedo 0.11 in 0.02–0.85 | rough 0.602 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0121 | worn asphalt | flashlight | clear | albedo 0.11 in 0.02–0.85 | rough 0.8 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0122 | worn asphalt | flashlight | humid haze | albedo 0.11 in 0.02–0.85 | rough 0.733 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0123 | worn asphalt | flashlight | drizzle | albedo 0.11 in 0.02–0.85 | rough 0.513 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0124 | worn asphalt | flashlight | steady rain | albedo 0.11 in 0.02–0.85 | rough 0.256 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0125 | worn asphalt | flashlight | heavy rain | albedo 0.11 in 0.02–0.85 | rough 0.11 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0126 | worn asphalt | flashlight | monsoon storm | albedo 0.11 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0127 | worn asphalt | flashlight | after rain | albedo 0.11 in 0.02–0.85 | rough 0.212 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0128 | worn asphalt | flashlight | sea fog | albedo 0.11 in 0.02–0.85 | rough 0.602 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0129 | worn asphalt | fire barrel | clear | albedo 0.11 in 0.02–0.85 | rough 0.8 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0130 | worn asphalt | fire barrel | humid haze | albedo 0.11 in 0.02–0.85 | rough 0.733 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0131 | worn asphalt | fire barrel | drizzle | albedo 0.11 in 0.02–0.85 | rough 0.513 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0132 | worn asphalt | fire barrel | steady rain | albedo 0.11 in 0.02–0.85 | rough 0.256 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0133 | worn asphalt | fire barrel | heavy rain | albedo 0.11 in 0.02–0.85 | rough 0.11 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0134 | worn asphalt | fire barrel | monsoon storm | albedo 0.11 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0135 | worn asphalt | fire barrel | after rain | albedo 0.11 in 0.02–0.85 | rough 0.212 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0136 | worn asphalt | fire barrel | sea fog | albedo 0.11 in 0.02–0.85 | rough 0.602 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0137 | worn asphalt | lightning | clear | albedo 0.11 in 0.02–0.85 | rough 0.8 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0138 | worn asphalt | lightning | humid haze | albedo 0.11 in 0.02–0.85 | rough 0.733 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0139 | worn asphalt | lightning | drizzle | albedo 0.11 in 0.02–0.85 | rough 0.513 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0140 | worn asphalt | lightning | steady rain | albedo 0.11 in 0.02–0.85 | rough 0.256 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0141 | worn asphalt | lightning | heavy rain | albedo 0.11 in 0.02–0.85 | rough 0.11 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0142 | worn asphalt | lightning | monsoon storm | albedo 0.11 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0143 | worn asphalt | lightning | after rain | albedo 0.11 in 0.02–0.85 | rough 0.212 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0144 | worn asphalt | lightning | sea fog | albedo 0.11 in 0.02–0.85 | rough 0.602 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0145 | worn asphalt | moonlight | clear | albedo 0.11 in 0.02–0.85 | rough 0.8 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0146 | worn asphalt | moonlight | humid haze | albedo 0.11 in 0.02–0.85 | rough 0.733 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0147 | worn asphalt | moonlight | drizzle | albedo 0.11 in 0.02–0.85 | rough 0.513 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0148 | worn asphalt | moonlight | steady rain | albedo 0.11 in 0.02–0.85 | rough 0.256 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0149 | worn asphalt | moonlight | heavy rain | albedo 0.11 in 0.02–0.85 | rough 0.11 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0150 | worn asphalt | moonlight | monsoon storm | albedo 0.11 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0151 | worn asphalt | moonlight | after rain | albedo 0.11 in 0.02–0.85 | rough 0.212 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0152 | worn asphalt | moonlight | sea fog | albedo 0.11 in 0.02–0.85 | rough 0.602 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0153 | worn asphalt | emissive window | clear | albedo 0.11 in 0.02–0.85 | rough 0.8 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0154 | worn asphalt | emissive window | humid haze | albedo 0.11 in 0.02–0.85 | rough 0.733 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0155 | worn asphalt | emissive window | drizzle | albedo 0.11 in 0.02–0.85 | rough 0.513 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0156 | worn asphalt | emissive window | steady rain | albedo 0.11 in 0.02–0.85 | rough 0.256 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0157 | worn asphalt | emissive window | heavy rain | albedo 0.11 in 0.02–0.85 | rough 0.11 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0158 | worn asphalt | emissive window | monsoon storm | albedo 0.11 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0159 | worn asphalt | emissive window | after rain | albedo 0.11 in 0.02–0.85 | rough 0.212 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0160 | worn asphalt | emissive window | sea fog | albedo 0.11 in 0.02–0.85 | rough 0.602 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0161 | concrete | sodium streetlight | clear | albedo 0.3 in 0.02–0.85 | rough 0.9 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0162 | concrete | sodium streetlight | humid haze | albedo 0.3 in 0.02–0.85 | rough 0.819 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0163 | concrete | sodium streetlight | drizzle | albedo 0.3 in 0.02–0.85 | rough 0.563 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0164 | concrete | sodium streetlight | steady rain | albedo 0.3 in 0.02–0.85 | rough 0.271 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0165 | concrete | sodium streetlight | heavy rain | albedo 0.3 in 0.02–0.85 | rough 0.113 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0166 | concrete | sodium streetlight | monsoon storm | albedo 0.3 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0167 | concrete | sodium streetlight | after rain | albedo 0.3 in 0.02–0.85 | rough 0.227 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0168 | concrete | sodium streetlight | sea fog | albedo 0.3 in 0.02–0.85 | rough 0.667 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0169 | concrete | LED streetlight | clear | albedo 0.3 in 0.02–0.85 | rough 0.9 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0170 | concrete | LED streetlight | humid haze | albedo 0.3 in 0.02–0.85 | rough 0.819 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0171 | concrete | LED streetlight | drizzle | albedo 0.3 in 0.02–0.85 | rough 0.563 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0172 | concrete | LED streetlight | steady rain | albedo 0.3 in 0.02–0.85 | rough 0.271 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0173 | concrete | LED streetlight | heavy rain | albedo 0.3 in 0.02–0.85 | rough 0.113 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0174 | concrete | LED streetlight | monsoon storm | albedo 0.3 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0175 | concrete | LED streetlight | after rain | albedo 0.3 in 0.02–0.85 | rough 0.227 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0176 | concrete | LED streetlight | sea fog | albedo 0.3 in 0.02–0.85 | rough 0.667 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0177 | concrete | tube light | clear | albedo 0.3 in 0.02–0.85 | rough 0.9 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0178 | concrete | tube light | humid haze | albedo 0.3 in 0.02–0.85 | rough 0.819 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0179 | concrete | tube light | drizzle | albedo 0.3 in 0.02–0.85 | rough 0.563 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0180 | concrete | tube light | steady rain | albedo 0.3 in 0.02–0.85 | rough 0.271 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0181 | concrete | tube light | heavy rain | albedo 0.3 in 0.02–0.85 | rough 0.113 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0182 | concrete | tube light | monsoon storm | albedo 0.3 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0183 | concrete | tube light | after rain | albedo 0.3 in 0.02–0.85 | rough 0.227 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0184 | concrete | tube light | sea fog | albedo 0.3 in 0.02–0.85 | rough 0.667 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0185 | concrete | neon sign | clear | albedo 0.3 in 0.02–0.85 | rough 0.9 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0186 | concrete | neon sign | humid haze | albedo 0.3 in 0.02–0.85 | rough 0.819 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0187 | concrete | neon sign | drizzle | albedo 0.3 in 0.02–0.85 | rough 0.563 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0188 | concrete | neon sign | steady rain | albedo 0.3 in 0.02–0.85 | rough 0.271 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0189 | concrete | neon sign | heavy rain | albedo 0.3 in 0.02–0.85 | rough 0.113 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0190 | concrete | neon sign | monsoon storm | albedo 0.3 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0191 | concrete | neon sign | after rain | albedo 0.3 in 0.02–0.85 | rough 0.227 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0192 | concrete | neon sign | sea fog | albedo 0.3 in 0.02–0.85 | rough 0.667 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0193 | concrete | car headlight | clear | albedo 0.3 in 0.02–0.85 | rough 0.9 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0194 | concrete | car headlight | humid haze | albedo 0.3 in 0.02–0.85 | rough 0.819 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0195 | concrete | car headlight | drizzle | albedo 0.3 in 0.02–0.85 | rough 0.563 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0196 | concrete | car headlight | steady rain | albedo 0.3 in 0.02–0.85 | rough 0.271 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0197 | concrete | car headlight | heavy rain | albedo 0.3 in 0.02–0.85 | rough 0.113 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0198 | concrete | car headlight | monsoon storm | albedo 0.3 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0199 | concrete | car headlight | after rain | albedo 0.3 in 0.02–0.85 | rough 0.227 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0200 | concrete | car headlight | sea fog | albedo 0.3 in 0.02–0.85 | rough 0.667 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0201 | concrete | flashlight | clear | albedo 0.3 in 0.02–0.85 | rough 0.9 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0202 | concrete | flashlight | humid haze | albedo 0.3 in 0.02–0.85 | rough 0.819 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0203 | concrete | flashlight | drizzle | albedo 0.3 in 0.02–0.85 | rough 0.563 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0204 | concrete | flashlight | steady rain | albedo 0.3 in 0.02–0.85 | rough 0.271 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0205 | concrete | flashlight | heavy rain | albedo 0.3 in 0.02–0.85 | rough 0.113 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0206 | concrete | flashlight | monsoon storm | albedo 0.3 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0207 | concrete | flashlight | after rain | albedo 0.3 in 0.02–0.85 | rough 0.227 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0208 | concrete | flashlight | sea fog | albedo 0.3 in 0.02–0.85 | rough 0.667 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0209 | concrete | fire barrel | clear | albedo 0.3 in 0.02–0.85 | rough 0.9 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0210 | concrete | fire barrel | humid haze | albedo 0.3 in 0.02–0.85 | rough 0.819 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0211 | concrete | fire barrel | drizzle | albedo 0.3 in 0.02–0.85 | rough 0.563 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0212 | concrete | fire barrel | steady rain | albedo 0.3 in 0.02–0.85 | rough 0.271 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0213 | concrete | fire barrel | heavy rain | albedo 0.3 in 0.02–0.85 | rough 0.113 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0214 | concrete | fire barrel | monsoon storm | albedo 0.3 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0215 | concrete | fire barrel | after rain | albedo 0.3 in 0.02–0.85 | rough 0.227 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0216 | concrete | fire barrel | sea fog | albedo 0.3 in 0.02–0.85 | rough 0.667 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0217 | concrete | lightning | clear | albedo 0.3 in 0.02–0.85 | rough 0.9 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0218 | concrete | lightning | humid haze | albedo 0.3 in 0.02–0.85 | rough 0.819 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0219 | concrete | lightning | drizzle | albedo 0.3 in 0.02–0.85 | rough 0.563 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0220 | concrete | lightning | steady rain | albedo 0.3 in 0.02–0.85 | rough 0.271 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0221 | concrete | lightning | heavy rain | albedo 0.3 in 0.02–0.85 | rough 0.113 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0222 | concrete | lightning | monsoon storm | albedo 0.3 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0223 | concrete | lightning | after rain | albedo 0.3 in 0.02–0.85 | rough 0.227 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0224 | concrete | lightning | sea fog | albedo 0.3 in 0.02–0.85 | rough 0.667 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0225 | concrete | moonlight | clear | albedo 0.3 in 0.02–0.85 | rough 0.9 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0226 | concrete | moonlight | humid haze | albedo 0.3 in 0.02–0.85 | rough 0.819 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0227 | concrete | moonlight | drizzle | albedo 0.3 in 0.02–0.85 | rough 0.563 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0228 | concrete | moonlight | steady rain | albedo 0.3 in 0.02–0.85 | rough 0.271 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0229 | concrete | moonlight | heavy rain | albedo 0.3 in 0.02–0.85 | rough 0.113 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0230 | concrete | moonlight | monsoon storm | albedo 0.3 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0231 | concrete | moonlight | after rain | albedo 0.3 in 0.02–0.85 | rough 0.227 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0232 | concrete | moonlight | sea fog | albedo 0.3 in 0.02–0.85 | rough 0.667 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0233 | concrete | emissive window | clear | albedo 0.3 in 0.02–0.85 | rough 0.9 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0234 | concrete | emissive window | humid haze | albedo 0.3 in 0.02–0.85 | rough 0.819 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0235 | concrete | emissive window | drizzle | albedo 0.3 in 0.02–0.85 | rough 0.563 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0236 | concrete | emissive window | steady rain | albedo 0.3 in 0.02–0.85 | rough 0.271 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0237 | concrete | emissive window | heavy rain | albedo 0.3 in 0.02–0.85 | rough 0.113 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0238 | concrete | emissive window | monsoon storm | albedo 0.3 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0239 | concrete | emissive window | after rain | albedo 0.3 in 0.02–0.85 | rough 0.227 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0240 | concrete | emissive window | sea fog | albedo 0.3 in 0.02–0.85 | rough 0.667 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0241 | red brick | sodium streetlight | clear | albedo 0.22 in 0.02–0.85 | rough 0.85 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0242 | red brick | sodium streetlight | humid haze | albedo 0.22 in 0.02–0.85 | rough 0.782 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0243 | red brick | sodium streetlight | drizzle | albedo 0.22 in 0.02–0.85 | rough 0.554 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0244 | red brick | sodium streetlight | steady rain | albedo 0.22 in 0.02–0.85 | rough 0.282 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0245 | red brick | sodium streetlight | heavy rain | albedo 0.22 in 0.02–0.85 | rough 0.122 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0246 | red brick | sodium streetlight | monsoon storm | albedo 0.22 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0247 | red brick | sodium streetlight | after rain | albedo 0.22 in 0.02–0.85 | rough 0.231 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0248 | red brick | sodium streetlight | sea fog | albedo 0.22 in 0.02–0.85 | rough 0.646 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0249 | red brick | LED streetlight | clear | albedo 0.22 in 0.02–0.85 | rough 0.85 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0250 | red brick | LED streetlight | humid haze | albedo 0.22 in 0.02–0.85 | rough 0.782 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0251 | red brick | LED streetlight | drizzle | albedo 0.22 in 0.02–0.85 | rough 0.554 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0252 | red brick | LED streetlight | steady rain | albedo 0.22 in 0.02–0.85 | rough 0.282 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0253 | red brick | LED streetlight | heavy rain | albedo 0.22 in 0.02–0.85 | rough 0.122 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0254 | red brick | LED streetlight | monsoon storm | albedo 0.22 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0255 | red brick | LED streetlight | after rain | albedo 0.22 in 0.02–0.85 | rough 0.231 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0256 | red brick | LED streetlight | sea fog | albedo 0.22 in 0.02–0.85 | rough 0.646 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0257 | red brick | tube light | clear | albedo 0.22 in 0.02–0.85 | rough 0.85 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0258 | red brick | tube light | humid haze | albedo 0.22 in 0.02–0.85 | rough 0.782 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0259 | red brick | tube light | drizzle | albedo 0.22 in 0.02–0.85 | rough 0.554 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0260 | red brick | tube light | steady rain | albedo 0.22 in 0.02–0.85 | rough 0.282 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0261 | red brick | tube light | heavy rain | albedo 0.22 in 0.02–0.85 | rough 0.122 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0262 | red brick | tube light | monsoon storm | albedo 0.22 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0263 | red brick | tube light | after rain | albedo 0.22 in 0.02–0.85 | rough 0.231 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0264 | red brick | tube light | sea fog | albedo 0.22 in 0.02–0.85 | rough 0.646 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0265 | red brick | neon sign | clear | albedo 0.22 in 0.02–0.85 | rough 0.85 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0266 | red brick | neon sign | humid haze | albedo 0.22 in 0.02–0.85 | rough 0.782 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0267 | red brick | neon sign | drizzle | albedo 0.22 in 0.02–0.85 | rough 0.554 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0268 | red brick | neon sign | steady rain | albedo 0.22 in 0.02–0.85 | rough 0.282 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0269 | red brick | neon sign | heavy rain | albedo 0.22 in 0.02–0.85 | rough 0.122 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0270 | red brick | neon sign | monsoon storm | albedo 0.22 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0271 | red brick | neon sign | after rain | albedo 0.22 in 0.02–0.85 | rough 0.231 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0272 | red brick | neon sign | sea fog | albedo 0.22 in 0.02–0.85 | rough 0.646 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0273 | red brick | car headlight | clear | albedo 0.22 in 0.02–0.85 | rough 0.85 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0274 | red brick | car headlight | humid haze | albedo 0.22 in 0.02–0.85 | rough 0.782 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0275 | red brick | car headlight | drizzle | albedo 0.22 in 0.02–0.85 | rough 0.554 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0276 | red brick | car headlight | steady rain | albedo 0.22 in 0.02–0.85 | rough 0.282 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0277 | red brick | car headlight | heavy rain | albedo 0.22 in 0.02–0.85 | rough 0.122 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0278 | red brick | car headlight | monsoon storm | albedo 0.22 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0279 | red brick | car headlight | after rain | albedo 0.22 in 0.02–0.85 | rough 0.231 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0280 | red brick | car headlight | sea fog | albedo 0.22 in 0.02–0.85 | rough 0.646 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0281 | red brick | flashlight | clear | albedo 0.22 in 0.02–0.85 | rough 0.85 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0282 | red brick | flashlight | humid haze | albedo 0.22 in 0.02–0.85 | rough 0.782 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0283 | red brick | flashlight | drizzle | albedo 0.22 in 0.02–0.85 | rough 0.554 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0284 | red brick | flashlight | steady rain | albedo 0.22 in 0.02–0.85 | rough 0.282 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0285 | red brick | flashlight | heavy rain | albedo 0.22 in 0.02–0.85 | rough 0.122 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0286 | red brick | flashlight | monsoon storm | albedo 0.22 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0287 | red brick | flashlight | after rain | albedo 0.22 in 0.02–0.85 | rough 0.231 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0288 | red brick | flashlight | sea fog | albedo 0.22 in 0.02–0.85 | rough 0.646 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0289 | red brick | fire barrel | clear | albedo 0.22 in 0.02–0.85 | rough 0.85 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0290 | red brick | fire barrel | humid haze | albedo 0.22 in 0.02–0.85 | rough 0.782 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0291 | red brick | fire barrel | drizzle | albedo 0.22 in 0.02–0.85 | rough 0.554 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0292 | red brick | fire barrel | steady rain | albedo 0.22 in 0.02–0.85 | rough 0.282 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0293 | red brick | fire barrel | heavy rain | albedo 0.22 in 0.02–0.85 | rough 0.122 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0294 | red brick | fire barrel | monsoon storm | albedo 0.22 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0295 | red brick | fire barrel | after rain | albedo 0.22 in 0.02–0.85 | rough 0.231 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0296 | red brick | fire barrel | sea fog | albedo 0.22 in 0.02–0.85 | rough 0.646 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0297 | red brick | lightning | clear | albedo 0.22 in 0.02–0.85 | rough 0.85 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0298 | red brick | lightning | humid haze | albedo 0.22 in 0.02–0.85 | rough 0.782 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0299 | red brick | lightning | drizzle | albedo 0.22 in 0.02–0.85 | rough 0.554 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0300 | red brick | lightning | steady rain | albedo 0.22 in 0.02–0.85 | rough 0.282 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0301 | red brick | lightning | heavy rain | albedo 0.22 in 0.02–0.85 | rough 0.122 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0302 | red brick | lightning | monsoon storm | albedo 0.22 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0303 | red brick | lightning | after rain | albedo 0.22 in 0.02–0.85 | rough 0.231 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0304 | red brick | lightning | sea fog | albedo 0.22 in 0.02–0.85 | rough 0.646 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0305 | red brick | moonlight | clear | albedo 0.22 in 0.02–0.85 | rough 0.85 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0306 | red brick | moonlight | humid haze | albedo 0.22 in 0.02–0.85 | rough 0.782 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0307 | red brick | moonlight | drizzle | albedo 0.22 in 0.02–0.85 | rough 0.554 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0308 | red brick | moonlight | steady rain | albedo 0.22 in 0.02–0.85 | rough 0.282 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0309 | red brick | moonlight | heavy rain | albedo 0.22 in 0.02–0.85 | rough 0.122 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0310 | red brick | moonlight | monsoon storm | albedo 0.22 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0311 | red brick | moonlight | after rain | albedo 0.22 in 0.02–0.85 | rough 0.231 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0312 | red brick | moonlight | sea fog | albedo 0.22 in 0.02–0.85 | rough 0.646 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0313 | red brick | emissive window | clear | albedo 0.22 in 0.02–0.85 | rough 0.85 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0314 | red brick | emissive window | humid haze | albedo 0.22 in 0.02–0.85 | rough 0.782 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0315 | red brick | emissive window | drizzle | albedo 0.22 in 0.02–0.85 | rough 0.554 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0316 | red brick | emissive window | steady rain | albedo 0.22 in 0.02–0.85 | rough 0.282 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0317 | red brick | emissive window | heavy rain | albedo 0.22 in 0.02–0.85 | rough 0.122 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0318 | red brick | emissive window | monsoon storm | albedo 0.22 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0319 | red brick | emissive window | after rain | albedo 0.22 in 0.02–0.85 | rough 0.231 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0320 | red brick | emissive window | sea fog | albedo 0.22 in 0.02–0.85 | rough 0.646 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0321 | lime plaster | sodium streetlight | clear | albedo 0.55 in 0.02–0.85 | rough 0.92 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0322 | lime plaster | sodium streetlight | humid haze | albedo 0.55 in 0.02–0.85 | rough 0.848 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0323 | lime plaster | sodium streetlight | drizzle | albedo 0.55 in 0.02–0.85 | rough 0.603 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0324 | lime plaster | sodium streetlight | steady rain | albedo 0.55 in 0.02–0.85 | rough 0.308 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0325 | lime plaster | sodium streetlight | heavy rain | albedo 0.55 in 0.02–0.85 | rough 0.132 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0326 | lime plaster | sodium streetlight | monsoon storm | albedo 0.55 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0327 | lime plaster | sodium streetlight | after rain | albedo 0.55 in 0.02–0.85 | rough 0.251 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0328 | lime plaster | sodium streetlight | sea fog | albedo 0.55 in 0.02–0.85 | rough 0.701 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0329 | lime plaster | LED streetlight | clear | albedo 0.55 in 0.02–0.85 | rough 0.92 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0330 | lime plaster | LED streetlight | humid haze | albedo 0.55 in 0.02–0.85 | rough 0.848 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0331 | lime plaster | LED streetlight | drizzle | albedo 0.55 in 0.02–0.85 | rough 0.603 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0332 | lime plaster | LED streetlight | steady rain | albedo 0.55 in 0.02–0.85 | rough 0.308 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0333 | lime plaster | LED streetlight | heavy rain | albedo 0.55 in 0.02–0.85 | rough 0.132 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0334 | lime plaster | LED streetlight | monsoon storm | albedo 0.55 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0335 | lime plaster | LED streetlight | after rain | albedo 0.55 in 0.02–0.85 | rough 0.251 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0336 | lime plaster | LED streetlight | sea fog | albedo 0.55 in 0.02–0.85 | rough 0.701 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0337 | lime plaster | tube light | clear | albedo 0.55 in 0.02–0.85 | rough 0.92 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0338 | lime plaster | tube light | humid haze | albedo 0.55 in 0.02–0.85 | rough 0.848 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0339 | lime plaster | tube light | drizzle | albedo 0.55 in 0.02–0.85 | rough 0.603 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0340 | lime plaster | tube light | steady rain | albedo 0.55 in 0.02–0.85 | rough 0.308 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0341 | lime plaster | tube light | heavy rain | albedo 0.55 in 0.02–0.85 | rough 0.132 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0342 | lime plaster | tube light | monsoon storm | albedo 0.55 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0343 | lime plaster | tube light | after rain | albedo 0.55 in 0.02–0.85 | rough 0.251 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0344 | lime plaster | tube light | sea fog | albedo 0.55 in 0.02–0.85 | rough 0.701 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0345 | lime plaster | neon sign | clear | albedo 0.55 in 0.02–0.85 | rough 0.92 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0346 | lime plaster | neon sign | humid haze | albedo 0.55 in 0.02–0.85 | rough 0.848 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0347 | lime plaster | neon sign | drizzle | albedo 0.55 in 0.02–0.85 | rough 0.603 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0348 | lime plaster | neon sign | steady rain | albedo 0.55 in 0.02–0.85 | rough 0.308 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0349 | lime plaster | neon sign | heavy rain | albedo 0.55 in 0.02–0.85 | rough 0.132 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0350 | lime plaster | neon sign | monsoon storm | albedo 0.55 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0351 | lime plaster | neon sign | after rain | albedo 0.55 in 0.02–0.85 | rough 0.251 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0352 | lime plaster | neon sign | sea fog | albedo 0.55 in 0.02–0.85 | rough 0.701 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0353 | lime plaster | car headlight | clear | albedo 0.55 in 0.02–0.85 | rough 0.92 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0354 | lime plaster | car headlight | humid haze | albedo 0.55 in 0.02–0.85 | rough 0.848 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0355 | lime plaster | car headlight | drizzle | albedo 0.55 in 0.02–0.85 | rough 0.603 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0356 | lime plaster | car headlight | steady rain | albedo 0.55 in 0.02–0.85 | rough 0.308 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0357 | lime plaster | car headlight | heavy rain | albedo 0.55 in 0.02–0.85 | rough 0.132 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0358 | lime plaster | car headlight | monsoon storm | albedo 0.55 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0359 | lime plaster | car headlight | after rain | albedo 0.55 in 0.02–0.85 | rough 0.251 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0360 | lime plaster | car headlight | sea fog | albedo 0.55 in 0.02–0.85 | rough 0.701 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0361 | lime plaster | flashlight | clear | albedo 0.55 in 0.02–0.85 | rough 0.92 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0362 | lime plaster | flashlight | humid haze | albedo 0.55 in 0.02–0.85 | rough 0.848 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0363 | lime plaster | flashlight | drizzle | albedo 0.55 in 0.02–0.85 | rough 0.603 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0364 | lime plaster | flashlight | steady rain | albedo 0.55 in 0.02–0.85 | rough 0.308 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0365 | lime plaster | flashlight | heavy rain | albedo 0.55 in 0.02–0.85 | rough 0.132 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0366 | lime plaster | flashlight | monsoon storm | albedo 0.55 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0367 | lime plaster | flashlight | after rain | albedo 0.55 in 0.02–0.85 | rough 0.251 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0368 | lime plaster | flashlight | sea fog | albedo 0.55 in 0.02–0.85 | rough 0.701 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0369 | lime plaster | fire barrel | clear | albedo 0.55 in 0.02–0.85 | rough 0.92 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0370 | lime plaster | fire barrel | humid haze | albedo 0.55 in 0.02–0.85 | rough 0.848 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0371 | lime plaster | fire barrel | drizzle | albedo 0.55 in 0.02–0.85 | rough 0.603 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0372 | lime plaster | fire barrel | steady rain | albedo 0.55 in 0.02–0.85 | rough 0.308 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0373 | lime plaster | fire barrel | heavy rain | albedo 0.55 in 0.02–0.85 | rough 0.132 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0374 | lime plaster | fire barrel | monsoon storm | albedo 0.55 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0375 | lime plaster | fire barrel | after rain | albedo 0.55 in 0.02–0.85 | rough 0.251 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0376 | lime plaster | fire barrel | sea fog | albedo 0.55 in 0.02–0.85 | rough 0.701 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0377 | lime plaster | lightning | clear | albedo 0.55 in 0.02–0.85 | rough 0.92 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0378 | lime plaster | lightning | humid haze | albedo 0.55 in 0.02–0.85 | rough 0.848 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0379 | lime plaster | lightning | drizzle | albedo 0.55 in 0.02–0.85 | rough 0.603 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0380 | lime plaster | lightning | steady rain | albedo 0.55 in 0.02–0.85 | rough 0.308 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0381 | lime plaster | lightning | heavy rain | albedo 0.55 in 0.02–0.85 | rough 0.132 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0382 | lime plaster | lightning | monsoon storm | albedo 0.55 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0383 | lime plaster | lightning | after rain | albedo 0.55 in 0.02–0.85 | rough 0.251 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0384 | lime plaster | lightning | sea fog | albedo 0.55 in 0.02–0.85 | rough 0.701 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0385 | lime plaster | moonlight | clear | albedo 0.55 in 0.02–0.85 | rough 0.92 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0386 | lime plaster | moonlight | humid haze | albedo 0.55 in 0.02–0.85 | rough 0.848 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0387 | lime plaster | moonlight | drizzle | albedo 0.55 in 0.02–0.85 | rough 0.603 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0388 | lime plaster | moonlight | steady rain | albedo 0.55 in 0.02–0.85 | rough 0.308 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0389 | lime plaster | moonlight | heavy rain | albedo 0.55 in 0.02–0.85 | rough 0.132 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0390 | lime plaster | moonlight | monsoon storm | albedo 0.55 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0391 | lime plaster | moonlight | after rain | albedo 0.55 in 0.02–0.85 | rough 0.251 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0392 | lime plaster | moonlight | sea fog | albedo 0.55 in 0.02–0.85 | rough 0.701 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0393 | lime plaster | emissive window | clear | albedo 0.55 in 0.02–0.85 | rough 0.92 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0394 | lime plaster | emissive window | humid haze | albedo 0.55 in 0.02–0.85 | rough 0.848 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0395 | lime plaster | emissive window | drizzle | albedo 0.55 in 0.02–0.85 | rough 0.603 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0396 | lime plaster | emissive window | steady rain | albedo 0.55 in 0.02–0.85 | rough 0.308 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0397 | lime plaster | emissive window | heavy rain | albedo 0.55 in 0.02–0.85 | rough 0.132 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0398 | lime plaster | emissive window | monsoon storm | albedo 0.55 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0399 | lime plaster | emissive window | after rain | albedo 0.55 in 0.02–0.85 | rough 0.251 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0400 | lime plaster | emissive window | sea fog | albedo 0.55 in 0.02–0.85 | rough 0.701 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0401 | corrugated tin | sodium streetlight | clear | albedo 0.45 in 0.02–0.85 | rough 0.45 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0402 | corrugated tin | sodium streetlight | humid haze | albedo 0.45 in 0.02–0.85 | rough 0.41 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0403 | corrugated tin | sodium streetlight | drizzle | albedo 0.45 in 0.02–0.85 | rough 0.284 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0404 | corrugated tin | sodium streetlight | steady rain | albedo 0.45 in 0.02–0.85 | rough 0.142 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0405 | corrugated tin | sodium streetlight | heavy rain | albedo 0.45 in 0.02–0.85 | rough 0.068 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0406 | corrugated tin | sodium streetlight | monsoon storm | albedo 0.45 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0407 | corrugated tin | sodium streetlight | after rain | albedo 0.45 in 0.02–0.85 | rough 0.122 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0408 | corrugated tin | sodium streetlight | sea fog | albedo 0.45 in 0.02–0.85 | rough 0.335 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0409 | corrugated tin | LED streetlight | clear | albedo 0.45 in 0.02–0.85 | rough 0.45 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0410 | corrugated tin | LED streetlight | humid haze | albedo 0.45 in 0.02–0.85 | rough 0.41 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0411 | corrugated tin | LED streetlight | drizzle | albedo 0.45 in 0.02–0.85 | rough 0.284 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0412 | corrugated tin | LED streetlight | steady rain | albedo 0.45 in 0.02–0.85 | rough 0.142 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0413 | corrugated tin | LED streetlight | heavy rain | albedo 0.45 in 0.02–0.85 | rough 0.068 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0414 | corrugated tin | LED streetlight | monsoon storm | albedo 0.45 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0415 | corrugated tin | LED streetlight | after rain | albedo 0.45 in 0.02–0.85 | rough 0.122 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0416 | corrugated tin | LED streetlight | sea fog | albedo 0.45 in 0.02–0.85 | rough 0.335 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0417 | corrugated tin | tube light | clear | albedo 0.45 in 0.02–0.85 | rough 0.45 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0418 | corrugated tin | tube light | humid haze | albedo 0.45 in 0.02–0.85 | rough 0.41 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0419 | corrugated tin | tube light | drizzle | albedo 0.45 in 0.02–0.85 | rough 0.284 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0420 | corrugated tin | tube light | steady rain | albedo 0.45 in 0.02–0.85 | rough 0.142 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0421 | corrugated tin | tube light | heavy rain | albedo 0.45 in 0.02–0.85 | rough 0.068 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0422 | corrugated tin | tube light | monsoon storm | albedo 0.45 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0423 | corrugated tin | tube light | after rain | albedo 0.45 in 0.02–0.85 | rough 0.122 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0424 | corrugated tin | tube light | sea fog | albedo 0.45 in 0.02–0.85 | rough 0.335 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0425 | corrugated tin | neon sign | clear | albedo 0.45 in 0.02–0.85 | rough 0.45 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0426 | corrugated tin | neon sign | humid haze | albedo 0.45 in 0.02–0.85 | rough 0.41 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0427 | corrugated tin | neon sign | drizzle | albedo 0.45 in 0.02–0.85 | rough 0.284 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0428 | corrugated tin | neon sign | steady rain | albedo 0.45 in 0.02–0.85 | rough 0.142 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0429 | corrugated tin | neon sign | heavy rain | albedo 0.45 in 0.02–0.85 | rough 0.068 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0430 | corrugated tin | neon sign | monsoon storm | albedo 0.45 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0431 | corrugated tin | neon sign | after rain | albedo 0.45 in 0.02–0.85 | rough 0.122 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0432 | corrugated tin | neon sign | sea fog | albedo 0.45 in 0.02–0.85 | rough 0.335 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0433 | corrugated tin | car headlight | clear | albedo 0.45 in 0.02–0.85 | rough 0.45 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0434 | corrugated tin | car headlight | humid haze | albedo 0.45 in 0.02–0.85 | rough 0.41 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0435 | corrugated tin | car headlight | drizzle | albedo 0.45 in 0.02–0.85 | rough 0.284 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0436 | corrugated tin | car headlight | steady rain | albedo 0.45 in 0.02–0.85 | rough 0.142 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0437 | corrugated tin | car headlight | heavy rain | albedo 0.45 in 0.02–0.85 | rough 0.068 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0438 | corrugated tin | car headlight | monsoon storm | albedo 0.45 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0439 | corrugated tin | car headlight | after rain | albedo 0.45 in 0.02–0.85 | rough 0.122 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0440 | corrugated tin | car headlight | sea fog | albedo 0.45 in 0.02–0.85 | rough 0.335 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0441 | corrugated tin | flashlight | clear | albedo 0.45 in 0.02–0.85 | rough 0.45 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0442 | corrugated tin | flashlight | humid haze | albedo 0.45 in 0.02–0.85 | rough 0.41 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0443 | corrugated tin | flashlight | drizzle | albedo 0.45 in 0.02–0.85 | rough 0.284 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0444 | corrugated tin | flashlight | steady rain | albedo 0.45 in 0.02–0.85 | rough 0.142 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0445 | corrugated tin | flashlight | heavy rain | albedo 0.45 in 0.02–0.85 | rough 0.068 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0446 | corrugated tin | flashlight | monsoon storm | albedo 0.45 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0447 | corrugated tin | flashlight | after rain | albedo 0.45 in 0.02–0.85 | rough 0.122 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0448 | corrugated tin | flashlight | sea fog | albedo 0.45 in 0.02–0.85 | rough 0.335 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0449 | corrugated tin | fire barrel | clear | albedo 0.45 in 0.02–0.85 | rough 0.45 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0450 | corrugated tin | fire barrel | humid haze | albedo 0.45 in 0.02–0.85 | rough 0.41 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0451 | corrugated tin | fire barrel | drizzle | albedo 0.45 in 0.02–0.85 | rough 0.284 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0452 | corrugated tin | fire barrel | steady rain | albedo 0.45 in 0.02–0.85 | rough 0.142 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0453 | corrugated tin | fire barrel | heavy rain | albedo 0.45 in 0.02–0.85 | rough 0.068 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0454 | corrugated tin | fire barrel | monsoon storm | albedo 0.45 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0455 | corrugated tin | fire barrel | after rain | albedo 0.45 in 0.02–0.85 | rough 0.122 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0456 | corrugated tin | fire barrel | sea fog | albedo 0.45 in 0.02–0.85 | rough 0.335 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0457 | corrugated tin | lightning | clear | albedo 0.45 in 0.02–0.85 | rough 0.45 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0458 | corrugated tin | lightning | humid haze | albedo 0.45 in 0.02–0.85 | rough 0.41 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0459 | corrugated tin | lightning | drizzle | albedo 0.45 in 0.02–0.85 | rough 0.284 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0460 | corrugated tin | lightning | steady rain | albedo 0.45 in 0.02–0.85 | rough 0.142 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0461 | corrugated tin | lightning | heavy rain | albedo 0.45 in 0.02–0.85 | rough 0.068 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0462 | corrugated tin | lightning | monsoon storm | albedo 0.45 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0463 | corrugated tin | lightning | after rain | albedo 0.45 in 0.02–0.85 | rough 0.122 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0464 | corrugated tin | lightning | sea fog | albedo 0.45 in 0.02–0.85 | rough 0.335 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0465 | corrugated tin | moonlight | clear | albedo 0.45 in 0.02–0.85 | rough 0.45 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0466 | corrugated tin | moonlight | humid haze | albedo 0.45 in 0.02–0.85 | rough 0.41 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0467 | corrugated tin | moonlight | drizzle | albedo 0.45 in 0.02–0.85 | rough 0.284 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0468 | corrugated tin | moonlight | steady rain | albedo 0.45 in 0.02–0.85 | rough 0.142 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0469 | corrugated tin | moonlight | heavy rain | albedo 0.45 in 0.02–0.85 | rough 0.068 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0470 | corrugated tin | moonlight | monsoon storm | albedo 0.45 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0471 | corrugated tin | moonlight | after rain | albedo 0.45 in 0.02–0.85 | rough 0.122 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0472 | corrugated tin | moonlight | sea fog | albedo 0.45 in 0.02–0.85 | rough 0.335 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0473 | corrugated tin | emissive window | clear | albedo 0.45 in 0.02–0.85 | rough 0.45 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0474 | corrugated tin | emissive window | humid haze | albedo 0.45 in 0.02–0.85 | rough 0.41 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0475 | corrugated tin | emissive window | drizzle | albedo 0.45 in 0.02–0.85 | rough 0.284 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0476 | corrugated tin | emissive window | steady rain | albedo 0.45 in 0.02–0.85 | rough 0.142 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0477 | corrugated tin | emissive window | heavy rain | albedo 0.45 in 0.02–0.85 | rough 0.068 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0478 | corrugated tin | emissive window | monsoon storm | albedo 0.45 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0479 | corrugated tin | emissive window | after rain | albedo 0.45 in 0.02–0.85 | rough 0.122 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0480 | corrugated tin | emissive window | sea fog | albedo 0.45 in 0.02–0.85 | rough 0.335 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0481 | rusted steel | sodium streetlight | clear | albedo 0.25 in 0.02–0.85 | rough 0.75 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0482 | rusted steel | sodium streetlight | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.673 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0483 | rusted steel | sodium streetlight | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.446 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0484 | rusted steel | sodium streetlight | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.2 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0485 | rusted steel | sodium streetlight | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.082 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0486 | rusted steel | sodium streetlight | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0487 | rusted steel | sodium streetlight | after rain | albedo 0.25 in 0.02–0.85 | rough 0.174 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0488 | rusted steel | sodium streetlight | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.539 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0489 | rusted steel | LED streetlight | clear | albedo 0.25 in 0.02–0.85 | rough 0.75 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0490 | rusted steel | LED streetlight | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.673 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0491 | rusted steel | LED streetlight | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.446 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0492 | rusted steel | LED streetlight | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.2 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0493 | rusted steel | LED streetlight | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.082 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0494 | rusted steel | LED streetlight | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0495 | rusted steel | LED streetlight | after rain | albedo 0.25 in 0.02–0.85 | rough 0.174 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0496 | rusted steel | LED streetlight | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.539 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0497 | rusted steel | tube light | clear | albedo 0.25 in 0.02–0.85 | rough 0.75 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0498 | rusted steel | tube light | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.673 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0499 | rusted steel | tube light | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.446 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0500 | rusted steel | tube light | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.2 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0501 | rusted steel | tube light | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.082 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0502 | rusted steel | tube light | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0503 | rusted steel | tube light | after rain | albedo 0.25 in 0.02–0.85 | rough 0.174 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0504 | rusted steel | tube light | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.539 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0505 | rusted steel | neon sign | clear | albedo 0.25 in 0.02–0.85 | rough 0.75 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0506 | rusted steel | neon sign | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.673 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0507 | rusted steel | neon sign | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.446 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0508 | rusted steel | neon sign | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.2 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0509 | rusted steel | neon sign | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.082 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0510 | rusted steel | neon sign | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0511 | rusted steel | neon sign | after rain | albedo 0.25 in 0.02–0.85 | rough 0.174 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0512 | rusted steel | neon sign | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.539 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0513 | rusted steel | car headlight | clear | albedo 0.25 in 0.02–0.85 | rough 0.75 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0514 | rusted steel | car headlight | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.673 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0515 | rusted steel | car headlight | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.446 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0516 | rusted steel | car headlight | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.2 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0517 | rusted steel | car headlight | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.082 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0518 | rusted steel | car headlight | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0519 | rusted steel | car headlight | after rain | albedo 0.25 in 0.02–0.85 | rough 0.174 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0520 | rusted steel | car headlight | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.539 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0521 | rusted steel | flashlight | clear | albedo 0.25 in 0.02–0.85 | rough 0.75 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0522 | rusted steel | flashlight | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.673 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0523 | rusted steel | flashlight | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.446 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0524 | rusted steel | flashlight | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.2 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0525 | rusted steel | flashlight | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.082 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0526 | rusted steel | flashlight | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0527 | rusted steel | flashlight | after rain | albedo 0.25 in 0.02–0.85 | rough 0.174 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0528 | rusted steel | flashlight | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.539 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0529 | rusted steel | fire barrel | clear | albedo 0.25 in 0.02–0.85 | rough 0.75 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0530 | rusted steel | fire barrel | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.673 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0531 | rusted steel | fire barrel | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.446 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0532 | rusted steel | fire barrel | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.2 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0533 | rusted steel | fire barrel | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.082 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0534 | rusted steel | fire barrel | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0535 | rusted steel | fire barrel | after rain | albedo 0.25 in 0.02–0.85 | rough 0.174 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0536 | rusted steel | fire barrel | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.539 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0537 | rusted steel | lightning | clear | albedo 0.25 in 0.02–0.85 | rough 0.75 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0538 | rusted steel | lightning | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.673 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0539 | rusted steel | lightning | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.446 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0540 | rusted steel | lightning | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.2 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0541 | rusted steel | lightning | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.082 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0542 | rusted steel | lightning | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0543 | rusted steel | lightning | after rain | albedo 0.25 in 0.02–0.85 | rough 0.174 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0544 | rusted steel | lightning | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.539 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0545 | rusted steel | moonlight | clear | albedo 0.25 in 0.02–0.85 | rough 0.75 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0546 | rusted steel | moonlight | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.673 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0547 | rusted steel | moonlight | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.446 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0548 | rusted steel | moonlight | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.2 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0549 | rusted steel | moonlight | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.082 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0550 | rusted steel | moonlight | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0551 | rusted steel | moonlight | after rain | albedo 0.25 in 0.02–0.85 | rough 0.174 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0552 | rusted steel | moonlight | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.539 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0553 | rusted steel | emissive window | clear | albedo 0.25 in 0.02–0.85 | rough 0.75 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0554 | rusted steel | emissive window | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.673 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0555 | rusted steel | emissive window | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.446 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0556 | rusted steel | emissive window | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.2 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0557 | rusted steel | emissive window | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.082 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0558 | rusted steel | emissive window | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0559 | rusted steel | emissive window | after rain | albedo 0.25 in 0.02–0.85 | rough 0.174 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0560 | rusted steel | emissive window | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.539 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0561 | painted steel | sodium streetlight | clear | albedo 0.35 in 0.02–0.85 | rough 0.5 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0562 | painted steel | sodium streetlight | humid haze | albedo 0.35 in 0.02–0.85 | rough 0.453 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0563 | painted steel | sodium streetlight | drizzle | albedo 0.35 in 0.02–0.85 | rough 0.31 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0564 | painted steel | sodium streetlight | steady rain | albedo 0.35 in 0.02–0.85 | rough 0.151 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0565 | painted steel | sodium streetlight | heavy rain | albedo 0.35 in 0.02–0.85 | rough 0.07 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0566 | painted steel | sodium streetlight | monsoon storm | albedo 0.35 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0567 | painted steel | sodium streetlight | after rain | albedo 0.35 in 0.02–0.85 | rough 0.131 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0568 | painted steel | sodium streetlight | sea fog | albedo 0.35 in 0.02–0.85 | rough 0.369 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0569 | painted steel | LED streetlight | clear | albedo 0.35 in 0.02–0.85 | rough 0.5 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0570 | painted steel | LED streetlight | humid haze | albedo 0.35 in 0.02–0.85 | rough 0.453 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0571 | painted steel | LED streetlight | drizzle | albedo 0.35 in 0.02–0.85 | rough 0.31 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0572 | painted steel | LED streetlight | steady rain | albedo 0.35 in 0.02–0.85 | rough 0.151 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0573 | painted steel | LED streetlight | heavy rain | albedo 0.35 in 0.02–0.85 | rough 0.07 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0574 | painted steel | LED streetlight | monsoon storm | albedo 0.35 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0575 | painted steel | LED streetlight | after rain | albedo 0.35 in 0.02–0.85 | rough 0.131 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0576 | painted steel | LED streetlight | sea fog | albedo 0.35 in 0.02–0.85 | rough 0.369 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0577 | painted steel | tube light | clear | albedo 0.35 in 0.02–0.85 | rough 0.5 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0578 | painted steel | tube light | humid haze | albedo 0.35 in 0.02–0.85 | rough 0.453 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0579 | painted steel | tube light | drizzle | albedo 0.35 in 0.02–0.85 | rough 0.31 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0580 | painted steel | tube light | steady rain | albedo 0.35 in 0.02–0.85 | rough 0.151 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0581 | painted steel | tube light | heavy rain | albedo 0.35 in 0.02–0.85 | rough 0.07 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0582 | painted steel | tube light | monsoon storm | albedo 0.35 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0583 | painted steel | tube light | after rain | albedo 0.35 in 0.02–0.85 | rough 0.131 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0584 | painted steel | tube light | sea fog | albedo 0.35 in 0.02–0.85 | rough 0.369 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0585 | painted steel | neon sign | clear | albedo 0.35 in 0.02–0.85 | rough 0.5 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0586 | painted steel | neon sign | humid haze | albedo 0.35 in 0.02–0.85 | rough 0.453 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0587 | painted steel | neon sign | drizzle | albedo 0.35 in 0.02–0.85 | rough 0.31 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0588 | painted steel | neon sign | steady rain | albedo 0.35 in 0.02–0.85 | rough 0.151 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0589 | painted steel | neon sign | heavy rain | albedo 0.35 in 0.02–0.85 | rough 0.07 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0590 | painted steel | neon sign | monsoon storm | albedo 0.35 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0591 | painted steel | neon sign | after rain | albedo 0.35 in 0.02–0.85 | rough 0.131 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0592 | painted steel | neon sign | sea fog | albedo 0.35 in 0.02–0.85 | rough 0.369 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0593 | painted steel | car headlight | clear | albedo 0.35 in 0.02–0.85 | rough 0.5 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0594 | painted steel | car headlight | humid haze | albedo 0.35 in 0.02–0.85 | rough 0.453 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0595 | painted steel | car headlight | drizzle | albedo 0.35 in 0.02–0.85 | rough 0.31 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0596 | painted steel | car headlight | steady rain | albedo 0.35 in 0.02–0.85 | rough 0.151 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0597 | painted steel | car headlight | heavy rain | albedo 0.35 in 0.02–0.85 | rough 0.07 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0598 | painted steel | car headlight | monsoon storm | albedo 0.35 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0599 | painted steel | car headlight | after rain | albedo 0.35 in 0.02–0.85 | rough 0.131 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0600 | painted steel | car headlight | sea fog | albedo 0.35 in 0.02–0.85 | rough 0.369 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0601 | painted steel | flashlight | clear | albedo 0.35 in 0.02–0.85 | rough 0.5 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0602 | painted steel | flashlight | humid haze | albedo 0.35 in 0.02–0.85 | rough 0.453 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0603 | painted steel | flashlight | drizzle | albedo 0.35 in 0.02–0.85 | rough 0.31 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0604 | painted steel | flashlight | steady rain | albedo 0.35 in 0.02–0.85 | rough 0.151 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0605 | painted steel | flashlight | heavy rain | albedo 0.35 in 0.02–0.85 | rough 0.07 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0606 | painted steel | flashlight | monsoon storm | albedo 0.35 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0607 | painted steel | flashlight | after rain | albedo 0.35 in 0.02–0.85 | rough 0.131 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0608 | painted steel | flashlight | sea fog | albedo 0.35 in 0.02–0.85 | rough 0.369 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0609 | painted steel | fire barrel | clear | albedo 0.35 in 0.02–0.85 | rough 0.5 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0610 | painted steel | fire barrel | humid haze | albedo 0.35 in 0.02–0.85 | rough 0.453 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0611 | painted steel | fire barrel | drizzle | albedo 0.35 in 0.02–0.85 | rough 0.31 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0612 | painted steel | fire barrel | steady rain | albedo 0.35 in 0.02–0.85 | rough 0.151 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0613 | painted steel | fire barrel | heavy rain | albedo 0.35 in 0.02–0.85 | rough 0.07 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0614 | painted steel | fire barrel | monsoon storm | albedo 0.35 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0615 | painted steel | fire barrel | after rain | albedo 0.35 in 0.02–0.85 | rough 0.131 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0616 | painted steel | fire barrel | sea fog | albedo 0.35 in 0.02–0.85 | rough 0.369 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0617 | painted steel | lightning | clear | albedo 0.35 in 0.02–0.85 | rough 0.5 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0618 | painted steel | lightning | humid haze | albedo 0.35 in 0.02–0.85 | rough 0.453 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0619 | painted steel | lightning | drizzle | albedo 0.35 in 0.02–0.85 | rough 0.31 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0620 | painted steel | lightning | steady rain | albedo 0.35 in 0.02–0.85 | rough 0.151 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0621 | painted steel | lightning | heavy rain | albedo 0.35 in 0.02–0.85 | rough 0.07 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0622 | painted steel | lightning | monsoon storm | albedo 0.35 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0623 | painted steel | lightning | after rain | albedo 0.35 in 0.02–0.85 | rough 0.131 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0624 | painted steel | lightning | sea fog | albedo 0.35 in 0.02–0.85 | rough 0.369 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0625 | painted steel | moonlight | clear | albedo 0.35 in 0.02–0.85 | rough 0.5 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0626 | painted steel | moonlight | humid haze | albedo 0.35 in 0.02–0.85 | rough 0.453 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0627 | painted steel | moonlight | drizzle | albedo 0.35 in 0.02–0.85 | rough 0.31 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0628 | painted steel | moonlight | steady rain | albedo 0.35 in 0.02–0.85 | rough 0.151 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0629 | painted steel | moonlight | heavy rain | albedo 0.35 in 0.02–0.85 | rough 0.07 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0630 | painted steel | moonlight | monsoon storm | albedo 0.35 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0631 | painted steel | moonlight | after rain | albedo 0.35 in 0.02–0.85 | rough 0.131 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0632 | painted steel | moonlight | sea fog | albedo 0.35 in 0.02–0.85 | rough 0.369 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0633 | painted steel | emissive window | clear | albedo 0.35 in 0.02–0.85 | rough 0.5 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0634 | painted steel | emissive window | humid haze | albedo 0.35 in 0.02–0.85 | rough 0.453 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0635 | painted steel | emissive window | drizzle | albedo 0.35 in 0.02–0.85 | rough 0.31 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0636 | painted steel | emissive window | steady rain | albedo 0.35 in 0.02–0.85 | rough 0.151 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0637 | painted steel | emissive window | heavy rain | albedo 0.35 in 0.02–0.85 | rough 0.07 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0638 | painted steel | emissive window | monsoon storm | albedo 0.35 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0639 | painted steel | emissive window | after rain | albedo 0.35 in 0.02–0.85 | rough 0.131 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0640 | painted steel | emissive window | sea fog | albedo 0.35 in 0.02–0.85 | rough 0.369 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0641 | glass | sodium streetlight | clear | albedo 0.04 in 0.02–0.85 | rough 0.05 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0642 | glass | sodium streetlight | humid haze | albedo 0.04 in 0.02–0.85 | rough 0.07 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0643 | glass | sodium streetlight | drizzle | albedo 0.04 in 0.02–0.85 | rough 0.097 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0644 | glass | sodium streetlight | steady rain | albedo 0.04 in 0.02–0.85 | rough 0.098 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0645 | glass | sodium streetlight | heavy rain | albedo 0.04 in 0.02–0.85 | rough 0.068 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0646 | glass | sodium streetlight | monsoon storm | albedo 0.04 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0647 | glass | sodium streetlight | after rain | albedo 0.04 in 0.02–0.85 | rough 0.074 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0648 | glass | sodium streetlight | sea fog | albedo 0.04 in 0.02–0.85 | rough 0.083 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0649 | glass | LED streetlight | clear | albedo 0.04 in 0.02–0.85 | rough 0.05 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0650 | glass | LED streetlight | humid haze | albedo 0.04 in 0.02–0.85 | rough 0.07 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0651 | glass | LED streetlight | drizzle | albedo 0.04 in 0.02–0.85 | rough 0.097 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0652 | glass | LED streetlight | steady rain | albedo 0.04 in 0.02–0.85 | rough 0.098 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0653 | glass | LED streetlight | heavy rain | albedo 0.04 in 0.02–0.85 | rough 0.068 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0654 | glass | LED streetlight | monsoon storm | albedo 0.04 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0655 | glass | LED streetlight | after rain | albedo 0.04 in 0.02–0.85 | rough 0.074 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0656 | glass | LED streetlight | sea fog | albedo 0.04 in 0.02–0.85 | rough 0.083 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0657 | glass | tube light | clear | albedo 0.04 in 0.02–0.85 | rough 0.05 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0658 | glass | tube light | humid haze | albedo 0.04 in 0.02–0.85 | rough 0.07 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0659 | glass | tube light | drizzle | albedo 0.04 in 0.02–0.85 | rough 0.097 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0660 | glass | tube light | steady rain | albedo 0.04 in 0.02–0.85 | rough 0.098 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0661 | glass | tube light | heavy rain | albedo 0.04 in 0.02–0.85 | rough 0.068 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0662 | glass | tube light | monsoon storm | albedo 0.04 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0663 | glass | tube light | after rain | albedo 0.04 in 0.02–0.85 | rough 0.074 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0664 | glass | tube light | sea fog | albedo 0.04 in 0.02–0.85 | rough 0.083 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0665 | glass | neon sign | clear | albedo 0.04 in 0.02–0.85 | rough 0.05 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0666 | glass | neon sign | humid haze | albedo 0.04 in 0.02–0.85 | rough 0.07 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0667 | glass | neon sign | drizzle | albedo 0.04 in 0.02–0.85 | rough 0.097 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0668 | glass | neon sign | steady rain | albedo 0.04 in 0.02–0.85 | rough 0.098 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0669 | glass | neon sign | heavy rain | albedo 0.04 in 0.02–0.85 | rough 0.068 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0670 | glass | neon sign | monsoon storm | albedo 0.04 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0671 | glass | neon sign | after rain | albedo 0.04 in 0.02–0.85 | rough 0.074 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0672 | glass | neon sign | sea fog | albedo 0.04 in 0.02–0.85 | rough 0.083 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0673 | glass | car headlight | clear | albedo 0.04 in 0.02–0.85 | rough 0.05 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0674 | glass | car headlight | humid haze | albedo 0.04 in 0.02–0.85 | rough 0.07 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0675 | glass | car headlight | drizzle | albedo 0.04 in 0.02–0.85 | rough 0.097 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0676 | glass | car headlight | steady rain | albedo 0.04 in 0.02–0.85 | rough 0.098 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0677 | glass | car headlight | heavy rain | albedo 0.04 in 0.02–0.85 | rough 0.068 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0678 | glass | car headlight | monsoon storm | albedo 0.04 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0679 | glass | car headlight | after rain | albedo 0.04 in 0.02–0.85 | rough 0.074 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0680 | glass | car headlight | sea fog | albedo 0.04 in 0.02–0.85 | rough 0.083 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0681 | glass | flashlight | clear | albedo 0.04 in 0.02–0.85 | rough 0.05 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0682 | glass | flashlight | humid haze | albedo 0.04 in 0.02–0.85 | rough 0.07 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0683 | glass | flashlight | drizzle | albedo 0.04 in 0.02–0.85 | rough 0.097 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0684 | glass | flashlight | steady rain | albedo 0.04 in 0.02–0.85 | rough 0.098 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0685 | glass | flashlight | heavy rain | albedo 0.04 in 0.02–0.85 | rough 0.068 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0686 | glass | flashlight | monsoon storm | albedo 0.04 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0687 | glass | flashlight | after rain | albedo 0.04 in 0.02–0.85 | rough 0.074 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0688 | glass | flashlight | sea fog | albedo 0.04 in 0.02–0.85 | rough 0.083 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0689 | glass | fire barrel | clear | albedo 0.04 in 0.02–0.85 | rough 0.05 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0690 | glass | fire barrel | humid haze | albedo 0.04 in 0.02–0.85 | rough 0.07 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0691 | glass | fire barrel | drizzle | albedo 0.04 in 0.02–0.85 | rough 0.097 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0692 | glass | fire barrel | steady rain | albedo 0.04 in 0.02–0.85 | rough 0.098 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0693 | glass | fire barrel | heavy rain | albedo 0.04 in 0.02–0.85 | rough 0.068 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0694 | glass | fire barrel | monsoon storm | albedo 0.04 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0695 | glass | fire barrel | after rain | albedo 0.04 in 0.02–0.85 | rough 0.074 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0696 | glass | fire barrel | sea fog | albedo 0.04 in 0.02–0.85 | rough 0.083 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0697 | glass | lightning | clear | albedo 0.04 in 0.02–0.85 | rough 0.05 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0698 | glass | lightning | humid haze | albedo 0.04 in 0.02–0.85 | rough 0.07 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0699 | glass | lightning | drizzle | albedo 0.04 in 0.02–0.85 | rough 0.097 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0700 | glass | lightning | steady rain | albedo 0.04 in 0.02–0.85 | rough 0.098 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0701 | glass | lightning | heavy rain | albedo 0.04 in 0.02–0.85 | rough 0.068 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0702 | glass | lightning | monsoon storm | albedo 0.04 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0703 | glass | lightning | after rain | albedo 0.04 in 0.02–0.85 | rough 0.074 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0704 | glass | lightning | sea fog | albedo 0.04 in 0.02–0.85 | rough 0.083 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0705 | glass | moonlight | clear | albedo 0.04 in 0.02–0.85 | rough 0.05 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0706 | glass | moonlight | humid haze | albedo 0.04 in 0.02–0.85 | rough 0.07 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0707 | glass | moonlight | drizzle | albedo 0.04 in 0.02–0.85 | rough 0.097 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0708 | glass | moonlight | steady rain | albedo 0.04 in 0.02–0.85 | rough 0.098 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0709 | glass | moonlight | heavy rain | albedo 0.04 in 0.02–0.85 | rough 0.068 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0710 | glass | moonlight | monsoon storm | albedo 0.04 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0711 | glass | moonlight | after rain | albedo 0.04 in 0.02–0.85 | rough 0.074 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0712 | glass | moonlight | sea fog | albedo 0.04 in 0.02–0.85 | rough 0.083 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0713 | glass | emissive window | clear | albedo 0.04 in 0.02–0.85 | rough 0.05 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0714 | glass | emissive window | humid haze | albedo 0.04 in 0.02–0.85 | rough 0.07 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0715 | glass | emissive window | drizzle | albedo 0.04 in 0.02–0.85 | rough 0.097 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0716 | glass | emissive window | steady rain | albedo 0.04 in 0.02–0.85 | rough 0.098 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0717 | glass | emissive window | heavy rain | albedo 0.04 in 0.02–0.85 | rough 0.068 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0718 | glass | emissive window | monsoon storm | albedo 0.04 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0719 | glass | emissive window | after rain | albedo 0.04 in 0.02–0.85 | rough 0.074 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0720 | glass | emissive window | sea fog | albedo 0.04 in 0.02–0.85 | rough 0.083 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0721 | old wood | sodium streetlight | clear | albedo 0.18 in 0.02–0.85 | rough 0.8 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0722 | old wood | sodium streetlight | humid haze | albedo 0.18 in 0.02–0.85 | rough 0.735 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0723 | old wood | sodium streetlight | drizzle | albedo 0.18 in 0.02–0.85 | rough 0.518 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0724 | old wood | sodium streetlight | steady rain | albedo 0.18 in 0.02–0.85 | rough 0.263 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0725 | old wood | sodium streetlight | heavy rain | albedo 0.18 in 0.02–0.85 | rough 0.114 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0726 | old wood | sodium streetlight | monsoon storm | albedo 0.18 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0727 | old wood | sodium streetlight | after rain | albedo 0.18 in 0.02–0.85 | rough 0.216 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0728 | old wood | sodium streetlight | sea fog | albedo 0.18 in 0.02–0.85 | rough 0.606 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0729 | old wood | LED streetlight | clear | albedo 0.18 in 0.02–0.85 | rough 0.8 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0730 | old wood | LED streetlight | humid haze | albedo 0.18 in 0.02–0.85 | rough 0.735 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0731 | old wood | LED streetlight | drizzle | albedo 0.18 in 0.02–0.85 | rough 0.518 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0732 | old wood | LED streetlight | steady rain | albedo 0.18 in 0.02–0.85 | rough 0.263 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0733 | old wood | LED streetlight | heavy rain | albedo 0.18 in 0.02–0.85 | rough 0.114 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0734 | old wood | LED streetlight | monsoon storm | albedo 0.18 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0735 | old wood | LED streetlight | after rain | albedo 0.18 in 0.02–0.85 | rough 0.216 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0736 | old wood | LED streetlight | sea fog | albedo 0.18 in 0.02–0.85 | rough 0.606 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0737 | old wood | tube light | clear | albedo 0.18 in 0.02–0.85 | rough 0.8 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0738 | old wood | tube light | humid haze | albedo 0.18 in 0.02–0.85 | rough 0.735 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0739 | old wood | tube light | drizzle | albedo 0.18 in 0.02–0.85 | rough 0.518 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0740 | old wood | tube light | steady rain | albedo 0.18 in 0.02–0.85 | rough 0.263 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0741 | old wood | tube light | heavy rain | albedo 0.18 in 0.02–0.85 | rough 0.114 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0742 | old wood | tube light | monsoon storm | albedo 0.18 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0743 | old wood | tube light | after rain | albedo 0.18 in 0.02–0.85 | rough 0.216 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0744 | old wood | tube light | sea fog | albedo 0.18 in 0.02–0.85 | rough 0.606 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0745 | old wood | neon sign | clear | albedo 0.18 in 0.02–0.85 | rough 0.8 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0746 | old wood | neon sign | humid haze | albedo 0.18 in 0.02–0.85 | rough 0.735 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0747 | old wood | neon sign | drizzle | albedo 0.18 in 0.02–0.85 | rough 0.518 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0748 | old wood | neon sign | steady rain | albedo 0.18 in 0.02–0.85 | rough 0.263 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0749 | old wood | neon sign | heavy rain | albedo 0.18 in 0.02–0.85 | rough 0.114 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0750 | old wood | neon sign | monsoon storm | albedo 0.18 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0751 | old wood | neon sign | after rain | albedo 0.18 in 0.02–0.85 | rough 0.216 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0752 | old wood | neon sign | sea fog | albedo 0.18 in 0.02–0.85 | rough 0.606 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0753 | old wood | car headlight | clear | albedo 0.18 in 0.02–0.85 | rough 0.8 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0754 | old wood | car headlight | humid haze | albedo 0.18 in 0.02–0.85 | rough 0.735 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0755 | old wood | car headlight | drizzle | albedo 0.18 in 0.02–0.85 | rough 0.518 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0756 | old wood | car headlight | steady rain | albedo 0.18 in 0.02–0.85 | rough 0.263 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0757 | old wood | car headlight | heavy rain | albedo 0.18 in 0.02–0.85 | rough 0.114 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0758 | old wood | car headlight | monsoon storm | albedo 0.18 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0759 | old wood | car headlight | after rain | albedo 0.18 in 0.02–0.85 | rough 0.216 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0760 | old wood | car headlight | sea fog | albedo 0.18 in 0.02–0.85 | rough 0.606 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0761 | old wood | flashlight | clear | albedo 0.18 in 0.02–0.85 | rough 0.8 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0762 | old wood | flashlight | humid haze | albedo 0.18 in 0.02–0.85 | rough 0.735 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0763 | old wood | flashlight | drizzle | albedo 0.18 in 0.02–0.85 | rough 0.518 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0764 | old wood | flashlight | steady rain | albedo 0.18 in 0.02–0.85 | rough 0.263 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0765 | old wood | flashlight | heavy rain | albedo 0.18 in 0.02–0.85 | rough 0.114 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0766 | old wood | flashlight | monsoon storm | albedo 0.18 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0767 | old wood | flashlight | after rain | albedo 0.18 in 0.02–0.85 | rough 0.216 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0768 | old wood | flashlight | sea fog | albedo 0.18 in 0.02–0.85 | rough 0.606 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0769 | old wood | fire barrel | clear | albedo 0.18 in 0.02–0.85 | rough 0.8 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0770 | old wood | fire barrel | humid haze | albedo 0.18 in 0.02–0.85 | rough 0.735 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0771 | old wood | fire barrel | drizzle | albedo 0.18 in 0.02–0.85 | rough 0.518 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0772 | old wood | fire barrel | steady rain | albedo 0.18 in 0.02–0.85 | rough 0.263 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0773 | old wood | fire barrel | heavy rain | albedo 0.18 in 0.02–0.85 | rough 0.114 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0774 | old wood | fire barrel | monsoon storm | albedo 0.18 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0775 | old wood | fire barrel | after rain | albedo 0.18 in 0.02–0.85 | rough 0.216 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0776 | old wood | fire barrel | sea fog | albedo 0.18 in 0.02–0.85 | rough 0.606 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0777 | old wood | lightning | clear | albedo 0.18 in 0.02–0.85 | rough 0.8 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0778 | old wood | lightning | humid haze | albedo 0.18 in 0.02–0.85 | rough 0.735 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0779 | old wood | lightning | drizzle | albedo 0.18 in 0.02–0.85 | rough 0.518 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0780 | old wood | lightning | steady rain | albedo 0.18 in 0.02–0.85 | rough 0.263 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0781 | old wood | lightning | heavy rain | albedo 0.18 in 0.02–0.85 | rough 0.114 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0782 | old wood | lightning | monsoon storm | albedo 0.18 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0783 | old wood | lightning | after rain | albedo 0.18 in 0.02–0.85 | rough 0.216 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0784 | old wood | lightning | sea fog | albedo 0.18 in 0.02–0.85 | rough 0.606 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0785 | old wood | moonlight | clear | albedo 0.18 in 0.02–0.85 | rough 0.8 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0786 | old wood | moonlight | humid haze | albedo 0.18 in 0.02–0.85 | rough 0.735 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0787 | old wood | moonlight | drizzle | albedo 0.18 in 0.02–0.85 | rough 0.518 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0788 | old wood | moonlight | steady rain | albedo 0.18 in 0.02–0.85 | rough 0.263 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0789 | old wood | moonlight | heavy rain | albedo 0.18 in 0.02–0.85 | rough 0.114 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0790 | old wood | moonlight | monsoon storm | albedo 0.18 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0791 | old wood | moonlight | after rain | albedo 0.18 in 0.02–0.85 | rough 0.216 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0792 | old wood | moonlight | sea fog | albedo 0.18 in 0.02–0.85 | rough 0.606 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0793 | old wood | emissive window | clear | albedo 0.18 in 0.02–0.85 | rough 0.8 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0794 | old wood | emissive window | humid haze | albedo 0.18 in 0.02–0.85 | rough 0.735 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0795 | old wood | emissive window | drizzle | albedo 0.18 in 0.02–0.85 | rough 0.518 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0796 | old wood | emissive window | steady rain | albedo 0.18 in 0.02–0.85 | rough 0.263 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0797 | old wood | emissive window | heavy rain | albedo 0.18 in 0.02–0.85 | rough 0.114 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0798 | old wood | emissive window | monsoon storm | albedo 0.18 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0799 | old wood | emissive window | after rain | albedo 0.18 in 0.02–0.85 | rough 0.216 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0800 | old wood | emissive window | sea fog | albedo 0.18 in 0.02–0.85 | rough 0.606 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0801 | mud | sodium streetlight | clear | albedo 0.12 in 0.02–0.85 | rough 0.7 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0802 | mud | sodium streetlight | humid haze | albedo 0.12 in 0.02–0.85 | rough 0.657 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0803 | mud | sodium streetlight | drizzle | albedo 0.12 in 0.02–0.85 | rough 0.49 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0804 | mud | sodium streetlight | steady rain | albedo 0.12 in 0.02–0.85 | rough 0.273 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0805 | mud | sodium streetlight | heavy rain | albedo 0.12 in 0.02–0.85 | rough 0.126 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0806 | mud | sodium streetlight | monsoon storm | albedo 0.12 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0807 | mud | sodium streetlight | after rain | albedo 0.12 in 0.02–0.85 | rough 0.218 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0808 | mud | sodium streetlight | sea fog | albedo 0.12 in 0.02–0.85 | rough 0.556 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0809 | mud | LED streetlight | clear | albedo 0.12 in 0.02–0.85 | rough 0.7 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0810 | mud | LED streetlight | humid haze | albedo 0.12 in 0.02–0.85 | rough 0.657 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0811 | mud | LED streetlight | drizzle | albedo 0.12 in 0.02–0.85 | rough 0.49 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0812 | mud | LED streetlight | steady rain | albedo 0.12 in 0.02–0.85 | rough 0.273 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0813 | mud | LED streetlight | heavy rain | albedo 0.12 in 0.02–0.85 | rough 0.126 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0814 | mud | LED streetlight | monsoon storm | albedo 0.12 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0815 | mud | LED streetlight | after rain | albedo 0.12 in 0.02–0.85 | rough 0.218 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0816 | mud | LED streetlight | sea fog | albedo 0.12 in 0.02–0.85 | rough 0.556 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0817 | mud | tube light | clear | albedo 0.12 in 0.02–0.85 | rough 0.7 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0818 | mud | tube light | humid haze | albedo 0.12 in 0.02–0.85 | rough 0.657 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0819 | mud | tube light | drizzle | albedo 0.12 in 0.02–0.85 | rough 0.49 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0820 | mud | tube light | steady rain | albedo 0.12 in 0.02–0.85 | rough 0.273 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0821 | mud | tube light | heavy rain | albedo 0.12 in 0.02–0.85 | rough 0.126 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0822 | mud | tube light | monsoon storm | albedo 0.12 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0823 | mud | tube light | after rain | albedo 0.12 in 0.02–0.85 | rough 0.218 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0824 | mud | tube light | sea fog | albedo 0.12 in 0.02–0.85 | rough 0.556 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0825 | mud | neon sign | clear | albedo 0.12 in 0.02–0.85 | rough 0.7 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0826 | mud | neon sign | humid haze | albedo 0.12 in 0.02–0.85 | rough 0.657 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0827 | mud | neon sign | drizzle | albedo 0.12 in 0.02–0.85 | rough 0.49 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0828 | mud | neon sign | steady rain | albedo 0.12 in 0.02–0.85 | rough 0.273 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0829 | mud | neon sign | heavy rain | albedo 0.12 in 0.02–0.85 | rough 0.126 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0830 | mud | neon sign | monsoon storm | albedo 0.12 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0831 | mud | neon sign | after rain | albedo 0.12 in 0.02–0.85 | rough 0.218 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0832 | mud | neon sign | sea fog | albedo 0.12 in 0.02–0.85 | rough 0.556 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0833 | mud | car headlight | clear | albedo 0.12 in 0.02–0.85 | rough 0.7 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0834 | mud | car headlight | humid haze | albedo 0.12 in 0.02–0.85 | rough 0.657 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0835 | mud | car headlight | drizzle | albedo 0.12 in 0.02–0.85 | rough 0.49 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0836 | mud | car headlight | steady rain | albedo 0.12 in 0.02–0.85 | rough 0.273 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0837 | mud | car headlight | heavy rain | albedo 0.12 in 0.02–0.85 | rough 0.126 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0838 | mud | car headlight | monsoon storm | albedo 0.12 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0839 | mud | car headlight | after rain | albedo 0.12 in 0.02–0.85 | rough 0.218 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0840 | mud | car headlight | sea fog | albedo 0.12 in 0.02–0.85 | rough 0.556 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0841 | mud | flashlight | clear | albedo 0.12 in 0.02–0.85 | rough 0.7 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0842 | mud | flashlight | humid haze | albedo 0.12 in 0.02–0.85 | rough 0.657 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0843 | mud | flashlight | drizzle | albedo 0.12 in 0.02–0.85 | rough 0.49 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0844 | mud | flashlight | steady rain | albedo 0.12 in 0.02–0.85 | rough 0.273 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0845 | mud | flashlight | heavy rain | albedo 0.12 in 0.02–0.85 | rough 0.126 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0846 | mud | flashlight | monsoon storm | albedo 0.12 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0847 | mud | flashlight | after rain | albedo 0.12 in 0.02–0.85 | rough 0.218 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0848 | mud | flashlight | sea fog | albedo 0.12 in 0.02–0.85 | rough 0.556 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0849 | mud | fire barrel | clear | albedo 0.12 in 0.02–0.85 | rough 0.7 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0850 | mud | fire barrel | humid haze | albedo 0.12 in 0.02–0.85 | rough 0.657 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0851 | mud | fire barrel | drizzle | albedo 0.12 in 0.02–0.85 | rough 0.49 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0852 | mud | fire barrel | steady rain | albedo 0.12 in 0.02–0.85 | rough 0.273 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0853 | mud | fire barrel | heavy rain | albedo 0.12 in 0.02–0.85 | rough 0.126 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0854 | mud | fire barrel | monsoon storm | albedo 0.12 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0855 | mud | fire barrel | after rain | albedo 0.12 in 0.02–0.85 | rough 0.218 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0856 | mud | fire barrel | sea fog | albedo 0.12 in 0.02–0.85 | rough 0.556 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0857 | mud | lightning | clear | albedo 0.12 in 0.02–0.85 | rough 0.7 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0858 | mud | lightning | humid haze | albedo 0.12 in 0.02–0.85 | rough 0.657 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0859 | mud | lightning | drizzle | albedo 0.12 in 0.02–0.85 | rough 0.49 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0860 | mud | lightning | steady rain | albedo 0.12 in 0.02–0.85 | rough 0.273 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0861 | mud | lightning | heavy rain | albedo 0.12 in 0.02–0.85 | rough 0.126 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0862 | mud | lightning | monsoon storm | albedo 0.12 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0863 | mud | lightning | after rain | albedo 0.12 in 0.02–0.85 | rough 0.218 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0864 | mud | lightning | sea fog | albedo 0.12 in 0.02–0.85 | rough 0.556 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0865 | mud | moonlight | clear | albedo 0.12 in 0.02–0.85 | rough 0.7 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0866 | mud | moonlight | humid haze | albedo 0.12 in 0.02–0.85 | rough 0.657 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0867 | mud | moonlight | drizzle | albedo 0.12 in 0.02–0.85 | rough 0.49 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0868 | mud | moonlight | steady rain | albedo 0.12 in 0.02–0.85 | rough 0.273 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0869 | mud | moonlight | heavy rain | albedo 0.12 in 0.02–0.85 | rough 0.126 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0870 | mud | moonlight | monsoon storm | albedo 0.12 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0871 | mud | moonlight | after rain | albedo 0.12 in 0.02–0.85 | rough 0.218 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0872 | mud | moonlight | sea fog | albedo 0.12 in 0.02–0.85 | rough 0.556 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0873 | mud | emissive window | clear | albedo 0.12 in 0.02–0.85 | rough 0.7 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0874 | mud | emissive window | humid haze | albedo 0.12 in 0.02–0.85 | rough 0.657 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0875 | mud | emissive window | drizzle | albedo 0.12 in 0.02–0.85 | rough 0.49 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0876 | mud | emissive window | steady rain | albedo 0.12 in 0.02–0.85 | rough 0.273 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0877 | mud | emissive window | heavy rain | albedo 0.12 in 0.02–0.85 | rough 0.126 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0878 | mud | emissive window | monsoon storm | albedo 0.12 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0879 | mud | emissive window | after rain | albedo 0.12 in 0.02–0.85 | rough 0.218 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0880 | mud | emissive window | sea fog | albedo 0.12 in 0.02–0.85 | rough 0.556 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0881 | sand | sodium streetlight | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0882 | sand | sodium streetlight | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.881 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0883 | sand | sodium streetlight | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.635 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0884 | sand | sodium streetlight | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.333 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0885 | sand | sodium streetlight | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.145 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0886 | sand | sodium streetlight | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0887 | sand | sodium streetlight | after rain | albedo 0.4 in 0.02–0.85 | rough 0.269 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0888 | sand | sodium streetlight | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.733 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0889 | sand | LED streetlight | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0890 | sand | LED streetlight | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.881 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0891 | sand | LED streetlight | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.635 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0892 | sand | LED streetlight | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.333 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0893 | sand | LED streetlight | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.145 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0894 | sand | LED streetlight | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0895 | sand | LED streetlight | after rain | albedo 0.4 in 0.02–0.85 | rough 0.269 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0896 | sand | LED streetlight | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.733 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0897 | sand | tube light | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0898 | sand | tube light | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.881 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0899 | sand | tube light | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.635 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0900 | sand | tube light | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.333 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0901 | sand | tube light | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.145 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0902 | sand | tube light | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0903 | sand | tube light | after rain | albedo 0.4 in 0.02–0.85 | rough 0.269 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0904 | sand | tube light | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.733 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0905 | sand | neon sign | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0906 | sand | neon sign | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.881 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0907 | sand | neon sign | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.635 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0908 | sand | neon sign | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.333 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0909 | sand | neon sign | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.145 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0910 | sand | neon sign | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0911 | sand | neon sign | after rain | albedo 0.4 in 0.02–0.85 | rough 0.269 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0912 | sand | neon sign | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.733 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0913 | sand | car headlight | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0914 | sand | car headlight | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.881 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0915 | sand | car headlight | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.635 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0916 | sand | car headlight | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.333 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0917 | sand | car headlight | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.145 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0918 | sand | car headlight | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0919 | sand | car headlight | after rain | albedo 0.4 in 0.02–0.85 | rough 0.269 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0920 | sand | car headlight | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.733 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0921 | sand | flashlight | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0922 | sand | flashlight | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.881 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0923 | sand | flashlight | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.635 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0924 | sand | flashlight | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.333 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0925 | sand | flashlight | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.145 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0926 | sand | flashlight | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0927 | sand | flashlight | after rain | albedo 0.4 in 0.02–0.85 | rough 0.269 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0928 | sand | flashlight | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.733 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-0929 | sand | fire barrel | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0930 | sand | fire barrel | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.881 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0931 | sand | fire barrel | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.635 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0932 | sand | fire barrel | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.333 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0933 | sand | fire barrel | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.145 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0934 | sand | fire barrel | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0935 | sand | fire barrel | after rain | albedo 0.4 in 0.02–0.85 | rough 0.269 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0936 | sand | fire barrel | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.733 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-0937 | sand | lightning | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0938 | sand | lightning | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.881 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0939 | sand | lightning | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.635 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0940 | sand | lightning | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.333 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0941 | sand | lightning | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.145 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0942 | sand | lightning | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0943 | sand | lightning | after rain | albedo 0.4 in 0.02–0.85 | rough 0.269 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0944 | sand | lightning | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.733 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-0945 | sand | moonlight | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0946 | sand | moonlight | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.881 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0947 | sand | moonlight | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.635 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0948 | sand | moonlight | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.333 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0949 | sand | moonlight | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.145 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0950 | sand | moonlight | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0951 | sand | moonlight | after rain | albedo 0.4 in 0.02–0.85 | rough 0.269 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0952 | sand | moonlight | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.733 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-0953 | sand | emissive window | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0954 | sand | emissive window | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.881 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0955 | sand | emissive window | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.635 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0956 | sand | emissive window | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.333 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0957 | sand | emissive window | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.145 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0958 | sand | emissive window | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0959 | sand | emissive window | after rain | albedo 0.4 in 0.02–0.85 | rough 0.269 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0960 | sand | emissive window | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.733 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-0961 | ceramic tile | sodium streetlight | clear | albedo 0.5 in 0.02–0.85 | rough 0.3 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0962 | ceramic tile | sodium streetlight | humid haze | albedo 0.5 in 0.02–0.85 | rough 0.282 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0963 | ceramic tile | sodium streetlight | drizzle | albedo 0.5 in 0.02–0.85 | rough 0.215 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0964 | ceramic tile | sodium streetlight | steady rain | albedo 0.5 in 0.02–0.85 | rough 0.127 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0965 | ceramic tile | sodium streetlight | heavy rain | albedo 0.5 in 0.02–0.85 | rough 0.068 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0966 | ceramic tile | sodium streetlight | monsoon storm | albedo 0.5 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0967 | ceramic tile | sodium streetlight | after rain | albedo 0.5 in 0.02–0.85 | rough 0.105 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0968 | ceramic tile | sodium streetlight | sea fog | albedo 0.5 in 0.02–0.85 | rough 0.241 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-0969 | ceramic tile | LED streetlight | clear | albedo 0.5 in 0.02–0.85 | rough 0.3 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0970 | ceramic tile | LED streetlight | humid haze | albedo 0.5 in 0.02–0.85 | rough 0.282 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0971 | ceramic tile | LED streetlight | drizzle | albedo 0.5 in 0.02–0.85 | rough 0.215 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0972 | ceramic tile | LED streetlight | steady rain | albedo 0.5 in 0.02–0.85 | rough 0.127 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0973 | ceramic tile | LED streetlight | heavy rain | albedo 0.5 in 0.02–0.85 | rough 0.068 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0974 | ceramic tile | LED streetlight | monsoon storm | albedo 0.5 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0975 | ceramic tile | LED streetlight | after rain | albedo 0.5 in 0.02–0.85 | rough 0.105 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0976 | ceramic tile | LED streetlight | sea fog | albedo 0.5 in 0.02–0.85 | rough 0.241 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-0977 | ceramic tile | tube light | clear | albedo 0.5 in 0.02–0.85 | rough 0.3 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0978 | ceramic tile | tube light | humid haze | albedo 0.5 in 0.02–0.85 | rough 0.282 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0979 | ceramic tile | tube light | drizzle | albedo 0.5 in 0.02–0.85 | rough 0.215 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0980 | ceramic tile | tube light | steady rain | albedo 0.5 in 0.02–0.85 | rough 0.127 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0981 | ceramic tile | tube light | heavy rain | albedo 0.5 in 0.02–0.85 | rough 0.068 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0982 | ceramic tile | tube light | monsoon storm | albedo 0.5 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0983 | ceramic tile | tube light | after rain | albedo 0.5 in 0.02–0.85 | rough 0.105 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0984 | ceramic tile | tube light | sea fog | albedo 0.5 in 0.02–0.85 | rough 0.241 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-0985 | ceramic tile | neon sign | clear | albedo 0.5 in 0.02–0.85 | rough 0.3 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0986 | ceramic tile | neon sign | humid haze | albedo 0.5 in 0.02–0.85 | rough 0.282 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0987 | ceramic tile | neon sign | drizzle | albedo 0.5 in 0.02–0.85 | rough 0.215 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0988 | ceramic tile | neon sign | steady rain | albedo 0.5 in 0.02–0.85 | rough 0.127 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0989 | ceramic tile | neon sign | heavy rain | albedo 0.5 in 0.02–0.85 | rough 0.068 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0990 | ceramic tile | neon sign | monsoon storm | albedo 0.5 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0991 | ceramic tile | neon sign | after rain | albedo 0.5 in 0.02–0.85 | rough 0.105 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0992 | ceramic tile | neon sign | sea fog | albedo 0.5 in 0.02–0.85 | rough 0.241 | 0 K ±150 | plausibility pass required |
| RB003-SLW-0993 | ceramic tile | car headlight | clear | albedo 0.5 in 0.02–0.85 | rough 0.3 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0994 | ceramic tile | car headlight | humid haze | albedo 0.5 in 0.02–0.85 | rough 0.282 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0995 | ceramic tile | car headlight | drizzle | albedo 0.5 in 0.02–0.85 | rough 0.215 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0996 | ceramic tile | car headlight | steady rain | albedo 0.5 in 0.02–0.85 | rough 0.127 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0997 | ceramic tile | car headlight | heavy rain | albedo 0.5 in 0.02–0.85 | rough 0.068 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0998 | ceramic tile | car headlight | monsoon storm | albedo 0.5 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-0999 | ceramic tile | car headlight | after rain | albedo 0.5 in 0.02–0.85 | rough 0.105 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1000 | ceramic tile | car headlight | sea fog | albedo 0.5 in 0.02–0.85 | rough 0.241 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1001 | ceramic tile | flashlight | clear | albedo 0.5 in 0.02–0.85 | rough 0.3 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1002 | ceramic tile | flashlight | humid haze | albedo 0.5 in 0.02–0.85 | rough 0.282 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1003 | ceramic tile | flashlight | drizzle | albedo 0.5 in 0.02–0.85 | rough 0.215 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1004 | ceramic tile | flashlight | steady rain | albedo 0.5 in 0.02–0.85 | rough 0.127 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1005 | ceramic tile | flashlight | heavy rain | albedo 0.5 in 0.02–0.85 | rough 0.068 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1006 | ceramic tile | flashlight | monsoon storm | albedo 0.5 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1007 | ceramic tile | flashlight | after rain | albedo 0.5 in 0.02–0.85 | rough 0.105 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1008 | ceramic tile | flashlight | sea fog | albedo 0.5 in 0.02–0.85 | rough 0.241 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1009 | ceramic tile | fire barrel | clear | albedo 0.5 in 0.02–0.85 | rough 0.3 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1010 | ceramic tile | fire barrel | humid haze | albedo 0.5 in 0.02–0.85 | rough 0.282 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1011 | ceramic tile | fire barrel | drizzle | albedo 0.5 in 0.02–0.85 | rough 0.215 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1012 | ceramic tile | fire barrel | steady rain | albedo 0.5 in 0.02–0.85 | rough 0.127 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1013 | ceramic tile | fire barrel | heavy rain | albedo 0.5 in 0.02–0.85 | rough 0.068 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1014 | ceramic tile | fire barrel | monsoon storm | albedo 0.5 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1015 | ceramic tile | fire barrel | after rain | albedo 0.5 in 0.02–0.85 | rough 0.105 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1016 | ceramic tile | fire barrel | sea fog | albedo 0.5 in 0.02–0.85 | rough 0.241 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1017 | ceramic tile | lightning | clear | albedo 0.5 in 0.02–0.85 | rough 0.3 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1018 | ceramic tile | lightning | humid haze | albedo 0.5 in 0.02–0.85 | rough 0.282 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1019 | ceramic tile | lightning | drizzle | albedo 0.5 in 0.02–0.85 | rough 0.215 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1020 | ceramic tile | lightning | steady rain | albedo 0.5 in 0.02–0.85 | rough 0.127 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1021 | ceramic tile | lightning | heavy rain | albedo 0.5 in 0.02–0.85 | rough 0.068 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1022 | ceramic tile | lightning | monsoon storm | albedo 0.5 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1023 | ceramic tile | lightning | after rain | albedo 0.5 in 0.02–0.85 | rough 0.105 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1024 | ceramic tile | lightning | sea fog | albedo 0.5 in 0.02–0.85 | rough 0.241 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1025 | ceramic tile | moonlight | clear | albedo 0.5 in 0.02–0.85 | rough 0.3 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1026 | ceramic tile | moonlight | humid haze | albedo 0.5 in 0.02–0.85 | rough 0.282 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1027 | ceramic tile | moonlight | drizzle | albedo 0.5 in 0.02–0.85 | rough 0.215 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1028 | ceramic tile | moonlight | steady rain | albedo 0.5 in 0.02–0.85 | rough 0.127 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1029 | ceramic tile | moonlight | heavy rain | albedo 0.5 in 0.02–0.85 | rough 0.068 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1030 | ceramic tile | moonlight | monsoon storm | albedo 0.5 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1031 | ceramic tile | moonlight | after rain | albedo 0.5 in 0.02–0.85 | rough 0.105 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1032 | ceramic tile | moonlight | sea fog | albedo 0.5 in 0.02–0.85 | rough 0.241 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1033 | ceramic tile | emissive window | clear | albedo 0.5 in 0.02–0.85 | rough 0.3 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1034 | ceramic tile | emissive window | humid haze | albedo 0.5 in 0.02–0.85 | rough 0.282 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1035 | ceramic tile | emissive window | drizzle | albedo 0.5 in 0.02–0.85 | rough 0.215 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1036 | ceramic tile | emissive window | steady rain | albedo 0.5 in 0.02–0.85 | rough 0.127 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1037 | ceramic tile | emissive window | heavy rain | albedo 0.5 in 0.02–0.85 | rough 0.068 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1038 | ceramic tile | emissive window | monsoon storm | albedo 0.5 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1039 | ceramic tile | emissive window | after rain | albedo 0.5 in 0.02–0.85 | rough 0.105 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1040 | ceramic tile | emissive window | sea fog | albedo 0.5 in 0.02–0.85 | rough 0.241 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1041 | cloth awning | sodium streetlight | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1042 | cloth awning | sodium streetlight | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.886 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1043 | cloth awning | sodium streetlight | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.65 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1044 | cloth awning | sodium streetlight | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.35 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1045 | cloth awning | sodium streetlight | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.154 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1046 | cloth awning | sodium streetlight | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1047 | cloth awning | sodium streetlight | after rain | albedo 0.4 in 0.02–0.85 | rough 0.279 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1048 | cloth awning | sodium streetlight | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.744 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1049 | cloth awning | LED streetlight | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1050 | cloth awning | LED streetlight | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.886 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1051 | cloth awning | LED streetlight | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.65 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1052 | cloth awning | LED streetlight | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.35 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1053 | cloth awning | LED streetlight | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.154 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1054 | cloth awning | LED streetlight | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1055 | cloth awning | LED streetlight | after rain | albedo 0.4 in 0.02–0.85 | rough 0.279 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1056 | cloth awning | LED streetlight | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.744 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1057 | cloth awning | tube light | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1058 | cloth awning | tube light | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.886 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1059 | cloth awning | tube light | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.65 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1060 | cloth awning | tube light | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.35 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1061 | cloth awning | tube light | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.154 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1062 | cloth awning | tube light | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1063 | cloth awning | tube light | after rain | albedo 0.4 in 0.02–0.85 | rough 0.279 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1064 | cloth awning | tube light | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.744 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1065 | cloth awning | neon sign | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1066 | cloth awning | neon sign | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.886 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1067 | cloth awning | neon sign | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.65 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1068 | cloth awning | neon sign | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.35 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1069 | cloth awning | neon sign | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.154 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1070 | cloth awning | neon sign | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1071 | cloth awning | neon sign | after rain | albedo 0.4 in 0.02–0.85 | rough 0.279 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1072 | cloth awning | neon sign | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.744 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1073 | cloth awning | car headlight | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1074 | cloth awning | car headlight | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.886 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1075 | cloth awning | car headlight | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.65 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1076 | cloth awning | car headlight | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.35 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1077 | cloth awning | car headlight | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.154 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1078 | cloth awning | car headlight | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1079 | cloth awning | car headlight | after rain | albedo 0.4 in 0.02–0.85 | rough 0.279 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1080 | cloth awning | car headlight | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.744 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1081 | cloth awning | flashlight | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1082 | cloth awning | flashlight | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.886 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1083 | cloth awning | flashlight | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.65 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1084 | cloth awning | flashlight | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.35 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1085 | cloth awning | flashlight | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.154 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1086 | cloth awning | flashlight | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1087 | cloth awning | flashlight | after rain | albedo 0.4 in 0.02–0.85 | rough 0.279 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1088 | cloth awning | flashlight | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.744 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1089 | cloth awning | fire barrel | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1090 | cloth awning | fire barrel | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.886 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1091 | cloth awning | fire barrel | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.65 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1092 | cloth awning | fire barrel | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.35 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1093 | cloth awning | fire barrel | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.154 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1094 | cloth awning | fire barrel | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1095 | cloth awning | fire barrel | after rain | albedo 0.4 in 0.02–0.85 | rough 0.279 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1096 | cloth awning | fire barrel | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.744 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1097 | cloth awning | lightning | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1098 | cloth awning | lightning | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.886 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1099 | cloth awning | lightning | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.65 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1100 | cloth awning | lightning | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.35 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1101 | cloth awning | lightning | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.154 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1102 | cloth awning | lightning | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1103 | cloth awning | lightning | after rain | albedo 0.4 in 0.02–0.85 | rough 0.279 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1104 | cloth awning | lightning | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.744 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1105 | cloth awning | moonlight | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1106 | cloth awning | moonlight | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.886 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1107 | cloth awning | moonlight | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.65 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1108 | cloth awning | moonlight | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.35 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1109 | cloth awning | moonlight | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.154 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1110 | cloth awning | moonlight | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1111 | cloth awning | moonlight | after rain | albedo 0.4 in 0.02–0.85 | rough 0.279 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1112 | cloth awning | moonlight | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.744 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1113 | cloth awning | emissive window | clear | albedo 0.4 in 0.02–0.85 | rough 0.95 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1114 | cloth awning | emissive window | humid haze | albedo 0.4 in 0.02–0.85 | rough 0.886 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1115 | cloth awning | emissive window | drizzle | albedo 0.4 in 0.02–0.85 | rough 0.65 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1116 | cloth awning | emissive window | steady rain | albedo 0.4 in 0.02–0.85 | rough 0.35 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1117 | cloth awning | emissive window | heavy rain | albedo 0.4 in 0.02–0.85 | rough 0.154 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1118 | cloth awning | emissive window | monsoon storm | albedo 0.4 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1119 | cloth awning | emissive window | after rain | albedo 0.4 in 0.02–0.85 | rough 0.279 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1120 | cloth awning | emissive window | sea fog | albedo 0.4 in 0.02–0.85 | rough 0.744 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1121 | plastic tarp | sodium streetlight | clear | albedo 0.25 in 0.02–0.85 | rough 0.4 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1122 | plastic tarp | sodium streetlight | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.367 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1123 | plastic tarp | sodium streetlight | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.26 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1124 | plastic tarp | sodium streetlight | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.137 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1125 | plastic tarp | sodium streetlight | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.068 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1126 | plastic tarp | sodium streetlight | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1127 | plastic tarp | sodium streetlight | after rain | albedo 0.25 in 0.02–0.85 | rough 0.116 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1128 | plastic tarp | sodium streetlight | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.304 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1129 | plastic tarp | LED streetlight | clear | albedo 0.25 in 0.02–0.85 | rough 0.4 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1130 | plastic tarp | LED streetlight | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.367 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1131 | plastic tarp | LED streetlight | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.26 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1132 | plastic tarp | LED streetlight | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.137 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1133 | plastic tarp | LED streetlight | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.068 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1134 | plastic tarp | LED streetlight | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1135 | plastic tarp | LED streetlight | after rain | albedo 0.25 in 0.02–0.85 | rough 0.116 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1136 | plastic tarp | LED streetlight | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.304 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1137 | plastic tarp | tube light | clear | albedo 0.25 in 0.02–0.85 | rough 0.4 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1138 | plastic tarp | tube light | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.367 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1139 | plastic tarp | tube light | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.26 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1140 | plastic tarp | tube light | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.137 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1141 | plastic tarp | tube light | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.068 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1142 | plastic tarp | tube light | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1143 | plastic tarp | tube light | after rain | albedo 0.25 in 0.02–0.85 | rough 0.116 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1144 | plastic tarp | tube light | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.304 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1145 | plastic tarp | neon sign | clear | albedo 0.25 in 0.02–0.85 | rough 0.4 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1146 | plastic tarp | neon sign | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.367 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1147 | plastic tarp | neon sign | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.26 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1148 | plastic tarp | neon sign | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.137 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1149 | plastic tarp | neon sign | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.068 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1150 | plastic tarp | neon sign | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1151 | plastic tarp | neon sign | after rain | albedo 0.25 in 0.02–0.85 | rough 0.116 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1152 | plastic tarp | neon sign | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.304 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1153 | plastic tarp | car headlight | clear | albedo 0.25 in 0.02–0.85 | rough 0.4 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1154 | plastic tarp | car headlight | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.367 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1155 | plastic tarp | car headlight | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.26 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1156 | plastic tarp | car headlight | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.137 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1157 | plastic tarp | car headlight | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.068 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1158 | plastic tarp | car headlight | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1159 | plastic tarp | car headlight | after rain | albedo 0.25 in 0.02–0.85 | rough 0.116 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1160 | plastic tarp | car headlight | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.304 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1161 | plastic tarp | flashlight | clear | albedo 0.25 in 0.02–0.85 | rough 0.4 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1162 | plastic tarp | flashlight | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.367 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1163 | plastic tarp | flashlight | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.26 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1164 | plastic tarp | flashlight | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.137 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1165 | plastic tarp | flashlight | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.068 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1166 | plastic tarp | flashlight | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1167 | plastic tarp | flashlight | after rain | albedo 0.25 in 0.02–0.85 | rough 0.116 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1168 | plastic tarp | flashlight | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.304 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1169 | plastic tarp | fire barrel | clear | albedo 0.25 in 0.02–0.85 | rough 0.4 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1170 | plastic tarp | fire barrel | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.367 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1171 | plastic tarp | fire barrel | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.26 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1172 | plastic tarp | fire barrel | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.137 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1173 | plastic tarp | fire barrel | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.068 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1174 | plastic tarp | fire barrel | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1175 | plastic tarp | fire barrel | after rain | albedo 0.25 in 0.02–0.85 | rough 0.116 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1176 | plastic tarp | fire barrel | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.304 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1177 | plastic tarp | lightning | clear | albedo 0.25 in 0.02–0.85 | rough 0.4 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1178 | plastic tarp | lightning | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.367 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1179 | plastic tarp | lightning | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.26 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1180 | plastic tarp | lightning | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.137 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1181 | plastic tarp | lightning | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.068 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1182 | plastic tarp | lightning | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1183 | plastic tarp | lightning | after rain | albedo 0.25 in 0.02–0.85 | rough 0.116 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1184 | plastic tarp | lightning | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.304 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1185 | plastic tarp | moonlight | clear | albedo 0.25 in 0.02–0.85 | rough 0.4 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1186 | plastic tarp | moonlight | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.367 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1187 | plastic tarp | moonlight | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.26 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1188 | plastic tarp | moonlight | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.137 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1189 | plastic tarp | moonlight | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.068 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1190 | plastic tarp | moonlight | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1191 | plastic tarp | moonlight | after rain | albedo 0.25 in 0.02–0.85 | rough 0.116 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1192 | plastic tarp | moonlight | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.304 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1193 | plastic tarp | emissive window | clear | albedo 0.25 in 0.02–0.85 | rough 0.4 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1194 | plastic tarp | emissive window | humid haze | albedo 0.25 in 0.02–0.85 | rough 0.367 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1195 | plastic tarp | emissive window | drizzle | albedo 0.25 in 0.02–0.85 | rough 0.26 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1196 | plastic tarp | emissive window | steady rain | albedo 0.25 in 0.02–0.85 | rough 0.137 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1197 | plastic tarp | emissive window | heavy rain | albedo 0.25 in 0.02–0.85 | rough 0.068 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1198 | plastic tarp | emissive window | monsoon storm | albedo 0.25 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1199 | plastic tarp | emissive window | after rain | albedo 0.25 in 0.02–0.85 | rough 0.116 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1200 | plastic tarp | emissive window | sea fog | albedo 0.25 in 0.02–0.85 | rough 0.304 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1201 | water surface | sodium streetlight | clear | albedo 0.02 in 0.02–0.85 | rough 0.02 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1202 | water surface | sodium streetlight | humid haze | albedo 0.02 in 0.02–0.85 | rough 0.044 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1203 | water surface | sodium streetlight | drizzle | albedo 0.02 in 0.02–0.85 | rough 0.083 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1204 | water surface | sodium streetlight | steady rain | albedo 0.02 in 0.02–0.85 | rough 0.095 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1205 | water surface | sodium streetlight | heavy rain | albedo 0.02 in 0.02–0.85 | rough 0.068 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1206 | water surface | sodium streetlight | monsoon storm | albedo 0.02 in 0.02–0.85 | rough 0.03 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1207 | water surface | sodium streetlight | after rain | albedo 0.02 in 0.02–0.85 | rough 0.071 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1208 | water surface | sodium streetlight | sea fog | albedo 0.02 in 0.02–0.85 | rough 0.064 | 2050 K ±150 | plausibility pass required |
| RB003-SLW-1209 | water surface | LED streetlight | clear | albedo 0.02 in 0.02–0.85 | rough 0.02 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1210 | water surface | LED streetlight | humid haze | albedo 0.02 in 0.02–0.85 | rough 0.044 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1211 | water surface | LED streetlight | drizzle | albedo 0.02 in 0.02–0.85 | rough 0.083 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1212 | water surface | LED streetlight | steady rain | albedo 0.02 in 0.02–0.85 | rough 0.095 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1213 | water surface | LED streetlight | heavy rain | albedo 0.02 in 0.02–0.85 | rough 0.068 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1214 | water surface | LED streetlight | monsoon storm | albedo 0.02 in 0.02–0.85 | rough 0.03 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1215 | water surface | LED streetlight | after rain | albedo 0.02 in 0.02–0.85 | rough 0.071 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1216 | water surface | LED streetlight | sea fog | albedo 0.02 in 0.02–0.85 | rough 0.064 | 4500 K ±150 | plausibility pass required |
| RB003-SLW-1217 | water surface | tube light | clear | albedo 0.02 in 0.02–0.85 | rough 0.02 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1218 | water surface | tube light | humid haze | albedo 0.02 in 0.02–0.85 | rough 0.044 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1219 | water surface | tube light | drizzle | albedo 0.02 in 0.02–0.85 | rough 0.083 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1220 | water surface | tube light | steady rain | albedo 0.02 in 0.02–0.85 | rough 0.095 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1221 | water surface | tube light | heavy rain | albedo 0.02 in 0.02–0.85 | rough 0.068 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1222 | water surface | tube light | monsoon storm | albedo 0.02 in 0.02–0.85 | rough 0.03 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1223 | water surface | tube light | after rain | albedo 0.02 in 0.02–0.85 | rough 0.071 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1224 | water surface | tube light | sea fog | albedo 0.02 in 0.02–0.85 | rough 0.064 | 6500 K ±150 | plausibility pass required |
| RB003-SLW-1225 | water surface | neon sign | clear | albedo 0.02 in 0.02–0.85 | rough 0.02 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1226 | water surface | neon sign | humid haze | albedo 0.02 in 0.02–0.85 | rough 0.044 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1227 | water surface | neon sign | drizzle | albedo 0.02 in 0.02–0.85 | rough 0.083 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1228 | water surface | neon sign | steady rain | albedo 0.02 in 0.02–0.85 | rough 0.095 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1229 | water surface | neon sign | heavy rain | albedo 0.02 in 0.02–0.85 | rough 0.068 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1230 | water surface | neon sign | monsoon storm | albedo 0.02 in 0.02–0.85 | rough 0.03 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1231 | water surface | neon sign | after rain | albedo 0.02 in 0.02–0.85 | rough 0.071 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1232 | water surface | neon sign | sea fog | albedo 0.02 in 0.02–0.85 | rough 0.064 | 0 K ±150 | plausibility pass required |
| RB003-SLW-1233 | water surface | car headlight | clear | albedo 0.02 in 0.02–0.85 | rough 0.02 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1234 | water surface | car headlight | humid haze | albedo 0.02 in 0.02–0.85 | rough 0.044 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1235 | water surface | car headlight | drizzle | albedo 0.02 in 0.02–0.85 | rough 0.083 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1236 | water surface | car headlight | steady rain | albedo 0.02 in 0.02–0.85 | rough 0.095 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1237 | water surface | car headlight | heavy rain | albedo 0.02 in 0.02–0.85 | rough 0.068 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1238 | water surface | car headlight | monsoon storm | albedo 0.02 in 0.02–0.85 | rough 0.03 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1239 | water surface | car headlight | after rain | albedo 0.02 in 0.02–0.85 | rough 0.071 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1240 | water surface | car headlight | sea fog | albedo 0.02 in 0.02–0.85 | rough 0.064 | 4300 K ±150 | plausibility pass required |
| RB003-SLW-1241 | water surface | flashlight | clear | albedo 0.02 in 0.02–0.85 | rough 0.02 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1242 | water surface | flashlight | humid haze | albedo 0.02 in 0.02–0.85 | rough 0.044 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1243 | water surface | flashlight | drizzle | albedo 0.02 in 0.02–0.85 | rough 0.083 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1244 | water surface | flashlight | steady rain | albedo 0.02 in 0.02–0.85 | rough 0.095 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1245 | water surface | flashlight | heavy rain | albedo 0.02 in 0.02–0.85 | rough 0.068 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1246 | water surface | flashlight | monsoon storm | albedo 0.02 in 0.02–0.85 | rough 0.03 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1247 | water surface | flashlight | after rain | albedo 0.02 in 0.02–0.85 | rough 0.071 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1248 | water surface | flashlight | sea fog | albedo 0.02 in 0.02–0.85 | rough 0.064 | 5500 K ±150 | plausibility pass required |
| RB003-SLW-1249 | water surface | fire barrel | clear | albedo 0.02 in 0.02–0.85 | rough 0.02 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1250 | water surface | fire barrel | humid haze | albedo 0.02 in 0.02–0.85 | rough 0.044 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1251 | water surface | fire barrel | drizzle | albedo 0.02 in 0.02–0.85 | rough 0.083 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1252 | water surface | fire barrel | steady rain | albedo 0.02 in 0.02–0.85 | rough 0.095 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1253 | water surface | fire barrel | heavy rain | albedo 0.02 in 0.02–0.85 | rough 0.068 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1254 | water surface | fire barrel | monsoon storm | albedo 0.02 in 0.02–0.85 | rough 0.03 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1255 | water surface | fire barrel | after rain | albedo 0.02 in 0.02–0.85 | rough 0.071 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1256 | water surface | fire barrel | sea fog | albedo 0.02 in 0.02–0.85 | rough 0.064 | 1850 K ±150 | plausibility pass required |
| RB003-SLW-1257 | water surface | lightning | clear | albedo 0.02 in 0.02–0.85 | rough 0.02 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1258 | water surface | lightning | humid haze | albedo 0.02 in 0.02–0.85 | rough 0.044 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1259 | water surface | lightning | drizzle | albedo 0.02 in 0.02–0.85 | rough 0.083 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1260 | water surface | lightning | steady rain | albedo 0.02 in 0.02–0.85 | rough 0.095 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1261 | water surface | lightning | heavy rain | albedo 0.02 in 0.02–0.85 | rough 0.068 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1262 | water surface | lightning | monsoon storm | albedo 0.02 in 0.02–0.85 | rough 0.03 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1263 | water surface | lightning | after rain | albedo 0.02 in 0.02–0.85 | rough 0.071 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1264 | water surface | lightning | sea fog | albedo 0.02 in 0.02–0.85 | rough 0.064 | 7500 K ±150 | plausibility pass required |
| RB003-SLW-1265 | water surface | moonlight | clear | albedo 0.02 in 0.02–0.85 | rough 0.02 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1266 | water surface | moonlight | humid haze | albedo 0.02 in 0.02–0.85 | rough 0.044 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1267 | water surface | moonlight | drizzle | albedo 0.02 in 0.02–0.85 | rough 0.083 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1268 | water surface | moonlight | steady rain | albedo 0.02 in 0.02–0.85 | rough 0.095 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1269 | water surface | moonlight | heavy rain | albedo 0.02 in 0.02–0.85 | rough 0.068 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1270 | water surface | moonlight | monsoon storm | albedo 0.02 in 0.02–0.85 | rough 0.03 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1271 | water surface | moonlight | after rain | albedo 0.02 in 0.02–0.85 | rough 0.071 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1272 | water surface | moonlight | sea fog | albedo 0.02 in 0.02–0.85 | rough 0.064 | 4100 K ±150 | plausibility pass required |
| RB003-SLW-1273 | water surface | emissive window | clear | albedo 0.02 in 0.02–0.85 | rough 0.02 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1274 | water surface | emissive window | humid haze | albedo 0.02 in 0.02–0.85 | rough 0.044 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1275 | water surface | emissive window | drizzle | albedo 0.02 in 0.02–0.85 | rough 0.083 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1276 | water surface | emissive window | steady rain | albedo 0.02 in 0.02–0.85 | rough 0.095 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1277 | water surface | emissive window | heavy rain | albedo 0.02 in 0.02–0.85 | rough 0.068 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1278 | water surface | emissive window | monsoon storm | albedo 0.02 in 0.02–0.85 | rough 0.03 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1279 | water surface | emissive window | after rain | albedo 0.02 in 0.02–0.85 | rough 0.071 | 3000 K ±150 | plausibility pass required |
| RB003-SLW-1280 | water surface | emissive window | sea fog | albedo 0.02 in 0.02–0.85 | rough 0.064 | 3000 K ±150 | plausibility pass required |

## A4. District × city time × tier

Per-district budgets and behaviour through the night.

| Test ID | District | Time | Tier | Props | People | Cars | Metric |
|---|---|---|---|---|---|---|---|
| RB003-DTT-0001 | Docks | 20:00 | low | 6 props/100 m² | 4 people | 6 cars | density metric |
| RB003-DTT-0002 | Docks | 20:00 | medium | 6 props/100 m² | 12 people | 14 cars | density metric |
| RB003-DTT-0003 | Docks | 20:00 | high | 6 props/100 m² | 24 people | 24 cars | density metric |
| RB003-DTT-0004 | Docks | 20:00 | ultra | 6 props/100 m² | 48 people | 40 cars | density metric |
| RB003-DTT-0005 | Docks | 21:00 | low | 6 props/100 m² | 4 people | 5 cars | density metric |
| RB003-DTT-0006 | Docks | 21:00 | medium | 6 props/100 m² | 10 people | 12 cars | density metric |
| RB003-DTT-0007 | Docks | 21:00 | high | 6 props/100 m² | 21 people | 21 cars | density metric |
| RB003-DTT-0008 | Docks | 21:00 | ultra | 6 props/100 m² | 43 people | 36 cars | density metric |
| RB003-DTT-0009 | Docks | 22:00 | low | 6 props/100 m² | 3 people | 4 cars | density metric |
| RB003-DTT-0010 | Docks | 22:00 | medium | 6 props/100 m² | 9 people | 11 cars | density metric |
| RB003-DTT-0011 | Docks | 22:00 | high | 6 props/100 m² | 18 people | 19 cars | density metric |
| RB003-DTT-0012 | Docks | 22:00 | ultra | 6 props/100 m² | 36 people | 32 cars | density metric |
| RB003-DTT-0013 | Docks | 23:00 | low | 6 props/100 m² | 2 people | 3 cars | density metric |
| RB003-DTT-0014 | Docks | 23:00 | medium | 6 props/100 m² | 7 people | 9 cars | density metric |
| RB003-DTT-0015 | Docks | 23:00 | high | 6 props/100 m² | 14 people | 15 cars | density metric |
| RB003-DTT-0016 | Docks | 23:00 | ultra | 6 props/100 m² | 28 people | 26 cars | density metric |
| RB003-DTT-0017 | Docks | 00:00 | low | 6 props/100 m² | 2 people | 3 cars | density metric |
| RB003-DTT-0018 | Docks | 00:00 | medium | 6 props/100 m² | 6 people | 7 cars | density metric |
| RB003-DTT-0019 | Docks | 00:00 | high | 6 props/100 m² | 12 people | 12 cars | density metric |
| RB003-DTT-0020 | Docks | 00:00 | ultra | 6 props/100 m² | 24 people | 20 cars | density metric |
| RB003-DTT-0021 | Docks | 01:00 | low | 6 props/100 m² | 1 people | 2 cars | density metric |
| RB003-DTT-0022 | Docks | 01:00 | medium | 6 props/100 m² | 4 people | 5 cars | density metric |
| RB003-DTT-0023 | Docks | 01:00 | high | 6 props/100 m² | 9 people | 9 cars | density metric |
| RB003-DTT-0024 | Docks | 01:00 | ultra | 6 props/100 m² | 19 people | 16 cars | density metric |
| RB003-DTT-0025 | Docks | 02:00 | low | 6 props/100 m² | 1 people | 1 cars | density metric |
| RB003-DTT-0026 | Docks | 02:00 | medium | 6 props/100 m² | 3 people | 4 cars | density metric |
| RB003-DTT-0027 | Docks | 02:00 | high | 6 props/100 m² | 7 people | 7 cars | density metric |
| RB003-DTT-0028 | Docks | 02:00 | ultra | 6 props/100 m² | 14 people | 12 cars | density metric |
| RB003-DTT-0029 | Docks | 03:00 | low | 6 props/100 m² | 1 people | 1 cars | density metric |
| RB003-DTT-0030 | Docks | 03:00 | medium | 6 props/100 m² | 3 people | 3 cars | density metric |
| RB003-DTT-0031 | Docks | 03:00 | high | 6 props/100 m² | 6 people | 6 cars | density metric |
| RB003-DTT-0032 | Docks | 03:00 | ultra | 6 props/100 m² | 12 people | 10 cars | density metric |
| RB003-DTT-0033 | Docks | 03:17 | low | 6 props/100 m² | 0 people | 0 cars | density metric |
| RB003-DTT-0034 | Docks | 03:17 | medium | 6 props/100 m² | 1 people | 2 cars | density metric |
| RB003-DTT-0035 | Docks | 03:17 | high | 6 props/100 m² | 3 people | 3 cars | density metric |
| RB003-DTT-0036 | Docks | 03:17 | ultra | 6 props/100 m² | 7 people | 6 cars | density metric |
| RB003-DTT-0037 | Docks | 04:00 | low | 6 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0038 | Docks | 04:00 | medium | 6 props/100 m² | 2 people | 4 cars | density metric |
| RB003-DTT-0039 | Docks | 04:00 | high | 6 props/100 m² | 4 people | 7 cars | density metric |
| RB003-DTT-0040 | Docks | 04:00 | ultra | 6 props/100 m² | 9 people | 12 cars | density metric |
| RB003-DTT-0041 | Chawl Lanes | 20:00 | low | 18 props/100 m² | 12 people | 6 cars | density metric |
| RB003-DTT-0042 | Chawl Lanes | 20:00 | medium | 18 props/100 m² | 30 people | 14 cars | density metric |
| RB003-DTT-0043 | Chawl Lanes | 20:00 | high | 18 props/100 m² | 60 people | 24 cars | density metric |
| RB003-DTT-0044 | Chawl Lanes | 20:00 | ultra | 18 props/100 m² | 120 people | 40 cars | density metric |
| RB003-DTT-0045 | Chawl Lanes | 21:00 | low | 18 props/100 m² | 10 people | 5 cars | density metric |
| RB003-DTT-0046 | Chawl Lanes | 21:00 | medium | 18 props/100 m² | 27 people | 12 cars | density metric |
| RB003-DTT-0047 | Chawl Lanes | 21:00 | high | 18 props/100 m² | 54 people | 21 cars | density metric |
| RB003-DTT-0048 | Chawl Lanes | 21:00 | ultra | 18 props/100 m² | 108 people | 36 cars | density metric |
| RB003-DTT-0049 | Chawl Lanes | 22:00 | low | 18 props/100 m² | 9 people | 4 cars | density metric |
| RB003-DTT-0050 | Chawl Lanes | 22:00 | medium | 18 props/100 m² | 22 people | 11 cars | density metric |
| RB003-DTT-0051 | Chawl Lanes | 22:00 | high | 18 props/100 m² | 45 people | 19 cars | density metric |
| RB003-DTT-0052 | Chawl Lanes | 22:00 | ultra | 18 props/100 m² | 90 people | 32 cars | density metric |
| RB003-DTT-0053 | Chawl Lanes | 23:00 | low | 18 props/100 m² | 7 people | 3 cars | density metric |
| RB003-DTT-0054 | Chawl Lanes | 23:00 | medium | 18 props/100 m² | 18 people | 9 cars | density metric |
| RB003-DTT-0055 | Chawl Lanes | 23:00 | high | 18 props/100 m² | 36 people | 15 cars | density metric |
| RB003-DTT-0056 | Chawl Lanes | 23:00 | ultra | 18 props/100 m² | 72 people | 26 cars | density metric |
| RB003-DTT-0057 | Chawl Lanes | 00:00 | low | 18 props/100 m² | 6 people | 3 cars | density metric |
| RB003-DTT-0058 | Chawl Lanes | 00:00 | medium | 18 props/100 m² | 15 people | 7 cars | density metric |
| RB003-DTT-0059 | Chawl Lanes | 00:00 | high | 18 props/100 m² | 30 people | 12 cars | density metric |
| RB003-DTT-0060 | Chawl Lanes | 00:00 | ultra | 18 props/100 m² | 60 people | 20 cars | density metric |
| RB003-DTT-0061 | Chawl Lanes | 01:00 | low | 18 props/100 m² | 4 people | 2 cars | density metric |
| RB003-DTT-0062 | Chawl Lanes | 01:00 | medium | 18 props/100 m² | 12 people | 5 cars | density metric |
| RB003-DTT-0063 | Chawl Lanes | 01:00 | high | 18 props/100 m² | 24 people | 9 cars | density metric |
| RB003-DTT-0064 | Chawl Lanes | 01:00 | ultra | 18 props/100 m² | 48 people | 16 cars | density metric |
| RB003-DTT-0065 | Chawl Lanes | 02:00 | low | 18 props/100 m² | 3 people | 1 cars | density metric |
| RB003-DTT-0066 | Chawl Lanes | 02:00 | medium | 18 props/100 m² | 9 people | 4 cars | density metric |
| RB003-DTT-0067 | Chawl Lanes | 02:00 | high | 18 props/100 m² | 18 people | 7 cars | density metric |
| RB003-DTT-0068 | Chawl Lanes | 02:00 | ultra | 18 props/100 m² | 36 people | 12 cars | density metric |
| RB003-DTT-0069 | Chawl Lanes | 03:00 | low | 18 props/100 m² | 3 people | 1 cars | density metric |
| RB003-DTT-0070 | Chawl Lanes | 03:00 | medium | 18 props/100 m² | 7 people | 3 cars | density metric |
| RB003-DTT-0071 | Chawl Lanes | 03:00 | high | 18 props/100 m² | 15 people | 6 cars | density metric |
| RB003-DTT-0072 | Chawl Lanes | 03:00 | ultra | 18 props/100 m² | 30 people | 10 cars | density metric |
| RB003-DTT-0073 | Chawl Lanes | 03:17 | low | 18 props/100 m² | 1 people | 0 cars | density metric |
| RB003-DTT-0074 | Chawl Lanes | 03:17 | medium | 18 props/100 m² | 4 people | 2 cars | density metric |
| RB003-DTT-0075 | Chawl Lanes | 03:17 | high | 18 props/100 m² | 9 people | 3 cars | density metric |
| RB003-DTT-0076 | Chawl Lanes | 03:17 | ultra | 18 props/100 m² | 18 people | 6 cars | density metric |
| RB003-DTT-0077 | Chawl Lanes | 04:00 | low | 18 props/100 m² | 2 people | 1 cars | density metric |
| RB003-DTT-0078 | Chawl Lanes | 04:00 | medium | 18 props/100 m² | 6 people | 4 cars | density metric |
| RB003-DTT-0079 | Chawl Lanes | 04:00 | high | 18 props/100 m² | 12 people | 7 cars | density metric |
| RB003-DTT-0080 | Chawl Lanes | 04:00 | ultra | 18 props/100 m² | 24 people | 12 cars | density metric |
| RB003-DTT-0081 | Old City | 20:00 | low | 14 props/100 m² | 10 people | 6 cars | density metric |
| RB003-DTT-0082 | Old City | 20:00 | medium | 14 props/100 m² | 27 people | 14 cars | density metric |
| RB003-DTT-0083 | Old City | 20:00 | high | 14 props/100 m² | 54 people | 24 cars | density metric |
| RB003-DTT-0084 | Old City | 20:00 | ultra | 14 props/100 m² | 108 people | 40 cars | density metric |
| RB003-DTT-0085 | Old City | 21:00 | low | 14 props/100 m² | 9 people | 5 cars | density metric |
| RB003-DTT-0086 | Old City | 21:00 | medium | 14 props/100 m² | 24 people | 12 cars | density metric |
| RB003-DTT-0087 | Old City | 21:00 | high | 14 props/100 m² | 48 people | 21 cars | density metric |
| RB003-DTT-0088 | Old City | 21:00 | ultra | 14 props/100 m² | 97 people | 36 cars | density metric |
| RB003-DTT-0089 | Old City | 22:00 | low | 14 props/100 m² | 8 people | 4 cars | density metric |
| RB003-DTT-0090 | Old City | 22:00 | medium | 14 props/100 m² | 20 people | 11 cars | density metric |
| RB003-DTT-0091 | Old City | 22:00 | high | 14 props/100 m² | 40 people | 19 cars | density metric |
| RB003-DTT-0092 | Old City | 22:00 | ultra | 14 props/100 m² | 81 people | 32 cars | density metric |
| RB003-DTT-0093 | Old City | 23:00 | low | 14 props/100 m² | 6 people | 3 cars | density metric |
| RB003-DTT-0094 | Old City | 23:00 | medium | 14 props/100 m² | 16 people | 9 cars | density metric |
| RB003-DTT-0095 | Old City | 23:00 | high | 14 props/100 m² | 32 people | 15 cars | density metric |
| RB003-DTT-0096 | Old City | 23:00 | ultra | 14 props/100 m² | 64 people | 26 cars | density metric |
| RB003-DTT-0097 | Old City | 00:00 | low | 14 props/100 m² | 5 people | 3 cars | density metric |
| RB003-DTT-0098 | Old City | 00:00 | medium | 14 props/100 m² | 13 people | 7 cars | density metric |
| RB003-DTT-0099 | Old City | 00:00 | high | 14 props/100 m² | 27 people | 12 cars | density metric |
| RB003-DTT-0100 | Old City | 00:00 | ultra | 14 props/100 m² | 54 people | 20 cars | density metric |
| RB003-DTT-0101 | Old City | 01:00 | low | 14 props/100 m² | 4 people | 2 cars | density metric |
| RB003-DTT-0102 | Old City | 01:00 | medium | 14 props/100 m² | 10 people | 5 cars | density metric |
| RB003-DTT-0103 | Old City | 01:00 | high | 14 props/100 m² | 21 people | 9 cars | density metric |
| RB003-DTT-0104 | Old City | 01:00 | ultra | 14 props/100 m² | 43 people | 16 cars | density metric |
| RB003-DTT-0105 | Old City | 02:00 | low | 14 props/100 m² | 3 people | 1 cars | density metric |
| RB003-DTT-0106 | Old City | 02:00 | medium | 14 props/100 m² | 8 people | 4 cars | density metric |
| RB003-DTT-0107 | Old City | 02:00 | high | 14 props/100 m² | 16 people | 7 cars | density metric |
| RB003-DTT-0108 | Old City | 02:00 | ultra | 14 props/100 m² | 32 people | 12 cars | density metric |
| RB003-DTT-0109 | Old City | 03:00 | low | 14 props/100 m² | 2 people | 1 cars | density metric |
| RB003-DTT-0110 | Old City | 03:00 | medium | 14 props/100 m² | 6 people | 3 cars | density metric |
| RB003-DTT-0111 | Old City | 03:00 | high | 14 props/100 m² | 13 people | 6 cars | density metric |
| RB003-DTT-0112 | Old City | 03:00 | ultra | 14 props/100 m² | 27 people | 10 cars | density metric |
| RB003-DTT-0113 | Old City | 03:17 | low | 14 props/100 m² | 1 people | 0 cars | density metric |
| RB003-DTT-0114 | Old City | 03:17 | medium | 14 props/100 m² | 4 people | 2 cars | density metric |
| RB003-DTT-0115 | Old City | 03:17 | high | 14 props/100 m² | 8 people | 3 cars | density metric |
| RB003-DTT-0116 | Old City | 03:17 | ultra | 14 props/100 m² | 16 people | 6 cars | density metric |
| RB003-DTT-0117 | Old City | 04:00 | low | 14 props/100 m² | 2 people | 1 cars | density metric |
| RB003-DTT-0118 | Old City | 04:00 | medium | 14 props/100 m² | 5 people | 4 cars | density metric |
| RB003-DTT-0119 | Old City | 04:00 | high | 14 props/100 m² | 10 people | 7 cars | density metric |
| RB003-DTT-0120 | Old City | 04:00 | ultra | 14 props/100 m² | 21 people | 12 cars | density metric |
| RB003-DTT-0121 | Fort | 20:00 | low | 4 props/100 m² | 3 people | 6 cars | density metric |
| RB003-DTT-0122 | Fort | 20:00 | medium | 4 props/100 m² | 9 people | 14 cars | density metric |
| RB003-DTT-0123 | Fort | 20:00 | high | 4 props/100 m² | 18 people | 24 cars | density metric |
| RB003-DTT-0124 | Fort | 20:00 | ultra | 4 props/100 m² | 36 people | 40 cars | density metric |
| RB003-DTT-0125 | Fort | 21:00 | low | 4 props/100 m² | 3 people | 5 cars | density metric |
| RB003-DTT-0126 | Fort | 21:00 | medium | 4 props/100 m² | 8 people | 12 cars | density metric |
| RB003-DTT-0127 | Fort | 21:00 | high | 4 props/100 m² | 16 people | 21 cars | density metric |
| RB003-DTT-0128 | Fort | 21:00 | ultra | 4 props/100 m² | 32 people | 36 cars | density metric |
| RB003-DTT-0129 | Fort | 22:00 | low | 4 props/100 m² | 2 people | 4 cars | density metric |
| RB003-DTT-0130 | Fort | 22:00 | medium | 4 props/100 m² | 6 people | 11 cars | density metric |
| RB003-DTT-0131 | Fort | 22:00 | high | 4 props/100 m² | 13 people | 19 cars | density metric |
| RB003-DTT-0132 | Fort | 22:00 | ultra | 4 props/100 m² | 27 people | 32 cars | density metric |
| RB003-DTT-0133 | Fort | 23:00 | low | 4 props/100 m² | 2 people | 3 cars | density metric |
| RB003-DTT-0134 | Fort | 23:00 | medium | 4 props/100 m² | 5 people | 9 cars | density metric |
| RB003-DTT-0135 | Fort | 23:00 | high | 4 props/100 m² | 10 people | 15 cars | density metric |
| RB003-DTT-0136 | Fort | 23:00 | ultra | 4 props/100 m² | 21 people | 26 cars | density metric |
| RB003-DTT-0137 | Fort | 00:00 | low | 4 props/100 m² | 1 people | 3 cars | density metric |
| RB003-DTT-0138 | Fort | 00:00 | medium | 4 props/100 m² | 4 people | 7 cars | density metric |
| RB003-DTT-0139 | Fort | 00:00 | high | 4 props/100 m² | 9 people | 12 cars | density metric |
| RB003-DTT-0140 | Fort | 00:00 | ultra | 4 props/100 m² | 18 people | 20 cars | density metric |
| RB003-DTT-0141 | Fort | 01:00 | low | 4 props/100 m² | 1 people | 2 cars | density metric |
| RB003-DTT-0142 | Fort | 01:00 | medium | 4 props/100 m² | 3 people | 5 cars | density metric |
| RB003-DTT-0143 | Fort | 01:00 | high | 4 props/100 m² | 7 people | 9 cars | density metric |
| RB003-DTT-0144 | Fort | 01:00 | ultra | 4 props/100 m² | 14 people | 16 cars | density metric |
| RB003-DTT-0145 | Fort | 02:00 | low | 4 props/100 m² | 1 people | 1 cars | density metric |
| RB003-DTT-0146 | Fort | 02:00 | medium | 4 props/100 m² | 2 people | 4 cars | density metric |
| RB003-DTT-0147 | Fort | 02:00 | high | 4 props/100 m² | 5 people | 7 cars | density metric |
| RB003-DTT-0148 | Fort | 02:00 | ultra | 4 props/100 m² | 10 people | 12 cars | density metric |
| RB003-DTT-0149 | Fort | 03:00 | low | 4 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0150 | Fort | 03:00 | medium | 4 props/100 m² | 2 people | 3 cars | density metric |
| RB003-DTT-0151 | Fort | 03:00 | high | 4 props/100 m² | 4 people | 6 cars | density metric |
| RB003-DTT-0152 | Fort | 03:00 | ultra | 4 props/100 m² | 9 people | 10 cars | density metric |
| RB003-DTT-0153 | Fort | 03:17 | low | 4 props/100 m² | 0 people | 0 cars | density metric |
| RB003-DTT-0154 | Fort | 03:17 | medium | 4 props/100 m² | 1 people | 2 cars | density metric |
| RB003-DTT-0155 | Fort | 03:17 | high | 4 props/100 m² | 2 people | 3 cars | density metric |
| RB003-DTT-0156 | Fort | 03:17 | ultra | 4 props/100 m² | 5 people | 6 cars | density metric |
| RB003-DTT-0157 | Fort | 04:00 | low | 4 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0158 | Fort | 04:00 | medium | 4 props/100 m² | 1 people | 4 cars | density metric |
| RB003-DTT-0159 | Fort | 04:00 | high | 4 props/100 m² | 3 people | 7 cars | density metric |
| RB003-DTT-0160 | Fort | 04:00 | ultra | 4 props/100 m² | 7 people | 12 cars | density metric |
| RB003-DTT-0161 | Glass Towers | 20:00 | low | 7 props/100 m² | 7 people | 6 cars | density metric |
| RB003-DTT-0162 | Glass Towers | 20:00 | medium | 7 props/100 m² | 18 people | 14 cars | density metric |
| RB003-DTT-0163 | Glass Towers | 20:00 | high | 7 props/100 m² | 36 people | 24 cars | density metric |
| RB003-DTT-0164 | Glass Towers | 20:00 | ultra | 7 props/100 m² | 72 people | 40 cars | density metric |
| RB003-DTT-0165 | Glass Towers | 21:00 | low | 7 props/100 m² | 6 people | 5 cars | density metric |
| RB003-DTT-0166 | Glass Towers | 21:00 | medium | 7 props/100 m² | 16 people | 12 cars | density metric |
| RB003-DTT-0167 | Glass Towers | 21:00 | high | 7 props/100 m² | 32 people | 21 cars | density metric |
| RB003-DTT-0168 | Glass Towers | 21:00 | ultra | 7 props/100 m² | 64 people | 36 cars | density metric |
| RB003-DTT-0169 | Glass Towers | 22:00 | low | 7 props/100 m² | 5 people | 4 cars | density metric |
| RB003-DTT-0170 | Glass Towers | 22:00 | medium | 7 props/100 m² | 13 people | 11 cars | density metric |
| RB003-DTT-0171 | Glass Towers | 22:00 | high | 7 props/100 m² | 27 people | 19 cars | density metric |
| RB003-DTT-0172 | Glass Towers | 22:00 | ultra | 7 props/100 m² | 54 people | 32 cars | density metric |
| RB003-DTT-0173 | Glass Towers | 23:00 | low | 7 props/100 m² | 4 people | 3 cars | density metric |
| RB003-DTT-0174 | Glass Towers | 23:00 | medium | 7 props/100 m² | 10 people | 9 cars | density metric |
| RB003-DTT-0175 | Glass Towers | 23:00 | high | 7 props/100 m² | 21 people | 15 cars | density metric |
| RB003-DTT-0176 | Glass Towers | 23:00 | ultra | 7 props/100 m² | 43 people | 26 cars | density metric |
| RB003-DTT-0177 | Glass Towers | 00:00 | low | 7 props/100 m² | 3 people | 3 cars | density metric |
| RB003-DTT-0178 | Glass Towers | 00:00 | medium | 7 props/100 m² | 9 people | 7 cars | density metric |
| RB003-DTT-0179 | Glass Towers | 00:00 | high | 7 props/100 m² | 18 people | 12 cars | density metric |
| RB003-DTT-0180 | Glass Towers | 00:00 | ultra | 7 props/100 m² | 36 people | 20 cars | density metric |
| RB003-DTT-0181 | Glass Towers | 01:00 | low | 7 props/100 m² | 2 people | 2 cars | density metric |
| RB003-DTT-0182 | Glass Towers | 01:00 | medium | 7 props/100 m² | 7 people | 5 cars | density metric |
| RB003-DTT-0183 | Glass Towers | 01:00 | high | 7 props/100 m² | 14 people | 9 cars | density metric |
| RB003-DTT-0184 | Glass Towers | 01:00 | ultra | 7 props/100 m² | 28 people | 16 cars | density metric |
| RB003-DTT-0185 | Glass Towers | 02:00 | low | 7 props/100 m² | 2 people | 1 cars | density metric |
| RB003-DTT-0186 | Glass Towers | 02:00 | medium | 7 props/100 m² | 5 people | 4 cars | density metric |
| RB003-DTT-0187 | Glass Towers | 02:00 | high | 7 props/100 m² | 10 people | 7 cars | density metric |
| RB003-DTT-0188 | Glass Towers | 02:00 | ultra | 7 props/100 m² | 21 people | 12 cars | density metric |
| RB003-DTT-0189 | Glass Towers | 03:00 | low | 7 props/100 m² | 1 people | 1 cars | density metric |
| RB003-DTT-0190 | Glass Towers | 03:00 | medium | 7 props/100 m² | 4 people | 3 cars | density metric |
| RB003-DTT-0191 | Glass Towers | 03:00 | high | 7 props/100 m² | 9 people | 6 cars | density metric |
| RB003-DTT-0192 | Glass Towers | 03:00 | ultra | 7 props/100 m² | 18 people | 10 cars | density metric |
| RB003-DTT-0193 | Glass Towers | 03:17 | low | 7 props/100 m² | 1 people | 0 cars | density metric |
| RB003-DTT-0194 | Glass Towers | 03:17 | medium | 7 props/100 m² | 2 people | 2 cars | density metric |
| RB003-DTT-0195 | Glass Towers | 03:17 | high | 7 props/100 m² | 5 people | 3 cars | density metric |
| RB003-DTT-0196 | Glass Towers | 03:17 | ultra | 7 props/100 m² | 10 people | 6 cars | density metric |
| RB003-DTT-0197 | Glass Towers | 04:00 | low | 7 props/100 m² | 1 people | 1 cars | density metric |
| RB003-DTT-0198 | Glass Towers | 04:00 | medium | 7 props/100 m² | 3 people | 4 cars | density metric |
| RB003-DTT-0199 | Glass Towers | 04:00 | high | 7 props/100 m² | 7 people | 7 cars | density metric |
| RB003-DTT-0200 | Glass Towers | 04:00 | ultra | 7 props/100 m² | 14 people | 12 cars | density metric |
| RB003-DTT-0201 | Fish Market | 20:00 | low | 20 props/100 m² | 12 people | 6 cars | density metric |
| RB003-DTT-0202 | Fish Market | 20:00 | medium | 20 props/100 m² | 30 people | 14 cars | density metric |
| RB003-DTT-0203 | Fish Market | 20:00 | high | 20 props/100 m² | 60 people | 24 cars | density metric |
| RB003-DTT-0204 | Fish Market | 20:00 | ultra | 20 props/100 m² | 120 people | 40 cars | density metric |
| RB003-DTT-0205 | Fish Market | 21:00 | low | 20 props/100 m² | 10 people | 5 cars | density metric |
| RB003-DTT-0206 | Fish Market | 21:00 | medium | 20 props/100 m² | 27 people | 12 cars | density metric |
| RB003-DTT-0207 | Fish Market | 21:00 | high | 20 props/100 m² | 54 people | 21 cars | density metric |
| RB003-DTT-0208 | Fish Market | 21:00 | ultra | 20 props/100 m² | 108 people | 36 cars | density metric |
| RB003-DTT-0209 | Fish Market | 22:00 | low | 20 props/100 m² | 9 people | 4 cars | density metric |
| RB003-DTT-0210 | Fish Market | 22:00 | medium | 20 props/100 m² | 22 people | 11 cars | density metric |
| RB003-DTT-0211 | Fish Market | 22:00 | high | 20 props/100 m² | 45 people | 19 cars | density metric |
| RB003-DTT-0212 | Fish Market | 22:00 | ultra | 20 props/100 m² | 90 people | 32 cars | density metric |
| RB003-DTT-0213 | Fish Market | 23:00 | low | 20 props/100 m² | 7 people | 3 cars | density metric |
| RB003-DTT-0214 | Fish Market | 23:00 | medium | 20 props/100 m² | 18 people | 9 cars | density metric |
| RB003-DTT-0215 | Fish Market | 23:00 | high | 20 props/100 m² | 36 people | 15 cars | density metric |
| RB003-DTT-0216 | Fish Market | 23:00 | ultra | 20 props/100 m² | 72 people | 26 cars | density metric |
| RB003-DTT-0217 | Fish Market | 00:00 | low | 20 props/100 m² | 6 people | 3 cars | density metric |
| RB003-DTT-0218 | Fish Market | 00:00 | medium | 20 props/100 m² | 15 people | 7 cars | density metric |
| RB003-DTT-0219 | Fish Market | 00:00 | high | 20 props/100 m² | 30 people | 12 cars | density metric |
| RB003-DTT-0220 | Fish Market | 00:00 | ultra | 20 props/100 m² | 60 people | 20 cars | density metric |
| RB003-DTT-0221 | Fish Market | 01:00 | low | 20 props/100 m² | 4 people | 2 cars | density metric |
| RB003-DTT-0222 | Fish Market | 01:00 | medium | 20 props/100 m² | 12 people | 5 cars | density metric |
| RB003-DTT-0223 | Fish Market | 01:00 | high | 20 props/100 m² | 24 people | 9 cars | density metric |
| RB003-DTT-0224 | Fish Market | 01:00 | ultra | 20 props/100 m² | 48 people | 16 cars | density metric |
| RB003-DTT-0225 | Fish Market | 02:00 | low | 20 props/100 m² | 3 people | 1 cars | density metric |
| RB003-DTT-0226 | Fish Market | 02:00 | medium | 20 props/100 m² | 9 people | 4 cars | density metric |
| RB003-DTT-0227 | Fish Market | 02:00 | high | 20 props/100 m² | 18 people | 7 cars | density metric |
| RB003-DTT-0228 | Fish Market | 02:00 | ultra | 20 props/100 m² | 36 people | 12 cars | density metric |
| RB003-DTT-0229 | Fish Market | 03:00 | low | 20 props/100 m² | 3 people | 1 cars | density metric |
| RB003-DTT-0230 | Fish Market | 03:00 | medium | 20 props/100 m² | 7 people | 3 cars | density metric |
| RB003-DTT-0231 | Fish Market | 03:00 | high | 20 props/100 m² | 15 people | 6 cars | density metric |
| RB003-DTT-0232 | Fish Market | 03:00 | ultra | 20 props/100 m² | 30 people | 10 cars | density metric |
| RB003-DTT-0233 | Fish Market | 03:17 | low | 20 props/100 m² | 1 people | 0 cars | density metric |
| RB003-DTT-0234 | Fish Market | 03:17 | medium | 20 props/100 m² | 4 people | 2 cars | density metric |
| RB003-DTT-0235 | Fish Market | 03:17 | high | 20 props/100 m² | 9 people | 3 cars | density metric |
| RB003-DTT-0236 | Fish Market | 03:17 | ultra | 20 props/100 m² | 18 people | 6 cars | density metric |
| RB003-DTT-0237 | Fish Market | 04:00 | low | 20 props/100 m² | 2 people | 1 cars | density metric |
| RB003-DTT-0238 | Fish Market | 04:00 | medium | 20 props/100 m² | 6 people | 4 cars | density metric |
| RB003-DTT-0239 | Fish Market | 04:00 | high | 20 props/100 m² | 12 people | 7 cars | density metric |
| RB003-DTT-0240 | Fish Market | 04:00 | ultra | 20 props/100 m² | 24 people | 12 cars | density metric |
| RB003-DTT-0241 | Rail Yard | 20:00 | low | 5 props/100 m² | 3 people | 6 cars | density metric |
| RB003-DTT-0242 | Rail Yard | 20:00 | medium | 5 props/100 m² | 9 people | 14 cars | density metric |
| RB003-DTT-0243 | Rail Yard | 20:00 | high | 5 props/100 m² | 18 people | 24 cars | density metric |
| RB003-DTT-0244 | Rail Yard | 20:00 | ultra | 5 props/100 m² | 36 people | 40 cars | density metric |
| RB003-DTT-0245 | Rail Yard | 21:00 | low | 5 props/100 m² | 3 people | 5 cars | density metric |
| RB003-DTT-0246 | Rail Yard | 21:00 | medium | 5 props/100 m² | 8 people | 12 cars | density metric |
| RB003-DTT-0247 | Rail Yard | 21:00 | high | 5 props/100 m² | 16 people | 21 cars | density metric |
| RB003-DTT-0248 | Rail Yard | 21:00 | ultra | 5 props/100 m² | 32 people | 36 cars | density metric |
| RB003-DTT-0249 | Rail Yard | 22:00 | low | 5 props/100 m² | 2 people | 4 cars | density metric |
| RB003-DTT-0250 | Rail Yard | 22:00 | medium | 5 props/100 m² | 6 people | 11 cars | density metric |
| RB003-DTT-0251 | Rail Yard | 22:00 | high | 5 props/100 m² | 13 people | 19 cars | density metric |
| RB003-DTT-0252 | Rail Yard | 22:00 | ultra | 5 props/100 m² | 27 people | 32 cars | density metric |
| RB003-DTT-0253 | Rail Yard | 23:00 | low | 5 props/100 m² | 2 people | 3 cars | density metric |
| RB003-DTT-0254 | Rail Yard | 23:00 | medium | 5 props/100 m² | 5 people | 9 cars | density metric |
| RB003-DTT-0255 | Rail Yard | 23:00 | high | 5 props/100 m² | 10 people | 15 cars | density metric |
| RB003-DTT-0256 | Rail Yard | 23:00 | ultra | 5 props/100 m² | 21 people | 26 cars | density metric |
| RB003-DTT-0257 | Rail Yard | 00:00 | low | 5 props/100 m² | 1 people | 3 cars | density metric |
| RB003-DTT-0258 | Rail Yard | 00:00 | medium | 5 props/100 m² | 4 people | 7 cars | density metric |
| RB003-DTT-0259 | Rail Yard | 00:00 | high | 5 props/100 m² | 9 people | 12 cars | density metric |
| RB003-DTT-0260 | Rail Yard | 00:00 | ultra | 5 props/100 m² | 18 people | 20 cars | density metric |
| RB003-DTT-0261 | Rail Yard | 01:00 | low | 5 props/100 m² | 1 people | 2 cars | density metric |
| RB003-DTT-0262 | Rail Yard | 01:00 | medium | 5 props/100 m² | 3 people | 5 cars | density metric |
| RB003-DTT-0263 | Rail Yard | 01:00 | high | 5 props/100 m² | 7 people | 9 cars | density metric |
| RB003-DTT-0264 | Rail Yard | 01:00 | ultra | 5 props/100 m² | 14 people | 16 cars | density metric |
| RB003-DTT-0265 | Rail Yard | 02:00 | low | 5 props/100 m² | 1 people | 1 cars | density metric |
| RB003-DTT-0266 | Rail Yard | 02:00 | medium | 5 props/100 m² | 2 people | 4 cars | density metric |
| RB003-DTT-0267 | Rail Yard | 02:00 | high | 5 props/100 m² | 5 people | 7 cars | density metric |
| RB003-DTT-0268 | Rail Yard | 02:00 | ultra | 5 props/100 m² | 10 people | 12 cars | density metric |
| RB003-DTT-0269 | Rail Yard | 03:00 | low | 5 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0270 | Rail Yard | 03:00 | medium | 5 props/100 m² | 2 people | 3 cars | density metric |
| RB003-DTT-0271 | Rail Yard | 03:00 | high | 5 props/100 m² | 4 people | 6 cars | density metric |
| RB003-DTT-0272 | Rail Yard | 03:00 | ultra | 5 props/100 m² | 9 people | 10 cars | density metric |
| RB003-DTT-0273 | Rail Yard | 03:17 | low | 5 props/100 m² | 0 people | 0 cars | density metric |
| RB003-DTT-0274 | Rail Yard | 03:17 | medium | 5 props/100 m² | 1 people | 2 cars | density metric |
| RB003-DTT-0275 | Rail Yard | 03:17 | high | 5 props/100 m² | 2 people | 3 cars | density metric |
| RB003-DTT-0276 | Rail Yard | 03:17 | ultra | 5 props/100 m² | 5 people | 6 cars | density metric |
| RB003-DTT-0277 | Rail Yard | 04:00 | low | 5 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0278 | Rail Yard | 04:00 | medium | 5 props/100 m² | 1 people | 4 cars | density metric |
| RB003-DTT-0279 | Rail Yard | 04:00 | high | 5 props/100 m² | 3 people | 7 cars | density metric |
| RB003-DTT-0280 | Rail Yard | 04:00 | ultra | 5 props/100 m² | 7 people | 12 cars | density metric |
| RB003-DTT-0281 | Sea Face | 20:00 | low | 8 props/100 m² | 9 people | 6 cars | density metric |
| RB003-DTT-0282 | Sea Face | 20:00 | medium | 8 props/100 m² | 24 people | 14 cars | density metric |
| RB003-DTT-0283 | Sea Face | 20:00 | high | 8 props/100 m² | 48 people | 24 cars | density metric |
| RB003-DTT-0284 | Sea Face | 20:00 | ultra | 8 props/100 m² | 96 people | 40 cars | density metric |
| RB003-DTT-0285 | Sea Face | 21:00 | low | 8 props/100 m² | 8 people | 5 cars | density metric |
| RB003-DTT-0286 | Sea Face | 21:00 | medium | 8 props/100 m² | 21 people | 12 cars | density metric |
| RB003-DTT-0287 | Sea Face | 21:00 | high | 8 props/100 m² | 43 people | 21 cars | density metric |
| RB003-DTT-0288 | Sea Face | 21:00 | ultra | 8 props/100 m² | 86 people | 36 cars | density metric |
| RB003-DTT-0289 | Sea Face | 22:00 | low | 8 props/100 m² | 7 people | 4 cars | density metric |
| RB003-DTT-0290 | Sea Face | 22:00 | medium | 8 props/100 m² | 18 people | 11 cars | density metric |
| RB003-DTT-0291 | Sea Face | 22:00 | high | 8 props/100 m² | 36 people | 19 cars | density metric |
| RB003-DTT-0292 | Sea Face | 22:00 | ultra | 8 props/100 m² | 72 people | 32 cars | density metric |
| RB003-DTT-0293 | Sea Face | 23:00 | low | 8 props/100 m² | 5 people | 3 cars | density metric |
| RB003-DTT-0294 | Sea Face | 23:00 | medium | 8 props/100 m² | 14 people | 9 cars | density metric |
| RB003-DTT-0295 | Sea Face | 23:00 | high | 8 props/100 m² | 28 people | 15 cars | density metric |
| RB003-DTT-0296 | Sea Face | 23:00 | ultra | 8 props/100 m² | 57 people | 26 cars | density metric |
| RB003-DTT-0297 | Sea Face | 00:00 | low | 8 props/100 m² | 4 people | 3 cars | density metric |
| RB003-DTT-0298 | Sea Face | 00:00 | medium | 8 props/100 m² | 12 people | 7 cars | density metric |
| RB003-DTT-0299 | Sea Face | 00:00 | high | 8 props/100 m² | 24 people | 12 cars | density metric |
| RB003-DTT-0300 | Sea Face | 00:00 | ultra | 8 props/100 m² | 48 people | 20 cars | density metric |
| RB003-DTT-0301 | Sea Face | 01:00 | low | 8 props/100 m² | 3 people | 2 cars | density metric |
| RB003-DTT-0302 | Sea Face | 01:00 | medium | 8 props/100 m² | 9 people | 5 cars | density metric |
| RB003-DTT-0303 | Sea Face | 01:00 | high | 8 props/100 m² | 19 people | 9 cars | density metric |
| RB003-DTT-0304 | Sea Face | 01:00 | ultra | 8 props/100 m² | 38 people | 16 cars | density metric |
| RB003-DTT-0305 | Sea Face | 02:00 | low | 8 props/100 m² | 2 people | 1 cars | density metric |
| RB003-DTT-0306 | Sea Face | 02:00 | medium | 8 props/100 m² | 7 people | 4 cars | density metric |
| RB003-DTT-0307 | Sea Face | 02:00 | high | 8 props/100 m² | 14 people | 7 cars | density metric |
| RB003-DTT-0308 | Sea Face | 02:00 | ultra | 8 props/100 m² | 28 people | 12 cars | density metric |
| RB003-DTT-0309 | Sea Face | 03:00 | low | 8 props/100 m² | 2 people | 1 cars | density metric |
| RB003-DTT-0310 | Sea Face | 03:00 | medium | 8 props/100 m² | 6 people | 3 cars | density metric |
| RB003-DTT-0311 | Sea Face | 03:00 | high | 8 props/100 m² | 12 people | 6 cars | density metric |
| RB003-DTT-0312 | Sea Face | 03:00 | ultra | 8 props/100 m² | 24 people | 10 cars | density metric |
| RB003-DTT-0313 | Sea Face | 03:17 | low | 8 props/100 m² | 1 people | 0 cars | density metric |
| RB003-DTT-0314 | Sea Face | 03:17 | medium | 8 props/100 m² | 3 people | 2 cars | density metric |
| RB003-DTT-0315 | Sea Face | 03:17 | high | 8 props/100 m² | 7 people | 3 cars | density metric |
| RB003-DTT-0316 | Sea Face | 03:17 | ultra | 8 props/100 m² | 14 people | 6 cars | density metric |
| RB003-DTT-0317 | Sea Face | 04:00 | low | 8 props/100 m² | 1 people | 1 cars | density metric |
| RB003-DTT-0318 | Sea Face | 04:00 | medium | 8 props/100 m² | 4 people | 4 cars | density metric |
| RB003-DTT-0319 | Sea Face | 04:00 | high | 8 props/100 m² | 9 people | 7 cars | density metric |
| RB003-DTT-0320 | Sea Face | 04:00 | ultra | 8 props/100 m² | 19 people | 12 cars | density metric |
| RB003-DTT-0321 | Tunnels | 20:00 | low | 6 props/100 m² | 2 people | 6 cars | density metric |
| RB003-DTT-0322 | Tunnels | 20:00 | medium | 6 props/100 m² | 6 people | 14 cars | density metric |
| RB003-DTT-0323 | Tunnels | 20:00 | high | 6 props/100 m² | 12 people | 24 cars | density metric |
| RB003-DTT-0324 | Tunnels | 20:00 | ultra | 6 props/100 m² | 24 people | 40 cars | density metric |
| RB003-DTT-0325 | Tunnels | 21:00 | low | 6 props/100 m² | 2 people | 5 cars | density metric |
| RB003-DTT-0326 | Tunnels | 21:00 | medium | 6 props/100 m² | 5 people | 12 cars | density metric |
| RB003-DTT-0327 | Tunnels | 21:00 | high | 6 props/100 m² | 10 people | 21 cars | density metric |
| RB003-DTT-0328 | Tunnels | 21:00 | ultra | 6 props/100 m² | 21 people | 36 cars | density metric |
| RB003-DTT-0329 | Tunnels | 22:00 | low | 6 props/100 m² | 1 people | 4 cars | density metric |
| RB003-DTT-0330 | Tunnels | 22:00 | medium | 6 props/100 m² | 4 people | 11 cars | density metric |
| RB003-DTT-0331 | Tunnels | 22:00 | high | 6 props/100 m² | 9 people | 19 cars | density metric |
| RB003-DTT-0332 | Tunnels | 22:00 | ultra | 6 props/100 m² | 18 people | 32 cars | density metric |
| RB003-DTT-0333 | Tunnels | 23:00 | low | 6 props/100 m² | 1 people | 3 cars | density metric |
| RB003-DTT-0334 | Tunnels | 23:00 | medium | 6 props/100 m² | 3 people | 9 cars | density metric |
| RB003-DTT-0335 | Tunnels | 23:00 | high | 6 props/100 m² | 7 people | 15 cars | density metric |
| RB003-DTT-0336 | Tunnels | 23:00 | ultra | 6 props/100 m² | 14 people | 26 cars | density metric |
| RB003-DTT-0337 | Tunnels | 00:00 | low | 6 props/100 m² | 1 people | 3 cars | density metric |
| RB003-DTT-0338 | Tunnels | 00:00 | medium | 6 props/100 m² | 3 people | 7 cars | density metric |
| RB003-DTT-0339 | Tunnels | 00:00 | high | 6 props/100 m² | 6 people | 12 cars | density metric |
| RB003-DTT-0340 | Tunnels | 00:00 | ultra | 6 props/100 m² | 12 people | 20 cars | density metric |
| RB003-DTT-0341 | Tunnels | 01:00 | low | 6 props/100 m² | 0 people | 2 cars | density metric |
| RB003-DTT-0342 | Tunnels | 01:00 | medium | 6 props/100 m² | 2 people | 5 cars | density metric |
| RB003-DTT-0343 | Tunnels | 01:00 | high | 6 props/100 m² | 4 people | 9 cars | density metric |
| RB003-DTT-0344 | Tunnels | 01:00 | ultra | 6 props/100 m² | 9 people | 16 cars | density metric |
| RB003-DTT-0345 | Tunnels | 02:00 | low | 6 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0346 | Tunnels | 02:00 | medium | 6 props/100 m² | 1 people | 4 cars | density metric |
| RB003-DTT-0347 | Tunnels | 02:00 | high | 6 props/100 m² | 3 people | 7 cars | density metric |
| RB003-DTT-0348 | Tunnels | 02:00 | ultra | 6 props/100 m² | 7 people | 12 cars | density metric |
| RB003-DTT-0349 | Tunnels | 03:00 | low | 6 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0350 | Tunnels | 03:00 | medium | 6 props/100 m² | 1 people | 3 cars | density metric |
| RB003-DTT-0351 | Tunnels | 03:00 | high | 6 props/100 m² | 3 people | 6 cars | density metric |
| RB003-DTT-0352 | Tunnels | 03:00 | ultra | 6 props/100 m² | 6 people | 10 cars | density metric |
| RB003-DTT-0353 | Tunnels | 03:17 | low | 6 props/100 m² | 0 people | 0 cars | density metric |
| RB003-DTT-0354 | Tunnels | 03:17 | medium | 6 props/100 m² | 0 people | 2 cars | density metric |
| RB003-DTT-0355 | Tunnels | 03:17 | high | 6 props/100 m² | 1 people | 3 cars | density metric |
| RB003-DTT-0356 | Tunnels | 03:17 | ultra | 6 props/100 m² | 3 people | 6 cars | density metric |
| RB003-DTT-0357 | Tunnels | 04:00 | low | 6 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0358 | Tunnels | 04:00 | medium | 6 props/100 m² | 1 people | 4 cars | density metric |
| RB003-DTT-0359 | Tunnels | 04:00 | high | 6 props/100 m² | 2 people | 7 cars | density metric |
| RB003-DTT-0360 | Tunnels | 04:00 | ultra | 6 props/100 m² | 4 people | 12 cars | density metric |
| RB003-DTT-0361 | Hills | 20:00 | low | 5 props/100 m² | 3 people | 6 cars | density metric |
| RB003-DTT-0362 | Hills | 20:00 | medium | 5 props/100 m² | 7 people | 14 cars | density metric |
| RB003-DTT-0363 | Hills | 20:00 | high | 5 props/100 m² | 15 people | 24 cars | density metric |
| RB003-DTT-0364 | Hills | 20:00 | ultra | 5 props/100 m² | 30 people | 40 cars | density metric |
| RB003-DTT-0365 | Hills | 21:00 | low | 5 props/100 m² | 2 people | 5 cars | density metric |
| RB003-DTT-0366 | Hills | 21:00 | medium | 5 props/100 m² | 6 people | 12 cars | density metric |
| RB003-DTT-0367 | Hills | 21:00 | high | 5 props/100 m² | 13 people | 21 cars | density metric |
| RB003-DTT-0368 | Hills | 21:00 | ultra | 5 props/100 m² | 27 people | 36 cars | density metric |
| RB003-DTT-0369 | Hills | 22:00 | low | 5 props/100 m² | 2 people | 4 cars | density metric |
| RB003-DTT-0370 | Hills | 22:00 | medium | 5 props/100 m² | 5 people | 11 cars | density metric |
| RB003-DTT-0371 | Hills | 22:00 | high | 5 props/100 m² | 11 people | 19 cars | density metric |
| RB003-DTT-0372 | Hills | 22:00 | ultra | 5 props/100 m² | 22 people | 32 cars | density metric |
| RB003-DTT-0373 | Hills | 23:00 | low | 5 props/100 m² | 1 people | 3 cars | density metric |
| RB003-DTT-0374 | Hills | 23:00 | medium | 5 props/100 m² | 4 people | 9 cars | density metric |
| RB003-DTT-0375 | Hills | 23:00 | high | 5 props/100 m² | 9 people | 15 cars | density metric |
| RB003-DTT-0376 | Hills | 23:00 | ultra | 5 props/100 m² | 18 people | 26 cars | density metric |
| RB003-DTT-0377 | Hills | 00:00 | low | 5 props/100 m² | 1 people | 3 cars | density metric |
| RB003-DTT-0378 | Hills | 00:00 | medium | 5 props/100 m² | 3 people | 7 cars | density metric |
| RB003-DTT-0379 | Hills | 00:00 | high | 5 props/100 m² | 7 people | 12 cars | density metric |
| RB003-DTT-0380 | Hills | 00:00 | ultra | 5 props/100 m² | 15 people | 20 cars | density metric |
| RB003-DTT-0381 | Hills | 01:00 | low | 5 props/100 m² | 1 people | 2 cars | density metric |
| RB003-DTT-0382 | Hills | 01:00 | medium | 5 props/100 m² | 3 people | 5 cars | density metric |
| RB003-DTT-0383 | Hills | 01:00 | high | 5 props/100 m² | 6 people | 9 cars | density metric |
| RB003-DTT-0384 | Hills | 01:00 | ultra | 5 props/100 m² | 12 people | 16 cars | density metric |
| RB003-DTT-0385 | Hills | 02:00 | low | 5 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0386 | Hills | 02:00 | medium | 5 props/100 m² | 2 people | 4 cars | density metric |
| RB003-DTT-0387 | Hills | 02:00 | high | 5 props/100 m² | 4 people | 7 cars | density metric |
| RB003-DTT-0388 | Hills | 02:00 | ultra | 5 props/100 m² | 9 people | 12 cars | density metric |
| RB003-DTT-0389 | Hills | 03:00 | low | 5 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0390 | Hills | 03:00 | medium | 5 props/100 m² | 1 people | 3 cars | density metric |
| RB003-DTT-0391 | Hills | 03:00 | high | 5 props/100 m² | 3 people | 6 cars | density metric |
| RB003-DTT-0392 | Hills | 03:00 | ultra | 5 props/100 m² | 7 people | 10 cars | density metric |
| RB003-DTT-0393 | Hills | 03:17 | low | 5 props/100 m² | 0 people | 0 cars | density metric |
| RB003-DTT-0394 | Hills | 03:17 | medium | 5 props/100 m² | 1 people | 2 cars | density metric |
| RB003-DTT-0395 | Hills | 03:17 | high | 5 props/100 m² | 2 people | 3 cars | density metric |
| RB003-DTT-0396 | Hills | 03:17 | ultra | 5 props/100 m² | 4 people | 6 cars | density metric |
| RB003-DTT-0397 | Hills | 04:00 | low | 5 props/100 m² | 0 people | 1 cars | density metric |
| RB003-DTT-0398 | Hills | 04:00 | medium | 5 props/100 m² | 1 people | 4 cars | density metric |
| RB003-DTT-0399 | Hills | 04:00 | high | 5 props/100 m² | 3 people | 7 cars | density metric |
| RB003-DTT-0400 | Hills | 04:00 | ultra | 5 props/100 m² | 6 people | 12 cars | density metric |

## A5. Surface × weather × tier

Surface response and its per-tier cost.

| Test ID | Surface | Weather | Tier | Wet | Sound | Texel | Gate |
|---|---|---|---|---|---|---|---|
| RB003-SWT-0001 | fresh asphalt | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0002 | fresh asphalt | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0003 | fresh asphalt | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0004 | fresh asphalt | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0005 | fresh asphalt | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0006 | fresh asphalt | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0007 | fresh asphalt | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0008 | fresh asphalt | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0009 | fresh asphalt | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0010 | fresh asphalt | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0011 | fresh asphalt | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0012 | fresh asphalt | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0013 | fresh asphalt | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0014 | fresh asphalt | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0015 | fresh asphalt | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0016 | fresh asphalt | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0017 | fresh asphalt | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0018 | fresh asphalt | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0019 | fresh asphalt | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0020 | fresh asphalt | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0021 | fresh asphalt | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0022 | fresh asphalt | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0023 | fresh asphalt | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0024 | fresh asphalt | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0025 | fresh asphalt | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0026 | fresh asphalt | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0027 | fresh asphalt | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0028 | fresh asphalt | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0029 | fresh asphalt | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0030 | fresh asphalt | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0031 | fresh asphalt | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0032 | fresh asphalt | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0033 | worn asphalt | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0034 | worn asphalt | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0035 | worn asphalt | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0036 | worn asphalt | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0037 | worn asphalt | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0038 | worn asphalt | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0039 | worn asphalt | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0040 | worn asphalt | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0041 | worn asphalt | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0042 | worn asphalt | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0043 | worn asphalt | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0044 | worn asphalt | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0045 | worn asphalt | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0046 | worn asphalt | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0047 | worn asphalt | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0048 | worn asphalt | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0049 | worn asphalt | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0050 | worn asphalt | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0051 | worn asphalt | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0052 | worn asphalt | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0053 | worn asphalt | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0054 | worn asphalt | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0055 | worn asphalt | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0056 | worn asphalt | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0057 | worn asphalt | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0058 | worn asphalt | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0059 | worn asphalt | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0060 | worn asphalt | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0061 | worn asphalt | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0062 | worn asphalt | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0063 | worn asphalt | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0064 | worn asphalt | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0065 | concrete | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0066 | concrete | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0067 | concrete | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0068 | concrete | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0069 | concrete | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0070 | concrete | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0071 | concrete | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0072 | concrete | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0073 | concrete | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0074 | concrete | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0075 | concrete | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0076 | concrete | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0077 | concrete | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0078 | concrete | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0079 | concrete | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0080 | concrete | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0081 | concrete | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0082 | concrete | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0083 | concrete | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0084 | concrete | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0085 | concrete | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0086 | concrete | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0087 | concrete | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0088 | concrete | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0089 | concrete | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0090 | concrete | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0091 | concrete | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0092 | concrete | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0093 | concrete | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0094 | concrete | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0095 | concrete | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0096 | concrete | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0097 | red brick | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0098 | red brick | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0099 | red brick | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0100 | red brick | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0101 | red brick | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0102 | red brick | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0103 | red brick | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0104 | red brick | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0105 | red brick | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0106 | red brick | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0107 | red brick | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0108 | red brick | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0109 | red brick | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0110 | red brick | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0111 | red brick | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0112 | red brick | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0113 | red brick | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0114 | red brick | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0115 | red brick | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0116 | red brick | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0117 | red brick | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0118 | red brick | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0119 | red brick | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0120 | red brick | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0121 | red brick | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0122 | red brick | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0123 | red brick | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0124 | red brick | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0125 | red brick | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0126 | red brick | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0127 | red brick | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0128 | red brick | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0129 | lime plaster | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0130 | lime plaster | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0131 | lime plaster | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0132 | lime plaster | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0133 | lime plaster | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0134 | lime plaster | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0135 | lime plaster | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0136 | lime plaster | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0137 | lime plaster | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0138 | lime plaster | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0139 | lime plaster | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0140 | lime plaster | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0141 | lime plaster | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0142 | lime plaster | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0143 | lime plaster | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0144 | lime plaster | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0145 | lime plaster | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0146 | lime plaster | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0147 | lime plaster | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0148 | lime plaster | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0149 | lime plaster | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0150 | lime plaster | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0151 | lime plaster | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0152 | lime plaster | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0153 | lime plaster | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0154 | lime plaster | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0155 | lime plaster | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0156 | lime plaster | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0157 | lime plaster | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0158 | lime plaster | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0159 | lime plaster | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0160 | lime plaster | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0161 | corrugated tin | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0162 | corrugated tin | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0163 | corrugated tin | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0164 | corrugated tin | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0165 | corrugated tin | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0166 | corrugated tin | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0167 | corrugated tin | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0168 | corrugated tin | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0169 | corrugated tin | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0170 | corrugated tin | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0171 | corrugated tin | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0172 | corrugated tin | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0173 | corrugated tin | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0174 | corrugated tin | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0175 | corrugated tin | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0176 | corrugated tin | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0177 | corrugated tin | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0178 | corrugated tin | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0179 | corrugated tin | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0180 | corrugated tin | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0181 | corrugated tin | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0182 | corrugated tin | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0183 | corrugated tin | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0184 | corrugated tin | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0185 | corrugated tin | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0186 | corrugated tin | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0187 | corrugated tin | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0188 | corrugated tin | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0189 | corrugated tin | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0190 | corrugated tin | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0191 | corrugated tin | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0192 | corrugated tin | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0193 | rusted steel | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0194 | rusted steel | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0195 | rusted steel | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0196 | rusted steel | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0197 | rusted steel | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0198 | rusted steel | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0199 | rusted steel | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0200 | rusted steel | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0201 | rusted steel | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0202 | rusted steel | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0203 | rusted steel | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0204 | rusted steel | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0205 | rusted steel | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0206 | rusted steel | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0207 | rusted steel | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0208 | rusted steel | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0209 | rusted steel | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0210 | rusted steel | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0211 | rusted steel | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0212 | rusted steel | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0213 | rusted steel | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0214 | rusted steel | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0215 | rusted steel | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0216 | rusted steel | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0217 | rusted steel | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0218 | rusted steel | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0219 | rusted steel | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0220 | rusted steel | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0221 | rusted steel | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0222 | rusted steel | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0223 | rusted steel | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0224 | rusted steel | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0225 | painted steel | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0226 | painted steel | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0227 | painted steel | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0228 | painted steel | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0229 | painted steel | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0230 | painted steel | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0231 | painted steel | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0232 | painted steel | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0233 | painted steel | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0234 | painted steel | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0235 | painted steel | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0236 | painted steel | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0237 | painted steel | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0238 | painted steel | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0239 | painted steel | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0240 | painted steel | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0241 | painted steel | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0242 | painted steel | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0243 | painted steel | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0244 | painted steel | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0245 | painted steel | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0246 | painted steel | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0247 | painted steel | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0248 | painted steel | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0249 | painted steel | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0250 | painted steel | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0251 | painted steel | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0252 | painted steel | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0253 | painted steel | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0254 | painted steel | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0255 | painted steel | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0256 | painted steel | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0257 | glass | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0258 | glass | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0259 | glass | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0260 | glass | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0261 | glass | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0262 | glass | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0263 | glass | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0264 | glass | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0265 | glass | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0266 | glass | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0267 | glass | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0268 | glass | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0269 | glass | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0270 | glass | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0271 | glass | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0272 | glass | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0273 | glass | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0274 | glass | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0275 | glass | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0276 | glass | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0277 | glass | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0278 | glass | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0279 | glass | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0280 | glass | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0281 | glass | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0282 | glass | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0283 | glass | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0284 | glass | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0285 | glass | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0286 | glass | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0287 | glass | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0288 | glass | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0289 | old wood | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0290 | old wood | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0291 | old wood | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0292 | old wood | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0293 | old wood | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0294 | old wood | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0295 | old wood | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0296 | old wood | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0297 | old wood | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0298 | old wood | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0299 | old wood | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0300 | old wood | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0301 | old wood | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0302 | old wood | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0303 | old wood | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0304 | old wood | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0305 | old wood | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0306 | old wood | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0307 | old wood | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0308 | old wood | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0309 | old wood | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0310 | old wood | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0311 | old wood | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0312 | old wood | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0313 | old wood | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0314 | old wood | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0315 | old wood | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0316 | old wood | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0317 | old wood | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0318 | old wood | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0319 | old wood | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0320 | old wood | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0321 | mud | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0322 | mud | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0323 | mud | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0324 | mud | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0325 | mud | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0326 | mud | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0327 | mud | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0328 | mud | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0329 | mud | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0330 | mud | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0331 | mud | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0332 | mud | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0333 | mud | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0334 | mud | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0335 | mud | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0336 | mud | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0337 | mud | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0338 | mud | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0339 | mud | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0340 | mud | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0341 | mud | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0342 | mud | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0343 | mud | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0344 | mud | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0345 | mud | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0346 | mud | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0347 | mud | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0348 | mud | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0349 | mud | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0350 | mud | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0351 | mud | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0352 | mud | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0353 | sand | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0354 | sand | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0355 | sand | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0356 | sand | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0357 | sand | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0358 | sand | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0359 | sand | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0360 | sand | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0361 | sand | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0362 | sand | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0363 | sand | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0364 | sand | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0365 | sand | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0366 | sand | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0367 | sand | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0368 | sand | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0369 | sand | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0370 | sand | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0371 | sand | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0372 | sand | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0373 | sand | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0374 | sand | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0375 | sand | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0376 | sand | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0377 | sand | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0378 | sand | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0379 | sand | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0380 | sand | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0381 | sand | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0382 | sand | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0383 | sand | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0384 | sand | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0385 | ceramic tile | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0386 | ceramic tile | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0387 | ceramic tile | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0388 | ceramic tile | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0389 | ceramic tile | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0390 | ceramic tile | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0391 | ceramic tile | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0392 | ceramic tile | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0393 | ceramic tile | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0394 | ceramic tile | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0395 | ceramic tile | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0396 | ceramic tile | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0397 | ceramic tile | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0398 | ceramic tile | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0399 | ceramic tile | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0400 | ceramic tile | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0401 | ceramic tile | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0402 | ceramic tile | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0403 | ceramic tile | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0404 | ceramic tile | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0405 | ceramic tile | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0406 | ceramic tile | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0407 | ceramic tile | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0408 | ceramic tile | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0409 | ceramic tile | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0410 | ceramic tile | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0411 | ceramic tile | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0412 | ceramic tile | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0413 | ceramic tile | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0414 | ceramic tile | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0415 | ceramic tile | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0416 | ceramic tile | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0417 | cloth awning | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0418 | cloth awning | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0419 | cloth awning | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0420 | cloth awning | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0421 | cloth awning | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0422 | cloth awning | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0423 | cloth awning | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0424 | cloth awning | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0425 | cloth awning | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0426 | cloth awning | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0427 | cloth awning | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0428 | cloth awning | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0429 | cloth awning | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0430 | cloth awning | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0431 | cloth awning | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0432 | cloth awning | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0433 | cloth awning | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0434 | cloth awning | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0435 | cloth awning | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0436 | cloth awning | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0437 | cloth awning | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0438 | cloth awning | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0439 | cloth awning | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0440 | cloth awning | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0441 | cloth awning | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0442 | cloth awning | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0443 | cloth awning | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0444 | cloth awning | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0445 | cloth awning | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0446 | cloth awning | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0447 | cloth awning | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0448 | cloth awning | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0449 | plastic tarp | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0450 | plastic tarp | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0451 | plastic tarp | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0452 | plastic tarp | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0453 | plastic tarp | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0454 | plastic tarp | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0455 | plastic tarp | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0456 | plastic tarp | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0457 | plastic tarp | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0458 | plastic tarp | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0459 | plastic tarp | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0460 | plastic tarp | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0461 | plastic tarp | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0462 | plastic tarp | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0463 | plastic tarp | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0464 | plastic tarp | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0465 | plastic tarp | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0466 | plastic tarp | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0467 | plastic tarp | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0468 | plastic tarp | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0469 | plastic tarp | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0470 | plastic tarp | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0471 | plastic tarp | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0472 | plastic tarp | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0473 | plastic tarp | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0474 | plastic tarp | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0475 | plastic tarp | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0476 | plastic tarp | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0477 | plastic tarp | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0478 | plastic tarp | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0479 | plastic tarp | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0480 | plastic tarp | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0481 | water surface | clear | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0482 | water surface | clear | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0483 | water surface | clear | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0484 | water surface | clear | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0485 | water surface | humid haze | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0486 | water surface | humid haze | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0487 | water surface | humid haze | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0488 | water surface | humid haze | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0489 | water surface | drizzle | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0490 | water surface | drizzle | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0491 | water surface | drizzle | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0492 | water surface | drizzle | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0493 | water surface | steady rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0494 | water surface | steady rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0495 | water surface | steady rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0496 | water surface | steady rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0497 | water surface | heavy rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0498 | water surface | heavy rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0499 | water surface | heavy rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0500 | water surface | heavy rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0501 | water surface | monsoon storm | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0502 | water surface | monsoon storm | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0503 | water surface | monsoon storm | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0504 | water surface | monsoon storm | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0505 | water surface | after rain | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0506 | water surface | after rain | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0507 | water surface | after rain | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0508 | water surface | after rain | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |
| RB003-SWT-0509 | water surface | sea fog | low | wet variant present | sound set present | texel 512 px/m ±25% (low) | plausibility |
| RB003-SWT-0510 | water surface | sea fog | medium | wet variant present | sound set present | texel 512 px/m ±25% (medium) | plausibility |
| RB003-SWT-0511 | water surface | sea fog | high | wet variant present | sound set present | texel 512 px/m ±25% (high) | plausibility |
| RB003-SWT-0512 | water surface | sea fog | ultra | wet variant present | sound set present | texel 512 px/m ±25% (ultra) | plausibility |

## A6. Light × city time × district

Each city light source through the night in each district.

| Test ID | Light | Time | District | Lumen | Kelvin | Check | Where |
|---|---|---|---|---|---|---|---|
| RB003-LTD-0001 | sodium streetlight | 20:00 | Docks | lumen 16000 ±30% | 2050 K ±150 | light check | Docks |
| RB003-LTD-0002 | sodium streetlight | 20:00 | Chawl Lanes | lumen 16000 ±30% | 2050 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0003 | sodium streetlight | 20:00 | Old City | lumen 16000 ±30% | 2050 K ±150 | light check | Old City |
| RB003-LTD-0004 | sodium streetlight | 20:00 | Fort | lumen 16000 ±30% | 2050 K ±150 | light check | Fort |
| RB003-LTD-0005 | sodium streetlight | 20:00 | Glass Towers | lumen 16000 ±30% | 2050 K ±150 | light check | Glass Towers |
| RB003-LTD-0006 | sodium streetlight | 20:00 | Fish Market | lumen 16000 ±30% | 2050 K ±150 | light check | Fish Market |
| RB003-LTD-0007 | sodium streetlight | 20:00 | Rail Yard | lumen 16000 ±30% | 2050 K ±150 | light check | Rail Yard |
| RB003-LTD-0008 | sodium streetlight | 20:00 | Sea Face | lumen 16000 ±30% | 2050 K ±150 | light check | Sea Face |
| RB003-LTD-0009 | sodium streetlight | 20:00 | Tunnels | lumen 16000 ±30% | 2050 K ±150 | light check | Tunnels |
| RB003-LTD-0010 | sodium streetlight | 20:00 | Hills | lumen 16000 ±30% | 2050 K ±150 | light check | Hills |
| RB003-LTD-0011 | sodium streetlight | 21:00 | Docks | lumen 16000 ±30% | 2050 K ±150 | light check | Docks |
| RB003-LTD-0012 | sodium streetlight | 21:00 | Chawl Lanes | lumen 16000 ±30% | 2050 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0013 | sodium streetlight | 21:00 | Old City | lumen 16000 ±30% | 2050 K ±150 | light check | Old City |
| RB003-LTD-0014 | sodium streetlight | 21:00 | Fort | lumen 16000 ±30% | 2050 K ±150 | light check | Fort |
| RB003-LTD-0015 | sodium streetlight | 21:00 | Glass Towers | lumen 16000 ±30% | 2050 K ±150 | light check | Glass Towers |
| RB003-LTD-0016 | sodium streetlight | 21:00 | Fish Market | lumen 16000 ±30% | 2050 K ±150 | light check | Fish Market |
| RB003-LTD-0017 | sodium streetlight | 21:00 | Rail Yard | lumen 16000 ±30% | 2050 K ±150 | light check | Rail Yard |
| RB003-LTD-0018 | sodium streetlight | 21:00 | Sea Face | lumen 16000 ±30% | 2050 K ±150 | light check | Sea Face |
| RB003-LTD-0019 | sodium streetlight | 21:00 | Tunnels | lumen 16000 ±30% | 2050 K ±150 | light check | Tunnels |
| RB003-LTD-0020 | sodium streetlight | 21:00 | Hills | lumen 16000 ±30% | 2050 K ±150 | light check | Hills |
| RB003-LTD-0021 | sodium streetlight | 22:00 | Docks | lumen 16000 ±30% | 2050 K ±150 | light check | Docks |
| RB003-LTD-0022 | sodium streetlight | 22:00 | Chawl Lanes | lumen 16000 ±30% | 2050 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0023 | sodium streetlight | 22:00 | Old City | lumen 16000 ±30% | 2050 K ±150 | light check | Old City |
| RB003-LTD-0024 | sodium streetlight | 22:00 | Fort | lumen 16000 ±30% | 2050 K ±150 | light check | Fort |
| RB003-LTD-0025 | sodium streetlight | 22:00 | Glass Towers | lumen 16000 ±30% | 2050 K ±150 | light check | Glass Towers |
| RB003-LTD-0026 | sodium streetlight | 22:00 | Fish Market | lumen 16000 ±30% | 2050 K ±150 | light check | Fish Market |
| RB003-LTD-0027 | sodium streetlight | 22:00 | Rail Yard | lumen 16000 ±30% | 2050 K ±150 | light check | Rail Yard |
| RB003-LTD-0028 | sodium streetlight | 22:00 | Sea Face | lumen 16000 ±30% | 2050 K ±150 | light check | Sea Face |
| RB003-LTD-0029 | sodium streetlight | 22:00 | Tunnels | lumen 16000 ±30% | 2050 K ±150 | light check | Tunnels |
| RB003-LTD-0030 | sodium streetlight | 22:00 | Hills | lumen 16000 ±30% | 2050 K ±150 | light check | Hills |
| RB003-LTD-0031 | sodium streetlight | 23:00 | Docks | lumen 16000 ±30% | 2050 K ±150 | light check | Docks |
| RB003-LTD-0032 | sodium streetlight | 23:00 | Chawl Lanes | lumen 16000 ±30% | 2050 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0033 | sodium streetlight | 23:00 | Old City | lumen 16000 ±30% | 2050 K ±150 | light check | Old City |
| RB003-LTD-0034 | sodium streetlight | 23:00 | Fort | lumen 16000 ±30% | 2050 K ±150 | light check | Fort |
| RB003-LTD-0035 | sodium streetlight | 23:00 | Glass Towers | lumen 16000 ±30% | 2050 K ±150 | light check | Glass Towers |
| RB003-LTD-0036 | sodium streetlight | 23:00 | Fish Market | lumen 16000 ±30% | 2050 K ±150 | light check | Fish Market |
| RB003-LTD-0037 | sodium streetlight | 23:00 | Rail Yard | lumen 16000 ±30% | 2050 K ±150 | light check | Rail Yard |
| RB003-LTD-0038 | sodium streetlight | 23:00 | Sea Face | lumen 16000 ±30% | 2050 K ±150 | light check | Sea Face |
| RB003-LTD-0039 | sodium streetlight | 23:00 | Tunnels | lumen 16000 ±30% | 2050 K ±150 | light check | Tunnels |
| RB003-LTD-0040 | sodium streetlight | 23:00 | Hills | lumen 16000 ±30% | 2050 K ±150 | light check | Hills |
| RB003-LTD-0041 | sodium streetlight | 00:00 | Docks | lumen 16000 ±30% | 2050 K ±150 | light check | Docks |
| RB003-LTD-0042 | sodium streetlight | 00:00 | Chawl Lanes | lumen 16000 ±30% | 2050 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0043 | sodium streetlight | 00:00 | Old City | lumen 16000 ±30% | 2050 K ±150 | light check | Old City |
| RB003-LTD-0044 | sodium streetlight | 00:00 | Fort | lumen 16000 ±30% | 2050 K ±150 | light check | Fort |
| RB003-LTD-0045 | sodium streetlight | 00:00 | Glass Towers | lumen 16000 ±30% | 2050 K ±150 | light check | Glass Towers |
| RB003-LTD-0046 | sodium streetlight | 00:00 | Fish Market | lumen 16000 ±30% | 2050 K ±150 | light check | Fish Market |
| RB003-LTD-0047 | sodium streetlight | 00:00 | Rail Yard | lumen 16000 ±30% | 2050 K ±150 | light check | Rail Yard |
| RB003-LTD-0048 | sodium streetlight | 00:00 | Sea Face | lumen 16000 ±30% | 2050 K ±150 | light check | Sea Face |
| RB003-LTD-0049 | sodium streetlight | 00:00 | Tunnels | lumen 16000 ±30% | 2050 K ±150 | light check | Tunnels |
| RB003-LTD-0050 | sodium streetlight | 00:00 | Hills | lumen 16000 ±30% | 2050 K ±150 | light check | Hills |
| RB003-LTD-0051 | sodium streetlight | 01:00 | Docks | lumen 16000 ±30% | 2050 K ±150 | light check | Docks |
| RB003-LTD-0052 | sodium streetlight | 01:00 | Chawl Lanes | lumen 16000 ±30% | 2050 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0053 | sodium streetlight | 01:00 | Old City | lumen 16000 ±30% | 2050 K ±150 | light check | Old City |
| RB003-LTD-0054 | sodium streetlight | 01:00 | Fort | lumen 16000 ±30% | 2050 K ±150 | light check | Fort |
| RB003-LTD-0055 | sodium streetlight | 01:00 | Glass Towers | lumen 16000 ±30% | 2050 K ±150 | light check | Glass Towers |
| RB003-LTD-0056 | sodium streetlight | 01:00 | Fish Market | lumen 16000 ±30% | 2050 K ±150 | light check | Fish Market |
| RB003-LTD-0057 | sodium streetlight | 01:00 | Rail Yard | lumen 16000 ±30% | 2050 K ±150 | light check | Rail Yard |
| RB003-LTD-0058 | sodium streetlight | 01:00 | Sea Face | lumen 16000 ±30% | 2050 K ±150 | light check | Sea Face |
| RB003-LTD-0059 | sodium streetlight | 01:00 | Tunnels | lumen 16000 ±30% | 2050 K ±150 | light check | Tunnels |
| RB003-LTD-0060 | sodium streetlight | 01:00 | Hills | lumen 16000 ±30% | 2050 K ±150 | light check | Hills |
| RB003-LTD-0061 | sodium streetlight | 02:00 | Docks | lumen 16000 ±30% | 2050 K ±150 | light check | Docks |
| RB003-LTD-0062 | sodium streetlight | 02:00 | Chawl Lanes | lumen 16000 ±30% | 2050 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0063 | sodium streetlight | 02:00 | Old City | lumen 16000 ±30% | 2050 K ±150 | light check | Old City |
| RB003-LTD-0064 | sodium streetlight | 02:00 | Fort | lumen 16000 ±30% | 2050 K ±150 | light check | Fort |
| RB003-LTD-0065 | sodium streetlight | 02:00 | Glass Towers | lumen 16000 ±30% | 2050 K ±150 | light check | Glass Towers |
| RB003-LTD-0066 | sodium streetlight | 02:00 | Fish Market | lumen 16000 ±30% | 2050 K ±150 | light check | Fish Market |
| RB003-LTD-0067 | sodium streetlight | 02:00 | Rail Yard | lumen 16000 ±30% | 2050 K ±150 | light check | Rail Yard |
| RB003-LTD-0068 | sodium streetlight | 02:00 | Sea Face | lumen 16000 ±30% | 2050 K ±150 | light check | Sea Face |
| RB003-LTD-0069 | sodium streetlight | 02:00 | Tunnels | lumen 16000 ±30% | 2050 K ±150 | light check | Tunnels |
| RB003-LTD-0070 | sodium streetlight | 02:00 | Hills | lumen 16000 ±30% | 2050 K ±150 | light check | Hills |
| RB003-LTD-0071 | sodium streetlight | 03:00 | Docks | lumen 16000 ±30% | 2050 K ±150 | light check | Docks |
| RB003-LTD-0072 | sodium streetlight | 03:00 | Chawl Lanes | lumen 16000 ±30% | 2050 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0073 | sodium streetlight | 03:00 | Old City | lumen 16000 ±30% | 2050 K ±150 | light check | Old City |
| RB003-LTD-0074 | sodium streetlight | 03:00 | Fort | lumen 16000 ±30% | 2050 K ±150 | light check | Fort |
| RB003-LTD-0075 | sodium streetlight | 03:00 | Glass Towers | lumen 16000 ±30% | 2050 K ±150 | light check | Glass Towers |
| RB003-LTD-0076 | sodium streetlight | 03:00 | Fish Market | lumen 16000 ±30% | 2050 K ±150 | light check | Fish Market |
| RB003-LTD-0077 | sodium streetlight | 03:00 | Rail Yard | lumen 16000 ±30% | 2050 K ±150 | light check | Rail Yard |
| RB003-LTD-0078 | sodium streetlight | 03:00 | Sea Face | lumen 16000 ±30% | 2050 K ±150 | light check | Sea Face |
| RB003-LTD-0079 | sodium streetlight | 03:00 | Tunnels | lumen 16000 ±30% | 2050 K ±150 | light check | Tunnels |
| RB003-LTD-0080 | sodium streetlight | 03:00 | Hills | lumen 16000 ±30% | 2050 K ±150 | light check | Hills |
| RB003-LTD-0081 | sodium streetlight | 03:17 | Docks | lumen 16000 ±30% | 2050 K ±150 | light check | Docks |
| RB003-LTD-0082 | sodium streetlight | 03:17 | Chawl Lanes | lumen 16000 ±30% | 2050 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0083 | sodium streetlight | 03:17 | Old City | lumen 16000 ±30% | 2050 K ±150 | light check | Old City |
| RB003-LTD-0084 | sodium streetlight | 03:17 | Fort | lumen 16000 ±30% | 2050 K ±150 | light check | Fort |
| RB003-LTD-0085 | sodium streetlight | 03:17 | Glass Towers | lumen 16000 ±30% | 2050 K ±150 | light check | Glass Towers |
| RB003-LTD-0086 | sodium streetlight | 03:17 | Fish Market | lumen 16000 ±30% | 2050 K ±150 | light check | Fish Market |
| RB003-LTD-0087 | sodium streetlight | 03:17 | Rail Yard | lumen 16000 ±30% | 2050 K ±150 | light check | Rail Yard |
| RB003-LTD-0088 | sodium streetlight | 03:17 | Sea Face | lumen 16000 ±30% | 2050 K ±150 | light check | Sea Face |
| RB003-LTD-0089 | sodium streetlight | 03:17 | Tunnels | lumen 16000 ±30% | 2050 K ±150 | light check | Tunnels |
| RB003-LTD-0090 | sodium streetlight | 03:17 | Hills | lumen 16000 ±30% | 2050 K ±150 | light check | Hills |
| RB003-LTD-0091 | sodium streetlight | 04:00 | Docks | lumen 16000 ±30% | 2050 K ±150 | light check | Docks |
| RB003-LTD-0092 | sodium streetlight | 04:00 | Chawl Lanes | lumen 16000 ±30% | 2050 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0093 | sodium streetlight | 04:00 | Old City | lumen 16000 ±30% | 2050 K ±150 | light check | Old City |
| RB003-LTD-0094 | sodium streetlight | 04:00 | Fort | lumen 16000 ±30% | 2050 K ±150 | light check | Fort |
| RB003-LTD-0095 | sodium streetlight | 04:00 | Glass Towers | lumen 16000 ±30% | 2050 K ±150 | light check | Glass Towers |
| RB003-LTD-0096 | sodium streetlight | 04:00 | Fish Market | lumen 16000 ±30% | 2050 K ±150 | light check | Fish Market |
| RB003-LTD-0097 | sodium streetlight | 04:00 | Rail Yard | lumen 16000 ±30% | 2050 K ±150 | light check | Rail Yard |
| RB003-LTD-0098 | sodium streetlight | 04:00 | Sea Face | lumen 16000 ±30% | 2050 K ±150 | light check | Sea Face |
| RB003-LTD-0099 | sodium streetlight | 04:00 | Tunnels | lumen 16000 ±30% | 2050 K ±150 | light check | Tunnels |
| RB003-LTD-0100 | sodium streetlight | 04:00 | Hills | lumen 16000 ±30% | 2050 K ±150 | light check | Hills |
| RB003-LTD-0101 | LED streetlight | 20:00 | Docks | lumen 12000 ±30% | 4500 K ±150 | light check | Docks |
| RB003-LTD-0102 | LED streetlight | 20:00 | Chawl Lanes | lumen 12000 ±30% | 4500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0103 | LED streetlight | 20:00 | Old City | lumen 12000 ±30% | 4500 K ±150 | light check | Old City |
| RB003-LTD-0104 | LED streetlight | 20:00 | Fort | lumen 12000 ±30% | 4500 K ±150 | light check | Fort |
| RB003-LTD-0105 | LED streetlight | 20:00 | Glass Towers | lumen 12000 ±30% | 4500 K ±150 | light check | Glass Towers |
| RB003-LTD-0106 | LED streetlight | 20:00 | Fish Market | lumen 12000 ±30% | 4500 K ±150 | light check | Fish Market |
| RB003-LTD-0107 | LED streetlight | 20:00 | Rail Yard | lumen 12000 ±30% | 4500 K ±150 | light check | Rail Yard |
| RB003-LTD-0108 | LED streetlight | 20:00 | Sea Face | lumen 12000 ±30% | 4500 K ±150 | light check | Sea Face |
| RB003-LTD-0109 | LED streetlight | 20:00 | Tunnels | lumen 12000 ±30% | 4500 K ±150 | light check | Tunnels |
| RB003-LTD-0110 | LED streetlight | 20:00 | Hills | lumen 12000 ±30% | 4500 K ±150 | light check | Hills |
| RB003-LTD-0111 | LED streetlight | 21:00 | Docks | lumen 12000 ±30% | 4500 K ±150 | light check | Docks |
| RB003-LTD-0112 | LED streetlight | 21:00 | Chawl Lanes | lumen 12000 ±30% | 4500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0113 | LED streetlight | 21:00 | Old City | lumen 12000 ±30% | 4500 K ±150 | light check | Old City |
| RB003-LTD-0114 | LED streetlight | 21:00 | Fort | lumen 12000 ±30% | 4500 K ±150 | light check | Fort |
| RB003-LTD-0115 | LED streetlight | 21:00 | Glass Towers | lumen 12000 ±30% | 4500 K ±150 | light check | Glass Towers |
| RB003-LTD-0116 | LED streetlight | 21:00 | Fish Market | lumen 12000 ±30% | 4500 K ±150 | light check | Fish Market |
| RB003-LTD-0117 | LED streetlight | 21:00 | Rail Yard | lumen 12000 ±30% | 4500 K ±150 | light check | Rail Yard |
| RB003-LTD-0118 | LED streetlight | 21:00 | Sea Face | lumen 12000 ±30% | 4500 K ±150 | light check | Sea Face |
| RB003-LTD-0119 | LED streetlight | 21:00 | Tunnels | lumen 12000 ±30% | 4500 K ±150 | light check | Tunnels |
| RB003-LTD-0120 | LED streetlight | 21:00 | Hills | lumen 12000 ±30% | 4500 K ±150 | light check | Hills |
| RB003-LTD-0121 | LED streetlight | 22:00 | Docks | lumen 12000 ±30% | 4500 K ±150 | light check | Docks |
| RB003-LTD-0122 | LED streetlight | 22:00 | Chawl Lanes | lumen 12000 ±30% | 4500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0123 | LED streetlight | 22:00 | Old City | lumen 12000 ±30% | 4500 K ±150 | light check | Old City |
| RB003-LTD-0124 | LED streetlight | 22:00 | Fort | lumen 12000 ±30% | 4500 K ±150 | light check | Fort |
| RB003-LTD-0125 | LED streetlight | 22:00 | Glass Towers | lumen 12000 ±30% | 4500 K ±150 | light check | Glass Towers |
| RB003-LTD-0126 | LED streetlight | 22:00 | Fish Market | lumen 12000 ±30% | 4500 K ±150 | light check | Fish Market |
| RB003-LTD-0127 | LED streetlight | 22:00 | Rail Yard | lumen 12000 ±30% | 4500 K ±150 | light check | Rail Yard |
| RB003-LTD-0128 | LED streetlight | 22:00 | Sea Face | lumen 12000 ±30% | 4500 K ±150 | light check | Sea Face |
| RB003-LTD-0129 | LED streetlight | 22:00 | Tunnels | lumen 12000 ±30% | 4500 K ±150 | light check | Tunnels |
| RB003-LTD-0130 | LED streetlight | 22:00 | Hills | lumen 12000 ±30% | 4500 K ±150 | light check | Hills |
| RB003-LTD-0131 | LED streetlight | 23:00 | Docks | lumen 12000 ±30% | 4500 K ±150 | light check | Docks |
| RB003-LTD-0132 | LED streetlight | 23:00 | Chawl Lanes | lumen 12000 ±30% | 4500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0133 | LED streetlight | 23:00 | Old City | lumen 12000 ±30% | 4500 K ±150 | light check | Old City |
| RB003-LTD-0134 | LED streetlight | 23:00 | Fort | lumen 12000 ±30% | 4500 K ±150 | light check | Fort |
| RB003-LTD-0135 | LED streetlight | 23:00 | Glass Towers | lumen 12000 ±30% | 4500 K ±150 | light check | Glass Towers |
| RB003-LTD-0136 | LED streetlight | 23:00 | Fish Market | lumen 12000 ±30% | 4500 K ±150 | light check | Fish Market |
| RB003-LTD-0137 | LED streetlight | 23:00 | Rail Yard | lumen 12000 ±30% | 4500 K ±150 | light check | Rail Yard |
| RB003-LTD-0138 | LED streetlight | 23:00 | Sea Face | lumen 12000 ±30% | 4500 K ±150 | light check | Sea Face |
| RB003-LTD-0139 | LED streetlight | 23:00 | Tunnels | lumen 12000 ±30% | 4500 K ±150 | light check | Tunnels |
| RB003-LTD-0140 | LED streetlight | 23:00 | Hills | lumen 12000 ±30% | 4500 K ±150 | light check | Hills |
| RB003-LTD-0141 | LED streetlight | 00:00 | Docks | lumen 12000 ±30% | 4500 K ±150 | light check | Docks |
| RB003-LTD-0142 | LED streetlight | 00:00 | Chawl Lanes | lumen 12000 ±30% | 4500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0143 | LED streetlight | 00:00 | Old City | lumen 12000 ±30% | 4500 K ±150 | light check | Old City |
| RB003-LTD-0144 | LED streetlight | 00:00 | Fort | lumen 12000 ±30% | 4500 K ±150 | light check | Fort |
| RB003-LTD-0145 | LED streetlight | 00:00 | Glass Towers | lumen 12000 ±30% | 4500 K ±150 | light check | Glass Towers |
| RB003-LTD-0146 | LED streetlight | 00:00 | Fish Market | lumen 12000 ±30% | 4500 K ±150 | light check | Fish Market |
| RB003-LTD-0147 | LED streetlight | 00:00 | Rail Yard | lumen 12000 ±30% | 4500 K ±150 | light check | Rail Yard |
| RB003-LTD-0148 | LED streetlight | 00:00 | Sea Face | lumen 12000 ±30% | 4500 K ±150 | light check | Sea Face |
| RB003-LTD-0149 | LED streetlight | 00:00 | Tunnels | lumen 12000 ±30% | 4500 K ±150 | light check | Tunnels |
| RB003-LTD-0150 | LED streetlight | 00:00 | Hills | lumen 12000 ±30% | 4500 K ±150 | light check | Hills |
| RB003-LTD-0151 | LED streetlight | 01:00 | Docks | lumen 12000 ±30% | 4500 K ±150 | light check | Docks |
| RB003-LTD-0152 | LED streetlight | 01:00 | Chawl Lanes | lumen 12000 ±30% | 4500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0153 | LED streetlight | 01:00 | Old City | lumen 12000 ±30% | 4500 K ±150 | light check | Old City |
| RB003-LTD-0154 | LED streetlight | 01:00 | Fort | lumen 12000 ±30% | 4500 K ±150 | light check | Fort |
| RB003-LTD-0155 | LED streetlight | 01:00 | Glass Towers | lumen 12000 ±30% | 4500 K ±150 | light check | Glass Towers |
| RB003-LTD-0156 | LED streetlight | 01:00 | Fish Market | lumen 12000 ±30% | 4500 K ±150 | light check | Fish Market |
| RB003-LTD-0157 | LED streetlight | 01:00 | Rail Yard | lumen 12000 ±30% | 4500 K ±150 | light check | Rail Yard |
| RB003-LTD-0158 | LED streetlight | 01:00 | Sea Face | lumen 12000 ±30% | 4500 K ±150 | light check | Sea Face |
| RB003-LTD-0159 | LED streetlight | 01:00 | Tunnels | lumen 12000 ±30% | 4500 K ±150 | light check | Tunnels |
| RB003-LTD-0160 | LED streetlight | 01:00 | Hills | lumen 12000 ±30% | 4500 K ±150 | light check | Hills |
| RB003-LTD-0161 | LED streetlight | 02:00 | Docks | lumen 12000 ±30% | 4500 K ±150 | light check | Docks |
| RB003-LTD-0162 | LED streetlight | 02:00 | Chawl Lanes | lumen 12000 ±30% | 4500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0163 | LED streetlight | 02:00 | Old City | lumen 12000 ±30% | 4500 K ±150 | light check | Old City |
| RB003-LTD-0164 | LED streetlight | 02:00 | Fort | lumen 12000 ±30% | 4500 K ±150 | light check | Fort |
| RB003-LTD-0165 | LED streetlight | 02:00 | Glass Towers | lumen 12000 ±30% | 4500 K ±150 | light check | Glass Towers |
| RB003-LTD-0166 | LED streetlight | 02:00 | Fish Market | lumen 12000 ±30% | 4500 K ±150 | light check | Fish Market |
| RB003-LTD-0167 | LED streetlight | 02:00 | Rail Yard | lumen 12000 ±30% | 4500 K ±150 | light check | Rail Yard |
| RB003-LTD-0168 | LED streetlight | 02:00 | Sea Face | lumen 12000 ±30% | 4500 K ±150 | light check | Sea Face |
| RB003-LTD-0169 | LED streetlight | 02:00 | Tunnels | lumen 12000 ±30% | 4500 K ±150 | light check | Tunnels |
| RB003-LTD-0170 | LED streetlight | 02:00 | Hills | lumen 12000 ±30% | 4500 K ±150 | light check | Hills |
| RB003-LTD-0171 | LED streetlight | 03:00 | Docks | lumen 12000 ±30% | 4500 K ±150 | light check | Docks |
| RB003-LTD-0172 | LED streetlight | 03:00 | Chawl Lanes | lumen 12000 ±30% | 4500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0173 | LED streetlight | 03:00 | Old City | lumen 12000 ±30% | 4500 K ±150 | light check | Old City |
| RB003-LTD-0174 | LED streetlight | 03:00 | Fort | lumen 12000 ±30% | 4500 K ±150 | light check | Fort |
| RB003-LTD-0175 | LED streetlight | 03:00 | Glass Towers | lumen 12000 ±30% | 4500 K ±150 | light check | Glass Towers |
| RB003-LTD-0176 | LED streetlight | 03:00 | Fish Market | lumen 12000 ±30% | 4500 K ±150 | light check | Fish Market |
| RB003-LTD-0177 | LED streetlight | 03:00 | Rail Yard | lumen 12000 ±30% | 4500 K ±150 | light check | Rail Yard |
| RB003-LTD-0178 | LED streetlight | 03:00 | Sea Face | lumen 12000 ±30% | 4500 K ±150 | light check | Sea Face |
| RB003-LTD-0179 | LED streetlight | 03:00 | Tunnels | lumen 12000 ±30% | 4500 K ±150 | light check | Tunnels |
| RB003-LTD-0180 | LED streetlight | 03:00 | Hills | lumen 12000 ±30% | 4500 K ±150 | light check | Hills |
| RB003-LTD-0181 | LED streetlight | 03:17 | Docks | lumen 12000 ±30% | 4500 K ±150 | light check | Docks |
| RB003-LTD-0182 | LED streetlight | 03:17 | Chawl Lanes | lumen 12000 ±30% | 4500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0183 | LED streetlight | 03:17 | Old City | lumen 12000 ±30% | 4500 K ±150 | light check | Old City |
| RB003-LTD-0184 | LED streetlight | 03:17 | Fort | lumen 12000 ±30% | 4500 K ±150 | light check | Fort |
| RB003-LTD-0185 | LED streetlight | 03:17 | Glass Towers | lumen 12000 ±30% | 4500 K ±150 | light check | Glass Towers |
| RB003-LTD-0186 | LED streetlight | 03:17 | Fish Market | lumen 12000 ±30% | 4500 K ±150 | light check | Fish Market |
| RB003-LTD-0187 | LED streetlight | 03:17 | Rail Yard | lumen 12000 ±30% | 4500 K ±150 | light check | Rail Yard |
| RB003-LTD-0188 | LED streetlight | 03:17 | Sea Face | lumen 12000 ±30% | 4500 K ±150 | light check | Sea Face |
| RB003-LTD-0189 | LED streetlight | 03:17 | Tunnels | lumen 12000 ±30% | 4500 K ±150 | light check | Tunnels |
| RB003-LTD-0190 | LED streetlight | 03:17 | Hills | lumen 12000 ±30% | 4500 K ±150 | light check | Hills |
| RB003-LTD-0191 | LED streetlight | 04:00 | Docks | lumen 12000 ±30% | 4500 K ±150 | light check | Docks |
| RB003-LTD-0192 | LED streetlight | 04:00 | Chawl Lanes | lumen 12000 ±30% | 4500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0193 | LED streetlight | 04:00 | Old City | lumen 12000 ±30% | 4500 K ±150 | light check | Old City |
| RB003-LTD-0194 | LED streetlight | 04:00 | Fort | lumen 12000 ±30% | 4500 K ±150 | light check | Fort |
| RB003-LTD-0195 | LED streetlight | 04:00 | Glass Towers | lumen 12000 ±30% | 4500 K ±150 | light check | Glass Towers |
| RB003-LTD-0196 | LED streetlight | 04:00 | Fish Market | lumen 12000 ±30% | 4500 K ±150 | light check | Fish Market |
| RB003-LTD-0197 | LED streetlight | 04:00 | Rail Yard | lumen 12000 ±30% | 4500 K ±150 | light check | Rail Yard |
| RB003-LTD-0198 | LED streetlight | 04:00 | Sea Face | lumen 12000 ±30% | 4500 K ±150 | light check | Sea Face |
| RB003-LTD-0199 | LED streetlight | 04:00 | Tunnels | lumen 12000 ±30% | 4500 K ±150 | light check | Tunnels |
| RB003-LTD-0200 | LED streetlight | 04:00 | Hills | lumen 12000 ±30% | 4500 K ±150 | light check | Hills |
| RB003-LTD-0201 | tube light | 20:00 | Docks | lumen 2400 ±30% | 6500 K ±150 | light check | Docks |
| RB003-LTD-0202 | tube light | 20:00 | Chawl Lanes | lumen 2400 ±30% | 6500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0203 | tube light | 20:00 | Old City | lumen 2400 ±30% | 6500 K ±150 | light check | Old City |
| RB003-LTD-0204 | tube light | 20:00 | Fort | lumen 2400 ±30% | 6500 K ±150 | light check | Fort |
| RB003-LTD-0205 | tube light | 20:00 | Glass Towers | lumen 2400 ±30% | 6500 K ±150 | light check | Glass Towers |
| RB003-LTD-0206 | tube light | 20:00 | Fish Market | lumen 2400 ±30% | 6500 K ±150 | light check | Fish Market |
| RB003-LTD-0207 | tube light | 20:00 | Rail Yard | lumen 2400 ±30% | 6500 K ±150 | light check | Rail Yard |
| RB003-LTD-0208 | tube light | 20:00 | Sea Face | lumen 2400 ±30% | 6500 K ±150 | light check | Sea Face |
| RB003-LTD-0209 | tube light | 20:00 | Tunnels | lumen 2400 ±30% | 6500 K ±150 | light check | Tunnels |
| RB003-LTD-0210 | tube light | 20:00 | Hills | lumen 2400 ±30% | 6500 K ±150 | light check | Hills |
| RB003-LTD-0211 | tube light | 21:00 | Docks | lumen 2400 ±30% | 6500 K ±150 | light check | Docks |
| RB003-LTD-0212 | tube light | 21:00 | Chawl Lanes | lumen 2400 ±30% | 6500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0213 | tube light | 21:00 | Old City | lumen 2400 ±30% | 6500 K ±150 | light check | Old City |
| RB003-LTD-0214 | tube light | 21:00 | Fort | lumen 2400 ±30% | 6500 K ±150 | light check | Fort |
| RB003-LTD-0215 | tube light | 21:00 | Glass Towers | lumen 2400 ±30% | 6500 K ±150 | light check | Glass Towers |
| RB003-LTD-0216 | tube light | 21:00 | Fish Market | lumen 2400 ±30% | 6500 K ±150 | light check | Fish Market |
| RB003-LTD-0217 | tube light | 21:00 | Rail Yard | lumen 2400 ±30% | 6500 K ±150 | light check | Rail Yard |
| RB003-LTD-0218 | tube light | 21:00 | Sea Face | lumen 2400 ±30% | 6500 K ±150 | light check | Sea Face |
| RB003-LTD-0219 | tube light | 21:00 | Tunnels | lumen 2400 ±30% | 6500 K ±150 | light check | Tunnels |
| RB003-LTD-0220 | tube light | 21:00 | Hills | lumen 2400 ±30% | 6500 K ±150 | light check | Hills |
| RB003-LTD-0221 | tube light | 22:00 | Docks | lumen 2400 ±30% | 6500 K ±150 | light check | Docks |
| RB003-LTD-0222 | tube light | 22:00 | Chawl Lanes | lumen 2400 ±30% | 6500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0223 | tube light | 22:00 | Old City | lumen 2400 ±30% | 6500 K ±150 | light check | Old City |
| RB003-LTD-0224 | tube light | 22:00 | Fort | lumen 2400 ±30% | 6500 K ±150 | light check | Fort |
| RB003-LTD-0225 | tube light | 22:00 | Glass Towers | lumen 2400 ±30% | 6500 K ±150 | light check | Glass Towers |
| RB003-LTD-0226 | tube light | 22:00 | Fish Market | lumen 2400 ±30% | 6500 K ±150 | light check | Fish Market |
| RB003-LTD-0227 | tube light | 22:00 | Rail Yard | lumen 2400 ±30% | 6500 K ±150 | light check | Rail Yard |
| RB003-LTD-0228 | tube light | 22:00 | Sea Face | lumen 2400 ±30% | 6500 K ±150 | light check | Sea Face |
| RB003-LTD-0229 | tube light | 22:00 | Tunnels | lumen 2400 ±30% | 6500 K ±150 | light check | Tunnels |
| RB003-LTD-0230 | tube light | 22:00 | Hills | lumen 2400 ±30% | 6500 K ±150 | light check | Hills |
| RB003-LTD-0231 | tube light | 23:00 | Docks | lumen 2400 ±30% | 6500 K ±150 | light check | Docks |
| RB003-LTD-0232 | tube light | 23:00 | Chawl Lanes | lumen 2400 ±30% | 6500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0233 | tube light | 23:00 | Old City | lumen 2400 ±30% | 6500 K ±150 | light check | Old City |
| RB003-LTD-0234 | tube light | 23:00 | Fort | lumen 2400 ±30% | 6500 K ±150 | light check | Fort |
| RB003-LTD-0235 | tube light | 23:00 | Glass Towers | lumen 2400 ±30% | 6500 K ±150 | light check | Glass Towers |
| RB003-LTD-0236 | tube light | 23:00 | Fish Market | lumen 2400 ±30% | 6500 K ±150 | light check | Fish Market |
| RB003-LTD-0237 | tube light | 23:00 | Rail Yard | lumen 2400 ±30% | 6500 K ±150 | light check | Rail Yard |
| RB003-LTD-0238 | tube light | 23:00 | Sea Face | lumen 2400 ±30% | 6500 K ±150 | light check | Sea Face |
| RB003-LTD-0239 | tube light | 23:00 | Tunnels | lumen 2400 ±30% | 6500 K ±150 | light check | Tunnels |
| RB003-LTD-0240 | tube light | 23:00 | Hills | lumen 2400 ±30% | 6500 K ±150 | light check | Hills |
| RB003-LTD-0241 | tube light | 00:00 | Docks | lumen 2400 ±30% | 6500 K ±150 | light check | Docks |
| RB003-LTD-0242 | tube light | 00:00 | Chawl Lanes | lumen 2400 ±30% | 6500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0243 | tube light | 00:00 | Old City | lumen 2400 ±30% | 6500 K ±150 | light check | Old City |
| RB003-LTD-0244 | tube light | 00:00 | Fort | lumen 2400 ±30% | 6500 K ±150 | light check | Fort |
| RB003-LTD-0245 | tube light | 00:00 | Glass Towers | lumen 2400 ±30% | 6500 K ±150 | light check | Glass Towers |
| RB003-LTD-0246 | tube light | 00:00 | Fish Market | lumen 2400 ±30% | 6500 K ±150 | light check | Fish Market |
| RB003-LTD-0247 | tube light | 00:00 | Rail Yard | lumen 2400 ±30% | 6500 K ±150 | light check | Rail Yard |
| RB003-LTD-0248 | tube light | 00:00 | Sea Face | lumen 2400 ±30% | 6500 K ±150 | light check | Sea Face |
| RB003-LTD-0249 | tube light | 00:00 | Tunnels | lumen 2400 ±30% | 6500 K ±150 | light check | Tunnels |
| RB003-LTD-0250 | tube light | 00:00 | Hills | lumen 2400 ±30% | 6500 K ±150 | light check | Hills |
| RB003-LTD-0251 | tube light | 01:00 | Docks | lumen 2400 ±30% | 6500 K ±150 | light check | Docks |
| RB003-LTD-0252 | tube light | 01:00 | Chawl Lanes | lumen 2400 ±30% | 6500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0253 | tube light | 01:00 | Old City | lumen 2400 ±30% | 6500 K ±150 | light check | Old City |
| RB003-LTD-0254 | tube light | 01:00 | Fort | lumen 2400 ±30% | 6500 K ±150 | light check | Fort |
| RB003-LTD-0255 | tube light | 01:00 | Glass Towers | lumen 2400 ±30% | 6500 K ±150 | light check | Glass Towers |
| RB003-LTD-0256 | tube light | 01:00 | Fish Market | lumen 2400 ±30% | 6500 K ±150 | light check | Fish Market |
| RB003-LTD-0257 | tube light | 01:00 | Rail Yard | lumen 2400 ±30% | 6500 K ±150 | light check | Rail Yard |
| RB003-LTD-0258 | tube light | 01:00 | Sea Face | lumen 2400 ±30% | 6500 K ±150 | light check | Sea Face |
| RB003-LTD-0259 | tube light | 01:00 | Tunnels | lumen 2400 ±30% | 6500 K ±150 | light check | Tunnels |
| RB003-LTD-0260 | tube light | 01:00 | Hills | lumen 2400 ±30% | 6500 K ±150 | light check | Hills |
| RB003-LTD-0261 | tube light | 02:00 | Docks | lumen 2400 ±30% | 6500 K ±150 | light check | Docks |
| RB003-LTD-0262 | tube light | 02:00 | Chawl Lanes | lumen 2400 ±30% | 6500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0263 | tube light | 02:00 | Old City | lumen 2400 ±30% | 6500 K ±150 | light check | Old City |
| RB003-LTD-0264 | tube light | 02:00 | Fort | lumen 2400 ±30% | 6500 K ±150 | light check | Fort |
| RB003-LTD-0265 | tube light | 02:00 | Glass Towers | lumen 2400 ±30% | 6500 K ±150 | light check | Glass Towers |
| RB003-LTD-0266 | tube light | 02:00 | Fish Market | lumen 2400 ±30% | 6500 K ±150 | light check | Fish Market |
| RB003-LTD-0267 | tube light | 02:00 | Rail Yard | lumen 2400 ±30% | 6500 K ±150 | light check | Rail Yard |
| RB003-LTD-0268 | tube light | 02:00 | Sea Face | lumen 2400 ±30% | 6500 K ±150 | light check | Sea Face |
| RB003-LTD-0269 | tube light | 02:00 | Tunnels | lumen 2400 ±30% | 6500 K ±150 | light check | Tunnels |
| RB003-LTD-0270 | tube light | 02:00 | Hills | lumen 2400 ±30% | 6500 K ±150 | light check | Hills |
| RB003-LTD-0271 | tube light | 03:00 | Docks | lumen 2400 ±30% | 6500 K ±150 | light check | Docks |
| RB003-LTD-0272 | tube light | 03:00 | Chawl Lanes | lumen 2400 ±30% | 6500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0273 | tube light | 03:00 | Old City | lumen 2400 ±30% | 6500 K ±150 | light check | Old City |
| RB003-LTD-0274 | tube light | 03:00 | Fort | lumen 2400 ±30% | 6500 K ±150 | light check | Fort |
| RB003-LTD-0275 | tube light | 03:00 | Glass Towers | lumen 2400 ±30% | 6500 K ±150 | light check | Glass Towers |
| RB003-LTD-0276 | tube light | 03:00 | Fish Market | lumen 2400 ±30% | 6500 K ±150 | light check | Fish Market |
| RB003-LTD-0277 | tube light | 03:00 | Rail Yard | lumen 2400 ±30% | 6500 K ±150 | light check | Rail Yard |
| RB003-LTD-0278 | tube light | 03:00 | Sea Face | lumen 2400 ±30% | 6500 K ±150 | light check | Sea Face |
| RB003-LTD-0279 | tube light | 03:00 | Tunnels | lumen 2400 ±30% | 6500 K ±150 | light check | Tunnels |
| RB003-LTD-0280 | tube light | 03:00 | Hills | lumen 2400 ±30% | 6500 K ±150 | light check | Hills |
| RB003-LTD-0281 | tube light | 03:17 | Docks | lumen 2400 ±30% | 6500 K ±150 | light check | Docks |
| RB003-LTD-0282 | tube light | 03:17 | Chawl Lanes | lumen 2400 ±30% | 6500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0283 | tube light | 03:17 | Old City | lumen 2400 ±30% | 6500 K ±150 | light check | Old City |
| RB003-LTD-0284 | tube light | 03:17 | Fort | lumen 2400 ±30% | 6500 K ±150 | light check | Fort |
| RB003-LTD-0285 | tube light | 03:17 | Glass Towers | lumen 2400 ±30% | 6500 K ±150 | light check | Glass Towers |
| RB003-LTD-0286 | tube light | 03:17 | Fish Market | lumen 2400 ±30% | 6500 K ±150 | light check | Fish Market |
| RB003-LTD-0287 | tube light | 03:17 | Rail Yard | lumen 2400 ±30% | 6500 K ±150 | light check | Rail Yard |
| RB003-LTD-0288 | tube light | 03:17 | Sea Face | lumen 2400 ±30% | 6500 K ±150 | light check | Sea Face |
| RB003-LTD-0289 | tube light | 03:17 | Tunnels | lumen 2400 ±30% | 6500 K ±150 | light check | Tunnels |
| RB003-LTD-0290 | tube light | 03:17 | Hills | lumen 2400 ±30% | 6500 K ±150 | light check | Hills |
| RB003-LTD-0291 | tube light | 04:00 | Docks | lumen 2400 ±30% | 6500 K ±150 | light check | Docks |
| RB003-LTD-0292 | tube light | 04:00 | Chawl Lanes | lumen 2400 ±30% | 6500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0293 | tube light | 04:00 | Old City | lumen 2400 ±30% | 6500 K ±150 | light check | Old City |
| RB003-LTD-0294 | tube light | 04:00 | Fort | lumen 2400 ±30% | 6500 K ±150 | light check | Fort |
| RB003-LTD-0295 | tube light | 04:00 | Glass Towers | lumen 2400 ±30% | 6500 K ±150 | light check | Glass Towers |
| RB003-LTD-0296 | tube light | 04:00 | Fish Market | lumen 2400 ±30% | 6500 K ±150 | light check | Fish Market |
| RB003-LTD-0297 | tube light | 04:00 | Rail Yard | lumen 2400 ±30% | 6500 K ±150 | light check | Rail Yard |
| RB003-LTD-0298 | tube light | 04:00 | Sea Face | lumen 2400 ±30% | 6500 K ±150 | light check | Sea Face |
| RB003-LTD-0299 | tube light | 04:00 | Tunnels | lumen 2400 ±30% | 6500 K ±150 | light check | Tunnels |
| RB003-LTD-0300 | tube light | 04:00 | Hills | lumen 2400 ±30% | 6500 K ±150 | light check | Hills |
| RB003-LTD-0301 | neon sign | 20:00 | Docks | lumen 900 ±30% | 0 K ±150 | light check | Docks |
| RB003-LTD-0302 | neon sign | 20:00 | Chawl Lanes | lumen 900 ±30% | 0 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0303 | neon sign | 20:00 | Old City | lumen 900 ±30% | 0 K ±150 | light check | Old City |
| RB003-LTD-0304 | neon sign | 20:00 | Fort | lumen 900 ±30% | 0 K ±150 | light check | Fort |
| RB003-LTD-0305 | neon sign | 20:00 | Glass Towers | lumen 900 ±30% | 0 K ±150 | light check | Glass Towers |
| RB003-LTD-0306 | neon sign | 20:00 | Fish Market | lumen 900 ±30% | 0 K ±150 | light check | Fish Market |
| RB003-LTD-0307 | neon sign | 20:00 | Rail Yard | lumen 900 ±30% | 0 K ±150 | light check | Rail Yard |
| RB003-LTD-0308 | neon sign | 20:00 | Sea Face | lumen 900 ±30% | 0 K ±150 | light check | Sea Face |
| RB003-LTD-0309 | neon sign | 20:00 | Tunnels | lumen 900 ±30% | 0 K ±150 | light check | Tunnels |
| RB003-LTD-0310 | neon sign | 20:00 | Hills | lumen 900 ±30% | 0 K ±150 | light check | Hills |
| RB003-LTD-0311 | neon sign | 21:00 | Docks | lumen 900 ±30% | 0 K ±150 | light check | Docks |
| RB003-LTD-0312 | neon sign | 21:00 | Chawl Lanes | lumen 900 ±30% | 0 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0313 | neon sign | 21:00 | Old City | lumen 900 ±30% | 0 K ±150 | light check | Old City |
| RB003-LTD-0314 | neon sign | 21:00 | Fort | lumen 900 ±30% | 0 K ±150 | light check | Fort |
| RB003-LTD-0315 | neon sign | 21:00 | Glass Towers | lumen 900 ±30% | 0 K ±150 | light check | Glass Towers |
| RB003-LTD-0316 | neon sign | 21:00 | Fish Market | lumen 900 ±30% | 0 K ±150 | light check | Fish Market |
| RB003-LTD-0317 | neon sign | 21:00 | Rail Yard | lumen 900 ±30% | 0 K ±150 | light check | Rail Yard |
| RB003-LTD-0318 | neon sign | 21:00 | Sea Face | lumen 900 ±30% | 0 K ±150 | light check | Sea Face |
| RB003-LTD-0319 | neon sign | 21:00 | Tunnels | lumen 900 ±30% | 0 K ±150 | light check | Tunnels |
| RB003-LTD-0320 | neon sign | 21:00 | Hills | lumen 900 ±30% | 0 K ±150 | light check | Hills |
| RB003-LTD-0321 | neon sign | 22:00 | Docks | lumen 900 ±30% | 0 K ±150 | light check | Docks |
| RB003-LTD-0322 | neon sign | 22:00 | Chawl Lanes | lumen 900 ±30% | 0 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0323 | neon sign | 22:00 | Old City | lumen 900 ±30% | 0 K ±150 | light check | Old City |
| RB003-LTD-0324 | neon sign | 22:00 | Fort | lumen 900 ±30% | 0 K ±150 | light check | Fort |
| RB003-LTD-0325 | neon sign | 22:00 | Glass Towers | lumen 900 ±30% | 0 K ±150 | light check | Glass Towers |
| RB003-LTD-0326 | neon sign | 22:00 | Fish Market | lumen 900 ±30% | 0 K ±150 | light check | Fish Market |
| RB003-LTD-0327 | neon sign | 22:00 | Rail Yard | lumen 900 ±30% | 0 K ±150 | light check | Rail Yard |
| RB003-LTD-0328 | neon sign | 22:00 | Sea Face | lumen 900 ±30% | 0 K ±150 | light check | Sea Face |
| RB003-LTD-0329 | neon sign | 22:00 | Tunnels | lumen 900 ±30% | 0 K ±150 | light check | Tunnels |
| RB003-LTD-0330 | neon sign | 22:00 | Hills | lumen 900 ±30% | 0 K ±150 | light check | Hills |
| RB003-LTD-0331 | neon sign | 23:00 | Docks | lumen 900 ±30% | 0 K ±150 | light check | Docks |
| RB003-LTD-0332 | neon sign | 23:00 | Chawl Lanes | lumen 900 ±30% | 0 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0333 | neon sign | 23:00 | Old City | lumen 900 ±30% | 0 K ±150 | light check | Old City |
| RB003-LTD-0334 | neon sign | 23:00 | Fort | lumen 900 ±30% | 0 K ±150 | light check | Fort |
| RB003-LTD-0335 | neon sign | 23:00 | Glass Towers | lumen 900 ±30% | 0 K ±150 | light check | Glass Towers |
| RB003-LTD-0336 | neon sign | 23:00 | Fish Market | lumen 900 ±30% | 0 K ±150 | light check | Fish Market |
| RB003-LTD-0337 | neon sign | 23:00 | Rail Yard | lumen 900 ±30% | 0 K ±150 | light check | Rail Yard |
| RB003-LTD-0338 | neon sign | 23:00 | Sea Face | lumen 900 ±30% | 0 K ±150 | light check | Sea Face |
| RB003-LTD-0339 | neon sign | 23:00 | Tunnels | lumen 900 ±30% | 0 K ±150 | light check | Tunnels |
| RB003-LTD-0340 | neon sign | 23:00 | Hills | lumen 900 ±30% | 0 K ±150 | light check | Hills |
| RB003-LTD-0341 | neon sign | 00:00 | Docks | lumen 900 ±30% | 0 K ±150 | light check | Docks |
| RB003-LTD-0342 | neon sign | 00:00 | Chawl Lanes | lumen 900 ±30% | 0 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0343 | neon sign | 00:00 | Old City | lumen 900 ±30% | 0 K ±150 | light check | Old City |
| RB003-LTD-0344 | neon sign | 00:00 | Fort | lumen 900 ±30% | 0 K ±150 | light check | Fort |
| RB003-LTD-0345 | neon sign | 00:00 | Glass Towers | lumen 900 ±30% | 0 K ±150 | light check | Glass Towers |
| RB003-LTD-0346 | neon sign | 00:00 | Fish Market | lumen 900 ±30% | 0 K ±150 | light check | Fish Market |
| RB003-LTD-0347 | neon sign | 00:00 | Rail Yard | lumen 900 ±30% | 0 K ±150 | light check | Rail Yard |
| RB003-LTD-0348 | neon sign | 00:00 | Sea Face | lumen 900 ±30% | 0 K ±150 | light check | Sea Face |
| RB003-LTD-0349 | neon sign | 00:00 | Tunnels | lumen 900 ±30% | 0 K ±150 | light check | Tunnels |
| RB003-LTD-0350 | neon sign | 00:00 | Hills | lumen 900 ±30% | 0 K ±150 | light check | Hills |
| RB003-LTD-0351 | neon sign | 01:00 | Docks | lumen 900 ±30% | 0 K ±150 | light check | Docks |
| RB003-LTD-0352 | neon sign | 01:00 | Chawl Lanes | lumen 900 ±30% | 0 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0353 | neon sign | 01:00 | Old City | lumen 900 ±30% | 0 K ±150 | light check | Old City |
| RB003-LTD-0354 | neon sign | 01:00 | Fort | lumen 900 ±30% | 0 K ±150 | light check | Fort |
| RB003-LTD-0355 | neon sign | 01:00 | Glass Towers | lumen 900 ±30% | 0 K ±150 | light check | Glass Towers |
| RB003-LTD-0356 | neon sign | 01:00 | Fish Market | lumen 900 ±30% | 0 K ±150 | light check | Fish Market |
| RB003-LTD-0357 | neon sign | 01:00 | Rail Yard | lumen 900 ±30% | 0 K ±150 | light check | Rail Yard |
| RB003-LTD-0358 | neon sign | 01:00 | Sea Face | lumen 900 ±30% | 0 K ±150 | light check | Sea Face |
| RB003-LTD-0359 | neon sign | 01:00 | Tunnels | lumen 900 ±30% | 0 K ±150 | light check | Tunnels |
| RB003-LTD-0360 | neon sign | 01:00 | Hills | lumen 900 ±30% | 0 K ±150 | light check | Hills |
| RB003-LTD-0361 | neon sign | 02:00 | Docks | lumen 900 ±30% | 0 K ±150 | light check | Docks |
| RB003-LTD-0362 | neon sign | 02:00 | Chawl Lanes | lumen 900 ±30% | 0 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0363 | neon sign | 02:00 | Old City | lumen 900 ±30% | 0 K ±150 | light check | Old City |
| RB003-LTD-0364 | neon sign | 02:00 | Fort | lumen 900 ±30% | 0 K ±150 | light check | Fort |
| RB003-LTD-0365 | neon sign | 02:00 | Glass Towers | lumen 900 ±30% | 0 K ±150 | light check | Glass Towers |
| RB003-LTD-0366 | neon sign | 02:00 | Fish Market | lumen 900 ±30% | 0 K ±150 | light check | Fish Market |
| RB003-LTD-0367 | neon sign | 02:00 | Rail Yard | lumen 900 ±30% | 0 K ±150 | light check | Rail Yard |
| RB003-LTD-0368 | neon sign | 02:00 | Sea Face | lumen 900 ±30% | 0 K ±150 | light check | Sea Face |
| RB003-LTD-0369 | neon sign | 02:00 | Tunnels | lumen 900 ±30% | 0 K ±150 | light check | Tunnels |
| RB003-LTD-0370 | neon sign | 02:00 | Hills | lumen 900 ±30% | 0 K ±150 | light check | Hills |
| RB003-LTD-0371 | neon sign | 03:00 | Docks | lumen 900 ±30% | 0 K ±150 | light check | Docks |
| RB003-LTD-0372 | neon sign | 03:00 | Chawl Lanes | lumen 900 ±30% | 0 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0373 | neon sign | 03:00 | Old City | lumen 900 ±30% | 0 K ±150 | light check | Old City |
| RB003-LTD-0374 | neon sign | 03:00 | Fort | lumen 900 ±30% | 0 K ±150 | light check | Fort |
| RB003-LTD-0375 | neon sign | 03:00 | Glass Towers | lumen 900 ±30% | 0 K ±150 | light check | Glass Towers |
| RB003-LTD-0376 | neon sign | 03:00 | Fish Market | lumen 900 ±30% | 0 K ±150 | light check | Fish Market |
| RB003-LTD-0377 | neon sign | 03:00 | Rail Yard | lumen 900 ±30% | 0 K ±150 | light check | Rail Yard |
| RB003-LTD-0378 | neon sign | 03:00 | Sea Face | lumen 900 ±30% | 0 K ±150 | light check | Sea Face |
| RB003-LTD-0379 | neon sign | 03:00 | Tunnels | lumen 900 ±30% | 0 K ±150 | light check | Tunnels |
| RB003-LTD-0380 | neon sign | 03:00 | Hills | lumen 900 ±30% | 0 K ±150 | light check | Hills |
| RB003-LTD-0381 | neon sign | 03:17 | Docks | lumen 900 ±30% | 0 K ±150 | light check | Docks |
| RB003-LTD-0382 | neon sign | 03:17 | Chawl Lanes | lumen 900 ±30% | 0 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0383 | neon sign | 03:17 | Old City | lumen 900 ±30% | 0 K ±150 | light check | Old City |
| RB003-LTD-0384 | neon sign | 03:17 | Fort | lumen 900 ±30% | 0 K ±150 | light check | Fort |
| RB003-LTD-0385 | neon sign | 03:17 | Glass Towers | lumen 900 ±30% | 0 K ±150 | light check | Glass Towers |
| RB003-LTD-0386 | neon sign | 03:17 | Fish Market | lumen 900 ±30% | 0 K ±150 | light check | Fish Market |
| RB003-LTD-0387 | neon sign | 03:17 | Rail Yard | lumen 900 ±30% | 0 K ±150 | light check | Rail Yard |
| RB003-LTD-0388 | neon sign | 03:17 | Sea Face | lumen 900 ±30% | 0 K ±150 | light check | Sea Face |
| RB003-LTD-0389 | neon sign | 03:17 | Tunnels | lumen 900 ±30% | 0 K ±150 | light check | Tunnels |
| RB003-LTD-0390 | neon sign | 03:17 | Hills | lumen 900 ±30% | 0 K ±150 | light check | Hills |
| RB003-LTD-0391 | neon sign | 04:00 | Docks | lumen 900 ±30% | 0 K ±150 | light check | Docks |
| RB003-LTD-0392 | neon sign | 04:00 | Chawl Lanes | lumen 900 ±30% | 0 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0393 | neon sign | 04:00 | Old City | lumen 900 ±30% | 0 K ±150 | light check | Old City |
| RB003-LTD-0394 | neon sign | 04:00 | Fort | lumen 900 ±30% | 0 K ±150 | light check | Fort |
| RB003-LTD-0395 | neon sign | 04:00 | Glass Towers | lumen 900 ±30% | 0 K ±150 | light check | Glass Towers |
| RB003-LTD-0396 | neon sign | 04:00 | Fish Market | lumen 900 ±30% | 0 K ±150 | light check | Fish Market |
| RB003-LTD-0397 | neon sign | 04:00 | Rail Yard | lumen 900 ±30% | 0 K ±150 | light check | Rail Yard |
| RB003-LTD-0398 | neon sign | 04:00 | Sea Face | lumen 900 ±30% | 0 K ±150 | light check | Sea Face |
| RB003-LTD-0399 | neon sign | 04:00 | Tunnels | lumen 900 ±30% | 0 K ±150 | light check | Tunnels |
| RB003-LTD-0400 | neon sign | 04:00 | Hills | lumen 900 ±30% | 0 K ±150 | light check | Hills |
| RB003-LTD-0401 | car headlight | 20:00 | Docks | lumen 1500 ±30% | 4300 K ±150 | light check | Docks |
| RB003-LTD-0402 | car headlight | 20:00 | Chawl Lanes | lumen 1500 ±30% | 4300 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0403 | car headlight | 20:00 | Old City | lumen 1500 ±30% | 4300 K ±150 | light check | Old City |
| RB003-LTD-0404 | car headlight | 20:00 | Fort | lumen 1500 ±30% | 4300 K ±150 | light check | Fort |
| RB003-LTD-0405 | car headlight | 20:00 | Glass Towers | lumen 1500 ±30% | 4300 K ±150 | light check | Glass Towers |
| RB003-LTD-0406 | car headlight | 20:00 | Fish Market | lumen 1500 ±30% | 4300 K ±150 | light check | Fish Market |
| RB003-LTD-0407 | car headlight | 20:00 | Rail Yard | lumen 1500 ±30% | 4300 K ±150 | light check | Rail Yard |
| RB003-LTD-0408 | car headlight | 20:00 | Sea Face | lumen 1500 ±30% | 4300 K ±150 | light check | Sea Face |
| RB003-LTD-0409 | car headlight | 20:00 | Tunnels | lumen 1500 ±30% | 4300 K ±150 | light check | Tunnels |
| RB003-LTD-0410 | car headlight | 20:00 | Hills | lumen 1500 ±30% | 4300 K ±150 | light check | Hills |
| RB003-LTD-0411 | car headlight | 21:00 | Docks | lumen 1500 ±30% | 4300 K ±150 | light check | Docks |
| RB003-LTD-0412 | car headlight | 21:00 | Chawl Lanes | lumen 1500 ±30% | 4300 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0413 | car headlight | 21:00 | Old City | lumen 1500 ±30% | 4300 K ±150 | light check | Old City |
| RB003-LTD-0414 | car headlight | 21:00 | Fort | lumen 1500 ±30% | 4300 K ±150 | light check | Fort |
| RB003-LTD-0415 | car headlight | 21:00 | Glass Towers | lumen 1500 ±30% | 4300 K ±150 | light check | Glass Towers |
| RB003-LTD-0416 | car headlight | 21:00 | Fish Market | lumen 1500 ±30% | 4300 K ±150 | light check | Fish Market |
| RB003-LTD-0417 | car headlight | 21:00 | Rail Yard | lumen 1500 ±30% | 4300 K ±150 | light check | Rail Yard |
| RB003-LTD-0418 | car headlight | 21:00 | Sea Face | lumen 1500 ±30% | 4300 K ±150 | light check | Sea Face |
| RB003-LTD-0419 | car headlight | 21:00 | Tunnels | lumen 1500 ±30% | 4300 K ±150 | light check | Tunnels |
| RB003-LTD-0420 | car headlight | 21:00 | Hills | lumen 1500 ±30% | 4300 K ±150 | light check | Hills |
| RB003-LTD-0421 | car headlight | 22:00 | Docks | lumen 1500 ±30% | 4300 K ±150 | light check | Docks |
| RB003-LTD-0422 | car headlight | 22:00 | Chawl Lanes | lumen 1500 ±30% | 4300 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0423 | car headlight | 22:00 | Old City | lumen 1500 ±30% | 4300 K ±150 | light check | Old City |
| RB003-LTD-0424 | car headlight | 22:00 | Fort | lumen 1500 ±30% | 4300 K ±150 | light check | Fort |
| RB003-LTD-0425 | car headlight | 22:00 | Glass Towers | lumen 1500 ±30% | 4300 K ±150 | light check | Glass Towers |
| RB003-LTD-0426 | car headlight | 22:00 | Fish Market | lumen 1500 ±30% | 4300 K ±150 | light check | Fish Market |
| RB003-LTD-0427 | car headlight | 22:00 | Rail Yard | lumen 1500 ±30% | 4300 K ±150 | light check | Rail Yard |
| RB003-LTD-0428 | car headlight | 22:00 | Sea Face | lumen 1500 ±30% | 4300 K ±150 | light check | Sea Face |
| RB003-LTD-0429 | car headlight | 22:00 | Tunnels | lumen 1500 ±30% | 4300 K ±150 | light check | Tunnels |
| RB003-LTD-0430 | car headlight | 22:00 | Hills | lumen 1500 ±30% | 4300 K ±150 | light check | Hills |
| RB003-LTD-0431 | car headlight | 23:00 | Docks | lumen 1500 ±30% | 4300 K ±150 | light check | Docks |
| RB003-LTD-0432 | car headlight | 23:00 | Chawl Lanes | lumen 1500 ±30% | 4300 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0433 | car headlight | 23:00 | Old City | lumen 1500 ±30% | 4300 K ±150 | light check | Old City |
| RB003-LTD-0434 | car headlight | 23:00 | Fort | lumen 1500 ±30% | 4300 K ±150 | light check | Fort |
| RB003-LTD-0435 | car headlight | 23:00 | Glass Towers | lumen 1500 ±30% | 4300 K ±150 | light check | Glass Towers |
| RB003-LTD-0436 | car headlight | 23:00 | Fish Market | lumen 1500 ±30% | 4300 K ±150 | light check | Fish Market |
| RB003-LTD-0437 | car headlight | 23:00 | Rail Yard | lumen 1500 ±30% | 4300 K ±150 | light check | Rail Yard |
| RB003-LTD-0438 | car headlight | 23:00 | Sea Face | lumen 1500 ±30% | 4300 K ±150 | light check | Sea Face |
| RB003-LTD-0439 | car headlight | 23:00 | Tunnels | lumen 1500 ±30% | 4300 K ±150 | light check | Tunnels |
| RB003-LTD-0440 | car headlight | 23:00 | Hills | lumen 1500 ±30% | 4300 K ±150 | light check | Hills |
| RB003-LTD-0441 | car headlight | 00:00 | Docks | lumen 1500 ±30% | 4300 K ±150 | light check | Docks |
| RB003-LTD-0442 | car headlight | 00:00 | Chawl Lanes | lumen 1500 ±30% | 4300 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0443 | car headlight | 00:00 | Old City | lumen 1500 ±30% | 4300 K ±150 | light check | Old City |
| RB003-LTD-0444 | car headlight | 00:00 | Fort | lumen 1500 ±30% | 4300 K ±150 | light check | Fort |
| RB003-LTD-0445 | car headlight | 00:00 | Glass Towers | lumen 1500 ±30% | 4300 K ±150 | light check | Glass Towers |
| RB003-LTD-0446 | car headlight | 00:00 | Fish Market | lumen 1500 ±30% | 4300 K ±150 | light check | Fish Market |
| RB003-LTD-0447 | car headlight | 00:00 | Rail Yard | lumen 1500 ±30% | 4300 K ±150 | light check | Rail Yard |
| RB003-LTD-0448 | car headlight | 00:00 | Sea Face | lumen 1500 ±30% | 4300 K ±150 | light check | Sea Face |
| RB003-LTD-0449 | car headlight | 00:00 | Tunnels | lumen 1500 ±30% | 4300 K ±150 | light check | Tunnels |
| RB003-LTD-0450 | car headlight | 00:00 | Hills | lumen 1500 ±30% | 4300 K ±150 | light check | Hills |
| RB003-LTD-0451 | car headlight | 01:00 | Docks | lumen 1500 ±30% | 4300 K ±150 | light check | Docks |
| RB003-LTD-0452 | car headlight | 01:00 | Chawl Lanes | lumen 1500 ±30% | 4300 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0453 | car headlight | 01:00 | Old City | lumen 1500 ±30% | 4300 K ±150 | light check | Old City |
| RB003-LTD-0454 | car headlight | 01:00 | Fort | lumen 1500 ±30% | 4300 K ±150 | light check | Fort |
| RB003-LTD-0455 | car headlight | 01:00 | Glass Towers | lumen 1500 ±30% | 4300 K ±150 | light check | Glass Towers |
| RB003-LTD-0456 | car headlight | 01:00 | Fish Market | lumen 1500 ±30% | 4300 K ±150 | light check | Fish Market |
| RB003-LTD-0457 | car headlight | 01:00 | Rail Yard | lumen 1500 ±30% | 4300 K ±150 | light check | Rail Yard |
| RB003-LTD-0458 | car headlight | 01:00 | Sea Face | lumen 1500 ±30% | 4300 K ±150 | light check | Sea Face |
| RB003-LTD-0459 | car headlight | 01:00 | Tunnels | lumen 1500 ±30% | 4300 K ±150 | light check | Tunnels |
| RB003-LTD-0460 | car headlight | 01:00 | Hills | lumen 1500 ±30% | 4300 K ±150 | light check | Hills |
| RB003-LTD-0461 | car headlight | 02:00 | Docks | lumen 1500 ±30% | 4300 K ±150 | light check | Docks |
| RB003-LTD-0462 | car headlight | 02:00 | Chawl Lanes | lumen 1500 ±30% | 4300 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0463 | car headlight | 02:00 | Old City | lumen 1500 ±30% | 4300 K ±150 | light check | Old City |
| RB003-LTD-0464 | car headlight | 02:00 | Fort | lumen 1500 ±30% | 4300 K ±150 | light check | Fort |
| RB003-LTD-0465 | car headlight | 02:00 | Glass Towers | lumen 1500 ±30% | 4300 K ±150 | light check | Glass Towers |
| RB003-LTD-0466 | car headlight | 02:00 | Fish Market | lumen 1500 ±30% | 4300 K ±150 | light check | Fish Market |
| RB003-LTD-0467 | car headlight | 02:00 | Rail Yard | lumen 1500 ±30% | 4300 K ±150 | light check | Rail Yard |
| RB003-LTD-0468 | car headlight | 02:00 | Sea Face | lumen 1500 ±30% | 4300 K ±150 | light check | Sea Face |
| RB003-LTD-0469 | car headlight | 02:00 | Tunnels | lumen 1500 ±30% | 4300 K ±150 | light check | Tunnels |
| RB003-LTD-0470 | car headlight | 02:00 | Hills | lumen 1500 ±30% | 4300 K ±150 | light check | Hills |
| RB003-LTD-0471 | car headlight | 03:00 | Docks | lumen 1500 ±30% | 4300 K ±150 | light check | Docks |
| RB003-LTD-0472 | car headlight | 03:00 | Chawl Lanes | lumen 1500 ±30% | 4300 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0473 | car headlight | 03:00 | Old City | lumen 1500 ±30% | 4300 K ±150 | light check | Old City |
| RB003-LTD-0474 | car headlight | 03:00 | Fort | lumen 1500 ±30% | 4300 K ±150 | light check | Fort |
| RB003-LTD-0475 | car headlight | 03:00 | Glass Towers | lumen 1500 ±30% | 4300 K ±150 | light check | Glass Towers |
| RB003-LTD-0476 | car headlight | 03:00 | Fish Market | lumen 1500 ±30% | 4300 K ±150 | light check | Fish Market |
| RB003-LTD-0477 | car headlight | 03:00 | Rail Yard | lumen 1500 ±30% | 4300 K ±150 | light check | Rail Yard |
| RB003-LTD-0478 | car headlight | 03:00 | Sea Face | lumen 1500 ±30% | 4300 K ±150 | light check | Sea Face |
| RB003-LTD-0479 | car headlight | 03:00 | Tunnels | lumen 1500 ±30% | 4300 K ±150 | light check | Tunnels |
| RB003-LTD-0480 | car headlight | 03:00 | Hills | lumen 1500 ±30% | 4300 K ±150 | light check | Hills |
| RB003-LTD-0481 | car headlight | 03:17 | Docks | lumen 1500 ±30% | 4300 K ±150 | light check | Docks |
| RB003-LTD-0482 | car headlight | 03:17 | Chawl Lanes | lumen 1500 ±30% | 4300 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0483 | car headlight | 03:17 | Old City | lumen 1500 ±30% | 4300 K ±150 | light check | Old City |
| RB003-LTD-0484 | car headlight | 03:17 | Fort | lumen 1500 ±30% | 4300 K ±150 | light check | Fort |
| RB003-LTD-0485 | car headlight | 03:17 | Glass Towers | lumen 1500 ±30% | 4300 K ±150 | light check | Glass Towers |
| RB003-LTD-0486 | car headlight | 03:17 | Fish Market | lumen 1500 ±30% | 4300 K ±150 | light check | Fish Market |
| RB003-LTD-0487 | car headlight | 03:17 | Rail Yard | lumen 1500 ±30% | 4300 K ±150 | light check | Rail Yard |
| RB003-LTD-0488 | car headlight | 03:17 | Sea Face | lumen 1500 ±30% | 4300 K ±150 | light check | Sea Face |
| RB003-LTD-0489 | car headlight | 03:17 | Tunnels | lumen 1500 ±30% | 4300 K ±150 | light check | Tunnels |
| RB003-LTD-0490 | car headlight | 03:17 | Hills | lumen 1500 ±30% | 4300 K ±150 | light check | Hills |
| RB003-LTD-0491 | car headlight | 04:00 | Docks | lumen 1500 ±30% | 4300 K ±150 | light check | Docks |
| RB003-LTD-0492 | car headlight | 04:00 | Chawl Lanes | lumen 1500 ±30% | 4300 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0493 | car headlight | 04:00 | Old City | lumen 1500 ±30% | 4300 K ±150 | light check | Old City |
| RB003-LTD-0494 | car headlight | 04:00 | Fort | lumen 1500 ±30% | 4300 K ±150 | light check | Fort |
| RB003-LTD-0495 | car headlight | 04:00 | Glass Towers | lumen 1500 ±30% | 4300 K ±150 | light check | Glass Towers |
| RB003-LTD-0496 | car headlight | 04:00 | Fish Market | lumen 1500 ±30% | 4300 K ±150 | light check | Fish Market |
| RB003-LTD-0497 | car headlight | 04:00 | Rail Yard | lumen 1500 ±30% | 4300 K ±150 | light check | Rail Yard |
| RB003-LTD-0498 | car headlight | 04:00 | Sea Face | lumen 1500 ±30% | 4300 K ±150 | light check | Sea Face |
| RB003-LTD-0499 | car headlight | 04:00 | Tunnels | lumen 1500 ±30% | 4300 K ±150 | light check | Tunnels |
| RB003-LTD-0500 | car headlight | 04:00 | Hills | lumen 1500 ±30% | 4300 K ±150 | light check | Hills |
| RB003-LTD-0501 | flashlight | 20:00 | Docks | lumen 600 ±30% | 5500 K ±150 | light check | Docks |
| RB003-LTD-0502 | flashlight | 20:00 | Chawl Lanes | lumen 600 ±30% | 5500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0503 | flashlight | 20:00 | Old City | lumen 600 ±30% | 5500 K ±150 | light check | Old City |
| RB003-LTD-0504 | flashlight | 20:00 | Fort | lumen 600 ±30% | 5500 K ±150 | light check | Fort |
| RB003-LTD-0505 | flashlight | 20:00 | Glass Towers | lumen 600 ±30% | 5500 K ±150 | light check | Glass Towers |
| RB003-LTD-0506 | flashlight | 20:00 | Fish Market | lumen 600 ±30% | 5500 K ±150 | light check | Fish Market |
| RB003-LTD-0507 | flashlight | 20:00 | Rail Yard | lumen 600 ±30% | 5500 K ±150 | light check | Rail Yard |
| RB003-LTD-0508 | flashlight | 20:00 | Sea Face | lumen 600 ±30% | 5500 K ±150 | light check | Sea Face |
| RB003-LTD-0509 | flashlight | 20:00 | Tunnels | lumen 600 ±30% | 5500 K ±150 | light check | Tunnels |
| RB003-LTD-0510 | flashlight | 20:00 | Hills | lumen 600 ±30% | 5500 K ±150 | light check | Hills |
| RB003-LTD-0511 | flashlight | 21:00 | Docks | lumen 600 ±30% | 5500 K ±150 | light check | Docks |
| RB003-LTD-0512 | flashlight | 21:00 | Chawl Lanes | lumen 600 ±30% | 5500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0513 | flashlight | 21:00 | Old City | lumen 600 ±30% | 5500 K ±150 | light check | Old City |
| RB003-LTD-0514 | flashlight | 21:00 | Fort | lumen 600 ±30% | 5500 K ±150 | light check | Fort |
| RB003-LTD-0515 | flashlight | 21:00 | Glass Towers | lumen 600 ±30% | 5500 K ±150 | light check | Glass Towers |
| RB003-LTD-0516 | flashlight | 21:00 | Fish Market | lumen 600 ±30% | 5500 K ±150 | light check | Fish Market |
| RB003-LTD-0517 | flashlight | 21:00 | Rail Yard | lumen 600 ±30% | 5500 K ±150 | light check | Rail Yard |
| RB003-LTD-0518 | flashlight | 21:00 | Sea Face | lumen 600 ±30% | 5500 K ±150 | light check | Sea Face |
| RB003-LTD-0519 | flashlight | 21:00 | Tunnels | lumen 600 ±30% | 5500 K ±150 | light check | Tunnels |
| RB003-LTD-0520 | flashlight | 21:00 | Hills | lumen 600 ±30% | 5500 K ±150 | light check | Hills |
| RB003-LTD-0521 | flashlight | 22:00 | Docks | lumen 600 ±30% | 5500 K ±150 | light check | Docks |
| RB003-LTD-0522 | flashlight | 22:00 | Chawl Lanes | lumen 600 ±30% | 5500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0523 | flashlight | 22:00 | Old City | lumen 600 ±30% | 5500 K ±150 | light check | Old City |
| RB003-LTD-0524 | flashlight | 22:00 | Fort | lumen 600 ±30% | 5500 K ±150 | light check | Fort |
| RB003-LTD-0525 | flashlight | 22:00 | Glass Towers | lumen 600 ±30% | 5500 K ±150 | light check | Glass Towers |
| RB003-LTD-0526 | flashlight | 22:00 | Fish Market | lumen 600 ±30% | 5500 K ±150 | light check | Fish Market |
| RB003-LTD-0527 | flashlight | 22:00 | Rail Yard | lumen 600 ±30% | 5500 K ±150 | light check | Rail Yard |
| RB003-LTD-0528 | flashlight | 22:00 | Sea Face | lumen 600 ±30% | 5500 K ±150 | light check | Sea Face |
| RB003-LTD-0529 | flashlight | 22:00 | Tunnels | lumen 600 ±30% | 5500 K ±150 | light check | Tunnels |
| RB003-LTD-0530 | flashlight | 22:00 | Hills | lumen 600 ±30% | 5500 K ±150 | light check | Hills |
| RB003-LTD-0531 | flashlight | 23:00 | Docks | lumen 600 ±30% | 5500 K ±150 | light check | Docks |
| RB003-LTD-0532 | flashlight | 23:00 | Chawl Lanes | lumen 600 ±30% | 5500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0533 | flashlight | 23:00 | Old City | lumen 600 ±30% | 5500 K ±150 | light check | Old City |
| RB003-LTD-0534 | flashlight | 23:00 | Fort | lumen 600 ±30% | 5500 K ±150 | light check | Fort |
| RB003-LTD-0535 | flashlight | 23:00 | Glass Towers | lumen 600 ±30% | 5500 K ±150 | light check | Glass Towers |
| RB003-LTD-0536 | flashlight | 23:00 | Fish Market | lumen 600 ±30% | 5500 K ±150 | light check | Fish Market |
| RB003-LTD-0537 | flashlight | 23:00 | Rail Yard | lumen 600 ±30% | 5500 K ±150 | light check | Rail Yard |
| RB003-LTD-0538 | flashlight | 23:00 | Sea Face | lumen 600 ±30% | 5500 K ±150 | light check | Sea Face |
| RB003-LTD-0539 | flashlight | 23:00 | Tunnels | lumen 600 ±30% | 5500 K ±150 | light check | Tunnels |
| RB003-LTD-0540 | flashlight | 23:00 | Hills | lumen 600 ±30% | 5500 K ±150 | light check | Hills |
| RB003-LTD-0541 | flashlight | 00:00 | Docks | lumen 600 ±30% | 5500 K ±150 | light check | Docks |
| RB003-LTD-0542 | flashlight | 00:00 | Chawl Lanes | lumen 600 ±30% | 5500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0543 | flashlight | 00:00 | Old City | lumen 600 ±30% | 5500 K ±150 | light check | Old City |
| RB003-LTD-0544 | flashlight | 00:00 | Fort | lumen 600 ±30% | 5500 K ±150 | light check | Fort |
| RB003-LTD-0545 | flashlight | 00:00 | Glass Towers | lumen 600 ±30% | 5500 K ±150 | light check | Glass Towers |
| RB003-LTD-0546 | flashlight | 00:00 | Fish Market | lumen 600 ±30% | 5500 K ±150 | light check | Fish Market |
| RB003-LTD-0547 | flashlight | 00:00 | Rail Yard | lumen 600 ±30% | 5500 K ±150 | light check | Rail Yard |
| RB003-LTD-0548 | flashlight | 00:00 | Sea Face | lumen 600 ±30% | 5500 K ±150 | light check | Sea Face |
| RB003-LTD-0549 | flashlight | 00:00 | Tunnels | lumen 600 ±30% | 5500 K ±150 | light check | Tunnels |
| RB003-LTD-0550 | flashlight | 00:00 | Hills | lumen 600 ±30% | 5500 K ±150 | light check | Hills |
| RB003-LTD-0551 | flashlight | 01:00 | Docks | lumen 600 ±30% | 5500 K ±150 | light check | Docks |
| RB003-LTD-0552 | flashlight | 01:00 | Chawl Lanes | lumen 600 ±30% | 5500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0553 | flashlight | 01:00 | Old City | lumen 600 ±30% | 5500 K ±150 | light check | Old City |
| RB003-LTD-0554 | flashlight | 01:00 | Fort | lumen 600 ±30% | 5500 K ±150 | light check | Fort |
| RB003-LTD-0555 | flashlight | 01:00 | Glass Towers | lumen 600 ±30% | 5500 K ±150 | light check | Glass Towers |
| RB003-LTD-0556 | flashlight | 01:00 | Fish Market | lumen 600 ±30% | 5500 K ±150 | light check | Fish Market |
| RB003-LTD-0557 | flashlight | 01:00 | Rail Yard | lumen 600 ±30% | 5500 K ±150 | light check | Rail Yard |
| RB003-LTD-0558 | flashlight | 01:00 | Sea Face | lumen 600 ±30% | 5500 K ±150 | light check | Sea Face |
| RB003-LTD-0559 | flashlight | 01:00 | Tunnels | lumen 600 ±30% | 5500 K ±150 | light check | Tunnels |
| RB003-LTD-0560 | flashlight | 01:00 | Hills | lumen 600 ±30% | 5500 K ±150 | light check | Hills |
| RB003-LTD-0561 | flashlight | 02:00 | Docks | lumen 600 ±30% | 5500 K ±150 | light check | Docks |
| RB003-LTD-0562 | flashlight | 02:00 | Chawl Lanes | lumen 600 ±30% | 5500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0563 | flashlight | 02:00 | Old City | lumen 600 ±30% | 5500 K ±150 | light check | Old City |
| RB003-LTD-0564 | flashlight | 02:00 | Fort | lumen 600 ±30% | 5500 K ±150 | light check | Fort |
| RB003-LTD-0565 | flashlight | 02:00 | Glass Towers | lumen 600 ±30% | 5500 K ±150 | light check | Glass Towers |
| RB003-LTD-0566 | flashlight | 02:00 | Fish Market | lumen 600 ±30% | 5500 K ±150 | light check | Fish Market |
| RB003-LTD-0567 | flashlight | 02:00 | Rail Yard | lumen 600 ±30% | 5500 K ±150 | light check | Rail Yard |
| RB003-LTD-0568 | flashlight | 02:00 | Sea Face | lumen 600 ±30% | 5500 K ±150 | light check | Sea Face |
| RB003-LTD-0569 | flashlight | 02:00 | Tunnels | lumen 600 ±30% | 5500 K ±150 | light check | Tunnels |
| RB003-LTD-0570 | flashlight | 02:00 | Hills | lumen 600 ±30% | 5500 K ±150 | light check | Hills |
| RB003-LTD-0571 | flashlight | 03:00 | Docks | lumen 600 ±30% | 5500 K ±150 | light check | Docks |
| RB003-LTD-0572 | flashlight | 03:00 | Chawl Lanes | lumen 600 ±30% | 5500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0573 | flashlight | 03:00 | Old City | lumen 600 ±30% | 5500 K ±150 | light check | Old City |
| RB003-LTD-0574 | flashlight | 03:00 | Fort | lumen 600 ±30% | 5500 K ±150 | light check | Fort |
| RB003-LTD-0575 | flashlight | 03:00 | Glass Towers | lumen 600 ±30% | 5500 K ±150 | light check | Glass Towers |
| RB003-LTD-0576 | flashlight | 03:00 | Fish Market | lumen 600 ±30% | 5500 K ±150 | light check | Fish Market |
| RB003-LTD-0577 | flashlight | 03:00 | Rail Yard | lumen 600 ±30% | 5500 K ±150 | light check | Rail Yard |
| RB003-LTD-0578 | flashlight | 03:00 | Sea Face | lumen 600 ±30% | 5500 K ±150 | light check | Sea Face |
| RB003-LTD-0579 | flashlight | 03:00 | Tunnels | lumen 600 ±30% | 5500 K ±150 | light check | Tunnels |
| RB003-LTD-0580 | flashlight | 03:00 | Hills | lumen 600 ±30% | 5500 K ±150 | light check | Hills |
| RB003-LTD-0581 | flashlight | 03:17 | Docks | lumen 600 ±30% | 5500 K ±150 | light check | Docks |
| RB003-LTD-0582 | flashlight | 03:17 | Chawl Lanes | lumen 600 ±30% | 5500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0583 | flashlight | 03:17 | Old City | lumen 600 ±30% | 5500 K ±150 | light check | Old City |
| RB003-LTD-0584 | flashlight | 03:17 | Fort | lumen 600 ±30% | 5500 K ±150 | light check | Fort |
| RB003-LTD-0585 | flashlight | 03:17 | Glass Towers | lumen 600 ±30% | 5500 K ±150 | light check | Glass Towers |
| RB003-LTD-0586 | flashlight | 03:17 | Fish Market | lumen 600 ±30% | 5500 K ±150 | light check | Fish Market |
| RB003-LTD-0587 | flashlight | 03:17 | Rail Yard | lumen 600 ±30% | 5500 K ±150 | light check | Rail Yard |
| RB003-LTD-0588 | flashlight | 03:17 | Sea Face | lumen 600 ±30% | 5500 K ±150 | light check | Sea Face |
| RB003-LTD-0589 | flashlight | 03:17 | Tunnels | lumen 600 ±30% | 5500 K ±150 | light check | Tunnels |
| RB003-LTD-0590 | flashlight | 03:17 | Hills | lumen 600 ±30% | 5500 K ±150 | light check | Hills |
| RB003-LTD-0591 | flashlight | 04:00 | Docks | lumen 600 ±30% | 5500 K ±150 | light check | Docks |
| RB003-LTD-0592 | flashlight | 04:00 | Chawl Lanes | lumen 600 ±30% | 5500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0593 | flashlight | 04:00 | Old City | lumen 600 ±30% | 5500 K ±150 | light check | Old City |
| RB003-LTD-0594 | flashlight | 04:00 | Fort | lumen 600 ±30% | 5500 K ±150 | light check | Fort |
| RB003-LTD-0595 | flashlight | 04:00 | Glass Towers | lumen 600 ±30% | 5500 K ±150 | light check | Glass Towers |
| RB003-LTD-0596 | flashlight | 04:00 | Fish Market | lumen 600 ±30% | 5500 K ±150 | light check | Fish Market |
| RB003-LTD-0597 | flashlight | 04:00 | Rail Yard | lumen 600 ±30% | 5500 K ±150 | light check | Rail Yard |
| RB003-LTD-0598 | flashlight | 04:00 | Sea Face | lumen 600 ±30% | 5500 K ±150 | light check | Sea Face |
| RB003-LTD-0599 | flashlight | 04:00 | Tunnels | lumen 600 ±30% | 5500 K ±150 | light check | Tunnels |
| RB003-LTD-0600 | flashlight | 04:00 | Hills | lumen 600 ±30% | 5500 K ±150 | light check | Hills |
| RB003-LTD-0601 | fire barrel | 20:00 | Docks | lumen 1200 ±30% | 1850 K ±150 | light check | Docks |
| RB003-LTD-0602 | fire barrel | 20:00 | Chawl Lanes | lumen 1200 ±30% | 1850 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0603 | fire barrel | 20:00 | Old City | lumen 1200 ±30% | 1850 K ±150 | light check | Old City |
| RB003-LTD-0604 | fire barrel | 20:00 | Fort | lumen 1200 ±30% | 1850 K ±150 | light check | Fort |
| RB003-LTD-0605 | fire barrel | 20:00 | Glass Towers | lumen 1200 ±30% | 1850 K ±150 | light check | Glass Towers |
| RB003-LTD-0606 | fire barrel | 20:00 | Fish Market | lumen 1200 ±30% | 1850 K ±150 | light check | Fish Market |
| RB003-LTD-0607 | fire barrel | 20:00 | Rail Yard | lumen 1200 ±30% | 1850 K ±150 | light check | Rail Yard |
| RB003-LTD-0608 | fire barrel | 20:00 | Sea Face | lumen 1200 ±30% | 1850 K ±150 | light check | Sea Face |
| RB003-LTD-0609 | fire barrel | 20:00 | Tunnels | lumen 1200 ±30% | 1850 K ±150 | light check | Tunnels |
| RB003-LTD-0610 | fire barrel | 20:00 | Hills | lumen 1200 ±30% | 1850 K ±150 | light check | Hills |
| RB003-LTD-0611 | fire barrel | 21:00 | Docks | lumen 1200 ±30% | 1850 K ±150 | light check | Docks |
| RB003-LTD-0612 | fire barrel | 21:00 | Chawl Lanes | lumen 1200 ±30% | 1850 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0613 | fire barrel | 21:00 | Old City | lumen 1200 ±30% | 1850 K ±150 | light check | Old City |
| RB003-LTD-0614 | fire barrel | 21:00 | Fort | lumen 1200 ±30% | 1850 K ±150 | light check | Fort |
| RB003-LTD-0615 | fire barrel | 21:00 | Glass Towers | lumen 1200 ±30% | 1850 K ±150 | light check | Glass Towers |
| RB003-LTD-0616 | fire barrel | 21:00 | Fish Market | lumen 1200 ±30% | 1850 K ±150 | light check | Fish Market |
| RB003-LTD-0617 | fire barrel | 21:00 | Rail Yard | lumen 1200 ±30% | 1850 K ±150 | light check | Rail Yard |
| RB003-LTD-0618 | fire barrel | 21:00 | Sea Face | lumen 1200 ±30% | 1850 K ±150 | light check | Sea Face |
| RB003-LTD-0619 | fire barrel | 21:00 | Tunnels | lumen 1200 ±30% | 1850 K ±150 | light check | Tunnels |
| RB003-LTD-0620 | fire barrel | 21:00 | Hills | lumen 1200 ±30% | 1850 K ±150 | light check | Hills |
| RB003-LTD-0621 | fire barrel | 22:00 | Docks | lumen 1200 ±30% | 1850 K ±150 | light check | Docks |
| RB003-LTD-0622 | fire barrel | 22:00 | Chawl Lanes | lumen 1200 ±30% | 1850 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0623 | fire barrel | 22:00 | Old City | lumen 1200 ±30% | 1850 K ±150 | light check | Old City |
| RB003-LTD-0624 | fire barrel | 22:00 | Fort | lumen 1200 ±30% | 1850 K ±150 | light check | Fort |
| RB003-LTD-0625 | fire barrel | 22:00 | Glass Towers | lumen 1200 ±30% | 1850 K ±150 | light check | Glass Towers |
| RB003-LTD-0626 | fire barrel | 22:00 | Fish Market | lumen 1200 ±30% | 1850 K ±150 | light check | Fish Market |
| RB003-LTD-0627 | fire barrel | 22:00 | Rail Yard | lumen 1200 ±30% | 1850 K ±150 | light check | Rail Yard |
| RB003-LTD-0628 | fire barrel | 22:00 | Sea Face | lumen 1200 ±30% | 1850 K ±150 | light check | Sea Face |
| RB003-LTD-0629 | fire barrel | 22:00 | Tunnels | lumen 1200 ±30% | 1850 K ±150 | light check | Tunnels |
| RB003-LTD-0630 | fire barrel | 22:00 | Hills | lumen 1200 ±30% | 1850 K ±150 | light check | Hills |
| RB003-LTD-0631 | fire barrel | 23:00 | Docks | lumen 1200 ±30% | 1850 K ±150 | light check | Docks |
| RB003-LTD-0632 | fire barrel | 23:00 | Chawl Lanes | lumen 1200 ±30% | 1850 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0633 | fire barrel | 23:00 | Old City | lumen 1200 ±30% | 1850 K ±150 | light check | Old City |
| RB003-LTD-0634 | fire barrel | 23:00 | Fort | lumen 1200 ±30% | 1850 K ±150 | light check | Fort |
| RB003-LTD-0635 | fire barrel | 23:00 | Glass Towers | lumen 1200 ±30% | 1850 K ±150 | light check | Glass Towers |
| RB003-LTD-0636 | fire barrel | 23:00 | Fish Market | lumen 1200 ±30% | 1850 K ±150 | light check | Fish Market |
| RB003-LTD-0637 | fire barrel | 23:00 | Rail Yard | lumen 1200 ±30% | 1850 K ±150 | light check | Rail Yard |
| RB003-LTD-0638 | fire barrel | 23:00 | Sea Face | lumen 1200 ±30% | 1850 K ±150 | light check | Sea Face |
| RB003-LTD-0639 | fire barrel | 23:00 | Tunnels | lumen 1200 ±30% | 1850 K ±150 | light check | Tunnels |
| RB003-LTD-0640 | fire barrel | 23:00 | Hills | lumen 1200 ±30% | 1850 K ±150 | light check | Hills |
| RB003-LTD-0641 | fire barrel | 00:00 | Docks | lumen 1200 ±30% | 1850 K ±150 | light check | Docks |
| RB003-LTD-0642 | fire barrel | 00:00 | Chawl Lanes | lumen 1200 ±30% | 1850 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0643 | fire barrel | 00:00 | Old City | lumen 1200 ±30% | 1850 K ±150 | light check | Old City |
| RB003-LTD-0644 | fire barrel | 00:00 | Fort | lumen 1200 ±30% | 1850 K ±150 | light check | Fort |
| RB003-LTD-0645 | fire barrel | 00:00 | Glass Towers | lumen 1200 ±30% | 1850 K ±150 | light check | Glass Towers |
| RB003-LTD-0646 | fire barrel | 00:00 | Fish Market | lumen 1200 ±30% | 1850 K ±150 | light check | Fish Market |
| RB003-LTD-0647 | fire barrel | 00:00 | Rail Yard | lumen 1200 ±30% | 1850 K ±150 | light check | Rail Yard |
| RB003-LTD-0648 | fire barrel | 00:00 | Sea Face | lumen 1200 ±30% | 1850 K ±150 | light check | Sea Face |
| RB003-LTD-0649 | fire barrel | 00:00 | Tunnels | lumen 1200 ±30% | 1850 K ±150 | light check | Tunnels |
| RB003-LTD-0650 | fire barrel | 00:00 | Hills | lumen 1200 ±30% | 1850 K ±150 | light check | Hills |
| RB003-LTD-0651 | fire barrel | 01:00 | Docks | lumen 1200 ±30% | 1850 K ±150 | light check | Docks |
| RB003-LTD-0652 | fire barrel | 01:00 | Chawl Lanes | lumen 1200 ±30% | 1850 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0653 | fire barrel | 01:00 | Old City | lumen 1200 ±30% | 1850 K ±150 | light check | Old City |
| RB003-LTD-0654 | fire barrel | 01:00 | Fort | lumen 1200 ±30% | 1850 K ±150 | light check | Fort |
| RB003-LTD-0655 | fire barrel | 01:00 | Glass Towers | lumen 1200 ±30% | 1850 K ±150 | light check | Glass Towers |
| RB003-LTD-0656 | fire barrel | 01:00 | Fish Market | lumen 1200 ±30% | 1850 K ±150 | light check | Fish Market |
| RB003-LTD-0657 | fire barrel | 01:00 | Rail Yard | lumen 1200 ±30% | 1850 K ±150 | light check | Rail Yard |
| RB003-LTD-0658 | fire barrel | 01:00 | Sea Face | lumen 1200 ±30% | 1850 K ±150 | light check | Sea Face |
| RB003-LTD-0659 | fire barrel | 01:00 | Tunnels | lumen 1200 ±30% | 1850 K ±150 | light check | Tunnels |
| RB003-LTD-0660 | fire barrel | 01:00 | Hills | lumen 1200 ±30% | 1850 K ±150 | light check | Hills |
| RB003-LTD-0661 | fire barrel | 02:00 | Docks | lumen 1200 ±30% | 1850 K ±150 | light check | Docks |
| RB003-LTD-0662 | fire barrel | 02:00 | Chawl Lanes | lumen 1200 ±30% | 1850 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0663 | fire barrel | 02:00 | Old City | lumen 1200 ±30% | 1850 K ±150 | light check | Old City |
| RB003-LTD-0664 | fire barrel | 02:00 | Fort | lumen 1200 ±30% | 1850 K ±150 | light check | Fort |
| RB003-LTD-0665 | fire barrel | 02:00 | Glass Towers | lumen 1200 ±30% | 1850 K ±150 | light check | Glass Towers |
| RB003-LTD-0666 | fire barrel | 02:00 | Fish Market | lumen 1200 ±30% | 1850 K ±150 | light check | Fish Market |
| RB003-LTD-0667 | fire barrel | 02:00 | Rail Yard | lumen 1200 ±30% | 1850 K ±150 | light check | Rail Yard |
| RB003-LTD-0668 | fire barrel | 02:00 | Sea Face | lumen 1200 ±30% | 1850 K ±150 | light check | Sea Face |
| RB003-LTD-0669 | fire barrel | 02:00 | Tunnels | lumen 1200 ±30% | 1850 K ±150 | light check | Tunnels |
| RB003-LTD-0670 | fire barrel | 02:00 | Hills | lumen 1200 ±30% | 1850 K ±150 | light check | Hills |
| RB003-LTD-0671 | fire barrel | 03:00 | Docks | lumen 1200 ±30% | 1850 K ±150 | light check | Docks |
| RB003-LTD-0672 | fire barrel | 03:00 | Chawl Lanes | lumen 1200 ±30% | 1850 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0673 | fire barrel | 03:00 | Old City | lumen 1200 ±30% | 1850 K ±150 | light check | Old City |
| RB003-LTD-0674 | fire barrel | 03:00 | Fort | lumen 1200 ±30% | 1850 K ±150 | light check | Fort |
| RB003-LTD-0675 | fire barrel | 03:00 | Glass Towers | lumen 1200 ±30% | 1850 K ±150 | light check | Glass Towers |
| RB003-LTD-0676 | fire barrel | 03:00 | Fish Market | lumen 1200 ±30% | 1850 K ±150 | light check | Fish Market |
| RB003-LTD-0677 | fire barrel | 03:00 | Rail Yard | lumen 1200 ±30% | 1850 K ±150 | light check | Rail Yard |
| RB003-LTD-0678 | fire barrel | 03:00 | Sea Face | lumen 1200 ±30% | 1850 K ±150 | light check | Sea Face |
| RB003-LTD-0679 | fire barrel | 03:00 | Tunnels | lumen 1200 ±30% | 1850 K ±150 | light check | Tunnels |
| RB003-LTD-0680 | fire barrel | 03:00 | Hills | lumen 1200 ±30% | 1850 K ±150 | light check | Hills |
| RB003-LTD-0681 | fire barrel | 03:17 | Docks | lumen 1200 ±30% | 1850 K ±150 | light check | Docks |
| RB003-LTD-0682 | fire barrel | 03:17 | Chawl Lanes | lumen 1200 ±30% | 1850 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0683 | fire barrel | 03:17 | Old City | lumen 1200 ±30% | 1850 K ±150 | light check | Old City |
| RB003-LTD-0684 | fire barrel | 03:17 | Fort | lumen 1200 ±30% | 1850 K ±150 | light check | Fort |
| RB003-LTD-0685 | fire barrel | 03:17 | Glass Towers | lumen 1200 ±30% | 1850 K ±150 | light check | Glass Towers |
| RB003-LTD-0686 | fire barrel | 03:17 | Fish Market | lumen 1200 ±30% | 1850 K ±150 | light check | Fish Market |
| RB003-LTD-0687 | fire barrel | 03:17 | Rail Yard | lumen 1200 ±30% | 1850 K ±150 | light check | Rail Yard |
| RB003-LTD-0688 | fire barrel | 03:17 | Sea Face | lumen 1200 ±30% | 1850 K ±150 | light check | Sea Face |
| RB003-LTD-0689 | fire barrel | 03:17 | Tunnels | lumen 1200 ±30% | 1850 K ±150 | light check | Tunnels |
| RB003-LTD-0690 | fire barrel | 03:17 | Hills | lumen 1200 ±30% | 1850 K ±150 | light check | Hills |
| RB003-LTD-0691 | fire barrel | 04:00 | Docks | lumen 1200 ±30% | 1850 K ±150 | light check | Docks |
| RB003-LTD-0692 | fire barrel | 04:00 | Chawl Lanes | lumen 1200 ±30% | 1850 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0693 | fire barrel | 04:00 | Old City | lumen 1200 ±30% | 1850 K ±150 | light check | Old City |
| RB003-LTD-0694 | fire barrel | 04:00 | Fort | lumen 1200 ±30% | 1850 K ±150 | light check | Fort |
| RB003-LTD-0695 | fire barrel | 04:00 | Glass Towers | lumen 1200 ±30% | 1850 K ±150 | light check | Glass Towers |
| RB003-LTD-0696 | fire barrel | 04:00 | Fish Market | lumen 1200 ±30% | 1850 K ±150 | light check | Fish Market |
| RB003-LTD-0697 | fire barrel | 04:00 | Rail Yard | lumen 1200 ±30% | 1850 K ±150 | light check | Rail Yard |
| RB003-LTD-0698 | fire barrel | 04:00 | Sea Face | lumen 1200 ±30% | 1850 K ±150 | light check | Sea Face |
| RB003-LTD-0699 | fire barrel | 04:00 | Tunnels | lumen 1200 ±30% | 1850 K ±150 | light check | Tunnels |
| RB003-LTD-0700 | fire barrel | 04:00 | Hills | lumen 1200 ±30% | 1850 K ±150 | light check | Hills |
| RB003-LTD-0701 | lightning | 20:00 | Docks | lumen 10000000 ±30% | 7500 K ±150 | light check | Docks |
| RB003-LTD-0702 | lightning | 20:00 | Chawl Lanes | lumen 10000000 ±30% | 7500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0703 | lightning | 20:00 | Old City | lumen 10000000 ±30% | 7500 K ±150 | light check | Old City |
| RB003-LTD-0704 | lightning | 20:00 | Fort | lumen 10000000 ±30% | 7500 K ±150 | light check | Fort |
| RB003-LTD-0705 | lightning | 20:00 | Glass Towers | lumen 10000000 ±30% | 7500 K ±150 | light check | Glass Towers |
| RB003-LTD-0706 | lightning | 20:00 | Fish Market | lumen 10000000 ±30% | 7500 K ±150 | light check | Fish Market |
| RB003-LTD-0707 | lightning | 20:00 | Rail Yard | lumen 10000000 ±30% | 7500 K ±150 | light check | Rail Yard |
| RB003-LTD-0708 | lightning | 20:00 | Sea Face | lumen 10000000 ±30% | 7500 K ±150 | light check | Sea Face |
| RB003-LTD-0709 | lightning | 20:00 | Tunnels | lumen 10000000 ±30% | 7500 K ±150 | light check | Tunnels |
| RB003-LTD-0710 | lightning | 20:00 | Hills | lumen 10000000 ±30% | 7500 K ±150 | light check | Hills |
| RB003-LTD-0711 | lightning | 21:00 | Docks | lumen 10000000 ±30% | 7500 K ±150 | light check | Docks |
| RB003-LTD-0712 | lightning | 21:00 | Chawl Lanes | lumen 10000000 ±30% | 7500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0713 | lightning | 21:00 | Old City | lumen 10000000 ±30% | 7500 K ±150 | light check | Old City |
| RB003-LTD-0714 | lightning | 21:00 | Fort | lumen 10000000 ±30% | 7500 K ±150 | light check | Fort |
| RB003-LTD-0715 | lightning | 21:00 | Glass Towers | lumen 10000000 ±30% | 7500 K ±150 | light check | Glass Towers |
| RB003-LTD-0716 | lightning | 21:00 | Fish Market | lumen 10000000 ±30% | 7500 K ±150 | light check | Fish Market |
| RB003-LTD-0717 | lightning | 21:00 | Rail Yard | lumen 10000000 ±30% | 7500 K ±150 | light check | Rail Yard |
| RB003-LTD-0718 | lightning | 21:00 | Sea Face | lumen 10000000 ±30% | 7500 K ±150 | light check | Sea Face |
| RB003-LTD-0719 | lightning | 21:00 | Tunnels | lumen 10000000 ±30% | 7500 K ±150 | light check | Tunnels |
| RB003-LTD-0720 | lightning | 21:00 | Hills | lumen 10000000 ±30% | 7500 K ±150 | light check | Hills |
| RB003-LTD-0721 | lightning | 22:00 | Docks | lumen 10000000 ±30% | 7500 K ±150 | light check | Docks |
| RB003-LTD-0722 | lightning | 22:00 | Chawl Lanes | lumen 10000000 ±30% | 7500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0723 | lightning | 22:00 | Old City | lumen 10000000 ±30% | 7500 K ±150 | light check | Old City |
| RB003-LTD-0724 | lightning | 22:00 | Fort | lumen 10000000 ±30% | 7500 K ±150 | light check | Fort |
| RB003-LTD-0725 | lightning | 22:00 | Glass Towers | lumen 10000000 ±30% | 7500 K ±150 | light check | Glass Towers |
| RB003-LTD-0726 | lightning | 22:00 | Fish Market | lumen 10000000 ±30% | 7500 K ±150 | light check | Fish Market |
| RB003-LTD-0727 | lightning | 22:00 | Rail Yard | lumen 10000000 ±30% | 7500 K ±150 | light check | Rail Yard |
| RB003-LTD-0728 | lightning | 22:00 | Sea Face | lumen 10000000 ±30% | 7500 K ±150 | light check | Sea Face |
| RB003-LTD-0729 | lightning | 22:00 | Tunnels | lumen 10000000 ±30% | 7500 K ±150 | light check | Tunnels |
| RB003-LTD-0730 | lightning | 22:00 | Hills | lumen 10000000 ±30% | 7500 K ±150 | light check | Hills |
| RB003-LTD-0731 | lightning | 23:00 | Docks | lumen 10000000 ±30% | 7500 K ±150 | light check | Docks |
| RB003-LTD-0732 | lightning | 23:00 | Chawl Lanes | lumen 10000000 ±30% | 7500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0733 | lightning | 23:00 | Old City | lumen 10000000 ±30% | 7500 K ±150 | light check | Old City |
| RB003-LTD-0734 | lightning | 23:00 | Fort | lumen 10000000 ±30% | 7500 K ±150 | light check | Fort |
| RB003-LTD-0735 | lightning | 23:00 | Glass Towers | lumen 10000000 ±30% | 7500 K ±150 | light check | Glass Towers |
| RB003-LTD-0736 | lightning | 23:00 | Fish Market | lumen 10000000 ±30% | 7500 K ±150 | light check | Fish Market |
| RB003-LTD-0737 | lightning | 23:00 | Rail Yard | lumen 10000000 ±30% | 7500 K ±150 | light check | Rail Yard |
| RB003-LTD-0738 | lightning | 23:00 | Sea Face | lumen 10000000 ±30% | 7500 K ±150 | light check | Sea Face |
| RB003-LTD-0739 | lightning | 23:00 | Tunnels | lumen 10000000 ±30% | 7500 K ±150 | light check | Tunnels |
| RB003-LTD-0740 | lightning | 23:00 | Hills | lumen 10000000 ±30% | 7500 K ±150 | light check | Hills |
| RB003-LTD-0741 | lightning | 00:00 | Docks | lumen 10000000 ±30% | 7500 K ±150 | light check | Docks |
| RB003-LTD-0742 | lightning | 00:00 | Chawl Lanes | lumen 10000000 ±30% | 7500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0743 | lightning | 00:00 | Old City | lumen 10000000 ±30% | 7500 K ±150 | light check | Old City |
| RB003-LTD-0744 | lightning | 00:00 | Fort | lumen 10000000 ±30% | 7500 K ±150 | light check | Fort |
| RB003-LTD-0745 | lightning | 00:00 | Glass Towers | lumen 10000000 ±30% | 7500 K ±150 | light check | Glass Towers |
| RB003-LTD-0746 | lightning | 00:00 | Fish Market | lumen 10000000 ±30% | 7500 K ±150 | light check | Fish Market |
| RB003-LTD-0747 | lightning | 00:00 | Rail Yard | lumen 10000000 ±30% | 7500 K ±150 | light check | Rail Yard |
| RB003-LTD-0748 | lightning | 00:00 | Sea Face | lumen 10000000 ±30% | 7500 K ±150 | light check | Sea Face |
| RB003-LTD-0749 | lightning | 00:00 | Tunnels | lumen 10000000 ±30% | 7500 K ±150 | light check | Tunnels |
| RB003-LTD-0750 | lightning | 00:00 | Hills | lumen 10000000 ±30% | 7500 K ±150 | light check | Hills |
| RB003-LTD-0751 | lightning | 01:00 | Docks | lumen 10000000 ±30% | 7500 K ±150 | light check | Docks |
| RB003-LTD-0752 | lightning | 01:00 | Chawl Lanes | lumen 10000000 ±30% | 7500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0753 | lightning | 01:00 | Old City | lumen 10000000 ±30% | 7500 K ±150 | light check | Old City |
| RB003-LTD-0754 | lightning | 01:00 | Fort | lumen 10000000 ±30% | 7500 K ±150 | light check | Fort |
| RB003-LTD-0755 | lightning | 01:00 | Glass Towers | lumen 10000000 ±30% | 7500 K ±150 | light check | Glass Towers |
| RB003-LTD-0756 | lightning | 01:00 | Fish Market | lumen 10000000 ±30% | 7500 K ±150 | light check | Fish Market |
| RB003-LTD-0757 | lightning | 01:00 | Rail Yard | lumen 10000000 ±30% | 7500 K ±150 | light check | Rail Yard |
| RB003-LTD-0758 | lightning | 01:00 | Sea Face | lumen 10000000 ±30% | 7500 K ±150 | light check | Sea Face |
| RB003-LTD-0759 | lightning | 01:00 | Tunnels | lumen 10000000 ±30% | 7500 K ±150 | light check | Tunnels |
| RB003-LTD-0760 | lightning | 01:00 | Hills | lumen 10000000 ±30% | 7500 K ±150 | light check | Hills |
| RB003-LTD-0761 | lightning | 02:00 | Docks | lumen 10000000 ±30% | 7500 K ±150 | light check | Docks |
| RB003-LTD-0762 | lightning | 02:00 | Chawl Lanes | lumen 10000000 ±30% | 7500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0763 | lightning | 02:00 | Old City | lumen 10000000 ±30% | 7500 K ±150 | light check | Old City |
| RB003-LTD-0764 | lightning | 02:00 | Fort | lumen 10000000 ±30% | 7500 K ±150 | light check | Fort |
| RB003-LTD-0765 | lightning | 02:00 | Glass Towers | lumen 10000000 ±30% | 7500 K ±150 | light check | Glass Towers |
| RB003-LTD-0766 | lightning | 02:00 | Fish Market | lumen 10000000 ±30% | 7500 K ±150 | light check | Fish Market |
| RB003-LTD-0767 | lightning | 02:00 | Rail Yard | lumen 10000000 ±30% | 7500 K ±150 | light check | Rail Yard |
| RB003-LTD-0768 | lightning | 02:00 | Sea Face | lumen 10000000 ±30% | 7500 K ±150 | light check | Sea Face |
| RB003-LTD-0769 | lightning | 02:00 | Tunnels | lumen 10000000 ±30% | 7500 K ±150 | light check | Tunnels |
| RB003-LTD-0770 | lightning | 02:00 | Hills | lumen 10000000 ±30% | 7500 K ±150 | light check | Hills |
| RB003-LTD-0771 | lightning | 03:00 | Docks | lumen 10000000 ±30% | 7500 K ±150 | light check | Docks |
| RB003-LTD-0772 | lightning | 03:00 | Chawl Lanes | lumen 10000000 ±30% | 7500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0773 | lightning | 03:00 | Old City | lumen 10000000 ±30% | 7500 K ±150 | light check | Old City |
| RB003-LTD-0774 | lightning | 03:00 | Fort | lumen 10000000 ±30% | 7500 K ±150 | light check | Fort |
| RB003-LTD-0775 | lightning | 03:00 | Glass Towers | lumen 10000000 ±30% | 7500 K ±150 | light check | Glass Towers |
| RB003-LTD-0776 | lightning | 03:00 | Fish Market | lumen 10000000 ±30% | 7500 K ±150 | light check | Fish Market |
| RB003-LTD-0777 | lightning | 03:00 | Rail Yard | lumen 10000000 ±30% | 7500 K ±150 | light check | Rail Yard |
| RB003-LTD-0778 | lightning | 03:00 | Sea Face | lumen 10000000 ±30% | 7500 K ±150 | light check | Sea Face |
| RB003-LTD-0779 | lightning | 03:00 | Tunnels | lumen 10000000 ±30% | 7500 K ±150 | light check | Tunnels |
| RB003-LTD-0780 | lightning | 03:00 | Hills | lumen 10000000 ±30% | 7500 K ±150 | light check | Hills |
| RB003-LTD-0781 | lightning | 03:17 | Docks | lumen 10000000 ±30% | 7500 K ±150 | light check | Docks |
| RB003-LTD-0782 | lightning | 03:17 | Chawl Lanes | lumen 10000000 ±30% | 7500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0783 | lightning | 03:17 | Old City | lumen 10000000 ±30% | 7500 K ±150 | light check | Old City |
| RB003-LTD-0784 | lightning | 03:17 | Fort | lumen 10000000 ±30% | 7500 K ±150 | light check | Fort |
| RB003-LTD-0785 | lightning | 03:17 | Glass Towers | lumen 10000000 ±30% | 7500 K ±150 | light check | Glass Towers |
| RB003-LTD-0786 | lightning | 03:17 | Fish Market | lumen 10000000 ±30% | 7500 K ±150 | light check | Fish Market |
| RB003-LTD-0787 | lightning | 03:17 | Rail Yard | lumen 10000000 ±30% | 7500 K ±150 | light check | Rail Yard |
| RB003-LTD-0788 | lightning | 03:17 | Sea Face | lumen 10000000 ±30% | 7500 K ±150 | light check | Sea Face |
| RB003-LTD-0789 | lightning | 03:17 | Tunnels | lumen 10000000 ±30% | 7500 K ±150 | light check | Tunnels |
| RB003-LTD-0790 | lightning | 03:17 | Hills | lumen 10000000 ±30% | 7500 K ±150 | light check | Hills |
| RB003-LTD-0791 | lightning | 04:00 | Docks | lumen 10000000 ±30% | 7500 K ±150 | light check | Docks |
| RB003-LTD-0792 | lightning | 04:00 | Chawl Lanes | lumen 10000000 ±30% | 7500 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0793 | lightning | 04:00 | Old City | lumen 10000000 ±30% | 7500 K ±150 | light check | Old City |
| RB003-LTD-0794 | lightning | 04:00 | Fort | lumen 10000000 ±30% | 7500 K ±150 | light check | Fort |
| RB003-LTD-0795 | lightning | 04:00 | Glass Towers | lumen 10000000 ±30% | 7500 K ±150 | light check | Glass Towers |
| RB003-LTD-0796 | lightning | 04:00 | Fish Market | lumen 10000000 ±30% | 7500 K ±150 | light check | Fish Market |
| RB003-LTD-0797 | lightning | 04:00 | Rail Yard | lumen 10000000 ±30% | 7500 K ±150 | light check | Rail Yard |
| RB003-LTD-0798 | lightning | 04:00 | Sea Face | lumen 10000000 ±30% | 7500 K ±150 | light check | Sea Face |
| RB003-LTD-0799 | lightning | 04:00 | Tunnels | lumen 10000000 ±30% | 7500 K ±150 | light check | Tunnels |
| RB003-LTD-0800 | lightning | 04:00 | Hills | lumen 10000000 ±30% | 7500 K ±150 | light check | Hills |
| RB003-LTD-0801 | moonlight | 20:00 | Docks | lumen 0 ±30% | 4100 K ±150 | light check | Docks |
| RB003-LTD-0802 | moonlight | 20:00 | Chawl Lanes | lumen 0 ±30% | 4100 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0803 | moonlight | 20:00 | Old City | lumen 0 ±30% | 4100 K ±150 | light check | Old City |
| RB003-LTD-0804 | moonlight | 20:00 | Fort | lumen 0 ±30% | 4100 K ±150 | light check | Fort |
| RB003-LTD-0805 | moonlight | 20:00 | Glass Towers | lumen 0 ±30% | 4100 K ±150 | light check | Glass Towers |
| RB003-LTD-0806 | moonlight | 20:00 | Fish Market | lumen 0 ±30% | 4100 K ±150 | light check | Fish Market |
| RB003-LTD-0807 | moonlight | 20:00 | Rail Yard | lumen 0 ±30% | 4100 K ±150 | light check | Rail Yard |
| RB003-LTD-0808 | moonlight | 20:00 | Sea Face | lumen 0 ±30% | 4100 K ±150 | light check | Sea Face |
| RB003-LTD-0809 | moonlight | 20:00 | Tunnels | lumen 0 ±30% | 4100 K ±150 | light check | Tunnels |
| RB003-LTD-0810 | moonlight | 20:00 | Hills | lumen 0 ±30% | 4100 K ±150 | light check | Hills |
| RB003-LTD-0811 | moonlight | 21:00 | Docks | lumen 0 ±30% | 4100 K ±150 | light check | Docks |
| RB003-LTD-0812 | moonlight | 21:00 | Chawl Lanes | lumen 0 ±30% | 4100 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0813 | moonlight | 21:00 | Old City | lumen 0 ±30% | 4100 K ±150 | light check | Old City |
| RB003-LTD-0814 | moonlight | 21:00 | Fort | lumen 0 ±30% | 4100 K ±150 | light check | Fort |
| RB003-LTD-0815 | moonlight | 21:00 | Glass Towers | lumen 0 ±30% | 4100 K ±150 | light check | Glass Towers |
| RB003-LTD-0816 | moonlight | 21:00 | Fish Market | lumen 0 ±30% | 4100 K ±150 | light check | Fish Market |
| RB003-LTD-0817 | moonlight | 21:00 | Rail Yard | lumen 0 ±30% | 4100 K ±150 | light check | Rail Yard |
| RB003-LTD-0818 | moonlight | 21:00 | Sea Face | lumen 0 ±30% | 4100 K ±150 | light check | Sea Face |
| RB003-LTD-0819 | moonlight | 21:00 | Tunnels | lumen 0 ±30% | 4100 K ±150 | light check | Tunnels |
| RB003-LTD-0820 | moonlight | 21:00 | Hills | lumen 0 ±30% | 4100 K ±150 | light check | Hills |
| RB003-LTD-0821 | moonlight | 22:00 | Docks | lumen 0 ±30% | 4100 K ±150 | light check | Docks |
| RB003-LTD-0822 | moonlight | 22:00 | Chawl Lanes | lumen 0 ±30% | 4100 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0823 | moonlight | 22:00 | Old City | lumen 0 ±30% | 4100 K ±150 | light check | Old City |
| RB003-LTD-0824 | moonlight | 22:00 | Fort | lumen 0 ±30% | 4100 K ±150 | light check | Fort |
| RB003-LTD-0825 | moonlight | 22:00 | Glass Towers | lumen 0 ±30% | 4100 K ±150 | light check | Glass Towers |
| RB003-LTD-0826 | moonlight | 22:00 | Fish Market | lumen 0 ±30% | 4100 K ±150 | light check | Fish Market |
| RB003-LTD-0827 | moonlight | 22:00 | Rail Yard | lumen 0 ±30% | 4100 K ±150 | light check | Rail Yard |
| RB003-LTD-0828 | moonlight | 22:00 | Sea Face | lumen 0 ±30% | 4100 K ±150 | light check | Sea Face |
| RB003-LTD-0829 | moonlight | 22:00 | Tunnels | lumen 0 ±30% | 4100 K ±150 | light check | Tunnels |
| RB003-LTD-0830 | moonlight | 22:00 | Hills | lumen 0 ±30% | 4100 K ±150 | light check | Hills |
| RB003-LTD-0831 | moonlight | 23:00 | Docks | lumen 0 ±30% | 4100 K ±150 | light check | Docks |
| RB003-LTD-0832 | moonlight | 23:00 | Chawl Lanes | lumen 0 ±30% | 4100 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0833 | moonlight | 23:00 | Old City | lumen 0 ±30% | 4100 K ±150 | light check | Old City |
| RB003-LTD-0834 | moonlight | 23:00 | Fort | lumen 0 ±30% | 4100 K ±150 | light check | Fort |
| RB003-LTD-0835 | moonlight | 23:00 | Glass Towers | lumen 0 ±30% | 4100 K ±150 | light check | Glass Towers |
| RB003-LTD-0836 | moonlight | 23:00 | Fish Market | lumen 0 ±30% | 4100 K ±150 | light check | Fish Market |
| RB003-LTD-0837 | moonlight | 23:00 | Rail Yard | lumen 0 ±30% | 4100 K ±150 | light check | Rail Yard |
| RB003-LTD-0838 | moonlight | 23:00 | Sea Face | lumen 0 ±30% | 4100 K ±150 | light check | Sea Face |
| RB003-LTD-0839 | moonlight | 23:00 | Tunnels | lumen 0 ±30% | 4100 K ±150 | light check | Tunnels |
| RB003-LTD-0840 | moonlight | 23:00 | Hills | lumen 0 ±30% | 4100 K ±150 | light check | Hills |
| RB003-LTD-0841 | moonlight | 00:00 | Docks | lumen 0 ±30% | 4100 K ±150 | light check | Docks |
| RB003-LTD-0842 | moonlight | 00:00 | Chawl Lanes | lumen 0 ±30% | 4100 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0843 | moonlight | 00:00 | Old City | lumen 0 ±30% | 4100 K ±150 | light check | Old City |
| RB003-LTD-0844 | moonlight | 00:00 | Fort | lumen 0 ±30% | 4100 K ±150 | light check | Fort |
| RB003-LTD-0845 | moonlight | 00:00 | Glass Towers | lumen 0 ±30% | 4100 K ±150 | light check | Glass Towers |
| RB003-LTD-0846 | moonlight | 00:00 | Fish Market | lumen 0 ±30% | 4100 K ±150 | light check | Fish Market |
| RB003-LTD-0847 | moonlight | 00:00 | Rail Yard | lumen 0 ±30% | 4100 K ±150 | light check | Rail Yard |
| RB003-LTD-0848 | moonlight | 00:00 | Sea Face | lumen 0 ±30% | 4100 K ±150 | light check | Sea Face |
| RB003-LTD-0849 | moonlight | 00:00 | Tunnels | lumen 0 ±30% | 4100 K ±150 | light check | Tunnels |
| RB003-LTD-0850 | moonlight | 00:00 | Hills | lumen 0 ±30% | 4100 K ±150 | light check | Hills |
| RB003-LTD-0851 | moonlight | 01:00 | Docks | lumen 0 ±30% | 4100 K ±150 | light check | Docks |
| RB003-LTD-0852 | moonlight | 01:00 | Chawl Lanes | lumen 0 ±30% | 4100 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0853 | moonlight | 01:00 | Old City | lumen 0 ±30% | 4100 K ±150 | light check | Old City |
| RB003-LTD-0854 | moonlight | 01:00 | Fort | lumen 0 ±30% | 4100 K ±150 | light check | Fort |
| RB003-LTD-0855 | moonlight | 01:00 | Glass Towers | lumen 0 ±30% | 4100 K ±150 | light check | Glass Towers |
| RB003-LTD-0856 | moonlight | 01:00 | Fish Market | lumen 0 ±30% | 4100 K ±150 | light check | Fish Market |
| RB003-LTD-0857 | moonlight | 01:00 | Rail Yard | lumen 0 ±30% | 4100 K ±150 | light check | Rail Yard |
| RB003-LTD-0858 | moonlight | 01:00 | Sea Face | lumen 0 ±30% | 4100 K ±150 | light check | Sea Face |
| RB003-LTD-0859 | moonlight | 01:00 | Tunnels | lumen 0 ±30% | 4100 K ±150 | light check | Tunnels |
| RB003-LTD-0860 | moonlight | 01:00 | Hills | lumen 0 ±30% | 4100 K ±150 | light check | Hills |
| RB003-LTD-0861 | moonlight | 02:00 | Docks | lumen 0 ±30% | 4100 K ±150 | light check | Docks |
| RB003-LTD-0862 | moonlight | 02:00 | Chawl Lanes | lumen 0 ±30% | 4100 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0863 | moonlight | 02:00 | Old City | lumen 0 ±30% | 4100 K ±150 | light check | Old City |
| RB003-LTD-0864 | moonlight | 02:00 | Fort | lumen 0 ±30% | 4100 K ±150 | light check | Fort |
| RB003-LTD-0865 | moonlight | 02:00 | Glass Towers | lumen 0 ±30% | 4100 K ±150 | light check | Glass Towers |
| RB003-LTD-0866 | moonlight | 02:00 | Fish Market | lumen 0 ±30% | 4100 K ±150 | light check | Fish Market |
| RB003-LTD-0867 | moonlight | 02:00 | Rail Yard | lumen 0 ±30% | 4100 K ±150 | light check | Rail Yard |
| RB003-LTD-0868 | moonlight | 02:00 | Sea Face | lumen 0 ±30% | 4100 K ±150 | light check | Sea Face |
| RB003-LTD-0869 | moonlight | 02:00 | Tunnels | lumen 0 ±30% | 4100 K ±150 | light check | Tunnels |
| RB003-LTD-0870 | moonlight | 02:00 | Hills | lumen 0 ±30% | 4100 K ±150 | light check | Hills |
| RB003-LTD-0871 | moonlight | 03:00 | Docks | lumen 0 ±30% | 4100 K ±150 | light check | Docks |
| RB003-LTD-0872 | moonlight | 03:00 | Chawl Lanes | lumen 0 ±30% | 4100 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0873 | moonlight | 03:00 | Old City | lumen 0 ±30% | 4100 K ±150 | light check | Old City |
| RB003-LTD-0874 | moonlight | 03:00 | Fort | lumen 0 ±30% | 4100 K ±150 | light check | Fort |
| RB003-LTD-0875 | moonlight | 03:00 | Glass Towers | lumen 0 ±30% | 4100 K ±150 | light check | Glass Towers |
| RB003-LTD-0876 | moonlight | 03:00 | Fish Market | lumen 0 ±30% | 4100 K ±150 | light check | Fish Market |
| RB003-LTD-0877 | moonlight | 03:00 | Rail Yard | lumen 0 ±30% | 4100 K ±150 | light check | Rail Yard |
| RB003-LTD-0878 | moonlight | 03:00 | Sea Face | lumen 0 ±30% | 4100 K ±150 | light check | Sea Face |
| RB003-LTD-0879 | moonlight | 03:00 | Tunnels | lumen 0 ±30% | 4100 K ±150 | light check | Tunnels |
| RB003-LTD-0880 | moonlight | 03:00 | Hills | lumen 0 ±30% | 4100 K ±150 | light check | Hills |
| RB003-LTD-0881 | moonlight | 03:17 | Docks | lumen 0 ±30% | 4100 K ±150 | light check | Docks |
| RB003-LTD-0882 | moonlight | 03:17 | Chawl Lanes | lumen 0 ±30% | 4100 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0883 | moonlight | 03:17 | Old City | lumen 0 ±30% | 4100 K ±150 | light check | Old City |
| RB003-LTD-0884 | moonlight | 03:17 | Fort | lumen 0 ±30% | 4100 K ±150 | light check | Fort |
| RB003-LTD-0885 | moonlight | 03:17 | Glass Towers | lumen 0 ±30% | 4100 K ±150 | light check | Glass Towers |
| RB003-LTD-0886 | moonlight | 03:17 | Fish Market | lumen 0 ±30% | 4100 K ±150 | light check | Fish Market |
| RB003-LTD-0887 | moonlight | 03:17 | Rail Yard | lumen 0 ±30% | 4100 K ±150 | light check | Rail Yard |
| RB003-LTD-0888 | moonlight | 03:17 | Sea Face | lumen 0 ±30% | 4100 K ±150 | light check | Sea Face |
| RB003-LTD-0889 | moonlight | 03:17 | Tunnels | lumen 0 ±30% | 4100 K ±150 | light check | Tunnels |
| RB003-LTD-0890 | moonlight | 03:17 | Hills | lumen 0 ±30% | 4100 K ±150 | light check | Hills |
| RB003-LTD-0891 | moonlight | 04:00 | Docks | lumen 0 ±30% | 4100 K ±150 | light check | Docks |
| RB003-LTD-0892 | moonlight | 04:00 | Chawl Lanes | lumen 0 ±30% | 4100 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0893 | moonlight | 04:00 | Old City | lumen 0 ±30% | 4100 K ±150 | light check | Old City |
| RB003-LTD-0894 | moonlight | 04:00 | Fort | lumen 0 ±30% | 4100 K ±150 | light check | Fort |
| RB003-LTD-0895 | moonlight | 04:00 | Glass Towers | lumen 0 ±30% | 4100 K ±150 | light check | Glass Towers |
| RB003-LTD-0896 | moonlight | 04:00 | Fish Market | lumen 0 ±30% | 4100 K ±150 | light check | Fish Market |
| RB003-LTD-0897 | moonlight | 04:00 | Rail Yard | lumen 0 ±30% | 4100 K ±150 | light check | Rail Yard |
| RB003-LTD-0898 | moonlight | 04:00 | Sea Face | lumen 0 ±30% | 4100 K ±150 | light check | Sea Face |
| RB003-LTD-0899 | moonlight | 04:00 | Tunnels | lumen 0 ±30% | 4100 K ±150 | light check | Tunnels |
| RB003-LTD-0900 | moonlight | 04:00 | Hills | lumen 0 ±30% | 4100 K ±150 | light check | Hills |
| RB003-LTD-0901 | emissive window | 20:00 | Docks | lumen 300 ±30% | 3000 K ±150 | light check | Docks |
| RB003-LTD-0902 | emissive window | 20:00 | Chawl Lanes | lumen 300 ±30% | 3000 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0903 | emissive window | 20:00 | Old City | lumen 300 ±30% | 3000 K ±150 | light check | Old City |
| RB003-LTD-0904 | emissive window | 20:00 | Fort | lumen 300 ±30% | 3000 K ±150 | light check | Fort |
| RB003-LTD-0905 | emissive window | 20:00 | Glass Towers | lumen 300 ±30% | 3000 K ±150 | light check | Glass Towers |
| RB003-LTD-0906 | emissive window | 20:00 | Fish Market | lumen 300 ±30% | 3000 K ±150 | light check | Fish Market |
| RB003-LTD-0907 | emissive window | 20:00 | Rail Yard | lumen 300 ±30% | 3000 K ±150 | light check | Rail Yard |
| RB003-LTD-0908 | emissive window | 20:00 | Sea Face | lumen 300 ±30% | 3000 K ±150 | light check | Sea Face |
| RB003-LTD-0909 | emissive window | 20:00 | Tunnels | lumen 300 ±30% | 3000 K ±150 | light check | Tunnels |
| RB003-LTD-0910 | emissive window | 20:00 | Hills | lumen 300 ±30% | 3000 K ±150 | light check | Hills |
| RB003-LTD-0911 | emissive window | 21:00 | Docks | lumen 300 ±30% | 3000 K ±150 | light check | Docks |
| RB003-LTD-0912 | emissive window | 21:00 | Chawl Lanes | lumen 300 ±30% | 3000 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0913 | emissive window | 21:00 | Old City | lumen 300 ±30% | 3000 K ±150 | light check | Old City |
| RB003-LTD-0914 | emissive window | 21:00 | Fort | lumen 300 ±30% | 3000 K ±150 | light check | Fort |
| RB003-LTD-0915 | emissive window | 21:00 | Glass Towers | lumen 300 ±30% | 3000 K ±150 | light check | Glass Towers |
| RB003-LTD-0916 | emissive window | 21:00 | Fish Market | lumen 300 ±30% | 3000 K ±150 | light check | Fish Market |
| RB003-LTD-0917 | emissive window | 21:00 | Rail Yard | lumen 300 ±30% | 3000 K ±150 | light check | Rail Yard |
| RB003-LTD-0918 | emissive window | 21:00 | Sea Face | lumen 300 ±30% | 3000 K ±150 | light check | Sea Face |
| RB003-LTD-0919 | emissive window | 21:00 | Tunnels | lumen 300 ±30% | 3000 K ±150 | light check | Tunnels |
| RB003-LTD-0920 | emissive window | 21:00 | Hills | lumen 300 ±30% | 3000 K ±150 | light check | Hills |
| RB003-LTD-0921 | emissive window | 22:00 | Docks | lumen 300 ±30% | 3000 K ±150 | light check | Docks |
| RB003-LTD-0922 | emissive window | 22:00 | Chawl Lanes | lumen 300 ±30% | 3000 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0923 | emissive window | 22:00 | Old City | lumen 300 ±30% | 3000 K ±150 | light check | Old City |
| RB003-LTD-0924 | emissive window | 22:00 | Fort | lumen 300 ±30% | 3000 K ±150 | light check | Fort |
| RB003-LTD-0925 | emissive window | 22:00 | Glass Towers | lumen 300 ±30% | 3000 K ±150 | light check | Glass Towers |
| RB003-LTD-0926 | emissive window | 22:00 | Fish Market | lumen 300 ±30% | 3000 K ±150 | light check | Fish Market |
| RB003-LTD-0927 | emissive window | 22:00 | Rail Yard | lumen 300 ±30% | 3000 K ±150 | light check | Rail Yard |
| RB003-LTD-0928 | emissive window | 22:00 | Sea Face | lumen 300 ±30% | 3000 K ±150 | light check | Sea Face |
| RB003-LTD-0929 | emissive window | 22:00 | Tunnels | lumen 300 ±30% | 3000 K ±150 | light check | Tunnels |
| RB003-LTD-0930 | emissive window | 22:00 | Hills | lumen 300 ±30% | 3000 K ±150 | light check | Hills |
| RB003-LTD-0931 | emissive window | 23:00 | Docks | lumen 300 ±30% | 3000 K ±150 | light check | Docks |
| RB003-LTD-0932 | emissive window | 23:00 | Chawl Lanes | lumen 300 ±30% | 3000 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0933 | emissive window | 23:00 | Old City | lumen 300 ±30% | 3000 K ±150 | light check | Old City |
| RB003-LTD-0934 | emissive window | 23:00 | Fort | lumen 300 ±30% | 3000 K ±150 | light check | Fort |
| RB003-LTD-0935 | emissive window | 23:00 | Glass Towers | lumen 300 ±30% | 3000 K ±150 | light check | Glass Towers |
| RB003-LTD-0936 | emissive window | 23:00 | Fish Market | lumen 300 ±30% | 3000 K ±150 | light check | Fish Market |
| RB003-LTD-0937 | emissive window | 23:00 | Rail Yard | lumen 300 ±30% | 3000 K ±150 | light check | Rail Yard |
| RB003-LTD-0938 | emissive window | 23:00 | Sea Face | lumen 300 ±30% | 3000 K ±150 | light check | Sea Face |
| RB003-LTD-0939 | emissive window | 23:00 | Tunnels | lumen 300 ±30% | 3000 K ±150 | light check | Tunnels |
| RB003-LTD-0940 | emissive window | 23:00 | Hills | lumen 300 ±30% | 3000 K ±150 | light check | Hills |
| RB003-LTD-0941 | emissive window | 00:00 | Docks | lumen 300 ±30% | 3000 K ±150 | light check | Docks |
| RB003-LTD-0942 | emissive window | 00:00 | Chawl Lanes | lumen 300 ±30% | 3000 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0943 | emissive window | 00:00 | Old City | lumen 300 ±30% | 3000 K ±150 | light check | Old City |
| RB003-LTD-0944 | emissive window | 00:00 | Fort | lumen 300 ±30% | 3000 K ±150 | light check | Fort |
| RB003-LTD-0945 | emissive window | 00:00 | Glass Towers | lumen 300 ±30% | 3000 K ±150 | light check | Glass Towers |
| RB003-LTD-0946 | emissive window | 00:00 | Fish Market | lumen 300 ±30% | 3000 K ±150 | light check | Fish Market |
| RB003-LTD-0947 | emissive window | 00:00 | Rail Yard | lumen 300 ±30% | 3000 K ±150 | light check | Rail Yard |
| RB003-LTD-0948 | emissive window | 00:00 | Sea Face | lumen 300 ±30% | 3000 K ±150 | light check | Sea Face |
| RB003-LTD-0949 | emissive window | 00:00 | Tunnels | lumen 300 ±30% | 3000 K ±150 | light check | Tunnels |
| RB003-LTD-0950 | emissive window | 00:00 | Hills | lumen 300 ±30% | 3000 K ±150 | light check | Hills |
| RB003-LTD-0951 | emissive window | 01:00 | Docks | lumen 300 ±30% | 3000 K ±150 | light check | Docks |
| RB003-LTD-0952 | emissive window | 01:00 | Chawl Lanes | lumen 300 ±30% | 3000 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0953 | emissive window | 01:00 | Old City | lumen 300 ±30% | 3000 K ±150 | light check | Old City |
| RB003-LTD-0954 | emissive window | 01:00 | Fort | lumen 300 ±30% | 3000 K ±150 | light check | Fort |
| RB003-LTD-0955 | emissive window | 01:00 | Glass Towers | lumen 300 ±30% | 3000 K ±150 | light check | Glass Towers |
| RB003-LTD-0956 | emissive window | 01:00 | Fish Market | lumen 300 ±30% | 3000 K ±150 | light check | Fish Market |
| RB003-LTD-0957 | emissive window | 01:00 | Rail Yard | lumen 300 ±30% | 3000 K ±150 | light check | Rail Yard |
| RB003-LTD-0958 | emissive window | 01:00 | Sea Face | lumen 300 ±30% | 3000 K ±150 | light check | Sea Face |
| RB003-LTD-0959 | emissive window | 01:00 | Tunnels | lumen 300 ±30% | 3000 K ±150 | light check | Tunnels |
| RB003-LTD-0960 | emissive window | 01:00 | Hills | lumen 300 ±30% | 3000 K ±150 | light check | Hills |
| RB003-LTD-0961 | emissive window | 02:00 | Docks | lumen 300 ±30% | 3000 K ±150 | light check | Docks |
| RB003-LTD-0962 | emissive window | 02:00 | Chawl Lanes | lumen 300 ±30% | 3000 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0963 | emissive window | 02:00 | Old City | lumen 300 ±30% | 3000 K ±150 | light check | Old City |
| RB003-LTD-0964 | emissive window | 02:00 | Fort | lumen 300 ±30% | 3000 K ±150 | light check | Fort |
| RB003-LTD-0965 | emissive window | 02:00 | Glass Towers | lumen 300 ±30% | 3000 K ±150 | light check | Glass Towers |
| RB003-LTD-0966 | emissive window | 02:00 | Fish Market | lumen 300 ±30% | 3000 K ±150 | light check | Fish Market |
| RB003-LTD-0967 | emissive window | 02:00 | Rail Yard | lumen 300 ±30% | 3000 K ±150 | light check | Rail Yard |
| RB003-LTD-0968 | emissive window | 02:00 | Sea Face | lumen 300 ±30% | 3000 K ±150 | light check | Sea Face |
| RB003-LTD-0969 | emissive window | 02:00 | Tunnels | lumen 300 ±30% | 3000 K ±150 | light check | Tunnels |
| RB003-LTD-0970 | emissive window | 02:00 | Hills | lumen 300 ±30% | 3000 K ±150 | light check | Hills |
| RB003-LTD-0971 | emissive window | 03:00 | Docks | lumen 300 ±30% | 3000 K ±150 | light check | Docks |
| RB003-LTD-0972 | emissive window | 03:00 | Chawl Lanes | lumen 300 ±30% | 3000 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0973 | emissive window | 03:00 | Old City | lumen 300 ±30% | 3000 K ±150 | light check | Old City |
| RB003-LTD-0974 | emissive window | 03:00 | Fort | lumen 300 ±30% | 3000 K ±150 | light check | Fort |
| RB003-LTD-0975 | emissive window | 03:00 | Glass Towers | lumen 300 ±30% | 3000 K ±150 | light check | Glass Towers |
| RB003-LTD-0976 | emissive window | 03:00 | Fish Market | lumen 300 ±30% | 3000 K ±150 | light check | Fish Market |
| RB003-LTD-0977 | emissive window | 03:00 | Rail Yard | lumen 300 ±30% | 3000 K ±150 | light check | Rail Yard |
| RB003-LTD-0978 | emissive window | 03:00 | Sea Face | lumen 300 ±30% | 3000 K ±150 | light check | Sea Face |
| RB003-LTD-0979 | emissive window | 03:00 | Tunnels | lumen 300 ±30% | 3000 K ±150 | light check | Tunnels |
| RB003-LTD-0980 | emissive window | 03:00 | Hills | lumen 300 ±30% | 3000 K ±150 | light check | Hills |
| RB003-LTD-0981 | emissive window | 03:17 | Docks | lumen 300 ±30% | 3000 K ±150 | light check | Docks |
| RB003-LTD-0982 | emissive window | 03:17 | Chawl Lanes | lumen 300 ±30% | 3000 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0983 | emissive window | 03:17 | Old City | lumen 300 ±30% | 3000 K ±150 | light check | Old City |
| RB003-LTD-0984 | emissive window | 03:17 | Fort | lumen 300 ±30% | 3000 K ±150 | light check | Fort |
| RB003-LTD-0985 | emissive window | 03:17 | Glass Towers | lumen 300 ±30% | 3000 K ±150 | light check | Glass Towers |
| RB003-LTD-0986 | emissive window | 03:17 | Fish Market | lumen 300 ±30% | 3000 K ±150 | light check | Fish Market |
| RB003-LTD-0987 | emissive window | 03:17 | Rail Yard | lumen 300 ±30% | 3000 K ±150 | light check | Rail Yard |
| RB003-LTD-0988 | emissive window | 03:17 | Sea Face | lumen 300 ±30% | 3000 K ±150 | light check | Sea Face |
| RB003-LTD-0989 | emissive window | 03:17 | Tunnels | lumen 300 ±30% | 3000 K ±150 | light check | Tunnels |
| RB003-LTD-0990 | emissive window | 03:17 | Hills | lumen 300 ±30% | 3000 K ±150 | light check | Hills |
| RB003-LTD-0991 | emissive window | 04:00 | Docks | lumen 300 ±30% | 3000 K ±150 | light check | Docks |
| RB003-LTD-0992 | emissive window | 04:00 | Chawl Lanes | lumen 300 ±30% | 3000 K ±150 | light check | Chawl Lanes |
| RB003-LTD-0993 | emissive window | 04:00 | Old City | lumen 300 ±30% | 3000 K ±150 | light check | Old City |
| RB003-LTD-0994 | emissive window | 04:00 | Fort | lumen 300 ±30% | 3000 K ±150 | light check | Fort |
| RB003-LTD-0995 | emissive window | 04:00 | Glass Towers | lumen 300 ±30% | 3000 K ±150 | light check | Glass Towers |
| RB003-LTD-0996 | emissive window | 04:00 | Fish Market | lumen 300 ±30% | 3000 K ±150 | light check | Fish Market |
| RB003-LTD-0997 | emissive window | 04:00 | Rail Yard | lumen 300 ±30% | 3000 K ±150 | light check | Rail Yard |
| RB003-LTD-0998 | emissive window | 04:00 | Sea Face | lumen 300 ±30% | 3000 K ±150 | light check | Sea Face |
| RB003-LTD-0999 | emissive window | 04:00 | Tunnels | lumen 300 ±30% | 3000 K ±150 | light check | Tunnels |
| RB003-LTD-1000 | emissive window | 04:00 | Hills | lumen 300 ±30% | 3000 K ±150 | light check | Hills |

## A9. Weapon × surface × tier

Every fictional weapon against every surface on every tier.

| Test ID | Weapon | Surface | Tier | Test | Readability | Sound | Accept |
|---|---|---|---|---|---|---|---|
| RB003-WST-0001 | Kestrel 9 | fresh asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0002 | Kestrel 9 | fresh asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0003 | Kestrel 9 | fresh asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0004 | Kestrel 9 | fresh asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0005 | Kestrel 9 | worn asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0006 | Kestrel 9 | worn asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0007 | Kestrel 9 | worn asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0008 | Kestrel 9 | worn asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0009 | Kestrel 9 | concrete | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0010 | Kestrel 9 | concrete | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0011 | Kestrel 9 | concrete | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0012 | Kestrel 9 | concrete | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0013 | Kestrel 9 | red brick | low | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0014 | Kestrel 9 | red brick | medium | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0015 | Kestrel 9 | red brick | high | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0016 | Kestrel 9 | red brick | ultra | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0017 | Kestrel 9 | lime plaster | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0018 | Kestrel 9 | lime plaster | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0019 | Kestrel 9 | lime plaster | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0020 | Kestrel 9 | lime plaster | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0021 | Kestrel 9 | corrugated tin | low | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0022 | Kestrel 9 | corrugated tin | medium | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0023 | Kestrel 9 | corrugated tin | high | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0024 | Kestrel 9 | corrugated tin | ultra | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0025 | Kestrel 9 | rusted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0026 | Kestrel 9 | rusted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0027 | Kestrel 9 | rusted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0028 | Kestrel 9 | rusted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0029 | Kestrel 9 | painted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0030 | Kestrel 9 | painted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0031 | Kestrel 9 | painted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0032 | Kestrel 9 | painted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0033 | Kestrel 9 | glass | low | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0034 | Kestrel 9 | glass | medium | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0035 | Kestrel 9 | glass | high | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0036 | Kestrel 9 | glass | ultra | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0037 | Kestrel 9 | old wood | low | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0038 | Kestrel 9 | old wood | medium | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0039 | Kestrel 9 | old wood | high | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0040 | Kestrel 9 | old wood | ultra | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0041 | Kestrel 9 | mud | low | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0042 | Kestrel 9 | mud | medium | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0043 | Kestrel 9 | mud | high | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0044 | Kestrel 9 | mud | ultra | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0045 | Kestrel 9 | sand | low | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0046 | Kestrel 9 | sand | medium | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0047 | Kestrel 9 | sand | high | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0048 | Kestrel 9 | sand | ultra | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0049 | Kestrel 9 | ceramic tile | low | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0050 | Kestrel 9 | ceramic tile | medium | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0051 | Kestrel 9 | ceramic tile | high | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0052 | Kestrel 9 | ceramic tile | ultra | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0053 | Kestrel 9 | cloth awning | low | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0054 | Kestrel 9 | cloth awning | medium | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0055 | Kestrel 9 | cloth awning | high | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0056 | Kestrel 9 | cloth awning | ultra | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0057 | Kestrel 9 | plastic tarp | low | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0058 | Kestrel 9 | plastic tarp | medium | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0059 | Kestrel 9 | plastic tarp | high | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0060 | Kestrel 9 | plastic tarp | ultra | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0061 | Kestrel 9 | water surface | low | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0062 | Kestrel 9 | water surface | medium | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0063 | Kestrel 9 | water surface | high | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0064 | Kestrel 9 | water surface | ultra | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0065 | Bastion .45 | fresh asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0066 | Bastion .45 | fresh asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0067 | Bastion .45 | fresh asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0068 | Bastion .45 | fresh asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0069 | Bastion .45 | worn asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0070 | Bastion .45 | worn asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0071 | Bastion .45 | worn asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0072 | Bastion .45 | worn asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0073 | Bastion .45 | concrete | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0074 | Bastion .45 | concrete | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0075 | Bastion .45 | concrete | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0076 | Bastion .45 | concrete | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0077 | Bastion .45 | red brick | low | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0078 | Bastion .45 | red brick | medium | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0079 | Bastion .45 | red brick | high | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0080 | Bastion .45 | red brick | ultra | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0081 | Bastion .45 | lime plaster | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0082 | Bastion .45 | lime plaster | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0083 | Bastion .45 | lime plaster | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0084 | Bastion .45 | lime plaster | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0085 | Bastion .45 | corrugated tin | low | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0086 | Bastion .45 | corrugated tin | medium | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0087 | Bastion .45 | corrugated tin | high | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0088 | Bastion .45 | corrugated tin | ultra | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0089 | Bastion .45 | rusted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0090 | Bastion .45 | rusted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0091 | Bastion .45 | rusted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0092 | Bastion .45 | rusted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0093 | Bastion .45 | painted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0094 | Bastion .45 | painted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0095 | Bastion .45 | painted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0096 | Bastion .45 | painted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0097 | Bastion .45 | glass | low | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0098 | Bastion .45 | glass | medium | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0099 | Bastion .45 | glass | high | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0100 | Bastion .45 | glass | ultra | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0101 | Bastion .45 | old wood | low | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0102 | Bastion .45 | old wood | medium | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0103 | Bastion .45 | old wood | high | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0104 | Bastion .45 | old wood | ultra | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0105 | Bastion .45 | mud | low | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0106 | Bastion .45 | mud | medium | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0107 | Bastion .45 | mud | high | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0108 | Bastion .45 | mud | ultra | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0109 | Bastion .45 | sand | low | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0110 | Bastion .45 | sand | medium | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0111 | Bastion .45 | sand | high | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0112 | Bastion .45 | sand | ultra | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0113 | Bastion .45 | ceramic tile | low | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0114 | Bastion .45 | ceramic tile | medium | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0115 | Bastion .45 | ceramic tile | high | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0116 | Bastion .45 | ceramic tile | ultra | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0117 | Bastion .45 | cloth awning | low | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0118 | Bastion .45 | cloth awning | medium | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0119 | Bastion .45 | cloth awning | high | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0120 | Bastion .45 | cloth awning | ultra | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0121 | Bastion .45 | plastic tarp | low | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0122 | Bastion .45 | plastic tarp | medium | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0123 | Bastion .45 | plastic tarp | high | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0124 | Bastion .45 | plastic tarp | ultra | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0125 | Bastion .45 | water surface | low | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0126 | Bastion .45 | water surface | medium | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0127 | Bastion .45 | water surface | high | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0128 | Bastion .45 | water surface | ultra | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0129 | Viper SMG | fresh asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0130 | Viper SMG | fresh asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0131 | Viper SMG | fresh asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0132 | Viper SMG | fresh asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0133 | Viper SMG | worn asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0134 | Viper SMG | worn asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0135 | Viper SMG | worn asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0136 | Viper SMG | worn asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0137 | Viper SMG | concrete | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0138 | Viper SMG | concrete | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0139 | Viper SMG | concrete | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0140 | Viper SMG | concrete | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0141 | Viper SMG | red brick | low | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0142 | Viper SMG | red brick | medium | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0143 | Viper SMG | red brick | high | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0144 | Viper SMG | red brick | ultra | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0145 | Viper SMG | lime plaster | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0146 | Viper SMG | lime plaster | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0147 | Viper SMG | lime plaster | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0148 | Viper SMG | lime plaster | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0149 | Viper SMG | corrugated tin | low | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0150 | Viper SMG | corrugated tin | medium | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0151 | Viper SMG | corrugated tin | high | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0152 | Viper SMG | corrugated tin | ultra | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0153 | Viper SMG | rusted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0154 | Viper SMG | rusted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0155 | Viper SMG | rusted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0156 | Viper SMG | rusted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0157 | Viper SMG | painted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0158 | Viper SMG | painted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0159 | Viper SMG | painted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0160 | Viper SMG | painted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0161 | Viper SMG | glass | low | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0162 | Viper SMG | glass | medium | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0163 | Viper SMG | glass | high | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0164 | Viper SMG | glass | ultra | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0165 | Viper SMG | old wood | low | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0166 | Viper SMG | old wood | medium | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0167 | Viper SMG | old wood | high | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0168 | Viper SMG | old wood | ultra | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0169 | Viper SMG | mud | low | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0170 | Viper SMG | mud | medium | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0171 | Viper SMG | mud | high | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0172 | Viper SMG | mud | ultra | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0173 | Viper SMG | sand | low | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0174 | Viper SMG | sand | medium | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0175 | Viper SMG | sand | high | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0176 | Viper SMG | sand | ultra | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0177 | Viper SMG | ceramic tile | low | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0178 | Viper SMG | ceramic tile | medium | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0179 | Viper SMG | ceramic tile | high | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0180 | Viper SMG | ceramic tile | ultra | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0181 | Viper SMG | cloth awning | low | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0182 | Viper SMG | cloth awning | medium | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0183 | Viper SMG | cloth awning | high | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0184 | Viper SMG | cloth awning | ultra | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0185 | Viper SMG | plastic tarp | low | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0186 | Viper SMG | plastic tarp | medium | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0187 | Viper SMG | plastic tarp | high | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0188 | Viper SMG | plastic tarp | ultra | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0189 | Viper SMG | water surface | low | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0190 | Viper SMG | water surface | medium | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0191 | Viper SMG | water surface | high | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0192 | Viper SMG | water surface | ultra | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0193 | Monsoon SMG | fresh asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0194 | Monsoon SMG | fresh asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0195 | Monsoon SMG | fresh asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0196 | Monsoon SMG | fresh asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0197 | Monsoon SMG | worn asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0198 | Monsoon SMG | worn asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0199 | Monsoon SMG | worn asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0200 | Monsoon SMG | worn asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0201 | Monsoon SMG | concrete | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0202 | Monsoon SMG | concrete | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0203 | Monsoon SMG | concrete | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0204 | Monsoon SMG | concrete | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0205 | Monsoon SMG | red brick | low | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0206 | Monsoon SMG | red brick | medium | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0207 | Monsoon SMG | red brick | high | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0208 | Monsoon SMG | red brick | ultra | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0209 | Monsoon SMG | lime plaster | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0210 | Monsoon SMG | lime plaster | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0211 | Monsoon SMG | lime plaster | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0212 | Monsoon SMG | lime plaster | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0213 | Monsoon SMG | corrugated tin | low | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0214 | Monsoon SMG | corrugated tin | medium | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0215 | Monsoon SMG | corrugated tin | high | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0216 | Monsoon SMG | corrugated tin | ultra | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0217 | Monsoon SMG | rusted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0218 | Monsoon SMG | rusted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0219 | Monsoon SMG | rusted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0220 | Monsoon SMG | rusted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0221 | Monsoon SMG | painted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0222 | Monsoon SMG | painted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0223 | Monsoon SMG | painted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0224 | Monsoon SMG | painted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0225 | Monsoon SMG | glass | low | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0226 | Monsoon SMG | glass | medium | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0227 | Monsoon SMG | glass | high | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0228 | Monsoon SMG | glass | ultra | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0229 | Monsoon SMG | old wood | low | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0230 | Monsoon SMG | old wood | medium | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0231 | Monsoon SMG | old wood | high | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0232 | Monsoon SMG | old wood | ultra | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0233 | Monsoon SMG | mud | low | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0234 | Monsoon SMG | mud | medium | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0235 | Monsoon SMG | mud | high | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0236 | Monsoon SMG | mud | ultra | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0237 | Monsoon SMG | sand | low | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0238 | Monsoon SMG | sand | medium | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0239 | Monsoon SMG | sand | high | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0240 | Monsoon SMG | sand | ultra | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0241 | Monsoon SMG | ceramic tile | low | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0242 | Monsoon SMG | ceramic tile | medium | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0243 | Monsoon SMG | ceramic tile | high | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0244 | Monsoon SMG | ceramic tile | ultra | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0245 | Monsoon SMG | cloth awning | low | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0246 | Monsoon SMG | cloth awning | medium | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0247 | Monsoon SMG | cloth awning | high | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0248 | Monsoon SMG | cloth awning | ultra | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0249 | Monsoon SMG | plastic tarp | low | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0250 | Monsoon SMG | plastic tarp | medium | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0251 | Monsoon SMG | plastic tarp | high | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0252 | Monsoon SMG | plastic tarp | ultra | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0253 | Monsoon SMG | water surface | low | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0254 | Monsoon SMG | water surface | medium | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0255 | Monsoon SMG | water surface | high | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0256 | Monsoon SMG | water surface | ultra | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0257 | Raptor AR | fresh asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0258 | Raptor AR | fresh asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0259 | Raptor AR | fresh asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0260 | Raptor AR | fresh asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0261 | Raptor AR | worn asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0262 | Raptor AR | worn asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0263 | Raptor AR | worn asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0264 | Raptor AR | worn asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0265 | Raptor AR | concrete | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0266 | Raptor AR | concrete | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0267 | Raptor AR | concrete | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0268 | Raptor AR | concrete | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0269 | Raptor AR | red brick | low | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0270 | Raptor AR | red brick | medium | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0271 | Raptor AR | red brick | high | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0272 | Raptor AR | red brick | ultra | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0273 | Raptor AR | lime plaster | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0274 | Raptor AR | lime plaster | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0275 | Raptor AR | lime plaster | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0276 | Raptor AR | lime plaster | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0277 | Raptor AR | corrugated tin | low | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0278 | Raptor AR | corrugated tin | medium | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0279 | Raptor AR | corrugated tin | high | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0280 | Raptor AR | corrugated tin | ultra | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0281 | Raptor AR | rusted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0282 | Raptor AR | rusted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0283 | Raptor AR | rusted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0284 | Raptor AR | rusted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0285 | Raptor AR | painted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0286 | Raptor AR | painted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0287 | Raptor AR | painted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0288 | Raptor AR | painted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0289 | Raptor AR | glass | low | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0290 | Raptor AR | glass | medium | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0291 | Raptor AR | glass | high | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0292 | Raptor AR | glass | ultra | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0293 | Raptor AR | old wood | low | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0294 | Raptor AR | old wood | medium | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0295 | Raptor AR | old wood | high | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0296 | Raptor AR | old wood | ultra | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0297 | Raptor AR | mud | low | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0298 | Raptor AR | mud | medium | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0299 | Raptor AR | mud | high | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0300 | Raptor AR | mud | ultra | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0301 | Raptor AR | sand | low | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0302 | Raptor AR | sand | medium | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0303 | Raptor AR | sand | high | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0304 | Raptor AR | sand | ultra | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0305 | Raptor AR | ceramic tile | low | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0306 | Raptor AR | ceramic tile | medium | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0307 | Raptor AR | ceramic tile | high | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0308 | Raptor AR | ceramic tile | ultra | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0309 | Raptor AR | cloth awning | low | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0310 | Raptor AR | cloth awning | medium | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0311 | Raptor AR | cloth awning | high | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0312 | Raptor AR | cloth awning | ultra | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0313 | Raptor AR | plastic tarp | low | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0314 | Raptor AR | plastic tarp | medium | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0315 | Raptor AR | plastic tarp | high | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0316 | Raptor AR | plastic tarp | ultra | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0317 | Raptor AR | water surface | low | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0318 | Raptor AR | water surface | medium | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0319 | Raptor AR | water surface | high | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0320 | Raptor AR | water surface | ultra | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0321 | Ironwood AR | fresh asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0322 | Ironwood AR | fresh asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0323 | Ironwood AR | fresh asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0324 | Ironwood AR | fresh asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0325 | Ironwood AR | worn asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0326 | Ironwood AR | worn asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0327 | Ironwood AR | worn asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0328 | Ironwood AR | worn asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0329 | Ironwood AR | concrete | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0330 | Ironwood AR | concrete | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0331 | Ironwood AR | concrete | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0332 | Ironwood AR | concrete | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0333 | Ironwood AR | red brick | low | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0334 | Ironwood AR | red brick | medium | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0335 | Ironwood AR | red brick | high | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0336 | Ironwood AR | red brick | ultra | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0337 | Ironwood AR | lime plaster | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0338 | Ironwood AR | lime plaster | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0339 | Ironwood AR | lime plaster | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0340 | Ironwood AR | lime plaster | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0341 | Ironwood AR | corrugated tin | low | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0342 | Ironwood AR | corrugated tin | medium | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0343 | Ironwood AR | corrugated tin | high | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0344 | Ironwood AR | corrugated tin | ultra | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0345 | Ironwood AR | rusted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0346 | Ironwood AR | rusted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0347 | Ironwood AR | rusted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0348 | Ironwood AR | rusted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0349 | Ironwood AR | painted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0350 | Ironwood AR | painted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0351 | Ironwood AR | painted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0352 | Ironwood AR | painted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0353 | Ironwood AR | glass | low | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0354 | Ironwood AR | glass | medium | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0355 | Ironwood AR | glass | high | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0356 | Ironwood AR | glass | ultra | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0357 | Ironwood AR | old wood | low | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0358 | Ironwood AR | old wood | medium | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0359 | Ironwood AR | old wood | high | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0360 | Ironwood AR | old wood | ultra | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0361 | Ironwood AR | mud | low | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0362 | Ironwood AR | mud | medium | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0363 | Ironwood AR | mud | high | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0364 | Ironwood AR | mud | ultra | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0365 | Ironwood AR | sand | low | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0366 | Ironwood AR | sand | medium | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0367 | Ironwood AR | sand | high | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0368 | Ironwood AR | sand | ultra | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0369 | Ironwood AR | ceramic tile | low | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0370 | Ironwood AR | ceramic tile | medium | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0371 | Ironwood AR | ceramic tile | high | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0372 | Ironwood AR | ceramic tile | ultra | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0373 | Ironwood AR | cloth awning | low | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0374 | Ironwood AR | cloth awning | medium | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0375 | Ironwood AR | cloth awning | high | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0376 | Ironwood AR | cloth awning | ultra | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0377 | Ironwood AR | plastic tarp | low | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0378 | Ironwood AR | plastic tarp | medium | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0379 | Ironwood AR | plastic tarp | high | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0380 | Ironwood AR | plastic tarp | ultra | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0381 | Ironwood AR | water surface | low | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0382 | Ironwood AR | water surface | medium | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0383 | Ironwood AR | water surface | high | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0384 | Ironwood AR | water surface | ultra | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0385 | Harbor DMR | fresh asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0386 | Harbor DMR | fresh asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0387 | Harbor DMR | fresh asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0388 | Harbor DMR | fresh asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0389 | Harbor DMR | worn asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0390 | Harbor DMR | worn asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0391 | Harbor DMR | worn asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0392 | Harbor DMR | worn asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0393 | Harbor DMR | concrete | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0394 | Harbor DMR | concrete | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0395 | Harbor DMR | concrete | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0396 | Harbor DMR | concrete | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0397 | Harbor DMR | red brick | low | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0398 | Harbor DMR | red brick | medium | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0399 | Harbor DMR | red brick | high | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0400 | Harbor DMR | red brick | ultra | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0401 | Harbor DMR | lime plaster | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0402 | Harbor DMR | lime plaster | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0403 | Harbor DMR | lime plaster | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0404 | Harbor DMR | lime plaster | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0405 | Harbor DMR | corrugated tin | low | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0406 | Harbor DMR | corrugated tin | medium | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0407 | Harbor DMR | corrugated tin | high | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0408 | Harbor DMR | corrugated tin | ultra | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0409 | Harbor DMR | rusted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0410 | Harbor DMR | rusted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0411 | Harbor DMR | rusted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0412 | Harbor DMR | rusted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0413 | Harbor DMR | painted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0414 | Harbor DMR | painted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0415 | Harbor DMR | painted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0416 | Harbor DMR | painted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0417 | Harbor DMR | glass | low | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0418 | Harbor DMR | glass | medium | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0419 | Harbor DMR | glass | high | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0420 | Harbor DMR | glass | ultra | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0421 | Harbor DMR | old wood | low | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0422 | Harbor DMR | old wood | medium | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0423 | Harbor DMR | old wood | high | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0424 | Harbor DMR | old wood | ultra | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0425 | Harbor DMR | mud | low | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0426 | Harbor DMR | mud | medium | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0427 | Harbor DMR | mud | high | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0428 | Harbor DMR | mud | ultra | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0429 | Harbor DMR | sand | low | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0430 | Harbor DMR | sand | medium | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0431 | Harbor DMR | sand | high | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0432 | Harbor DMR | sand | ultra | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0433 | Harbor DMR | ceramic tile | low | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0434 | Harbor DMR | ceramic tile | medium | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0435 | Harbor DMR | ceramic tile | high | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0436 | Harbor DMR | ceramic tile | ultra | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0437 | Harbor DMR | cloth awning | low | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0438 | Harbor DMR | cloth awning | medium | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0439 | Harbor DMR | cloth awning | high | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0440 | Harbor DMR | cloth awning | ultra | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0441 | Harbor DMR | plastic tarp | low | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0442 | Harbor DMR | plastic tarp | medium | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0443 | Harbor DMR | plastic tarp | high | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0444 | Harbor DMR | plastic tarp | ultra | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0445 | Harbor DMR | water surface | low | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0446 | Harbor DMR | water surface | medium | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0447 | Harbor DMR | water surface | high | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0448 | Harbor DMR | water surface | ultra | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0449 | Longwatch | fresh asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0450 | Longwatch | fresh asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0451 | Longwatch | fresh asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0452 | Longwatch | fresh asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0453 | Longwatch | worn asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0454 | Longwatch | worn asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0455 | Longwatch | worn asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0456 | Longwatch | worn asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0457 | Longwatch | concrete | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0458 | Longwatch | concrete | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0459 | Longwatch | concrete | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0460 | Longwatch | concrete | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0461 | Longwatch | red brick | low | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0462 | Longwatch | red brick | medium | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0463 | Longwatch | red brick | high | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0464 | Longwatch | red brick | ultra | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0465 | Longwatch | lime plaster | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0466 | Longwatch | lime plaster | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0467 | Longwatch | lime plaster | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0468 | Longwatch | lime plaster | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0469 | Longwatch | corrugated tin | low | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0470 | Longwatch | corrugated tin | medium | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0471 | Longwatch | corrugated tin | high | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0472 | Longwatch | corrugated tin | ultra | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0473 | Longwatch | rusted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0474 | Longwatch | rusted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0475 | Longwatch | rusted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0476 | Longwatch | rusted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0477 | Longwatch | painted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0478 | Longwatch | painted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0479 | Longwatch | painted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0480 | Longwatch | painted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0481 | Longwatch | glass | low | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0482 | Longwatch | glass | medium | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0483 | Longwatch | glass | high | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0484 | Longwatch | glass | ultra | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0485 | Longwatch | old wood | low | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0486 | Longwatch | old wood | medium | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0487 | Longwatch | old wood | high | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0488 | Longwatch | old wood | ultra | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0489 | Longwatch | mud | low | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0490 | Longwatch | mud | medium | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0491 | Longwatch | mud | high | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0492 | Longwatch | mud | ultra | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0493 | Longwatch | sand | low | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0494 | Longwatch | sand | medium | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0495 | Longwatch | sand | high | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0496 | Longwatch | sand | ultra | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0497 | Longwatch | ceramic tile | low | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0498 | Longwatch | ceramic tile | medium | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0499 | Longwatch | ceramic tile | high | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0500 | Longwatch | ceramic tile | ultra | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0501 | Longwatch | cloth awning | low | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0502 | Longwatch | cloth awning | medium | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0503 | Longwatch | cloth awning | high | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0504 | Longwatch | cloth awning | ultra | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0505 | Longwatch | plastic tarp | low | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0506 | Longwatch | plastic tarp | medium | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0507 | Longwatch | plastic tarp | high | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0508 | Longwatch | plastic tarp | ultra | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0509 | Longwatch | water surface | low | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0510 | Longwatch | water surface | medium | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0511 | Longwatch | water surface | high | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0512 | Longwatch | water surface | ultra | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0513 | Breaker 12 | fresh asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0514 | Breaker 12 | fresh asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0515 | Breaker 12 | fresh asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0516 | Breaker 12 | fresh asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0517 | Breaker 12 | worn asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0518 | Breaker 12 | worn asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0519 | Breaker 12 | worn asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0520 | Breaker 12 | worn asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0521 | Breaker 12 | concrete | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0522 | Breaker 12 | concrete | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0523 | Breaker 12 | concrete | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0524 | Breaker 12 | concrete | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0525 | Breaker 12 | red brick | low | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0526 | Breaker 12 | red brick | medium | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0527 | Breaker 12 | red brick | high | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0528 | Breaker 12 | red brick | ultra | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0529 | Breaker 12 | lime plaster | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0530 | Breaker 12 | lime plaster | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0531 | Breaker 12 | lime plaster | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0532 | Breaker 12 | lime plaster | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0533 | Breaker 12 | corrugated tin | low | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0534 | Breaker 12 | corrugated tin | medium | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0535 | Breaker 12 | corrugated tin | high | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0536 | Breaker 12 | corrugated tin | ultra | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0537 | Breaker 12 | rusted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0538 | Breaker 12 | rusted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0539 | Breaker 12 | rusted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0540 | Breaker 12 | rusted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0541 | Breaker 12 | painted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0542 | Breaker 12 | painted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0543 | Breaker 12 | painted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0544 | Breaker 12 | painted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0545 | Breaker 12 | glass | low | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0546 | Breaker 12 | glass | medium | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0547 | Breaker 12 | glass | high | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0548 | Breaker 12 | glass | ultra | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0549 | Breaker 12 | old wood | low | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0550 | Breaker 12 | old wood | medium | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0551 | Breaker 12 | old wood | high | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0552 | Breaker 12 | old wood | ultra | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0553 | Breaker 12 | mud | low | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0554 | Breaker 12 | mud | medium | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0555 | Breaker 12 | mud | high | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0556 | Breaker 12 | mud | ultra | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0557 | Breaker 12 | sand | low | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0558 | Breaker 12 | sand | medium | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0559 | Breaker 12 | sand | high | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0560 | Breaker 12 | sand | ultra | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0561 | Breaker 12 | ceramic tile | low | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0562 | Breaker 12 | ceramic tile | medium | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0563 | Breaker 12 | ceramic tile | high | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0564 | Breaker 12 | ceramic tile | ultra | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0565 | Breaker 12 | cloth awning | low | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0566 | Breaker 12 | cloth awning | medium | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0567 | Breaker 12 | cloth awning | high | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0568 | Breaker 12 | cloth awning | ultra | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0569 | Breaker 12 | plastic tarp | low | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0570 | Breaker 12 | plastic tarp | medium | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0571 | Breaker 12 | plastic tarp | high | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0572 | Breaker 12 | plastic tarp | ultra | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0573 | Breaker 12 | water surface | low | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0574 | Breaker 12 | water surface | medium | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0575 | Breaker 12 | water surface | high | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0576 | Breaker 12 | water surface | ultra | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0577 | Anvil LMG | fresh asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0578 | Anvil LMG | fresh asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0579 | Anvil LMG | fresh asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0580 | Anvil LMG | fresh asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0581 | Anvil LMG | worn asphalt | low | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0582 | Anvil LMG | worn asphalt | medium | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0583 | Anvil LMG | worn asphalt | high | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0584 | Anvil LMG | worn asphalt | ultra | blind test clip | impact readable | asphalt | ≥ 60% preference |
| RB003-WST-0585 | Anvil LMG | concrete | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0586 | Anvil LMG | concrete | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0587 | Anvil LMG | concrete | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0588 | Anvil LMG | concrete | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0589 | Anvil LMG | red brick | low | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0590 | Anvil LMG | red brick | medium | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0591 | Anvil LMG | red brick | high | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0592 | Anvil LMG | red brick | ultra | blind test clip | impact readable | brick | ≥ 60% preference |
| RB003-WST-0593 | Anvil LMG | lime plaster | low | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0594 | Anvil LMG | lime plaster | medium | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0595 | Anvil LMG | lime plaster | high | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0596 | Anvil LMG | lime plaster | ultra | blind test clip | impact readable | concrete | ≥ 60% preference |
| RB003-WST-0597 | Anvil LMG | corrugated tin | low | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0598 | Anvil LMG | corrugated tin | medium | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0599 | Anvil LMG | corrugated tin | high | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0600 | Anvil LMG | corrugated tin | ultra | blind test clip | impact readable | tin | ≥ 60% preference |
| RB003-WST-0601 | Anvil LMG | rusted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0602 | Anvil LMG | rusted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0603 | Anvil LMG | rusted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0604 | Anvil LMG | rusted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0605 | Anvil LMG | painted steel | low | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0606 | Anvil LMG | painted steel | medium | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0607 | Anvil LMG | painted steel | high | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0608 | Anvil LMG | painted steel | ultra | blind test clip | impact readable | metal | ≥ 60% preference |
| RB003-WST-0609 | Anvil LMG | glass | low | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0610 | Anvil LMG | glass | medium | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0611 | Anvil LMG | glass | high | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0612 | Anvil LMG | glass | ultra | blind test clip | impact readable | glass | ≥ 60% preference |
| RB003-WST-0613 | Anvil LMG | old wood | low | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0614 | Anvil LMG | old wood | medium | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0615 | Anvil LMG | old wood | high | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0616 | Anvil LMG | old wood | ultra | blind test clip | impact readable | wood | ≥ 60% preference |
| RB003-WST-0617 | Anvil LMG | mud | low | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0618 | Anvil LMG | mud | medium | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0619 | Anvil LMG | mud | high | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0620 | Anvil LMG | mud | ultra | blind test clip | impact readable | mud | ≥ 60% preference |
| RB003-WST-0621 | Anvil LMG | sand | low | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0622 | Anvil LMG | sand | medium | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0623 | Anvil LMG | sand | high | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0624 | Anvil LMG | sand | ultra | blind test clip | impact readable | sand | ≥ 60% preference |
| RB003-WST-0625 | Anvil LMG | ceramic tile | low | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0626 | Anvil LMG | ceramic tile | medium | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0627 | Anvil LMG | ceramic tile | high | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0628 | Anvil LMG | ceramic tile | ultra | blind test clip | impact readable | tile | ≥ 60% preference |
| RB003-WST-0629 | Anvil LMG | cloth awning | low | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0630 | Anvil LMG | cloth awning | medium | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0631 | Anvil LMG | cloth awning | high | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0632 | Anvil LMG | cloth awning | ultra | blind test clip | impact readable | cloth | ≥ 60% preference |
| RB003-WST-0633 | Anvil LMG | plastic tarp | low | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0634 | Anvil LMG | plastic tarp | medium | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0635 | Anvil LMG | plastic tarp | high | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0636 | Anvil LMG | plastic tarp | ultra | blind test clip | impact readable | plastic | ≥ 60% preference |
| RB003-WST-0637 | Anvil LMG | water surface | low | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0638 | Anvil LMG | water surface | medium | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0639 | Anvil LMG | water surface | high | blind test clip | impact readable | water | ≥ 60% preference |
| RB003-WST-0640 | Anvil LMG | water surface | ultra | blind test clip | impact readable | water | ≥ 60% preference |

## A10. Character × light × weather

Reference body types under every light and weather.

| Test ID | Character | Light | Weather | Shot | Score | Tint | Scale |
|---|---|---|---|---|---|---|---|
| RB003-CLW-0001 | adult man, average build | sodium streetlight | clear | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0002 | adult man, average build | sodium streetlight | humid haze | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0003 | adult man, average build | sodium streetlight | drizzle | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0004 | adult man, average build | sodium streetlight | steady rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0005 | adult man, average build | sodium streetlight | heavy rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0006 | adult man, average build | sodium streetlight | monsoon storm | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0007 | adult man, average build | sodium streetlight | after rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0008 | adult man, average build | sodium streetlight | sea fog | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0009 | adult man, average build | LED streetlight | clear | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0010 | adult man, average build | LED streetlight | humid haze | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0011 | adult man, average build | LED streetlight | drizzle | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0012 | adult man, average build | LED streetlight | steady rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0013 | adult man, average build | LED streetlight | heavy rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0014 | adult man, average build | LED streetlight | monsoon storm | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0015 | adult man, average build | LED streetlight | after rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0016 | adult man, average build | LED streetlight | sea fog | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0017 | adult man, average build | tube light | clear | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0018 | adult man, average build | tube light | humid haze | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0019 | adult man, average build | tube light | drizzle | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0020 | adult man, average build | tube light | steady rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0021 | adult man, average build | tube light | heavy rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0022 | adult man, average build | tube light | monsoon storm | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0023 | adult man, average build | tube light | after rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0024 | adult man, average build | tube light | sea fog | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0025 | adult man, average build | neon sign | clear | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0026 | adult man, average build | neon sign | humid haze | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0027 | adult man, average build | neon sign | drizzle | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0028 | adult man, average build | neon sign | steady rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0029 | adult man, average build | neon sign | heavy rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0030 | adult man, average build | neon sign | monsoon storm | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0031 | adult man, average build | neon sign | after rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0032 | adult man, average build | neon sign | sea fog | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0033 | adult man, average build | car headlight | clear | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0034 | adult man, average build | car headlight | humid haze | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0035 | adult man, average build | car headlight | drizzle | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0036 | adult man, average build | car headlight | steady rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0037 | adult man, average build | car headlight | heavy rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0038 | adult man, average build | car headlight | monsoon storm | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0039 | adult man, average build | car headlight | after rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0040 | adult man, average build | car headlight | sea fog | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0041 | adult man, average build | flashlight | clear | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0042 | adult man, average build | flashlight | humid haze | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0043 | adult man, average build | flashlight | drizzle | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0044 | adult man, average build | flashlight | steady rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0045 | adult man, average build | flashlight | heavy rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0046 | adult man, average build | flashlight | monsoon storm | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0047 | adult man, average build | flashlight | after rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0048 | adult man, average build | flashlight | sea fog | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0049 | adult man, average build | fire barrel | clear | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0050 | adult man, average build | fire barrel | humid haze | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0051 | adult man, average build | fire barrel | drizzle | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0052 | adult man, average build | fire barrel | steady rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0053 | adult man, average build | fire barrel | heavy rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0054 | adult man, average build | fire barrel | monsoon storm | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0055 | adult man, average build | fire barrel | after rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0056 | adult man, average build | fire barrel | sea fog | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0057 | adult man, average build | lightning | clear | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0058 | adult man, average build | lightning | humid haze | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0059 | adult man, average build | lightning | drizzle | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0060 | adult man, average build | lightning | steady rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0061 | adult man, average build | lightning | heavy rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0062 | adult man, average build | lightning | monsoon storm | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0063 | adult man, average build | lightning | after rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0064 | adult man, average build | lightning | sea fog | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0065 | adult man, average build | moonlight | clear | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0066 | adult man, average build | moonlight | humid haze | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0067 | adult man, average build | moonlight | drizzle | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0068 | adult man, average build | moonlight | steady rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0069 | adult man, average build | moonlight | heavy rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0070 | adult man, average build | moonlight | monsoon storm | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0071 | adult man, average build | moonlight | after rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0072 | adult man, average build | moonlight | sea fog | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0073 | adult man, average build | emissive window | clear | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0074 | adult man, average build | emissive window | humid haze | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0075 | adult man, average build | emissive window | drizzle | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0076 | adult man, average build | emissive window | steady rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0077 | adult man, average build | emissive window | heavy rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0078 | adult man, average build | emissive window | monsoon storm | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0079 | adult man, average build | emissive window | after rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0080 | adult man, average build | emissive window | sea fog | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0081 | adult woman, average build | sodium streetlight | clear | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0082 | adult woman, average build | sodium streetlight | humid haze | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0083 | adult woman, average build | sodium streetlight | drizzle | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0084 | adult woman, average build | sodium streetlight | steady rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0085 | adult woman, average build | sodium streetlight | heavy rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0086 | adult woman, average build | sodium streetlight | monsoon storm | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0087 | adult woman, average build | sodium streetlight | after rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0088 | adult woman, average build | sodium streetlight | sea fog | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0089 | adult woman, average build | LED streetlight | clear | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0090 | adult woman, average build | LED streetlight | humid haze | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0091 | adult woman, average build | LED streetlight | drizzle | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0092 | adult woman, average build | LED streetlight | steady rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0093 | adult woman, average build | LED streetlight | heavy rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0094 | adult woman, average build | LED streetlight | monsoon storm | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0095 | adult woman, average build | LED streetlight | after rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0096 | adult woman, average build | LED streetlight | sea fog | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0097 | adult woman, average build | tube light | clear | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0098 | adult woman, average build | tube light | humid haze | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0099 | adult woman, average build | tube light | drizzle | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0100 | adult woman, average build | tube light | steady rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0101 | adult woman, average build | tube light | heavy rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0102 | adult woman, average build | tube light | monsoon storm | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0103 | adult woman, average build | tube light | after rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0104 | adult woman, average build | tube light | sea fog | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0105 | adult woman, average build | neon sign | clear | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0106 | adult woman, average build | neon sign | humid haze | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0107 | adult woman, average build | neon sign | drizzle | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0108 | adult woman, average build | neon sign | steady rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0109 | adult woman, average build | neon sign | heavy rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0110 | adult woman, average build | neon sign | monsoon storm | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0111 | adult woman, average build | neon sign | after rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0112 | adult woman, average build | neon sign | sea fog | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0113 | adult woman, average build | car headlight | clear | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0114 | adult woman, average build | car headlight | humid haze | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0115 | adult woman, average build | car headlight | drizzle | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0116 | adult woman, average build | car headlight | steady rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0117 | adult woman, average build | car headlight | heavy rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0118 | adult woman, average build | car headlight | monsoon storm | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0119 | adult woman, average build | car headlight | after rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0120 | adult woman, average build | car headlight | sea fog | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0121 | adult woman, average build | flashlight | clear | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0122 | adult woman, average build | flashlight | humid haze | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0123 | adult woman, average build | flashlight | drizzle | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0124 | adult woman, average build | flashlight | steady rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0125 | adult woman, average build | flashlight | heavy rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0126 | adult woman, average build | flashlight | monsoon storm | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0127 | adult woman, average build | flashlight | after rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0128 | adult woman, average build | flashlight | sea fog | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0129 | adult woman, average build | fire barrel | clear | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0130 | adult woman, average build | fire barrel | humid haze | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0131 | adult woman, average build | fire barrel | drizzle | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0132 | adult woman, average build | fire barrel | steady rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0133 | adult woman, average build | fire barrel | heavy rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0134 | adult woman, average build | fire barrel | monsoon storm | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0135 | adult woman, average build | fire barrel | after rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0136 | adult woman, average build | fire barrel | sea fog | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0137 | adult woman, average build | lightning | clear | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0138 | adult woman, average build | lightning | humid haze | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0139 | adult woman, average build | lightning | drizzle | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0140 | adult woman, average build | lightning | steady rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0141 | adult woman, average build | lightning | heavy rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0142 | adult woman, average build | lightning | monsoon storm | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0143 | adult woman, average build | lightning | after rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0144 | adult woman, average build | lightning | sea fog | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0145 | adult woman, average build | moonlight | clear | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0146 | adult woman, average build | moonlight | humid haze | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0147 | adult woman, average build | moonlight | drizzle | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0148 | adult woman, average build | moonlight | steady rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0149 | adult woman, average build | moonlight | heavy rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0150 | adult woman, average build | moonlight | monsoon storm | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0151 | adult woman, average build | moonlight | after rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0152 | adult woman, average build | moonlight | sea fog | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0153 | adult woman, average build | emissive window | clear | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0154 | adult woman, average build | emissive window | humid haze | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0155 | adult woman, average build | emissive window | drizzle | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0156 | adult woman, average build | emissive window | steady rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0157 | adult woman, average build | emissive window | heavy rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0158 | adult woman, average build | emissive window | monsoon storm | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0159 | adult woman, average build | emissive window | after rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0160 | adult woman, average build | emissive window | sea fog | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0161 | tall man, athletic | sodium streetlight | clear | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0162 | tall man, athletic | sodium streetlight | humid haze | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0163 | tall man, athletic | sodium streetlight | drizzle | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0164 | tall man, athletic | sodium streetlight | steady rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0165 | tall man, athletic | sodium streetlight | heavy rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0166 | tall man, athletic | sodium streetlight | monsoon storm | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0167 | tall man, athletic | sodium streetlight | after rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0168 | tall man, athletic | sodium streetlight | sea fog | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0169 | tall man, athletic | LED streetlight | clear | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0170 | tall man, athletic | LED streetlight | humid haze | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0171 | tall man, athletic | LED streetlight | drizzle | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0172 | tall man, athletic | LED streetlight | steady rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0173 | tall man, athletic | LED streetlight | heavy rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0174 | tall man, athletic | LED streetlight | monsoon storm | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0175 | tall man, athletic | LED streetlight | after rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0176 | tall man, athletic | LED streetlight | sea fog | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0177 | tall man, athletic | tube light | clear | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0178 | tall man, athletic | tube light | humid haze | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0179 | tall man, athletic | tube light | drizzle | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0180 | tall man, athletic | tube light | steady rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0181 | tall man, athletic | tube light | heavy rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0182 | tall man, athletic | tube light | monsoon storm | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0183 | tall man, athletic | tube light | after rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0184 | tall man, athletic | tube light | sea fog | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0185 | tall man, athletic | neon sign | clear | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0186 | tall man, athletic | neon sign | humid haze | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0187 | tall man, athletic | neon sign | drizzle | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0188 | tall man, athletic | neon sign | steady rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0189 | tall man, athletic | neon sign | heavy rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0190 | tall man, athletic | neon sign | monsoon storm | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0191 | tall man, athletic | neon sign | after rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0192 | tall man, athletic | neon sign | sea fog | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0193 | tall man, athletic | car headlight | clear | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0194 | tall man, athletic | car headlight | humid haze | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0195 | tall man, athletic | car headlight | drizzle | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0196 | tall man, athletic | car headlight | steady rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0197 | tall man, athletic | car headlight | heavy rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0198 | tall man, athletic | car headlight | monsoon storm | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0199 | tall man, athletic | car headlight | after rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0200 | tall man, athletic | car headlight | sea fog | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0201 | tall man, athletic | flashlight | clear | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0202 | tall man, athletic | flashlight | humid haze | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0203 | tall man, athletic | flashlight | drizzle | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0204 | tall man, athletic | flashlight | steady rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0205 | tall man, athletic | flashlight | heavy rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0206 | tall man, athletic | flashlight | monsoon storm | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0207 | tall man, athletic | flashlight | after rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0208 | tall man, athletic | flashlight | sea fog | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0209 | tall man, athletic | fire barrel | clear | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0210 | tall man, athletic | fire barrel | humid haze | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0211 | tall man, athletic | fire barrel | drizzle | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0212 | tall man, athletic | fire barrel | steady rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0213 | tall man, athletic | fire barrel | heavy rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0214 | tall man, athletic | fire barrel | monsoon storm | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0215 | tall man, athletic | fire barrel | after rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0216 | tall man, athletic | fire barrel | sea fog | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0217 | tall man, athletic | lightning | clear | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0218 | tall man, athletic | lightning | humid haze | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0219 | tall man, athletic | lightning | drizzle | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0220 | tall man, athletic | lightning | steady rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0221 | tall man, athletic | lightning | heavy rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0222 | tall man, athletic | lightning | monsoon storm | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0223 | tall man, athletic | lightning | after rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0224 | tall man, athletic | lightning | sea fog | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0225 | tall man, athletic | moonlight | clear | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0226 | tall man, athletic | moonlight | humid haze | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0227 | tall man, athletic | moonlight | drizzle | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0228 | tall man, athletic | moonlight | steady rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0229 | tall man, athletic | moonlight | heavy rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0230 | tall man, athletic | moonlight | monsoon storm | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0231 | tall man, athletic | moonlight | after rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0232 | tall man, athletic | moonlight | sea fog | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0233 | tall man, athletic | emissive window | clear | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0234 | tall man, athletic | emissive window | humid haze | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0235 | tall man, athletic | emissive window | drizzle | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0236 | tall man, athletic | emissive window | steady rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0237 | tall man, athletic | emissive window | heavy rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0238 | tall man, athletic | emissive window | monsoon storm | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0239 | tall man, athletic | emissive window | after rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0240 | tall man, athletic | emissive window | sea fog | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0241 | short woman, slim | sodium streetlight | clear | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0242 | short woman, slim | sodium streetlight | humid haze | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0243 | short woman, slim | sodium streetlight | drizzle | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0244 | short woman, slim | sodium streetlight | steady rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0245 | short woman, slim | sodium streetlight | heavy rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0246 | short woman, slim | sodium streetlight | monsoon storm | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0247 | short woman, slim | sodium streetlight | after rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0248 | short woman, slim | sodium streetlight | sea fog | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0249 | short woman, slim | LED streetlight | clear | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0250 | short woman, slim | LED streetlight | humid haze | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0251 | short woman, slim | LED streetlight | drizzle | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0252 | short woman, slim | LED streetlight | steady rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0253 | short woman, slim | LED streetlight | heavy rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0254 | short woman, slim | LED streetlight | monsoon storm | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0255 | short woman, slim | LED streetlight | after rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0256 | short woman, slim | LED streetlight | sea fog | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0257 | short woman, slim | tube light | clear | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0258 | short woman, slim | tube light | humid haze | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0259 | short woman, slim | tube light | drizzle | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0260 | short woman, slim | tube light | steady rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0261 | short woman, slim | tube light | heavy rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0262 | short woman, slim | tube light | monsoon storm | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0263 | short woman, slim | tube light | after rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0264 | short woman, slim | tube light | sea fog | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0265 | short woman, slim | neon sign | clear | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0266 | short woman, slim | neon sign | humid haze | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0267 | short woman, slim | neon sign | drizzle | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0268 | short woman, slim | neon sign | steady rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0269 | short woman, slim | neon sign | heavy rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0270 | short woman, slim | neon sign | monsoon storm | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0271 | short woman, slim | neon sign | after rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0272 | short woman, slim | neon sign | sea fog | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0273 | short woman, slim | car headlight | clear | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0274 | short woman, slim | car headlight | humid haze | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0275 | short woman, slim | car headlight | drizzle | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0276 | short woman, slim | car headlight | steady rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0277 | short woman, slim | car headlight | heavy rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0278 | short woman, slim | car headlight | monsoon storm | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0279 | short woman, slim | car headlight | after rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0280 | short woman, slim | car headlight | sea fog | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0281 | short woman, slim | flashlight | clear | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0282 | short woman, slim | flashlight | humid haze | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0283 | short woman, slim | flashlight | drizzle | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0284 | short woman, slim | flashlight | steady rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0285 | short woman, slim | flashlight | heavy rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0286 | short woman, slim | flashlight | monsoon storm | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0287 | short woman, slim | flashlight | after rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0288 | short woman, slim | flashlight | sea fog | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0289 | short woman, slim | fire barrel | clear | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0290 | short woman, slim | fire barrel | humid haze | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0291 | short woman, slim | fire barrel | drizzle | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0292 | short woman, slim | fire barrel | steady rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0293 | short woman, slim | fire barrel | heavy rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0294 | short woman, slim | fire barrel | monsoon storm | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0295 | short woman, slim | fire barrel | after rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0296 | short woman, slim | fire barrel | sea fog | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0297 | short woman, slim | lightning | clear | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0298 | short woman, slim | lightning | humid haze | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0299 | short woman, slim | lightning | drizzle | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0300 | short woman, slim | lightning | steady rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0301 | short woman, slim | lightning | heavy rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0302 | short woman, slim | lightning | monsoon storm | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0303 | short woman, slim | lightning | after rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0304 | short woman, slim | lightning | sea fog | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0305 | short woman, slim | moonlight | clear | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0306 | short woman, slim | moonlight | humid haze | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0307 | short woman, slim | moonlight | drizzle | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0308 | short woman, slim | moonlight | steady rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0309 | short woman, slim | moonlight | heavy rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0310 | short woman, slim | moonlight | monsoon storm | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0311 | short woman, slim | moonlight | after rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0312 | short woman, slim | moonlight | sea fog | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0313 | short woman, slim | emissive window | clear | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0314 | short woman, slim | emissive window | humid haze | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0315 | short woman, slim | emissive window | drizzle | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0316 | short woman, slim | emissive window | steady rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0317 | short woman, slim | emissive window | heavy rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0318 | short woman, slim | emissive window | monsoon storm | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0319 | short woman, slim | emissive window | after rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0320 | short woman, slim | emissive window | sea fog | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0321 | heavy man | sodium streetlight | clear | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0322 | heavy man | sodium streetlight | humid haze | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0323 | heavy man | sodium streetlight | drizzle | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0324 | heavy man | sodium streetlight | steady rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0325 | heavy man | sodium streetlight | heavy rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0326 | heavy man | sodium streetlight | monsoon storm | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0327 | heavy man | sodium streetlight | after rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0328 | heavy man | sodium streetlight | sea fog | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0329 | heavy man | LED streetlight | clear | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0330 | heavy man | LED streetlight | humid haze | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0331 | heavy man | LED streetlight | drizzle | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0332 | heavy man | LED streetlight | steady rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0333 | heavy man | LED streetlight | heavy rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0334 | heavy man | LED streetlight | monsoon storm | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0335 | heavy man | LED streetlight | after rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0336 | heavy man | LED streetlight | sea fog | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0337 | heavy man | tube light | clear | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0338 | heavy man | tube light | humid haze | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0339 | heavy man | tube light | drizzle | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0340 | heavy man | tube light | steady rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0341 | heavy man | tube light | heavy rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0342 | heavy man | tube light | monsoon storm | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0343 | heavy man | tube light | after rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0344 | heavy man | tube light | sea fog | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0345 | heavy man | neon sign | clear | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0346 | heavy man | neon sign | humid haze | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0347 | heavy man | neon sign | drizzle | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0348 | heavy man | neon sign | steady rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0349 | heavy man | neon sign | heavy rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0350 | heavy man | neon sign | monsoon storm | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0351 | heavy man | neon sign | after rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0352 | heavy man | neon sign | sea fog | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0353 | heavy man | car headlight | clear | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0354 | heavy man | car headlight | humid haze | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0355 | heavy man | car headlight | drizzle | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0356 | heavy man | car headlight | steady rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0357 | heavy man | car headlight | heavy rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0358 | heavy man | car headlight | monsoon storm | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0359 | heavy man | car headlight | after rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0360 | heavy man | car headlight | sea fog | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0361 | heavy man | flashlight | clear | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0362 | heavy man | flashlight | humid haze | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0363 | heavy man | flashlight | drizzle | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0364 | heavy man | flashlight | steady rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0365 | heavy man | flashlight | heavy rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0366 | heavy man | flashlight | monsoon storm | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0367 | heavy man | flashlight | after rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0368 | heavy man | flashlight | sea fog | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0369 | heavy man | fire barrel | clear | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0370 | heavy man | fire barrel | humid haze | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0371 | heavy man | fire barrel | drizzle | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0372 | heavy man | fire barrel | steady rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0373 | heavy man | fire barrel | heavy rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0374 | heavy man | fire barrel | monsoon storm | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0375 | heavy man | fire barrel | after rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0376 | heavy man | fire barrel | sea fog | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0377 | heavy man | lightning | clear | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0378 | heavy man | lightning | humid haze | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0379 | heavy man | lightning | drizzle | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0380 | heavy man | lightning | steady rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0381 | heavy man | lightning | heavy rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0382 | heavy man | lightning | monsoon storm | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0383 | heavy man | lightning | after rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0384 | heavy man | lightning | sea fog | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0385 | heavy man | moonlight | clear | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0386 | heavy man | moonlight | humid haze | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0387 | heavy man | moonlight | drizzle | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0388 | heavy man | moonlight | steady rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0389 | heavy man | moonlight | heavy rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0390 | heavy man | moonlight | monsoon storm | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0391 | heavy man | moonlight | after rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0392 | heavy man | moonlight | sea fog | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0393 | heavy man | emissive window | clear | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0394 | heavy man | emissive window | humid haze | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0395 | heavy man | emissive window | drizzle | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0396 | heavy man | emissive window | steady rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0397 | heavy man | emissive window | heavy rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0398 | heavy man | emissive window | monsoon storm | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0399 | heavy man | emissive window | after rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0400 | heavy man | emissive window | sea fog | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0401 | older woman | sodium streetlight | clear | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0402 | older woman | sodium streetlight | humid haze | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0403 | older woman | sodium streetlight | drizzle | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0404 | older woman | sodium streetlight | steady rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0405 | older woman | sodium streetlight | heavy rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0406 | older woman | sodium streetlight | monsoon storm | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0407 | older woman | sodium streetlight | after rain | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0408 | older woman | sodium streetlight | sea fog | close-up shot | look score humans | #FF8B14 | height in range |
| RB003-CLW-0409 | older woman | LED streetlight | clear | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0410 | older woman | LED streetlight | humid haze | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0411 | older woman | LED streetlight | drizzle | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0412 | older woman | LED streetlight | steady rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0413 | older woman | LED streetlight | heavy rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0414 | older woman | LED streetlight | monsoon storm | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0415 | older woman | LED streetlight | after rain | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0416 | older woman | LED streetlight | sea fog | close-up shot | look score humans | #FFD9BB | height in range |
| RB003-CLW-0417 | older woman | tube light | clear | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0418 | older woman | tube light | humid haze | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0419 | older woman | tube light | drizzle | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0420 | older woman | tube light | steady rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0421 | older woman | tube light | heavy rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0422 | older woman | tube light | monsoon storm | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0423 | older woman | tube light | after rain | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0424 | older woman | tube light | sea fog | close-up shot | look score humans | #FFFEFA | height in range |
| RB003-CLW-0425 | older woman | neon sign | clear | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0426 | older woman | neon sign | humid haze | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0427 | older woman | neon sign | drizzle | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0428 | older woman | neon sign | steady rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0429 | older woman | neon sign | heavy rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0430 | older woman | neon sign | monsoon storm | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0431 | older woman | neon sign | after rain | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0432 | older woman | neon sign | sea fog | close-up shot | look score humans | varies | height in range |
| RB003-CLW-0433 | older woman | car headlight | clear | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0434 | older woman | car headlight | humid haze | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0435 | older woman | car headlight | drizzle | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0436 | older woman | car headlight | steady rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0437 | older woman | car headlight | heavy rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0438 | older woman | car headlight | monsoon storm | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0439 | older woman | car headlight | after rain | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0440 | older woman | car headlight | sea fog | close-up shot | look score humans | #FFD5B3 | height in range |
| RB003-CLW-0441 | older woman | flashlight | clear | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0442 | older woman | flashlight | humid haze | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0443 | older woman | flashlight | drizzle | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0444 | older woman | flashlight | steady rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0445 | older woman | flashlight | heavy rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0446 | older woman | flashlight | monsoon storm | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0447 | older woman | flashlight | after rain | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0448 | older woman | flashlight | sea fog | close-up shot | look score humans | #FFEDDE | height in range |
| RB003-CLW-0449 | older woman | fire barrel | clear | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0450 | older woman | fire barrel | humid haze | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0451 | older woman | fire barrel | drizzle | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0452 | older woman | fire barrel | steady rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0453 | older woman | fire barrel | heavy rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0454 | older woman | fire barrel | monsoon storm | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0455 | older woman | fire barrel | after rain | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0456 | older woman | fire barrel | sea fog | close-up shot | look score humans | #FF8100 | height in range |
| RB003-CLW-0457 | older woman | lightning | clear | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0458 | older woman | lightning | humid haze | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0459 | older woman | lightning | drizzle | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0460 | older woman | lightning | steady rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0461 | older woman | lightning | heavy rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0462 | older woman | lightning | monsoon storm | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0463 | older woman | lightning | after rain | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0464 | older woman | lightning | sea fog | close-up shot | look score humans | #E5EAFF | height in range |
| RB003-CLW-0465 | older woman | moonlight | clear | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0466 | older woman | moonlight | humid haze | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0467 | older woman | moonlight | drizzle | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0468 | older woman | moonlight | steady rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0469 | older woman | moonlight | heavy rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0470 | older woman | moonlight | monsoon storm | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0471 | older woman | moonlight | after rain | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0472 | older woman | moonlight | sea fog | close-up shot | look score humans | #FFD0AA | height in range |
| RB003-CLW-0473 | older woman | emissive window | clear | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0474 | older woman | emissive window | humid haze | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0475 | older woman | emissive window | drizzle | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0476 | older woman | emissive window | steady rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0477 | older woman | emissive window | heavy rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0478 | older woman | emissive window | monsoon storm | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0479 | older woman | emissive window | after rain | close-up shot | look score humans | #FFB16D | height in range |
| RB003-CLW-0480 | older woman | emissive window | sea fog | close-up shot | look score humans | #FFB16D | height in range |

## A7. Device test cases

One hands-on test per reference phone class per district.

#### RB003-DEV-0001 — Look-test capture: Docks on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0002 — Look-test capture: Chawl Lanes on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0003 — Look-test capture: Old City on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0004 — Look-test capture: Fort on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0005 — Look-test capture: Glass Towers on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0006 — Look-test capture: Fish Market on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0007 — Look-test capture: Rail Yard on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0008 — Look-test capture: Sea Face on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0009 — Look-test capture: Tunnels on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0010 — Look-test capture: Hills on budget-2021 (4 GB, Mali-G52 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0011 — Look-test capture: Docks on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0012 — Look-test capture: Chawl Lanes on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0013 — Look-test capture: Old City on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0014 — Look-test capture: Fort on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0015 — Look-test capture: Glass Towers on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0016 — Look-test capture: Fish Market on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0017 — Look-test capture: Rail Yard on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0018 — Look-test capture: Sea Face on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0019 — Look-test capture: Tunnels on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0020 — Look-test capture: Hills on budget-2023 (4 GB, Adreno 610 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0021 — Look-test capture: Docks on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0022 — Look-test capture: Chawl Lanes on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0023 — Look-test capture: Old City on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0024 — Look-test capture: Fort on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0025 — Look-test capture: Glass Towers on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0026 — Look-test capture: Fish Market on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0027 — Look-test capture: Rail Yard on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0028 — Look-test capture: Sea Face on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0029 — Look-test capture: Tunnels on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0030 — Look-test capture: Hills on mid-2022 (6 GB, Adreno 619 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0031 — Look-test capture: Docks on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0032 — Look-test capture: Chawl Lanes on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0033 — Look-test capture: Old City on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0034 — Look-test capture: Fort on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0035 — Look-test capture: Glass Towers on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0036 — Look-test capture: Fish Market on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0037 — Look-test capture: Rail Yard on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0038 — Look-test capture: Sea Face on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0039 — Look-test capture: Tunnels on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0040 — Look-test capture: Hills on mid-2024 (8 GB, Mali-G68 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0041 — Look-test capture: Docks on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0042 — Look-test capture: Chawl Lanes on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0043 — Look-test capture: Old City on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0044 — Look-test capture: Fort on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0045 — Look-test capture: Glass Towers on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0046 — Look-test capture: Fish Market on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0047 — Look-test capture: Rail Yard on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0048 — Look-test capture: Sea Face on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0049 — Look-test capture: Tunnels on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0050 — Look-test capture: Hills on upper-mid-2024 (8 GB, Adreno 710 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0051 — Look-test capture: Docks on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0052 — Look-test capture: Chawl Lanes on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0053 — Look-test capture: Old City on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0054 — Look-test capture: Fort on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0055 — Look-test capture: Glass Towers on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0056 — Look-test capture: Fish Market on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0057 — Look-test capture: Rail Yard on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0058 — Look-test capture: Sea Face on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0059 — Look-test capture: Tunnels on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0060 — Look-test capture: Hills on flagship-2023 (12 GB, Adreno 740 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0061 — Look-test capture: Docks on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0062 — Look-test capture: Chawl Lanes on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0063 — Look-test capture: Old City on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0064 — Look-test capture: Fort on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0065 — Look-test capture: Glass Towers on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0066 — Look-test capture: Fish Market on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0067 — Look-test capture: Rail Yard on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0068 — Look-test capture: Sea Face on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0069 — Look-test capture: Tunnels on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.

#### RB003-DEV-0070 — Look-test capture: Hills on flagship-2025 (12 GB, Adreno 830 class)
- **Setup:** Release build; 10-minute warm-up; 01:30 heavy rain.
- **Steps:**
  1. Run the shot list for this district
  2. Record fps, p95, GPU ms and temperature
  3. Score the six criteria 0–10
  4. Attach screenshots to the milestone report
- **Expected:** All shots inside the tier budget; scores recorded in the scorecard.


## A8. How this chapter applies to each DRIFT story

| Story | Title | What this chapter requires |
|---|---|---|
| DR-001 | The incoming call and the window | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-002 | First-launch bootstrap: guest session, device profile, language, intro progress | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-003 | Run, the reveal and ENTER THE NIGHT | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-004 | Enter the Night: the door, the table, the mirror, the wall and the jacket | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-005 | Age, consent and street-name records with live checks | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-006 | Character record: appearance storage, selfie privacy and moderation | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-007 | The lane and the garage: learning to move and fight inside the story | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-008 | Tutorial progress, rewards and Meera's state on the server | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-009 | Meera, Container 3-17, the blackout and the last boat | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-010 | The hideout, the first life and the first live job | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-011 | Choosing a World: recommended, friends, new | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-012 | The Kalapur Times nightly recap and the 8 PM wake-up | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-013 | The crew HQ: a real place we upgrade and defend | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-014 | Crew offers and the trial job | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-015 | Tonight's plan and the role call | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-016 | The crew's first big night: the multi-stage heist match | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-017 | Heat, the wanted board and bounties | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-018 | Crew bank, loot payout and HQ upgrades | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-019 | Fight clubs and street races | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-020 | Lives: ranks and missions per life | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-021 | Siege of the Fort, every week | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-022 | The Drift night: the cataclysm set piece | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-023 | The final accusation: seeded truth, time-locks, escalating hints | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-024 | World history: hall of fame, statues, street names | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-025 | Climbing and ropes | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-026 | Crossing state: routes, camps, convoys, guides | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-027 | Survival: cold, oxygen, injuries, weather and avalanches | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-028 | Arrival in Al Sahra: desert, sandstorms, highways and the land rush on the ground | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-029 | The land rush: claims, holding and limits | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-030 | What carries over, and caravans between islands | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-031 | Two islands, one World: travel, the mountain forts and streaming regions | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-032 | Elections and bounded powers | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-033 | Kalapur after the Drift: changed districts and legends | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-034 | "While you were gone" and the guided Crossing | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-035 | Catch-up XP, newcomer protection and re-gear | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-036 | Mentorship | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-037 | Lava, gas and eruptions: the Ashfall Rift | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-038 | Truces and difficulty that scales | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-039 | Syndicate squads with real tactics | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-040 | Port Verona: boats, canals and masked-ball infiltration | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-041 | Family reputation and the hidden faction choice | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-042 | New clue types: art, music, family trees, tides | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-043 | Tides, diving and fights in water: the Drowned Shelf | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-044 | Cross-World arenas: registry, slots and results | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-045 | Shinrai, the vertical city: grapple, wall-run and zip-lines | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-046 | The Final Night | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-047 | The World's choice: the ending vote and outcome | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-048 | Legend Worlds and the new Chain carry-over | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-049 | The night clock on screen: sky, phases, the bell and the night report | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-050 | Phase engine, midnight events and the night report | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-051 | The contracts board and the Last Run | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-052 | The siege match: up to 100 players, engineering and fair spawns | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-053 | War board: declaration, score, treaties, fatigue | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-054 | Mercenaries and alliances | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-055 | The heist match: scouting nights, approaches, twists and the getaway | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-056 | Heist generator and solvability checker | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-057 | Hacking mini-games and the hacker life | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-058 | Police life: academy, patrol, arrest and crime scenes | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-059 | Evidence, warrants and case files | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-060 | The courtroom: trial flow, jury, verdict, appeal | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-061 | The prison: life inside | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-062 | Sentences, fines, bail and the redemption path | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-063 | Prison escapes and the manhunt | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-064 | Living as an Insider, and catching one | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-065 | Handlers, information items, traces and marked plans | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-066 | The accusation vote and the traitor mark | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-067 | The Night of Ten Thousand Lamps | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-068 | Event calendar, district states and rebuild rights | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-069 | The Grand Run, the Blackout, the Flood and the Purge | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-070 | Owning a property: fortify it, run it, defend it in a raid | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-071 | Business service: staff, upkeep, laundering, audits | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-072 | Economy monitor: caps, sinks, bankruptcy, market events | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-073 | The newspaper: investigate, write, publish | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-074 | Tip feed, rumours and the fame score | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-075 | Pirate radio and triangulation | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-076 | The shared safehouse and duo missions | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-077 | Partner status, two-key vault and shared Memory Book | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-078 | Partner safety: clean endings, blocks, controlling behaviour | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-079 | Syndicate life: codenames, cells and the operation planner | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-080 | Ranks, cells, influence map and the Board | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-081 | Villain bosses from real players | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-082 | Vanagiri: a new biome, rafting the gorge and new lives | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-083 | Chain types and the Drift vote | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-084 | Chain carry-over and the seeded cipher language | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-085 | League ruleset matches and referee tools | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-086 | Ladders, ratings and qualifiers | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-087 | Heist Race and Mystery Race | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-088 | The Last Job | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-089 | Houses, dossiers and apprentices | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |
| DR-090 | Iron Worlds and retired legends as mentors | Adds its new scenes to the shot list and passes screenshot, plausibility and budget checks |

