# 49. Rain, water, fog and light

How night and weather are drawn on a phone. The Lead's rules decide what the weather *is* (chapter 45). This chapter decides how it looks, and it may never change who can see whom.

## What it may cost, in milliseconds
| Part | Weak | Middle | Strong |
|---|---|---|---|
| Houses, ground and things | 8.2 | 3.6 | 3.4 |
| Lamps on them | 2.2 | 1.0 | 1.1 |
| Shadows | 0.8 | 0.8 | 1.2 |
| Wet surfaces and puddles | 1.2 | 0.7 | 0.8 |
| Rain, drips, splashes | 1.0 | 0.5 | 0.6 |
| Fog and light cones | 0.9 | 0.45 | 0.5 |
| Sky, far city, water | 1.2 | 0.55 | 0.7 |
| **Together** | **15.5** of 16 | **7.6** of 8 | **8.3** of 8.5 |

*These are targets to be measured on real phones in the first two tickets. They aren't measurements.*

## Light that is laid down before
Lamps in the lane mostly stand still, so most light can be worked out once. The engine can only do this in its desktop editor, and we work from a phone. **So we make our own:** the house maker knows every wall and every lamp, and calculates how much light reaches each 20 cm of surface, with one bounce and dark corners.

- Every lamp group (a house, the street line, the tram line) is stored separately, up to four at one place. So a house can go dark, and a lamp can flicker, without calculating again.
- The 4, 8 or 12 real lights nearest to you add shine on wet stone and moving shadows.
- People get light from points every 1.5 m that store the light from six sides.
- **Where wall meets floor,** 20 cm steps are too coarse for the thin dark line that makes things stand on the ground. So the house maker stores a second value along every inner edge: darkest in the corner, gone after 25 cm, in steps of 2.5 cm. Things that move carry their own soft dark patch, 3 cm wider than their foot.
- When the power is cut, stored light fades in 80 ms, and the eye needs 1.5 s.

## Twelve kinds of lamp
| Lamp | Colour | Light | Real shadow | Behaviour |
|---|---|---|---|---|
| Oil lamp | 1,900 K | 12 lm | Near | Breathes, leans in wind |
| Candle | 1,850 K | 12 lm | Near | Goes out in wind over 6 m/s |
| Bare bulb | 2,700 K | 450 lm | Yes | Sways with its wire |
| Old bulb | 2,300 K | 200 lm | Yes | Dips when a machine starts |
| Tube | 5,500 K | 1,900 lm | No | Starts with three flashes, buzzes |
| Sodium street lamp | 2,000 K | 6,000 lm | Yes | 4 minutes to full brightness |
| White tram lamp | 4,000 K | 4,000 lm | Yes | Dips as the tram passes |
| Neon sign | By gas | 300 lm | No | One letter fails |
| Hand torch | 4,500 K | 120 lm | Yes | Yours. Shows you to others |
| Headlight | 3,200 K | 900 lm | Yes | Long shadows |
| Fire | 1,900 K | By size | Yes | Two slow and one fast movement |
| Lightning | 8,000 K | Everything | One, from its side | Thunder 3 s later for each km |

The moon gives 0.2 lux at most, times how full it is, times how open the clouds are (`moon` and `cloud` in contract 3). Everything has one shadow from it, in one direction.

## Rain, in seven pieces
| Piece | How | Weak phones |
|---|---|---|
| Falling | Three layers of drops around the camera, 9 m/s, leaning with the wind. Brightest in front of a lamp | Two layers |
| Where it doesn't fall | A height picture of the lane from above, 25 cm for each point. Under roofs, awnings and trees it's dry | same |
| On the ground | Rings in puddles, small splashes on stone, none on mud | Rings only |
| Running down | Streaks on walls below edges, a curtain at broken gutters | Painted streaks |
| Drips | From real edges, for 4 minutes after rain | Within 8 m |
| On people | Shoulders and head first. The Lead's cloth uses the same height picture | same |
| On the camera | At most 5 drops, never in the middle, can be turned off | none |

## Puddles and the drain
Water is worked out from the shape of the ground: every point knows how high the water can stand there. With `wet` from 0 to 1, puddles grow from the lowest points in 5 to 10 minutes and shrink from the edges. At the drain water moves with the slope. In a flood one flat surface rises, with wind waves of up to 6 cm in the lane, brown near the ground, and things that float from a list of 20.

## Mirrors in wet ground
The mobile renderer has no real mirroring of what's on screen. We use two things that look right at night: each nearby lamp draws its own long streak on wet ground, by calculation, and a picture of the surroundings, taken every 8 m of the lane, gives the rest. A person walking past shows as a dark gap in the streak, because they really stand in the light's way.

## Fog
Fog in metres is a rule, so it's the same on all phones: at the given distance a person's contrast falls to 5%. It's calculated for every surface with height, thicker near water. Light cones exist only below lamps, only when there's rain, fog or smoke. The special fog of old buildings hides the new house and shows the old one at the same place.

## At 3:17
Drops stop in the air: the rain's clock stands still, and each drop keeps its shine. Flames stand. Only the player's lamp moves. Colours lose a third. After one minute, all drops fall together, and it's the loudest sound of the night.

## Fairness
| Test | Passes if |
|---|---|
| A person at 12 distances in 8 kinds of weather, on three phone classes | The contrast to the background differs by at most 10% |
| Lightning | Same moment for everyone, within 50 ms |
| Lamp off | Dark for all, at the same tick |
| Phone too hot | Rain drops may be fewer. Fog, lamps and distance stay |
| Calm mode | No flash faster than 3 a second. Lightning is a slow glow |

