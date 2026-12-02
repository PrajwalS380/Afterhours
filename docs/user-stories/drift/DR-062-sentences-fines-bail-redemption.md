# DR-062 — Sentences, fines, bail and the redemption path

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 21 — Jail, escape and redemption | Agent B | B | P1 | DR-060, DR-061, DR-017, economy.ts | D-87 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a convicted player**, I want **a short sentence that counts even when I'm offline, the option to pay a fine instead, bail before trial, and a redemption path if I want to change**, so that **losing hurts in the story but never ruins my evening**.

## Why it matters
Sentences must be meaningful but capped. Money sinks (fines, bail) help the economy; redemption gives a story arc.

## Detailed flow
1. Sentence = severity × repeat factor (data), capped at 60 real minutes.
2. Time counts while offline.
3. Fine to skip = 1.5× the court fine (rises with repeat offences).
4. Bail before trial = 2× the fine; refunded if acquitted or at trial if present.
5. Work time off up to 30% (DR-061).
6. Redemption path: 5 clean nights + community jobs → Heat reduced for life and a police academy option.

## Acceptance criteria
- **AC1:** Sentence math and caps are data; never above 60 min.
- **AC2:** Timers persist across restarts and offline time.
- **AC3:** Fines and bail are in-game money sinks with ledger entries.
- **AC4:** Bail refund rules applied automatically.
- **AC5:** Redemption progress tracked and reset by new crimes.
- **AC6:** Escapes (DR-063) and failed escapes adjust time within the cap.

## Edge cases
| Case | Handling |
|---|---|
| Player can't afford the fine | They serve the time |
| Server restart during release | Release applied on next load |

## Safety, privacy & owner rules
- No harmful prison content (DR-061).

## Tech notes
- `server/src/social/justice.ts`: `sentence_get`, `fine_pay`, `bail_post`, `redemption_status`.

## Telemetry
Serve vs pay rates, average sentences, redemption completions.

## Test plan
- `social_justice.test.js`: math, caps, offline time, bail refunds, redemption reset.

## Out of scope
Prison life (DR-061).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
