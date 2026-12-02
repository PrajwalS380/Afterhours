# DR-012 — The Kalapur Times nightly recap and the 8 PM wake-up

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 4 — The live city | Agent B | B | P0 | World event log W14, notifications.ts, push sender B-37, translations | D-68, D-48 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

> **Open (owner, before Stage B):** how long a night lasts in real time (every real evening 8 PM–4 AM, or repeating 2-hour nights with a daily Prime Night) — see `../REVIEW-2026-12.md` §6, D-55/D-83. This story uses city time, so it works either way; only the schedule changes.

## Story
As **a player opening the game in the evening**, I want **a short front page of what happened last night in my World and an optional 8 PM 'Kalapur is awake' notification**, so that **I feel the World lived while I was away and I know what's happening tonight**.

## Why it matters
The Times shows that real people changed the city, which is the core promise of a persistent World. The wake-up must be helpful, not pushy (healthy engagement D-48).

## Detailed flow
1. At dawn (4 AM city time) the server builds the **Times** from the World event log: district changes, clues found, big LAST CALL wipes, sieges, arrests, elections.
2. Per-player highlights are added: your crew's result, your bounty, a mention if you were in a headline event.
3. Templates in en/hi/Hinglish produce headlines; no free text from players except public names (street names).
4. At 8 PM city time (Prime Night by IST), opted-in players get one push: 'Kalapur is awake' + one line from tonight.
5. Quiet hours and the do-not-disturb setting (dnd.ts) are respected; max 1 wake-up per day.

## Acceptance criteria
- **AC1:** The Times contains only public World events; no chats, dates, reports or private data.
- **AC2:** Each edition is stored per World per night and readable by its players.
- **AC3:** Personal highlights are visible only to that player.
- **AC4:** Headlines come from templates with variables; all templates translated.
- **AC5:** The wake-up push is sent only with consent, at most once per day, never in quiet hours.
- **AC6:** No streak or guilt wording in any push.
- **AC7:** Generation runs within the maintenance budget (B-28 cron) and is resumable.
- **AC8:** Editions older than 30 days are deleted (privacy and storage).

## Edge cases
| Case | Handling |
|---|---|
| Quiet night with few events | A shorter edition with Syndicate rumours and tonight's event |
| Player named in a headline doesn't want it | Players can opt out of being named; they appear as 'a crew member' |
| Push service off (B-37 off) | Times still shows on open |

## Safety, privacy & owner rules
- Public data only; opt-out of being named.
- Healthy engagement: one push max, consent, quiet hours.

## Tech notes
- `server/src/world/times.ts`: `times_get`, a builder run by the nightly maintenance; templates in `SOC_MESSAGES` style tables.

## Telemetry
Times opens, time on page, push opt-in and open rates, opt-outs from naming.

## Test plan
- `world_times.test.js`: privacy filters, personal highlights, template rendering in 3 languages, push limits and quiet hours, retention.

## Out of scope
The front-page UI (DR-010); the night phase engine (DR-050).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P9 living city: headlines come from real World events, so the city's story is real, not scripted.
