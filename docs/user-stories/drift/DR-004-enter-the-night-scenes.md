# DR-004 — Enter the Night: the door, the table, the mirror, the wall and the jacket

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 2 — Enter the Night | Lead | A | P0 | DR-003, DR-005 (age/consent/name records), DR-006 (character record), ACC-004/005/006/007, AVA-002/010 (built logic) | D-46, D-66, D-100, D-122, D-65, D-94 |

## Story
As a **new player who just pressed ENTER THE NIGHT**, I want **the age check, the legal papers, my character and my
street name to happen as scenes in Kalapur (a door, a table, a mirror, a wall)**, so that **the required steps feel
like the story continuing, while staying completely clear, honest and impossible to skip**.

## Why it matters
Every game has these steps; most hide them in grey forms that players rush through. We need them to be **legally solid**
(18+, real consent) and **part of the experience**. Clear text is a safety feature: players must understand what they
agree to.

## Detailed flow
1. **The door: age check (~15 s).** The player turns from the rooftop edge to a steel door. A shadow; the peephole
   slides open: *"Kalapur doesn't let kids in after dark. When were you born?"* A date wheel styled like an old
   flip-number station board (day / month / year; locale order).
   - Confirm sends the date to the server (DR-005). **18+:** the bolt slides, the door opens.
   - **Under 18:** the peephole closes: *"Come back when you're older."* The app shows a calm, plain lock screen:
     "AFTERHOURS is for adults (18+)", no retry, no "try another date" hint. The device is locked for 30 days (built rule).
2. **The table: terms and privacy (~20 s).** A dim room, a lamp, three folded papers (**Terms**, **Privacy**,
   **Community Rules**) and a pen.
   - Tapping a paper unfolds it: a **one-line summary on top** (e.g. "We never sell your data"), then the full text in
     plain language, readable at a normal font size, scrollable, translatable.
   - One tick per paper (required). Two optional ticks (**anonymous stats**, **news**), **off unless chosen**.
   - **Sign** by drawing a short stroke with a finger on the signature line (or one tap on "Sign" for accessibility).
3. **The mirror: your character.** A cracked bathroom mirror, a flickering bulb; the caller: *"They know your face.
   Change it."* Two choices:
   - **Use my face** (P1: Stage A can ship with presets only, review §4.5): the camera opens; on-device analysis creates **3–5 realistic looks**; the player picks one and
     edits it. The photo never leaves the phone (DR-006).
   - **Start from a stranger:** 12 realistic presets across skin tones, body types and styles (Indian street, college,
     office, traditional, workwear…).
   - **Editor layers:** face (sliders), skin (tone, undertone, marks), hair (style, colour), facial hair, makeup,
     body (height, build: the game hitbox is identical for everyone), outfit (top, bottom, shoes, outer, accessories),
     tattoos and piercings (opt-in).
   - **Lighting presets** at the mirror: neon, rain, sodium streetlight, dawn.
4. **The wall: your street name (~10 s).** A spray can: *"What does the city call you?"* The name is spray-painted
   on the wall as the player types, with live checks (DR-005): taken, slurs, looks like a real full name, impersonation.
   Taken names get 3 free suggestions. Five spray styles (cosmetic).
5. **The jacket: going out.** The player grabs a jacket from the hook (one tap); the door opens onto the wet lane;
   the phone buzzes: *"Good. Now you look like nobody. Meet me at the docks before 4."* → Step 3 (DR-007).

## Acceptance criteria
- **AC1:** The age, terms and privacy steps can't be skipped, hidden or reordered; the game can't be played online,
  and no social feature opens, before all three are completed (server-enforced by DR-005, mirrored in the client).
- **AC2:** The date wheel accepts only real dates and uses the locale's order; the server decides 18+ (D-46).
- **AC3:** Under-18: the lock screen shows a plain message with no retry path; a second attempt on the same device
  within 30 days goes straight to the lock screen.
- **AC4:** Each paper shows its summary line and full text; the full text is selectable and readable at the system
  font size (supports large fonts), and translated (en / hi / Hinglish).
- **AC5:** The optional ticks are **off by default** and the state is sent with the consent record.
- **AC6:** Signing works with a finger stroke ≥ a short minimum length **or** a "Sign" button (accessibility).
- **AC7:** "Use my face" asks for camera permission only when tapped, explains why in one line, and falls back to
  presets if denied.
- **AC8:** The selfie is processed on the phone; no image is uploaded or saved to storage (verified by a network and
  file check in tests); only appearance parameters go to DR-006.
- **AC9:** The editor has all the layers listed; body sliders never change the hitbox (verified by a test reading the
  collision shape).
- **AC10:** The street name updates live on the wall; live-check results appear within 500 ms on a normal connection;
  offline shows "We'll check your name when you're online" and holds the name.
- **AC11:** Returning players with a confirmed age, current consent, a character and a name skip Step 2 entirely.
- **AC12:** When the terms change, only the table scene appears on the next launch, showing only the changed paper.
- **AC13:** Full realism at the mirror on strong phones (skin shading, hair cards, lighting presets); the automatic
  fallback (D-65) keeps the same editor and the same choices on budget phones.

## Edge cases
| Case | Handling |
|---|---|
| Selfie in bad light | "Too dark, move to light" guide; after 2 tries, presets are offered |
| Two faces in the selfie | "One face only" guide |
| Player closes the app at the mirror | Resume at the mirror with the draft look saved locally |
| Name taken between typing and confirming | Server answer wins; suggestions shown |
| Network lost while signing | Signed state saved locally and sent when online; play waits until the server confirms |
| Player wants to change the face later | Free at the hideout wardrobe (DR-010); name changes follow D-100 limits |
| Screen reader | Every paper, tick and button is labelled; the date wheel has a plain date-field alternative |

## Safety, privacy & owner rules
- 18+ only; the server's answer is final (D-46). DOB handling and minors' data follow DR-005 (no DOB stored for minors).
- Consent is real: plain language, optional ticks off by default, versions recorded.
- The real face is never uploaded; the street name must not be a real full name; the first name stays a separate
  private field for Slow Reveal (D-122).
- No real celebrity looks, no hate symbols in presets or tattoos (DR-006 moderation).
- D-94: every scene is an action (turn, sign, shape, spray, grab), short and purposeful.

## Tech notes
- **Client (Lead):** scenes `game/onboarding/door.tscn`, `table.tscn`, `mirror.tscn`, `wall.tscn`, `lane_exit.tscn`
  driven by an `OnboardingFlow` state machine; reuses the built screens' logic (age gate, consent, username picker,
  quick avatar) by moving them into these scenes.
- **On-device face analysis:** a small offline model or classic landmark detection compiled for Android (no paid API),
  producing parameters only; a fallback to presets if the device can't run it.
- **Server calls:** DR-005 (age, consent, name check) and DR-006 (save appearance).

## Telemetry
Completion and time per scene; under-18 lock rate; optional-tick opt-in rates; selfie vs preset; name collisions and
suggestion use; drop-off points.

## Test plan
- Existing ACC tests stay green after the move into scenes; new flow tests for each branch (18+, under-18, terms update,
  returning player).
- Privacy test: run "Use my face" in a test harness and assert no upload call and no image file written.
- Hitbox test for body sliders; translations check; screenshot of each scene at full and fallback tiers.

## Out of scope
Server-side records and rules (DR-005, DR-006); ID or selfie age estimation (later, owner decision, may cost money).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P5 humans: the mirror is the showcase for realistic skin (subsurface approximation, pores normal map, specular breakup), real hair cards with anisotropic highlights, and the 4 lighting presets proving it holds up under neon, rain and sodium light.
