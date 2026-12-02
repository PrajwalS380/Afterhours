# LC-008 — Extraction windows

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P0 | ✅ Built | — | — |

## Story
As **a player**, I want **limited-seat extractions**, so that **escaping is a contested climax**.

## Why it matters
Extraction is the win condition.

## Detailed flow
1. Boat (2), helicopter (2), metro (4) with timed windows from minute 8.
2. Stand in the zone 5 s to take a seat.
3. Final metro at Last Call.

## Acceptance criteria
- **AC1:** Seats checked by the server.
- **AC2:** Extracted players leave safely.
- **AC3:** Windows as config.
- **AC4:** CI sim needs an extraction across seeds 11 and 7.

## Edge cases
| Case | Handling |
|---|---|
| Seats full | Wait for the next window |
| Partner not in zone | Can leave alone |

## Safety, privacy & owner rules
- Server-authoritative (T-26); fictional names only; no gambling (D-93).

## Tech notes
- `last_call_rules.gd`.

## Telemetry
Extraction rate.

## Test plan
- `last_call_sim` with `--allow-wipe`.

## Out of scope
Clue securing on extraction (SYS-M3).

## Status
✅ Built — #12
