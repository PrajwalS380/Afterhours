# DR-029 — The land rush: claims, holding and limits

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 10 — Al Sahra | Agent B | C | P0 | World service W1, crews, DR-028 | D-74 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a crew arriving in Al Sahra**, we want **control points we can claim, hold for several nights to make permanent, and build on, with limits so no mega-crew takes everything**, so that **the land rush is exciting and fair for crews of every size**.

## Why it matters
Claims are the core of the new island's economy and politics. They need atomic ownership, holding rules, limits and waves of new land.

## Detailed flow
1. Districts open in **waves** over the first weeks; each has control points with build slots (HQ, shop, garage, safehouse).
2. Claim: plant a flag (60 s hold, DR-028) → 'claimed'; hold it for **N nights** (data) against contests → 'permanent'.
3. Upkeep per night per point; unpaid upkeep → claim weakens and expires.
4. Limits: max points per crew and per alliance; rebel bonuses for small crews attacking big holders.
5. Ties: if two crews complete a plant at the same moment, the versioned write decides; the loser gets a short protection window elsewhere.

## Acceptance criteria
- **AC1:** Ownership changes use versioned writes; no double owners.
- **AC2:** Holding counters advance per night only if the crew defended or wasn't attacked successfully.
- **AC3:** Upkeep is charged from the crew bank; failures logged and expiry applied.
- **AC4:** Crew and alliance limits enforced at claim time.
- **AC5:** Waves open on schedule (data) and are announced.
- **AC6:** Unclaimed 'wild' zones always exist.
- **AC7:** All changes in the World log.

## Edge cases
| Case | Handling |
|---|---|
| Crew disbands holding points | Points become unclaimed after 1 night |
| Ping advantage disputes | Server-authoritative timers |

## Safety, privacy & owner rules
- No real money; fair limits.

## Tech notes
- `server/src/social/claims.ts`: `claim_plant` (server-to-server from match), `claim_status`, upkeep in maintenance.

## Telemetry
Claims per crew; concentration index; expiries; waves.

## Test plan
- `social_claims.test.js`: race of two plants, holding rules, upkeep, limits, waves.

## Out of scope
Arrival and desert gameplay (DR-028).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
