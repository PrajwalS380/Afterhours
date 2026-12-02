# DR-086 — Ladders, ratings and qualifiers

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 29 — The League of Worlds | Agent B | C–D | P1 | DR-085, DR-087, matchmaking.ts | D-97, D-02 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a competitive crew**, we want **a World ladder, a League rating, city leagues by region (India first), college leagues for verified 18+ students and fair qualifier slots**, so that **there is a clear, fair path from our World to the national final**.

## Why it matters
Structure makes competition meaningful and keeps big Worlds from dominating.

## Detailed flow
1. World ladders from verified results (wars, heists, sieges, Case File speed).
2. League rating (Elo-style) per crew, separate from World ranks.
3. Slots per World: 2 + open qualifiers.
4. City leagues by player region; college leagues require 18+ and student verification (method decided with the owner; may cost).
5. Season length 3 months.

## Acceptance criteria
- **AC1:** League results never touch World ranks or economies.
- **AC2:** Rating math deterministic and tested.
- **AC3:** Slots enforced.
- **AC4:** College leagues verify 18+ (no minors anywhere).
- **AC5:** Costs flagged before starting (D-02).

## Edge cases
| Case | Handling |
|---|---|
| Crew changes roster mid-season | Roster lock rules |
| Region spoofing | Region from match ping history |

## Safety, privacy & owner rules
- 18+ only.

## Tech notes
- `server/src/social/league.ts`.

## Telemetry
Participation by region, rating spread.

## Test plan
- `social_league.test.js`: rating, slots, isolation, roster locks.

## Out of scope
Match rules (DR-085, DR-087).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
