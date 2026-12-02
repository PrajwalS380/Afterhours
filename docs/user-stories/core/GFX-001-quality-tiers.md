# GFX-001 — Quality tiers

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 18 Graphics & performance | Lead | 1 | P0 | 🟡 Partly built | — | T-24, D-65 |

## Story
As **a player**, I want **the game to pick the right quality for my phone**, so that **it runs smoothly**.

## Why it matters
Indian phones range from budget to flagship.

## Detailed flow
1. **First launch:** the tier (Low / Medium / High) is picked from RAM and GPU; phones without Vulkan use the
   Compatibility renderer (T-24). The player can override it in settings.
2. **Full realism first (D-65):** each tier starts with every effect it is allowed.
3. **Frame watch:** while playing, the game measures frame time continuously (rolling 5-second window, 90th percentile).
4. **Step down:** if that number stays above the tier's budget (33 ms for 30 fps, 16.7 ms for 60 fps) for 10 seconds,
   the game removes **one** item from a fixed ladder, most expensive and least visible first:
   volumetric fog (replaced by cheap distance fog with the **same** visibility distance, so nobody sees further) → SSR reflections → shadow distance/quality → rain particle density → render resolution scale
   (down to 70 %) → the next lower tier.
5. **Thermal signal:** when the phone reports heat (GFX-004), the same ladder steps down once, even if frames are fine.
6. **Step back up:** only after 60 seconds comfortably under budget (below 80 % of it), one step at a time, and never
   during a fight (no shots fired or taken in the last 10 s), so quality doesn't flicker.
7. **Player override:** a player who picks a tier by hand keeps it; the ladder still protects the frame rate inside
   that tier (it never goes below the chosen tier without telling the player once).

## Acceptance criteria
- **AC1:** The game has Low, Medium and High tiers.
- **AC2:** The tier is picked from RAM and GPU at first launch.
- **AC3:** The player can override the tier in settings.
- **AC4:** If the 90th-percentile frame time stays over budget for 10 s, the game removes one ladder step; it repeats
  until the budget is met (D-65).
- **AC5:** Steps come back one at a time only after 60 s under 80 % of budget and never within 10 s of combat.
- **AC6:** Gameplay never changes with the ladder: visibility distance, hit detection and sound are identical at every step; fog removal is replaced by distance fog of the same density (fairness).
- **AC7:** A thermal warning from the phone triggers one step down (with GFX-004).

## Edge cases
| Case | Handling |
|---|---|
| Unknown GPU | Middle tier |
| Overheating | One ladder step down per thermal warning (GFX-004) |
| A short spike (loading a district, an explosion) | Ignored: only a 10-second sustained problem triggers a step |
| Quality flickers up and down | 60 s hysteresis and no step-up near combat |
| Player picked High by hand on a weak phone | Ladder protects the frame rate; a one-time note says "Lowered some effects to keep the game smooth" |

## Safety, privacy & owner rules
- D-65 (Confirmed): full realism first, automatic fallback; same gameplay on every tier (fairness).
- Frame data stays on the phone except anonymous tier/step counts (with the statistics consent, LIVE-001).

## Tech notes
- `game/autoload/graphics.gd`: add `FrameWatch` (rolling p90), the step ladder as a data table per tier, and
  `apply_step(n)` that changes environment/viewport settings in place (no scene reload).
- Thermal input from GFX-004; combat flag from `PlayerBody` (recent damage dealt/taken).
- The perf overlay (`perf_overlay.gd`) shows the current step for testing.

## Telemetry
Tier distribution; how often each ladder step is used per device class (anonymous, with consent); time spent at each step.

## Test plan
- `test_graphics_audio.gd`: feed synthetic frame times → steps down after 10 s, ignores spikes, steps up after 60 s,
  never steps up inside the combat window.
- Visual check: screenshots at every ladder step (`tests/tools/screenshot.tscn`).
- Fairness check: the hit and visibility tests give the same results at every step.

## Out of scope
Per-setting graphics menus beyond the tier and a few toggles.

## Status
🟡 Partly built — Built: tiers from RAM/GPU, manual override, Compatibility fallback (#14) and the automatic fallback ladder (frame watch, 5 cuts per tier then the next tier, 60 s hysteresis, combat lock, fair fog, distance fog on every tier). Missing: the one-time "lowered some effects" note on screen (signal ready) and a phone-side thermal source (GFX-004).
