# SYS-W12 — Vehicles: cars and bikes (boats later in SYS-D3)

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| W12 (vision §19.3) | Lead | B | P0 | T-19 command model, SYS-W3 streaming, match servers (built) | D-60, D-65, T-19, T-26, FUT-005 |

## Story
As a **getaway driver**, I want **to drive a realistic car or bike through wet Kalapur streets while my partner
shoots from the window**, so that **chases, escapes and races feel real**.

## Why it matters
Heists (getaway), races (DR-019), caravans (DR-030), police chases and the Crossing convoys all need vehicles.
This replaces FUT-005 (review §4.6).

## Detailed flow
1. Vehicle types v1: hatchback, sedan, van, motorbike, auto-rickshaw (fictional names).
2. Physics: Godot `VehicleBody3D` with tuned wet-road grip, weight, damage (doors, tyres, engine).
3. **Input:** the same InputCommand drives vehicles: `move` = throttle/steer, buttons = brake/handbrake/horn. The rule
   lives in `PlayerBody.apply_command()` (T-19) which delegates to the vehicle the player is seated in; no second
   input path.
4. **Seats:** driver + passengers; passengers can shoot (limited arc) on bikes and from windows.
5. **Netcode:** server-authoritative vehicles; driver predicts locally with reconciliation (CBT-002 method).
6. Damage and explosions; vehicles can be repaired (economy sink).

## Acceptance criteria
- **AC1:** Online smoke test: two clients drive and collide at 150 ms / 2 % loss without visible rubber-banding.
- **AC2:** Deterministic vehicle sim test (same inputs → same path) for prediction.
- **AC3:** Touch controls for driving (HUD editor supports them, CBT-010); gyro steering optional.
- **AC4:** Frame budget on mid-range phones with 6 vehicles visible.
- **AC5:** Fictional names, no real car shapes or logos.

## Edge cases
| Case | Handling |
|---|---|
| Vehicle flipped | Hold to flip after 3 s |
| Driver disconnects | Vehicle brakes to a stop; seat freed |
| Vehicle into water | Occupants eject; vehicle lost |

## Safety, privacy & owner rules
No running over civilians for reward (Heat only, SYS-W11 AC1).

## Tech notes
`game/actors/vehicles/`, data `.tres` per vehicle; protocol adds vehicle state to snapshots.

## Telemetry
Drive time, crashes, vehicle deaths, prediction corrections.

## Test plan
Vehicle sim + online smoke in CI; touch-layout screenshot.

## Out of scope
Boats (SYS-D3), aircraft (none planned).

## Built (2026-12-11, D-1210, L-173): the Tez 160 part by part
- `BikeLook` (`game/actors/vehicles/bike_look.gd`) replaces the bike's pushed-out side outline with a real
  motorcycle built from parts with `PartKit`: wheels (tyre with tread and sidewall rings, machined rim lip, five twin
  spokes, hub, axle nuts, valve stem, wave-cut drilled discs on carriers, 42-tooth sprocket), a steering head that
  turns on the raked axis (chromed fork in cast sliders with dust seals and pinch bolts, triple clamps, tapered bar
  on risers, ribbed grips, bar-end weights, levers, reservoir with sight glass, switch pods, mirrors, lit meter, LED
  headlight, small screen, mudguard with stripe, indicators, twin-piston caliper, hose and cables), a steel frame,
  a finned air-cooled engine with clutch and stator covers ringed with bolts, a heat-tinted header and muffler with
  heat shield and end cap, box swingarm with chain adjusters, mono-shock with its spring, chain links, tank with
  knee pads, shrouds and a locking cap, stitched split seat, side panels, tail lamp, plate, grab rails, pegs,
  pedals and side stand.
- Phone cost: about 32k triangles beyond 14 m (51k up close), 15 surfaces; lower-detail versions are made
  automatically; a second bike reuses the first one's meshes. Draw-call check passes on every tier.
- Renders: `tests/tools/vehicle_render.tscn -- --vehicle tez`. Tests: `tests/unit/test_bike_look.gd`.
- Cars, the auto-rickshaw and boats follow (`docs/plans/realism-detail-pass.md`).
