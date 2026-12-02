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
- **AC1:** LODs auto-generated.
- **AC2:** Occluders.
- **AC3:** Draw-call budgets.
- **AC4:** Streaming (SYS-W3).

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
🟡 Partly built — culling #14; streaming in SYS-W3
