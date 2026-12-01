# Epic 08 — Combat & Movement (CBT)

### CBT-001 — Character movement
As a player, I want smooth realistic movement so that I can navigate the city tactically.
- Priority: P0 · Stage: 1
- AC:
  - Walk, sprint, crouch, prone, jump, slide, vault/mantle, ladders. *(Step 1.1: walk, sprint, crouch, jump done. Step 1.8: prone, slide, vault and mantle done (D-41). Ladders wait until a map has ladders; animations wait for the character art pass.)*
  - Animation blending without foot sliding at 30 fps.

### CBT-002 — Client prediction & reconciliation
As a player, I want my movement to feel instant on mobile networks so that I'm in control.
- Priority: P0 · Stage: 1
- AC:
  - Local prediction; server corrections smoothed; no visible rubber-banding below 150 ms / 2% loss. *(Step 1.7: done (T-26). CI runs a match at 150 ms round trip, ±10 ms jitter, 2 % loss: 0 position corrections, i.e. no rubber-banding.)*

### CBT-003 — Server-authoritative shooting
As a player, I want hits decided fairly by the server so that cheaters can't fake kills.
- Priority: P0 · Stage: 1
- AC:
  - Server validates shots with lag compensation (rewind ≤ 200 ms). *(Step 1.7: done — server-authoritative hits, rewind ≤ 200 ms, hit markers only after server confirmation.)*
  - Hit markers after server confirmation.

### CBT-004 — Damage, armor & hit zones
As a player, I want realistic damage so that fights are lethal and skill-based.
- Priority: P0 · Stage: 1
- AC:
  - Head/torso/limb multipliers; armor levels; tunable via data files. *(Step 1.2: done in `DamageRules` + weapon `.tres` files; armor items arrive with loot.)*

### CBT-005 — Downed, revive & bleed out
As a duo, I want to revive my partner so that we rely on each other.
- Priority: P0 · Stage: 1
- AC:
  - 0 HP → downed (crawl), revive 5 s, bleed out 30 s; finishing blow possible. *(Step 1.3: done — `Vitals` + PlayerBody; contextual REVIVE button; team wipe rule.)*

### CBT-006 — Weapons set v1
As a player, I want distinct weapons so that I can choose my playstyle.
- Priority: P0 · Stage: 1
- AC:
  - Vesper 9, Mamba, Kestrel AR, Longshot, Breaker (fictional).
  - Each with recoil pattern, fire rate, damage falloff, reload, ADS behaviour. *(Step 1.4: all five done — Vesper 9, Mamba, Kestrel AR, Longshot, Breaker.)*

### CBT-007 — Ballistics
As a player, I want bullet travel and drop at range so that long shots require skill.
- Priority: P1 · Stage: 1
- AC:
  - Projectile simulation server-side for DMR/AR at range. *(Step 1.2: ballistic path with drop in the shared rules; flight time later, T-20.)*

### CBT-008 — Attachments
As a player, I want to find optics and attachments so that I can improve weapons during the match.
- Priority: P1 · Stage: 2
- AC:
  - Red dot, 2×, 4×, muzzle, grip, extended mag; found only in matches.

### CBT-009 — Gadgets & throwables
As a player, I want flashes, smokes, frags and breach charges so that I can outplay opponents.
- Priority: P1 · Stage: 2
- AC:
  - Throw arc preview; server-authoritative effects.

### CBT-010 — Customizable HUD controls
As a mobile player, I want to rearrange and resize buttons so that controls fit my hands.
- Priority: P0 · Stage: 1
- AC:
  - Drag/resize/opacity per button; 3 saved layouts; reset to default. *(Step 1.1: multitouch joystick with sprint lock, drag-to-look, Jump/Crouch/View/Menu buttons from a layout table; editing and saved layouts follow. Step 1.8b: done — Settings → "Customize buttons": drag any button (contextual ones too), Size and Opacity sliders, Layout 1/2/3, Reset, Save/Cancel (D-42).)*

### CBT-011 — Gyroscope aiming
As a player, I want gyro aim so that I can aim precisely like in other mobile shooters.
- Priority: P0 · Stage: 1
- AC:
  - On/off/ADS-only; sensitivity per scope. *(Step 1.2: modes + hip/ADS sensitivity + invert; per-scope values when scopes exist.)*

### CBT-012 — Sensitivity settings
As a player, I want camera and ADS sensitivity per scope so that aim feels right.
- Priority: P0 · Stage: 1
- AC:
  - Separate sliders; test in Training Range. *(Step 1.2: SET panel in the Training Range.)*

### CBT-013 — Healing & meds
As a player, I want bandages, medkits and adrenaline so that I can recover between fights.
- Priority: P0 · Stage: 1
- AC:
  - Use times interruptible; carry limits. *(Step 1.4: done — bandage, medkit, adrenaline; D-37.)*

### CBT-014 — Inventory in match
As a player, I want a quick inventory so that I can manage loot fast on a phone.
- Priority: P0 · Stage: 1
- AC:
  - Auto-pickup rules, swipe-to-drop, weight/slot limits. *(Step 1.4: auto-pickup + slot/carry limits + PICK UP button; swipe-to-drop and inventory screen later.)*

### CBT-015 — Kill feed & damage feedback
As a player, I want clear feedback so that I understand fights.
- Priority: P0 · Stage: 1
- AC:
  - Directional damage indicators, kill feed, death recap (who, weapon, distance). *(Step 1.3: damage arcs + kill feed in CombatHud; death recap later.)*

### CBT-016 — Spectate after death
As an eliminated player, I want to spectate my partner so that I stay involved.
- Priority: P1 · Stage: 2
- AC:
  - Spectate partner then killer; option to leave to Afterparty.
  - *(Lead, 2026-12-01: done — partner first, then whoever eliminated you; a "Leave match" button once you're out. The Afterparty opens from the results screen at the end of an online match.)*

### CBT-017 — Blood settings
As a player, I want to reduce blood effects so that I'm comfortable.
- Priority: P2 · Stage: 2
- AC:
  - Normal / reduced; no dismemberment at any setting.
  - *(Lead, 2026-12-01: the game currently shows no blood or gore at all — hits are shown with a marker and a red damage arc — so there is nothing to reduce yet. Add the Normal / Reduced setting together with any blood effect in the art pass; dismemberment is never allowed.)*
