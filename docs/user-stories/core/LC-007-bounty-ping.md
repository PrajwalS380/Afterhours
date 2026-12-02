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
2. That duo is pinged on everyone's map for 6 s and sees a warning.

## Acceptance criteria
- **AC1:** Timing as config.
- **AC2:** Brief ping only.
- **AC3:** Based on carried Cash.
- **AC4:** Works for bots.

## Edge cases
| Case | Handling |
|---|---|
| Tie | Both pinged |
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
—

## Status
✅ Built — #13
