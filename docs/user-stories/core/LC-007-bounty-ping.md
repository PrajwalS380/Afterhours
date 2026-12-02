# LC-007 — Bounty ping

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P1 | ✅ Built | — | — |

## Story
As **a player**, I want **the richest duo revealed now and then**, so that **leaders are hunted**.

## Why it matters
Prevents camping with Cash.

## Detailed flow
1. From minute 6, every 90 s, the server finds the duo carrying the most Cash.
2. That duo is pinged on everyone's map for 6 s and everyone gets a "BOUNTY" message with their names and Cash.

## Acceptance criteria
- **AC1:** The bounty ping starts at minute 6 and repeats every 90 s (from config).
- **AC2:** The ping shows on the map for 6 s only.
- **AC3:** The pinged duo is the one carrying the most Cash.
- **AC4:** Bot duos can be the bounty duo.

## Edge cases
| Case | Handling |
|---|---|
| Tie | Only one duo is pinged (the first found with the most Cash) |
| Richest extracted | Next richest |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional names only; no gambling (D-93).

## Tech notes
- `last_call_rules.gd`.

## Telemetry
Bounty duo survival.

## Test plan
- Rules tests.

## Out of scope
Player bounties in the World (DR-017).

## Status
✅ Built — #13
