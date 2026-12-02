# DR-050 — Phase engine, midnight events and the night report

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 17 — One night, hour by hour | Agent B | B | P0 | World service W1, World event log W14, DR-049, DR-051 | D-83 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **the World**, I want **a server night clock with phases defined as data, a midnight event chosen from a pool, Last Run caches, and a night report per player at dawn**, so that **every night has the same reliable rhythm for everyone and can be tuned without code changes**.

## Why it matters
The night rhythm (D-83) is the backbone of live play. It must be authoritative, resumable and data-driven.

## Detailed flow
1. Night clock per World (D-201, Confirmed): city nights (8 PM → 4 AM city time) last about 2 real hours (default 120 min, seeded 90–150) and run back to back all day; the night that covers 8–10 PM IST is the **Prime Night** with the biggest events. Big scheduled events (Fort siege, Drift, Final Night) are booked on Prime Nights.
2. Phase table (data): times, price modifiers, police strength, reward and Heat multipliers, event odds.
3. Midnight event pool (30+ types) with seeded location; no repeat within 5 nights; never inside an HQ; announced 2 min ahead, location 30 s ahead.
4. Last Run: 6–10 cache locations seeded at 3:00; max 2 per crew; key requirement.
5. Contracts generation for DR-051 (3 per player per city night, scaled by level/life; pay drops after 6 contracts in one real day).
6. Dawn: the night report per player from the event log; stored for 7 days.

## Acceptance criteria
- **AC1:** City time is computed identically on every server from the World's clock record.
- **AC2:** The phase table is data with validation; changes apply from the next night.
- **AC3:** Event selection obeys the no-repeat and placement rules (tested over 1,000 nights).
- **AC4:** Caps and keys enforced server-side.
- **AC5:** Night reports contain only the player's own and public data.
- **AC6:** The clock survives restarts (state from storage).

## Edge cases
| Case | Handling |
|---|---|
| Clock config change mid-night | Applies next night |
| Too few players for an event | Smaller event variant |

## Safety, privacy & owner rules
- Privacy in reports.

## Tech notes
- `server/src/world/night.ts`: `night_state`, `night_contracts`, `night_report`, event selection in maintenance or a scheduled tick.

## Telemetry
Event participation, contract completion, report views.

## Test plan
- `world_night.test.js`: time mapping, phase table validation, event rules over many nights, caps, report privacy.

## Out of scope
On-screen clock (DR-049); contracts board and Last Run gameplay (DR-051).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P9: events come from real World state, not fixed scripts.
