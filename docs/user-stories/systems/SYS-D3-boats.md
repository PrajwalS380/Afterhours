# SYS-D3 — Boats and canals

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| D3 (vision §19.5) | Lead | D | P1 | SYS-W12 vehicles, water/tides (D2, DR-043) | D-78, T-19 |

## Story
As a **player in Port Verona or on the Drowned Shelf**, I want **to steer boats through canals and open water,
chase and be chased**, so that **water cities are as playable as streets**.

## Why it matters
Port Verona (DR-040) and the Drowned Shelf (DR-043) depend on boats; the first-night "last boat" (DR-009) uses a
scripted boat earlier.

## Detailed flow
1. Boat types: dinghy, canal boat, speedboat (fictional).
2. Buoyancy model (simple points sampling a wave/tide height function shared by server and client).
3. Same InputCommand vehicle path as SYS-W12 (T-19).
4. Passengers shoot; boats take damage and sink.

## Acceptance criteria
- **AC1:** Wave function is deterministic and identical on server and client.
- **AC2:** Online smoke with two boats at 150 ms without visible rubber-banding.
- **AC3:** Frame budget held with water on mid-range phones.
- **AC4:** Boats take damage from bullets, crashes and explosions and sink at 0 health; the driver can't shoot, passengers can.

## Edge cases
| Case | Handling |
|---|---|
| Boat stuck under a bridge | Push-off assist after 3 s |
| Boat sinks with passengers | Everyone switches to swimming at the surface; no instant death |

## Safety, privacy & owner rules
Drowning effects not graphic.

## Tech notes
`game/actors/vehicles/boat.gd`, `game/world/water/`.

## Telemetry
Boat use, sinkings, chase outcomes.

## Test plan
Wave determinism test, online smoke.

## Out of scope
Diving and underwater fights (DR-043).
