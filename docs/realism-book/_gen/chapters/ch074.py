from common import auto
NUM, SLUG, TITLE = 74, "recoil-sway-handling", "Recoil, sway, handling and inertia"
CORE = r"""
## 74.1 Recoil model (learnable patterns)
Each automatic weapon has a **recoil pattern**: a sequence of (pitch, yaw) kicks for shots 1…N, with small random noise
(±10%). Players learn and control it (pull down and against the drift). Semi-automatic weapons have a per-shot kick and
recovery.
- Kick applies to the aim (gameplay) and the camera/viewmodel (visual, with spring return 0.12–0.25 s).
- Recovery: aim returns toward the original point at a rate per weapon unless the player compensates.

## 74.2 Typical values (vertical kick per shot, degrees)
Pistol 1.2–2.0 (fast recovery), SMG 0.35–0.6, AR 0.45–0.8, LMG 0.4–0.6 (prone/bipod halves it), DMR 1.5–2.2, Sniper 4–6
(bolt cycle anyway), Shotgun 4–5.

## 74.3 Stance and attachments
Crouch −15% recoil, prone −35%, bipod −50% (LMG/DMR), grips/stocks/compensators per Ch 79.

## 74.4 Sway and breath
Idle sway (figure-8, amplitude by weapon mass and stamina), breath hold on scopes (up to 4 s, then shake), sway increases
when injured, cold (Himavat) or after sprinting.

## 74.5 Handling and inertia
ADS time by weapon mass (0.2–0.45 s), turn-rate inertia (the weapon lags behind fast camera turns visually, aim follows
exactly unless "weapon inertia" realism option on in League? — no: League uses fixed settings, D-97), sprint-to-fire
delay 0.15–0.35 s, equip times.

## 74.6 Tests
Pattern determinism (seeded noise), recovery curves, bot "compensation" sim to keep patterns controllable.
"""
def appendices(ctx):
    return auto(ctx, "Recoil and handling", 0.01, "pattern control", "same patterns",
                "Weapons it adds have learnable recoil patterns, sway and handling data")
