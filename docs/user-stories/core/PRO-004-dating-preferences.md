# PRO-004 — Dating preferences

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 05 Profile & discovery | Lead (app) + Agent B (server) | 3 | P0 | 🟡 Partly built | — | D-130 |

## Story
As **an adult**, I want **to set my gender identity, who I'm interested in, age range and region**, so that **date connections only come from people who match both ways**.

## Why it matters
Two-way matching avoids unwanted approaches.

## Detailed flow
1. Private preferences: identity (inclusive + self-describe), interested in, age range, region.
2. Two-way match required for date connections.
3. Never shown to other players.

## Acceptance criteria
- **AC1:** Inclusive options + self-describe.
- **AC2:** All fields private.
- **AC3:** Two-way match enforced.
- **AC4:** Age range uses the verified date of birth.

## Edge cases
| Case | Handling |
|---|---|
| Preferences changed | Existing connections unaffected |
| Empty match pool | Clear message |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `discovery.ts`.

## Telemetry
Pool sizes (aggregated).

## Test plan
- Two-way match tests.

## Out of scope
Dating gate (SAF-008).

## Status
🟡 Partly built — Built: server preferences and two-way match (#94). Missing: dating gate, which needs SAF-008.

## Gap plan (2026-12-11, D-1173)
**Ready, off.** Waits for the dating gate (SAF-008 plan): the gate is built with the manual-review fallback, then Dates opens to verified players. Whole list: `docs/plans/2026-12-gap-plan.md`.
