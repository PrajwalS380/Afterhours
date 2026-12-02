# CON-002 — Afterparty interactions

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 11 Afterparty & connections | Lead (app/game server) + Agent B (server) | 2 | P1 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **to toast, wave and high-five**, so that **I can be friendly without typing**.

## Why it matters
Low-risk interaction.

## Detailed flow
1. Emotes in the Afterparty.
2. Paired interactions need acceptance.

## Acceptance criteria
- **AC1:** Toast, wave, high-five.
- **AC2:** Paired need acceptance.
- **AC3:** Rate limit.
- **AC4:** Blocked can't interact.

## Edge cases
| Case | Handling |
|---|---|
| Ignored paired emote | Expires |
| Spam | Cooldown |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `afterparty.ts` (`afterparty_react`).

## Telemetry
Emote use.

## Test plan
- `test_afterparty.gd`.

## Out of scope
Voice in the Afterparty; free text bubbles.

## Status
🟡 Partly built — Built: fixed emotes in the Afterparty (#93). Missing: paired interactions that need the other person to accept (high-five).
