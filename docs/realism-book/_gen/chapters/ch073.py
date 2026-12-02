from common import auto
NUM, SLUG, TITLE = 73, "ballistics", "Ballistics: drop, travel time, wind, range"
CORE = r"""
## 73.1 Model
Projectiles are simulated on the server (authoritative) with lag compensation; clients predict tracers.
Per physics tick (30 Hz, sub-stepped 4× for fast rounds):
```
v += (g + drag(v)) * dt          # g = (0, -9.81, 0)
drag(v) = -0.5 * rho * Cd * A / m * |v| * v      # simplified with a per-calibre "ballistic factor" k: -k * |v| * v
p += v * dt
```
Ray-cast from the previous to the new position each sub-step for hits.

## 73.2 Calibre classes (k chosen to match real drop/velocity loss shapes)
| Class | v0 m/s | k (1/m) | Drop at 100 m | Drop at 300 m | Velocity at 300 m |
|---|---|---|---|---|---|
| 9×19 | 360 | 0.0016 | ~0.40 m | n/a (effective < 100 m) | — |
| .45 | 260 | 0.0012 | ~0.75 m | — | — |
| 5.56 | 920 | 0.0011 | ~0.06 m | ~0.55 m | ~650 m/s |
| 7.62×39 | 715 | 0.0013 | ~0.10 m | ~1.0 m | ~470 m/s |
| 7.62×51 | 840 | 0.0007 | ~0.07 m | ~0.70 m | ~660 m/s |
| .338 | 900 | 0.0005 | ~0.06 m | ~0.60 m | ~760 m/s |
| 12 g buckshot | 400 | 0.004 (per pellet) | — | — | 9 pellets, spread 3.5° |
(Values are tuned to look and feel right; the server table is data in `weapons.tres`.)

## 73.3 Zeroing
Sights zeroed at 100 m (rifles), 25 m (pistols), adjustable on DMR/sniper optics (100–600 m steps).

## 73.4 Wind
Wind from weather (dims `wind`) drifts rounds: lateral acceleration = k_w × wind; noticeable only beyond 200 m with
heavy rounds and in storms (e.g. 14 m/s gusts at 400 m ≈ 0.3–0.6 m drift).

## 73.5 Tracers and travel time
Visible tracers (every 4th round on LMGs, subtle streaks on others), supersonic crack timing for listeners (Ch 87),
hits at long range arrive with visible delay (a 900 m/s round takes 0.44 s to 400 m).

## 73.6 Fairness and network
Server simulation; lag compensation rewinds targets to the shooter's view time (built); the client shows predicted
impacts and corrects on server confirmation.

## 73.7 Tests
Deterministic ballistic table test (drop/velocity at ranges within ±5% of the table), hit registration sims with latency,
wind drift test.
"""
def appendices(ctx):
    return auto(ctx, "Ballistics", 0.03, "drop/velocity error", "same simulation (server)",
                "Ranged weapons it uses follow the server ballistic model with drop, travel time and wind")
