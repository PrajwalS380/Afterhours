from common import auto
NUM, SLUG, TITLE = 80, "gunplay-tuning-testing", "Tuning and testing gunplay"
CORE = r"""
## 80.1 Tuning loop
Data in `weapons.tres` → Training Range tests (DPS at ranges, time-to-kill tables, recoil pattern overlays) → bot sims
(`bot_sim.tscn`) → playtests → adjust.
## 80.2 Targets
Time-to-kill bands (unarmoured, torso): pistols 0.45–0.7 s, SMG 0.30–0.45 s (< 25 m), AR 0.35–0.5 s, LMG 0.4–0.55 s,
DMR 2 hits, sniper 1 head/2 body. Armour adds 20–60%.
## 80.3 Tools
A range scene with distance markers (25/50/100/200/400 m), steel targets with sound, a recoil overlay recorder, a ballistic
graph overlay.
## 80.4 Acceptance
Blind tests (Ch 3.5) ≥ 70% prefer the new gunplay; TTK within bands; no weapon dominant in sim win rates (> 25% usage
share outliers flagged).
"""
def appendices(ctx):
    return auto(ctx, "Gunplay tuning", 0.0, "TTK bands", "same tuning",
                "Combat it adds passes TTK bands and gunplay acceptance tests")
