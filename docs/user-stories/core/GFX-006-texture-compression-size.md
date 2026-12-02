# GFX-006 — Texture compression & size

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 2 | P1 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **a small download**, so that **I don't waste data**.

## Why it matters
Data costs.

## Detailed flow
1. ASTC/VRAM compression with mipmaps.
2. Per-tier texture sizes.
3. Base APK < 150 MB (OPS-012 packs).

## Acceptance criteria
- **AC1:** Every texture uses VRAM compression with mipmaps.
- **AC2:** Each tier loads textures at its own size.
- **AC3:** The base APK is under 150 MB.
- **AC4:** CI checks import settings.

## Edge cases
| Case | Handling |
|---|---|
| Normal maps compressed wrongly | Normal-map flag |
| Missing mipmaps (moiré) | CI check |

## Safety, privacy & owner rules
- D-65: full realism first, automatic fallback; same gameplay on every tier (fairness).

## Tech notes
- `.import` settings; `tools/assets/polyhaven_fetch.py`.

## Telemetry
APK size.

## Test plan
- APK size check; import-settings check.

## Out of scope
Download packs (OPS-012).

## Status
🟡 Partly built — Built: VRAM compression + mipmaps for CC0 textures (#193). Missing: per-tier texture sizes and a CI check of import settings and APK size.
