# DR-001 — The incoming call and the window

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 1 — Intro "3:17" | Lead | A | P0 | Night look, quality tiers (built), gyro look CBT-011, haptics UX-006, translations UX-007, DR-002 (language and progress) | D-64, D-65, D-94 |

## Story
As a **new player opening AFTERHOURS for the first time**, I want **my own phone to ring with a call from Kalapur, and
then to look out of a rain-streaked window by moving my phone**, so that **I'm pulled inside the mystery from the first
second, before any form or menu**.

## Why it matters
The first 30 seconds decide whether a player stays. Every other mobile shooter opens with logos and sign-up forms.
Ours opens with something that happens to *you*: your phone rings, a worried voice says the clock stopped at 3:17, and
you look out at a city that is looking for you. It's also the first taste of "same story, different truth": the details
differ for every player.

## Detailed flow
1. **0:00 (black screen, 4 s):** a realistic incoming-call screen fills the display: *"Unknown number — Kalapur"*, a
   blurred city photo, the two classic buttons. Vibration rings in a call rhythm (if Haptics is on); soft ringtone + rain.
2. **Answer / decline:**
   - **Swipe to answer:** the call connects; this is the player's first touch.
   - **Decline:** it rings once more; a second decline shows a text message *"Fine. Look outside anyway."* and the
     intro continues (nobody escapes the mystery).
   - **No touch for 8 s:** ringing grows louder, the screen pulses; after 16 s the intro plays on as a film.
3. **0:04 (the voice, 6 s):** the caller (one of 3 voices × the language from DR-002) says, with line crackle:
   *"Suno… don't hang up. The clock stopped at 3:17. They're looking for you. Look outside."* The line cuts.
   Captions are always on for this line.
4. **0:10 (look outside, 12 s):** first-person view from an old chawl room: ceiling fan, flickering tube light, steel
   tumbler on the sill. Rain runs down the glass; orange streetlights, laundry lines, a local train passing.
   **Tilting the phone looks around** (gyro); dragging works too.
   - Looking all the way down shows the black SUV early; looking up triggers a lightning flash that shows the Fort's
     clock tower early.
   - Lingering on the clock tower for 2 s adds a quiet line from the caller: *"Still 3:17. Always 3:17."*
   - **Hidden first clue:** a number scratched into the window frame (seeded, e.g. "3-17"): the container number
     Meera sends them to in Step 3 (DR-009). Looking at it for 1 s records "noticed".
5. **0:22 (the city notices you, 8 s):** the SUV stops below; headlights sweep up; a flashlight finds the glass.
   A **blackout rolls across the district block by block** (the existing power-cut system); only the clock tower stays
   lit. A heartbeat rises in the sound mix. Then DR-003 takes over ("Run").

## Acceptance criteria
- **AC1:** On first launch, the call screen appears **within 2 s** of the app opening, with no logo screens before it
  (the platform splash excepted).
- **AC2:** Swiping the answer control connects the call; the swipe works with one thumb in portrait and landscape.
- **AC3:** Declining twice shows the text *"Fine. Look outside anyway."* and the intro continues; it never ends the app
  or returns to a menu.
- **AC4:** With no touch, the ringing escalates at 8 s and the intro continues as a film at 16 s.
- **AC5:** The voice line plays in the language chosen by DR-002 (Hinglish default for India, Hindi or English by phone
  language), with captions in the same language; all text goes through `UiKit.t()` and is in `translations/`.
- **AC6:** Gyro look works with a comfortable sensitivity and a dead zone; if no gyroscope exists or gyro look is off,
  drag-to-look gives the same content.
- **AC7:** Tilting down reveals the SUV early and tilting up triggers the lightning reveal; both paths reach the
  blackout beat at the same story moment (no soft-lock).
- **AC8:** The window-frame number is seeded per player (from DR-002's install seed), readable at full and fallback
  quality, and "noticed" is recorded locally and sent with DR-002's progress.
- **AC9:** Seeded details (SUV colour, train destination board, blackout order, the window number) differ between two
  installs with different seeds and are identical on replays of the same install.
- **AC10:** Vibration follows the Haptics setting (UX-006); with Haptics off, a visual pulse replaces it.
- **AC11:** Reduced motion: no camera shake, slower sweeps, shorter cuts; captions stay.
- **AC12:** The intro runs fully **offline** (all assets inside the APK) and adds **< 15 MB** to the install together with DR-003.
- **AC13:** Quality: full realism (rain on glass, wet reflections, volumetric light) on strong phones; the automatic
  fallback (D-65) keeps ≥ 30 fps on the reference budget phones with the same scene and the same beats.
- **AC14:** A **Skip** control is available from the first second (small, top corner) and goes straight to the title in DR-003.

## Edge cases
| Case | Handling |
|---|---|
| A real phone call arrives during the intro | The intro pauses; on return it resumes at the start of the current beat |
| App backgrounded mid-intro | Pause; resume at the current beat; after 10 min in the background, resume at the title |
| App killed mid-intro | Next launch resumes at the title (DR-002 progress); "Replay intro" in Settings |
| No gyroscope / broken sensor (drift) | Drag to look; a gyro re-centre on double tap |
| Phone in silent mode | Captions + vibration (if allowed) carry the call; no forced sound |
| Very loud environment | Captions are always shown for the voice line |
| Left-handed / landscape lock | The answer swipe works in both directions and orientations |
| Seed missing (DR-002 failed offline) | A local fallback seed; replaced by the server seed later without changing what the player already saw |

## Safety, privacy & owner rules
- No data entry, sign-up or permissions before or during the intro. Location is **not** requested here (weather uses
  IST and a seeded monsoon; real weather only if the player allows location later).
- The call is clearly part of the game (in-app screen, our own UI), never a real system call or a real notification, so
  it can't be mistaken for a real call or used to phish.
- Content: tense, not graphic. No weapons fired, no violence on screen in this beat. 18+ gate comes in Step 2.
- D-94: the player acts at every beat (answer, look, notice); nothing is passive watching except the optional film path.
- D-65: built for full realism first; fallback only automatic.
- D-02: how the 3 voices × 3 languages are recorded (free text-to-speech, owner/friends on a phone, or paid actors) is an owner decision before this story starts; paid voices are priced first.

## Tech notes
- **Client (Lead):** new scene `game/intro/intro_call.tscn` + `intro_call.gd` (call UI, answer/decline, escalation
  timers) and `game/intro/chawl_window.tscn` (room, window, view). Reuses the night look, rain/wet shaders, power-cut
  system and gyro look from the match camera (no new movement code: the player isn't walking yet).
- **Seeds:** `IntroSeed` helper derives SUV colour, board text, blackout order and window number from the install seed.
- **Audio:** call ringtone, rain bed, heartbeat; binaural mix with headphones, mono-safe on speaker.
- **Assets:** CC0 photo-scanned textures; simple animated models (fan, train, laundry, SUV). Text-authored scenes only
  (phone-friendly, CLAUDE.md).
- **Data out:** `intro_progress` (beat reached, answered/declined, noticed_number, skipped_at) → DR-002.

## Telemetry
Time from open to call shown; answer vs decline vs no-touch; skip rate by second; % noticing the window number;
gyro vs drag use; fallback tier used; fps p5 by device class.

## Test plan
- Unit: escalation timers (8 s, 16 s), decline path, seed determinism (same seed → same details; two seeds differ).
- Headless scene test: the intro reaches the blackout beat along answer, decline and no-touch paths with simulated time.
- Screenshot check (`tests/tools/screenshot.tscn`) of the window view at full and fallback tiers.
- `extract.py --check` for new strings; compile check; frame-budget test on the reference device class.

## Out of scope
The run, the reveal and the title (DR-003); server storage of progress and the seed (DR-002); Meera's later scenes (DR-009).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P2 light: real rain-on-glass shader with drops sliding along the pane and a refraction pass; P8 sound: real phone ring recorded through a phone speaker, binaural rain. The chawl room built from photoscanned CC0 materials (peeling paint, rusted grille) with baked lightmaps and a flickering tube light that casts real shadows.
