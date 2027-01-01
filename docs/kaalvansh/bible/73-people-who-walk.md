# 73. People who walk

*The owner, 1 January 2027: walking and running come first, like real human beings, smooth. Decisions D-1977 to D-1980.*

## What was wrong

The legs were calculated, one step at a time. In a sharp turn a foot stayed behind and the leg stretched into a split, up to 1.14 m from under the hips. A person's own leg is 0.86 m long.

## What happens now

- 146 pieces of recordings of real people lie in the game as numbers: walking, running, starting, stopping, turning, going aside and backwards.
- About eight times a second the body looks for the recorded moment nearest to how its feet stand, how fast it goes and where it will be in 0.2, 0.4 and 0.7 seconds. It goes on from there softly.
- Who goes steadily on uses one stride closed to a ring, so nothing jumps. A ring is used only near its own speed: nobody jogs who walks.
- A foot that stands is held on its spot. It is let go before the leg gets too long, measured from its own hip, and rises from the ground.
- The knee of the recording is the master: the standing leg says how high the hips are, the swinging one how far the foot lifts.

The body still goes exactly where the player says. Only the look is new, so nothing changes in a fight or on the server.

## Measured, before and after, on the same ways

| Way | Farthest foot | Hardest jolt of a thigh, rad/s² |
|---|---|---|
| Sharp turns | 1.14 → 0.69 m | 2362 → 1344 |
| Stopping | 1.02 → 0.70 m | 6065 → 1213 |
| Aside | 0.95 → 0.69 m | 1455 → 1448 |
| Walking | 0.64 → 0.68 m | 1418 → 1364 |
| Sprint | 0.97 → 0.69 m | 1429 → 1222 |

Standing feet slide 0.0 cm in both. A body costs about 1 ms a picture on the test computer, before about 0.57.

## Not done yet

- Stairs, crouching, lying: still worked out (D-1980).
- Sprint has one good recording only and changes between it and its mirror.
- The cost for many bodies at once on a middle phone.

Tests: `test_kv_steps`, `test_kv_gait`. Numbers: `kv_route_numbers`, `kv_straight`. Film: `kv_route_shot`.
