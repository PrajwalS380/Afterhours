# Contract: the rock again (K-42)

It replaces the shape and the one spiral way of `rock.md`. The clock of `rock.md` (sea, pushes, rising) stays. Read chapter 64 first.

**New for this ticket:** Agent C also makes the shape and the bodies, not only the look. The Lead makes climbing, holding on, bots, server and who falls.

## What you give
| Thing | Name | What it says |
|---|---|---|
| Plan | `game/kv/survive/news/rock_ways.json` | Three ways, `ledges`, `masts`, `chimney`: points every 2 m or less, each `{x, y, z, half, kind, breaks_at}`. `y` over the foot of the rock |
| Kinds | in that file | `walk`, `jump` (gap 2 to 3.4 m), `climb` (pins every 1.1 m), `mast`, `inside`, `crawl` |
| Body | under `KvRock.body` | Exact within 4 cm on all ways. Faces between them are free |
| Pieces that break | `piece_<name>` | Own body each; at rest, warns (4 s), falls, gone. Time from the plan, never from chance |
| Catch edges | `edges` in the plan | Places where a falling hand can hold: line of two points, at least one for each gap |
| The wreck | `piece_wreck` | 40 m, two decks one can walk in, 1.9 m high at least, six places where Stopped stand |

## Rules
- The top is reached by two of the ways at places at least 90° apart, and has four places as before.
- The longest way takes a runner 60 to 75 s, the shortest climb 35 to 45 s. All three can be done before the doors close.
- From each way one sees at least one of the others for half of the time: people must be able to shoot, warn and wave.
- No place where one can stand and be hit by nobody.
- Scanned rock (CC0, listed in `assets/LICENSES.md`) is allowed and wanted. No names or marks on the wreck that belong to anybody.
- At most 60 more draws on Middle, 90,000 triangles, 12 MB. Shaders are made before the night begins (D-1831).

## Done when
Three films from inside, one for each way, and one of the wreck that falls past a climber. And one picture from the quay in which nobody would say "dome" or "spiral".
