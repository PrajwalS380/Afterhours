# OPS-003 — CI: release AAB with signing

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 2 | P1 | ⬜ Not started | OPS-002 | D-02, D-21 |

## Story
As **the owner**, I want **signed release bundles (AAB) built by CI**, so that **I can upload the game to Google Play when we are ready**.

## Why it matters
Google Play requires a signed AAB with an increasing version code. Doing it in CI keeps the keystore off phones and laptops.

## Detailed flow
1. The owner buys the Play Console account near Stage 2 (approval, D-02) and creates an upload keystore.
2. The keystore and passwords are stored as GitHub encrypted secrets.
3. Pushing a tag `v*` runs the release workflow: tests → export AAB → sign → artifact.
4. The version code is computed from the tag/run number so it always increases.

## Acceptance criteria
- **AC1:** The keystore is never committed or printed; only GitHub secrets hold it.
- **AC2:** Tag `v*` produces a signed AAB artifact.
- **AC3:** Version code increases automatically every release.
- **AC4:** A release build has debug tools and dev sign-in switched off.
- **AC5:** The workflow fails clearly if secrets are missing.

## Edge cases
| Case | Handling |
|---|---|
| Keystore lost | Play App Signing keeps the app key; upload key can be reset via Play support |
| Tag pushed by mistake | Release not uploaded automatically; owner uploads by hand |

## Safety, privacy & owner rules
- Release builds contain no dev-only device sign-in (D-27).
- Cost: Play Console one-time fee needs owner approval (D-02).

## Tech notes
- New workflow `.github/workflows/release.yml`; export preset "Android Release".

## Telemetry
Release count, AAB size.

## Test plan
- Dry run with a throwaway keystore on a test tag.

## Out of scope
Uploading to Play automatically (manual at first).

## Status
⬜ Not started — waits for the Play Console purchase near the end of Stage 2 (owner approval, D-02).

## Gap plan (2026-12-11, D-1173)
**Ready, off.** The Lead writes the release workflow (signed AAB) and tests it with a throwaway key. It runs only when the owner adds the real signing secrets, near Stage 2 with Play Console (owner approval, one-time cost). Whole list: `docs/plans/2026-12-gap-plan.md`.
