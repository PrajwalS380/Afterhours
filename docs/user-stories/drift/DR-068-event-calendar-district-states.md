# DR-068 — Event calendar, district states and rebuild rights

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 23 — City-wide war nights | Agent B | B–C | P1 | World service W1, DR-067, DR-069, DR-029 | D-89 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Order note:** district states work in Stage B without land claims; DR-029 (Stage C) adds claim-related states later.

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **the World**, I want **a yearly event calendar, seeded disasters and Purges, district states and rebuild rights that crews fight for**, so that **event nights happen reliably and change the city in lasting ways**.

## Why it matters
Events and disasters need scheduling, safety switches and persistent consequences.

## Detailed flow
1. Calendar per World: Lamps nights, Grand Run season, Blackouts; seeded disasters (about 1 per month) and Purges.
2. Warnings: announced events days ahead; surprise disasters 5 min ahead.
3. District states: normal, flooded, burnt, contested, rebuilding, rebuilt.
4. Rebuild rights: a contested district's rights go to the crew winning a control-point contest; rights expire if not built within 7 days.
5. Admin pause switch for real-world disasters.

## Acceptance criteria
- **AC1:** Calendar and seeds per World; deterministic.
- **AC2:** District state changes are versioned and logged; clients get the state from the World service.
- **AC3:** Rebuild rights contest uses claim rules (DR-029).
- **AC4:** Pause switch stops new disaster events immediately.
- **AC5:** Event outcomes (perks, penalties) applied atomically.

## Edge cases
| Case | Handling |
|---|---|
| Two events overlap | Calendar prevents overlaps except designed combos |
| Crew wins rights and disbands | Rights return to contest |

## Safety, privacy & owner rules
- Sensitivity pause.

## Tech notes
- `server/src/social/calendar.ts`, `districts.ts`.

## Telemetry
Events run, participation, states over time.

## Test plan
- `social_calendar.test.js`: scheduling, pause switch, state machine, rights expiry.

## Out of scope
Event gameplay (DR-067, DR-069).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P3: district states use real damage materials (soot, flood lines, rubble).
