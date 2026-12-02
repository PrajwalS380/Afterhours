# SYS-W14 — World event log and "While you were gone"

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| W14 (vision §19.3) | Agent B (builds; Lead approved) | B | P0 | SYS-W1 | D-56, D-76 |

## Story
As a **player coming back after a few nights**, I want **a short story of what happened in my World while I was
away**, and as **the game**, I want **every important World change recorded once**, so that **recaps, history,
audits and rollbacks all use the same truth**.

## Why it matters
The Kalapur Times (DR-012), hall of fame (DR-024), tip feed (DR-074), dossiers (DR-089) and rollbacks all read from it.

## Detailed flow
1. Every World change is an **event**: `{eventId, worldId, night, time, type, actors[], data, visibility}`.
   Visibility: public, crew, private, staff.
2. Events are append-only; corrections are new events.
3. **Recaps:** after ≥ 2 real days away, a short recap card (max 6 items, public + own crew events, most important first);
   after ≥ 14 days away, the full "While you were gone" sequence (DR-034) built from the same events.
4. Retention: detailed events 90 days; daily summaries forever (small); Legend snapshots at season end (DR-048).

## Acceptance criteria
- **AC1:** No chat text, private messages, dating data or personal data in events.
- **AC2:** Visibility enforced in every read RPC (test per visibility level).
- **AC3:** Recap builds in < 300 ms; translated templates (en/hi/Hinglish).
- **AC4:** Storage growth estimate per 1,000 players fits the approved server (SYS-W1 AC1).

## Edge cases
| Case | Handling |
|---|---|
| Player banned | Their name in public events becomes "a former player" |
| Event about a blocked player | Shown in recaps without their name for the blocker |

## Safety, privacy & owner rules
DPDP: no personal data; account deletion removes the player's name from events.

## Tech notes
`server/src/world/events.ts`; Postgres table with index on (worldId, night).

## Telemetry
Events/night by type, recap opens.

## Test plan
Visibility tests, recap snapshot tests, deletion test.

## Out of scope
The Times layout (DR-012), the client recap screen (DR-034).
