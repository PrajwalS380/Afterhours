# SYS-C9 — Al Sahra map: desert city, highways and claimable districts

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| C9 (vision §19.4) | Lead (+ art, priced first) + Agent B (claims, DR-029) | C | P0 | SYS-W3, SYS-W4 recipe, SYS-C4 (sandstorms), SYS-W12 vehicles | D-74, D-02 |

## Story
As a **player arriving after the Drift**, I want **a new desert island city (old souks, glass towers, highways,
dunes, oil fields)**, so that **the land rush has a real place to fight over**.

## Why it matters
Al Sahra is the second island (DR-028…030). Its districts are what crews claim.

## Detailed flow
1. Districts built with the SYS-W4 recipe; desert materials, heat haze, sandstorm visuals (SYS-C4).
2. **Claimable control points** with build slots placed per district (DR-029 rules).
3. Highways sized for vehicles (SYS-W12) and caravans (DR-030).
4. Hero render set for owner review.

## Acceptance criteria
- **AC1:** Priced art plan approved first (D-02).
- **AC2:** Every control point reachable by at least 3 routes; map_check passes.
- **AC3:** Streaming and frame budgets met.
- **AC4:** Fictional names and an invented local culture; no real-country flags or brands.

## Edge cases
| Case | Handling |
|---|---|
| Vehicles stuck in dunes | Soft-sand zones are marked and recoverable |
| Long sightlines across the desert hurt budget phones | View distance by tier; far players shown as markers (same rule as SYS-W3) |

## Safety, privacy & owner rules
Respectful, fictional culture; no real religious sites as combat areas.

## Tech notes
`game/scenes/al_sahra/`.

## Telemetry
District traffic, claim fights per point.

## Test plan
map_check, streaming walk, hero renders, claim-point reachability.

## Out of scope
Claim rules (DR-029).
