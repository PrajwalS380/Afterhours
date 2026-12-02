# DR-003 — Run, the reveal and ENTER THE NIGHT

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 1 — Intro "3:17" | Lead | A | P0 | DR-001, DR-002, realistic avatar v1 (W15), `PlayerBody.apply_command()` (T-19) | D-64, D-65, D-94 |

## Story
As a **new player whose window was just found by a flashlight**, I want **to run through the room onto the rooftop,
see my character and the whole island for the first time, and enter the game with one button**, so that **my first
action is escaping, my first view of Kalapur is unforgettable, and the game starts without a single form**.

## Why it matters
This is the first time the player moves, the first time they see their character, and the first time they see the
size of the world. It must feel like the opening of a film that the player is inside, and end on a clear promise.

## Detailed flow
1. **0:30 (Run, 10 s, playable):** the caller's voice: *"Move."* The player drags the left side of the screen to step
   back from the window, through the doorway and up the stairs to the rooftop. There is no fail state and no tutorial
   text: footsteps on wet tin, the SUV's doors slam below, flashlight beams on the stairwell.
   - If the player doesn't move for 4 s, a subtle wet-footprint glow shows the way; after 8 s the camera guides them.
   - Light assist keeps them on the path (they can't fall off or get lost).
2. **0:40 (the reveal, 8 s):** at the rooftop edge the camera leaves the player's eyes and swings around: the
   player sees **their character from behind** (the default look for now; the real look comes in Step 2),
   silhouetted in rain, police lights far below. Then the camera rises wide over the whole island: sea, docks,
   towers, fog, the clock tower still lit at 3:17.
3. **0:48 (title, 6 s):** **AFTERHOURS** forms from neon reflections in the rooftop puddles, then clears.
   Text: *"The city only lives at night. Tonight, it's looking for you."* One button: **ENTER THE NIGHT** → Step 2 (DR-004).
4. **Second and later launches:** a **5-second version**: rooftop, the clock tower, the title, the button. The full
   intro is in Settings → Replay intro.

## Acceptance criteria
- **AC1:** Movement in the run uses the real `PlayerBody.apply_command()` path with the normal touch controls
  (T-19); no special movement code exists only for the intro.
- **AC2:** The run can't fail: the player can't fall, die or leave the path; invisible guides keep them inside.
- **AC3:** Idle help appears at 4 s (footprint glow) and the camera guides them at 8 s.
- **AC4:** The reveal shows the player's character from behind; when DR-006 has a stored look (replays), that look is used.
- **AC5:** The island shot shows the sea, the docks, the towers and the lit clock tower, and stays within the frame
  budget on the reference phones using impostors and LOD for distant districts.
- **AC6:** The title text is translated (`UiKit.t()`), the button is large (≥ 56 dp) and reachable with one thumb.
- **AC7:** **ENTER THE NIGHT** opens Step 2 (DR-004) and tells DR-002 that the intro was completed.
- **AC8:** On later launches the 5 s version plays, and the app is interactive **within 2 s** of opening.
- **AC9:** Settings has **Replay intro**, which plays the full DR-001 + DR-003 sequence with the same seeded details.
- **AC10:** Skip (from DR-001) lands exactly on the title beat with the button active.
- **AC11:** Full-quality rain, puddle reflections and volumetric police lights on strong phones; the automatic fallback
  (D-65) keeps the same shot list on budget phones.
- **AC12:** Haptics: footsteps and the reveal use light haptics only if Haptics is on; reduced motion removes the camera swing
  (a cut instead).

## Edge cases
| Case | Handling |
|---|---|
| Player runs back to the window | Allowed for a few seconds; the voice says "Move!" again and the stairwell door swings open as a hint |
| Very slow phone stutters in the wide shot | Automatic fallback switches tiers before the shot (pre-warmed at the run) |
| Player taps ENTER THE NIGHT with no network | Step 2 starts; account creation waits for the network with a clear offline message (DR-002) |
| Player closes the app on the title | Next launch: the 5 s version |
| A screen reader is active | The title and the button are announced; the run auto-guides |

## Safety, privacy & owner rules
- Still no data entry and no permissions; the 18+ check is the very next step, before any social feature or online play.
- No violence in this beat: the threat is felt (lights, sounds), not shown.
- D-94: the player acts (runs) before the reveal; the reveal is short (8 s) and ends with an action (the button).
- D-65: full realism first; fallback is automatic only.

## Tech notes
- **Client (Lead):** `game/intro/rooftop_run.tscn` (room → stairwell → rooftop), guide volumes, camera rig for the
  reveal (`intro_camera.gd`), title scene `game/intro/title.tscn` reused by the 5 s version and the lobby backdrop
  (built rooftop city backdrop).
- **Island shot:** distant districts as impostor cards and a low-poly far city; the clock tower is a real mesh with an
  emissive face reading 3:17.
- **Flow:** `IntroFlow` autoload state machine: call → window → city notices → run → reveal → title, with
  resume points saved through DR-002.

## Telemetry
Run completion time; idle-help trigger rate; reveal frame time; ENTER THE NIGHT tap time; replays from Settings.

## Test plan
- Headless: a scripted InputCommand stream finishes the run in < 15 s; idle path triggers guides at 4 s / 8 s.
- Unit: flow resume points (kill at each beat → resume at the right one).
- Screenshot: the reveal and the title at full and fallback tiers.
- Frame-budget check on the island shot; translations check.

## Out of scope
The call and window (DR-001); age check and consent (DR-004); character creation (DR-006, Step 2).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P4 animation: the run uses foot IK on wet tin and stairs, a breath and stumble layer, and the rain soaks into clothes (a wetness shader parameter). P2 light: the island shot uses baked far-city impostors lit by real emissive windows, not flat cards.
