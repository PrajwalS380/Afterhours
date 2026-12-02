# DR-080 — Ranks, cells, influence map and the Board

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 27 — The Syndicate career | Agent B | C–D | P1 | DR-041, DR-079, DR-039, World service W1 | D-95 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Order note:** cells and influence work in Stage C without family reputation; DR-041 (Stage D) adds it later.

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **the Syndicate system**, I want **secret ranks, cell-blind membership, operations with a beatability check, district influence and a Board of the top 5**, so that **the villain career is deep, secret and always beatable**.

## Why it matters
This is the server engine for DR-079/081; secrecy and fairness are critical.

## Detailed flow
1. Ranks: Runner, Operative, Lieutenant, Cell Leader, Board (top 5 per World per season).
2. Cells max 8; membership lists only visible to the Cell Leader and moderators.
3. Operations: 2 per cell per week; beatability check (a counter path exists); repeated targeting limits.
4. Influence per district 0–100, cap 70 unless the Resistance is absent for a week; effects on costs, squads, police strength.
5. Exposure: 5× bounty; cell burnt; rank −1. Defection with evidence.

## Acceptance criteria
- **AC1:** Membership secrecy in all payloads (tests).
- **AC2:** Operation limits and beatability enforced.
- **AC3:** Influence math and caps as data.
- **AC4:** Board computed at season end; consent flags for boss conversion stored (DR-081).
- **AC5:** Exposure and defection flows atomic.

## Edge cases
| Case | Handling |
|---|---|
| Cell Leader inactive | Next rank takes over after 7 days |
| Influence stuck at cap | Resistance bonus missions |

## Safety, privacy & owner rules
- Fictional society; no real extremist imagery.

## Tech notes
- `server/src/social/syndicate.ts`.

## Telemetry
Ranks, operations, influence, exposures.

## Test plan
- `social_syndicate.test.js`: secrecy, limits, influence, board, exposure.

## Out of scope
Client planner (DR-079).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
