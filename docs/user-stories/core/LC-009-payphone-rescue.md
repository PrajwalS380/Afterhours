# LC-009 — Payphone Rescue

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P1 | ✅ Built | — | D-39 |

## Story
As **a duo**, I want **to bring my partner back once**, so that **heroic comebacks are possible**.

## Why it matters
Memorable moments and duo bond.

## Detailed flow
1. Pick up partner's tag.
2. 10 s call at one of 6 payphones.
3. Partner returns with a sidearm; once per match.

## Acceptance criteria
- **AC1:** Once per match.
- **AC2:** 10 s call.
- **AC3:** Partner returns with sidearm and 15 rounds.
- **AC4:** Server-authoritative.

## Edge cases
| Case | Handling |
|---|---|
| Interrupted call | Restart |
| Tag lost | Rescue impossible |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional names only; no gambling (D-93).

## Tech notes
- `last_call_rules.gd`.

## Telemetry
Rescues.

## Test plan
- Rules tests.

## Out of scope
—

## Status
✅ Built — #13
