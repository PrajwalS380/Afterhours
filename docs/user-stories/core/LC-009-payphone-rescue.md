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
- **AC1:** A partner can be rescued at most once per match.
- **AC2:** The rescue call takes 10 s at a payphone while holding the partner's tag.
- **AC3:** The rescued partner returns with a sidearm and 15 rounds.
- **AC4:** The server decides when a rescue succeeds.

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
Revives (CBT-005).

## Status
✅ Built — #13
