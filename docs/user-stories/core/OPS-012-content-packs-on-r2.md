# OPS-012 — Content packs on R2

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 4 | P1 | ⬜ Not started | OPS-002 | D-02 |

## Story
As **a player**, I want **maps and cosmetics to download separately**, so that **the first install is small and fast**.

## Why it matters
Indian players often have limited storage and data; a big first download loses them.

## Detailed flow
1. Content is split into packs (maps, cosmetics, voices) with a manifest (version, size, checksum).
2. The app downloads packs on demand, Wi-Fi-only by default for big ones.
3. Interrupted downloads resume; checksums are verified before use.
4. Packs are hosted on a free/cheap object store (R2) after owner approval.

## Acceptance criteria
- **AC1:** The base APK is under 150 MB.
- **AC2:** Each pack has a version and checksum in a manifest; a pack with a wrong checksum is never used.
- **AC3:** An interrupted download resumes where it stopped.
- **AC4:** Big packs download only on Wi-Fi unless the player changes it.
- **AC5:** Hosting cost is approved before launch (D-02).

## Edge cases
| Case | Handling |
|---|---|
| Storage full | Clear message; offer to remove unused packs |
| Corrupt pack | Re-download that pack only |

## Safety, privacy & owner rules
- Downloads over HTTPS only.

## Tech notes
- Godot `ProjectSettings.load_resource_pack`; `tools/packs/` builder (new).

## Telemetry
Pack download success, time, abandon rate.

## Test plan
- Checksum and resume tests; APK size check in CI.

## Out of scope
Streaming within a session (SYS-W3).

## Status
⬜ Not started — Stage 4

## Gap plan (2026-12-11, D-1173)
**Owner.** AC5: recommended host is the Cloudflare R2 free tier (10 GB, no egress fees, ₹0). Owner says yes and creates the bucket. Whole list: `docs/plans/2026-12-gap-plan.md`.
