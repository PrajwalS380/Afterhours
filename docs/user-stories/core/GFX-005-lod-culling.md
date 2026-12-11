# GFX-005 — LOD & culling

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 1 | P0 | 🟡 Partly built | SYS-W3 | — |

## Story
As **the developer**, I want **LODs and culling**, so that **big scenes run on phones**.

## Why it matters
Draw calls and triangles are the phone bottleneck.

## Detailed flow
1. Tiered fade distances on map pieces.
2. LODs auto-generated in CI for real meshes.
3. Occluders in maps; draw-call budgets per tier.

## Acceptance criteria
- **AC1:** Real meshes get LODs automatically during import or CI.
- **AC2:** Maps have occluders that hide what can't be seen.
- **AC3:** Each tier has a draw-call budget checked by a test.
- **AC4:** Big maps load in parts (SYS-W3).

## Edge cases
| Case | Handling |
|---|---|
| Popping | Fade transitions |
| Missing LOD | CI fails |

## Safety, privacy & owner rules
- D-65: full realism first, automatic fallback; same gameplay on every tier (fairness).

## Tech notes
- `greybox_batch.gd`; Godot auto-LOD on import.

## Telemetry
Draw calls.

## Test plan
- Perf captures.

## Out of scope
Streaming (SYS-W3).

## Status
🟡 Partly built — Built: tiered fade distances and batching on map pieces (#14). Missing: auto-generated LODs, occluders and per-tier draw-call budgets for real meshes; streaming is SYS-W3.

## Gap plan (2026-12-11, D-1173)
**Realism.** AC4: split the Harbour into cells that load and unload around the player (SYS-W3) before maps get bigger. Whole list: `docs/plans/2026-12-gap-plan.md`.
