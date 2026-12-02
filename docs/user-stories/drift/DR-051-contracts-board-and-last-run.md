# DR-051 — The contracts board and the Last Run

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 17 — One night, hour by hour | Lead | B | P0 | DR-049, DR-050 (phase engine, caches data), DR-020 (lives), match servers (built), DR-017 (Heat) | D-83, D-94 |

> **Open (owner, before Stage B):** how long a night lasts in real time (every real evening 8 PM–4 AM, or repeating 2-hour nights with a daily Prime Night) — see `../REVIEW-2026-12.md` §6, D-55/D-83. This story uses city time, so it works either way; only the schedule changes.

## Story
As a **player with or without a crew**, I want **a board of short, solo-friendly contracts during the night and a
17-minute Last Run before LAST CALL with hidden cash caches and a Syndicate courier to chase**, so that **every hour of
the night has something worth doing, even if I only have 20 minutes**.

## Why it matters
Not everyone can join a 3-hour siege. Contracts give fast, meaningful action; the Last Run gives the night a final rush
that pulls everyone into the streets before the siren.

## Detailed flow
**Contracts board**
1. On the hideout phone and at job-givers: up to **3 contracts per player per night** (5–15 min each), scaled to the
   player's level and life: escort a hacker, recover a stolen car, photograph a deal, arrest a suspect (police),
   deliver a package through rival turf.
2. Each contract is a small mission on the live city servers (or a short instanced job), solo or with a duo.
3. Rewards: money, life XP, reputation; after 3 contracts, more are available but pay less (crew jobs pay more).

**The Last Run (3:00–3:16 AM)**
1. At 3:00 the radio: *"Last Run. Caches are out."* **6–10 caches** appear on the map (seeded locations, DR-050).
2. Opening a cache needs a **key** earned earlier that night (any contract, the midnight event, or a crew job).
3. A **Syndicate courier van** breaks for the city exit with cash; players chase it (vehicles, rooftops); stopping it
   drops cash and sometimes a clue.
4. Bounties double during the Last Run; police reinforcements patrol.
5. At 3:17 the LAST CALL siren: everyone extracts or loses what they carry.

## Acceptance criteria
- **AC1:** The board shows exactly the contracts offered by the server (DR-050) with type, time, risk, reward and life fit.
- **AC2:** A contract starts in ≤ 2 taps and completes within its stated time ±30%.
- **AC3:** After 3 contracts, further contracts show reduced pay (from data); crew jobs show their higher pay.
- **AC4:** Contract objectives run on authoritative servers; only authority bodies complete pick-ups and damage.
- **AC5:** At 3:00 the caches appear for everyone in the World at once; a cache opens only with that night's key.
- **AC6:** Max 2 caches per crew per night (DR-050 cap) is enforced server-side and shown on the map ("2/2 taken").
- **AC7:** The courier van follows a seeded route with escorts; stopping it drops cash and, with a chance, a clue.
- **AC8:** Bounty and police multipliers during the Last Run match the phase table.
- **AC9:** Everything is action: contracts never include "wait here" or idle tasks (D-94).
- **AC10:** Translations for all contract templates.

## Edge cases
| Case | Handling |
|---|---|
| A player logs in only at 3 AM | Caches need a key; a quick 5-min "key contract" is offered at 3:00 for late arrivals |
| Two crews reach the same cache | It's contested: holding it for 10 s opens it |
| The courier escapes | It drops nothing; a news item in the Times ("The van got away") |
| Contract target is a blocked player (police arrest) | Contracts never target a specific real player who has blocked or been blocked by the taker |

## Safety, privacy & owner rules
- Contracts never ask for outside-the-game actions; text from templates only.
- D-94: all action. In-game money only.

## Tech notes
- **Client (Lead):** contracts board UI on the hideout phone, contract mission scripts (`game/modes/contracts/`),
  caches and courier as live-city objects, map markers.
- **Server:** contract generation, cache seeds, caps (DR-050).

## Telemetry
Contracts per player per night; completion; Last Run participation; caches opened; courier stops.

## Test plan
- Bot sims for 3 contract types; a Last Run sim with bot crews and the courier.
- Server-side cap tests (with B's fakes).
- Translations; compile check.

## Out of scope
Phase engine and night report data (DR-050); the on-screen clock (DR-049).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P9: the courier van drives in real traffic with real routes.
