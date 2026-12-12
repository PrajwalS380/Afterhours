# LC-002 — Harbour District art pass

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 2 | P0 | 🟡 Partly built | LC-001, SYS-W4 | D-60, D-65 |

## Story
As **a player**, I want **Harbour District to look like a realistic rainy city at night**, so that **it feels premium**.

## Why it matters
Realism is the product promise.

## Detailed flow
1. Each sector gets the R3 recipe: CC0 materials with the wet master shader, props, sodium/neon lights, rain, fog, probes.
2. Medium/High get reflections and lightning; Low gets simplified versions.
3. Hero renders per sector for owner review.

## Acceptance criteria
- **AC1:** Neon, wet reflections, rain, fog, lightning on Medium/High; simplified on Low.
- **AC2:** Frame budgets met (GFX-003).
- **AC3:** Owner approves hero renders.
- **AC4:** CC0 assets with licence records.

## Edge cases
| Case | Handling |
|---|---|
| Asset missing | Scene skips it; CI passes |
| Moiré on metal walls | Mipmaps + VRAM compression on import |

## Safety, privacy & owner rules
- Fictional signs only.

## Tech notes
- `game/scenes/hero_docks/` (R3), `game/art/shaders/kalapur_surface.gdshader`, `tools/assets/polyhaven_fetch.py`.

## Telemetry
Frame time per sector.

## Test plan
- `tests/tools/hero_render.tscn`; perf captures.

## Out of scope
New districts (SYS-W4).

## Status
🟡 Partly built — Built: Docks hero block (#193, R3). Missing: the other Harbour sectors (SYS-W4).

## Gap plan (2026-12-11, D-1173)
**Realism.** Art passes sector by sector after the Docks: Old Port, Fish Market, Container Yard, Cliffs (SYS-W4). Whole list: `docs/plans/2026-12-gap-plan.md`.
