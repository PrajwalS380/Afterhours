# SYS-C10 — Multi-island World: two regions, one World

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| C10 (vision §19.4) | Agent B (builds; Lead approved) | C | P0 | SYS-W1, SYS-W10, DR-030 caravans | D-75, D-02 |

## Story
As a **player whose World now has Kalapur and Al Sahra**, I want **to travel between them and have both islands keep
living**, so that **the World grows instead of resetting**.

## Why it matters
After the first Drift a World has two regions with their own state, servers and economy.

## Detailed flow
1. A World gains **regions**; each region has districts, weather, economy and its own match server pool.
2. A character is in one region at a time; travel takes in-game time (DR-031) and moves the character record's region.
3. Cross-region effects only through defined links: caravans (DR-030), elections (DR-032), the event log.
4. Costs: more match servers → priced first (D-02).

## Acceptance criteria
- **AC1:** Priced capacity plan approved before build.
- **AC2:** A character can't be in two regions; travel is atomic (versioned write).
- **AC3:** Each region's tick runs independently; one failing doesn't stop the other.
- **AC4:** The World map and hideout phone show both regions from one snapshot (SYS-W1), with no data from the region the player can't see in detail.

## Edge cases
| Case | Handling |
|---|---|
| Travel interrupted by disconnect | Travel completes server-side; player resumes at the destination |
| One region's servers are down | Travel into it is paused with a clear message; players already there keep playing on other servers when they return |

## Safety, privacy & owner rules
Same as SYS-W1.

## Tech notes
`server/src/world/regions.ts`; matchmaking routes by region.

## Telemetry
Population per region, travel counts, cross-region trade.

## Test plan
Atomic travel test, independent tick test.

## Out of scope
Streaming between islands in one session (DR-031 handles travel scenes).
