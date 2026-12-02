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
- **AC1:** Compression on all textures.
- **AC2:** Per-tier sizes.
- **AC3:** APK < 150 MB.
- **AC4:** Import settings checked in CI.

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
—

## Status
🟡 Partly built — VRAM compression + mipmaps fixed for CC0 textures (#193)
