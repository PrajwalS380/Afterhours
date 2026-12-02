# CBT-005 — Downed, revive & bleed out

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 08 Combat & movement | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a duo**, I want **to revive my partner**, so that **we rely on each other**.

## Why it matters
Duo bond is the social core.

## Detailed flow
1. 0 HP → downed (crawl).
2. Partner holds REVIVE for 5 s.
3. Bleed out after 30 s; finishing blow possible.
4. Team wipe when both are down.

## Acceptance criteria
- **AC1:** Timings as listed.
- **AC2:** Contextual REVIVE button.
- **AC3:** Team wipe rule.
- **AC4:** Same rules for bots.

## Edge cases
| Case | Handling |
|---|---|
| Reviver shot | Revive cancels |
| Both downed | Wipe |

## Safety, privacy & owner rules
- No graphic content.

## Tech notes
- `game/sim/vitals.gd`, `player_body.gd`.

## Telemetry
Revives per match.

## Test plan
- `test_vitals.gd`.

## Out of scope
—

## Status
✅ Built — #10
