# AD-6: the bad line, a list

One phone of three in a real shared night (level 1, real server, seeds 5 and 11). Its line, or the server, stops at the worst moment for 0.3, 0.8 and 2 s. 4 s after the stop, phone and server are compared: place, life, what is in the hand, rounds, coat, pockets, crates. Every moment also ran once without a stop.

- **late**: what comes is kept, and arrives all at once at the end. **lost**: it is thrown away. **halt**: the server itself stands still.
- Time: the night's clock is held in its first 20 seconds, so nothing else happens. Only *last shelter* runs in the first seconds of the storm, in a night of its own for each try.
- Again: `SEED=5 tests/robot/bad_line.sh`, `LAST=1 …` for the last shelter, `CLOTHES=120 …` for the coats.

## How far one is pulled back (m, the worse of both seeds)

| moment | late 0.3 | late 0.8 | late 2 | lost 0.3 | lost 0.8 | lost 2 | halt 0.3 | halt 0.8 | halt 2 |
|---|---|---|---|---|---|---|---|---|---|
| through a door | 0 | 0.45 | **2.55** | 0.63 | **2.50** | **2.58** | 0 | 0.65 | **2.73** |
| out of a window, climbing | 0 | 0.45 | 1.31 | 0.32 | 0.90 | 1.32 | 0 | 0.35 | 1.17 |
| up a ladder | 0 | 0.18 | 1.50 | 0.29 | 0.81 | 2.13 | 0 | 0.22 | 1.54 |
| up again, walking off | 0 | 0.50 | 1.25 | 0.69 | 1.29 | 1.29 | 0 | 0.66 | 1.25 |
| into the last shelter | 0 | 0.43 | **1.89** | 1.05 | **1.89** | **1.89** | 0 | 0.23 | **1.95** |

At a crate and while firing one stands still, and nothing pulls. Loading: see 7.

## Lost or done twice

| moment | result |
|---|---|
| door | 2 s (late, halt) and from 0.8 s (lost): one is outside again, the way was for nothing |
| window, ladder | never lost; one arrives |
| crate, stop at the **start** of the work | **from 0.8 s on the lid stays shut, always**; lost 0.3 s: in one of two |
| crate, stop at the **end** of the work | opens, later |
| loading | never lost, never twice: rounds right each time |
| firing, 4 shots | all 4 counted once, rounds right |
| helped up by a **friend** | never worked, also on a good line; **works since LB-4**, see "Helping up, again" |
| helped up by a computer player | always works |
| last shelter | 2 s (late, halt) and from 0.8 s (lost): **one sits inside on the own phone's picture, is thrown out, and isn't in** |

No line fell for good in any try.

## Faults

**For Lead B (`game/kv/net`)**

1. **Nobody can help a teammate up.** `_takes()` in `kv_survive_host.gd` doesn't know `lift/…`. (Mended with LB-4.)
2. **Work at a crate is for nothing.** The server counts from when *it* hears of the work (`pry_from = tick`) and wants 80 % of the time. When that word comes 0.8 s late, 1.4 s are left of 2.2, and nothing happens, without any sign. Idea: the phone says at which of its ticks it began; the server may believe as much as the line was silent, 2 s at most.
3. **A lost 0.3 s costs 0.3 to 1.05 m, a late 0.3 s costs nothing.** Each command is sent three times (`AGAIN`), so a hole of more than 0.1 s loses steps for good. Idea: send all steps the server hasn't answered yet, 20 at most, as many as it lets wait. Then *lost* should be no worse than *late* (not tried).
4. **Everybody else jumps back and forth while the line is silent**, up to 14 times in 2 s, about 1.5 m each time. In `kv_survive_link.gd` the time shown (`_show`) runs on without news, and is set back when it is 10 ticks ahead. Idea: let it wait at the last news; they then stand for a moment. When the line is back they leap to their place, up to 9.8 m: gliding there would look better.
5. **Coats nobody sees, also on a good line.** When a computer player finds a coat (`kv_survivor.gd`, `_decide()` and twice in `_fight()`: `wear = …`), no phone is told. 37 s into a night 4 of 12 people looked undressed on the phone, 4 others at 68 s. The sign to take a coat goes by this, so it is wrong too. It also happens to you: while a slow phone builds the night, the computer walks for you and finds a coat, and you never learn of it (twice in about 30 starts). Needs `night.wears.emit(id)` in those three places, so perhaps the Lead's.

**For the Lead**

6. **No sign that the line is bad.** In the night I found nothing on the screen for it. One walks on, loads, works at a crate, and is then thrown back. The sign `no_line` exists already; after about 0.5 s of silence it could glow at the edge.
7. **Somebody who ran towards you keeps pushing you.** Seen once (seed 11, loading, late 0.8 s): 2.81 m away while standing still, then back. On the phone the other one is frozen in the middle of a run, and `_elbows()` shoves at each tick. Likely gone with 4.

## Helping up, again (after LB-4)

Seed 5, a good line and holes of 0.8 and 2 s, halted and lost. `tests/robot/bad_line.sh helped,helper,helper_end,helper_off,helped_foe halt,lost 0.8,2`

| whose line is bad, and when | on the server | on the phones |
|---|---|---|
| theirs who lies there, 0.2 s before the end | up, 5 of 5 | up, 5 of 5 |
| the helper's, when the finger goes down | up, 5 of 5 | **the friend stays lying** |
| the helper's, 0.2 s before the end | up, 5 of 5 | **the friend stays lying**, 5 of 5 |
| the helper's, and the finger lets go after half of it | stays down, 5 of 5 | stays down, 5 of 5 |
| a foe says they help | stays down, 5 of 5 | stays down, 5 of 5 |

8. **Who was helped up stays lying on everybody else's phone, also on a good line.** The server tells `down`, `out` and `in` as a
   message (`kv_survive_host.gd`, `_ready()`), but never `up`. The state is in every picture (`o.bits & 3`), and `kv_peer.gd` doesn't
   read it. So the friend fights and runs, and is drawn lying; and the sign "help up" stays there. One line behind `rules.lift()` in `_helps_up()`,
   `if p.state == "up": tell({"k": "state", "n": others[who].num, "s": "up"})`, tried here and not committed: 15 tries, 0 wrong, the friend
   is up 0.1 s after the finger has done its time, with a hole of 2 s at the end about 2 s after. **A computer player who helps calls
   `rules.lift()` by itself** (`kv_survivor.gd`), so a signal in `KvSurvive.lift()` is the better place.

## After LB-11 (measured on its branch at `92a9ce10` and `ce84e674`, before it was joined)

Pulled back, m, seed 5; door, window and helping with 2 s also seed 11, the same numbers. In brackets: before.

| moment | 0.3 s (late, lost, halt) | 0.8 s | 2 s |
|---|---|---|---|
| through a door | 0 (0.63) | 0.16 (2.50) | **0.16 (2.73)** |
| out of a window, up a ladder | 0 (0.32) | 0 (0.90) | **0 (2.13)** |
| into the last shelter | 0 (1.05) | 0.43 (1.89) | **0.43 (1.95)**, and one is in, 9 of 9 |

The goal was under 0.5 m. Coats: 0 of 12 wrong, four times in 125 s (before up to 4 of 12). Crates open in 19 of 20 tries. Loading and
firing: nothing lost or twice. Helping up: who stands again is told to everybody now.

What is left, all small:

9. **The helper's line late by 2 s as the finger goes down: the friend isn't helped up** (both seeds). The word about the finger overtakes the steps,
   and `_helps_up()` lets go at once, because `g.silent()` still counts the time before. One line in `_kneels()`, `g._dry = 0`, tried and
   not committed: right in 2 s late and lost, and nobody is helped who shouldn't be.
10. **A lid stays shut when the server itself stands still for 2 s** at the start of the work. Then it notices no gap (`gap_from`), for its own ticks
   stood too. Only when the server hangs, so not urgent.
11. **Others still leap when a late line comes back:** up to 12 leaps of over 0.3 m in a tick after 2 s, 1.5 m at most. Lost or halted it is up to 10,
   mostly 0.5 to 0.7 m. They do stand still while it is silent, as they should.
12. **Who stands and loads is shoved along by a teammate who runs into them,** about 4 m, and with a 0.3 s hole the phone learns it in one pull of 0.8 to 1.3 m.
   That is no fault of the line. Should a runner slide past instead? For the Lead.

## What this list doesn't say

- Only level 1, only one phone with a bad line, on this computer. A real bad line comes and goes; that isn't tried.
- The half of the other two phones, what *they* see of the one with the bad line, isn't measured.
- It ran on `core/kv-island` without LB-4. ENet's brake (D-5031) was still on; the numbers may get better with it gone.
