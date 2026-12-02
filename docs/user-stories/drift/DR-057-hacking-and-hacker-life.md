# DR-057 — Hacking mini-games and the hacker life

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 19 — The Heist | Lead | B | P1 | DR-055, DR-016, DR-020 (lives and ranks), DR-056 (security levels) | D-85, D-94 |

## Story
As a **player who chose the hacker life**, I want **short, skill-based touch puzzles to beat cameras, alarms and keycards
while my crew protects me under fire**, so that **I win jobs with my brain and nerves, not only my aim**.

## Why it matters
Hackers give non-shooters a central role in heists, police raids (police hackers too) and Syndicate operations. Puzzles
must be quick, fair on a phone, harder as security rises, and tense because the hacker is exposed.

## Detailed flow
1. **Where hacks happen:** camera boxes, alarm panels, keycard readers, vault timers, phone dumps (police), Syndicate
   terminals.
2. **Puzzle types (each 10–40 s):**
   - **Signal match:** align 3–5 waveforms by rotating dials;
   - **Circuit route:** connect power from source to target on a grid with blocking nodes;
   - **Code crack:** deduce a 4-digit code from feedback (mastermind-style), with a limited number of tries;
   - **Frequency hunt:** hold the phone steady while a tuning slider homes in (gyro optional, slider alternative).
3. **Under fire:** the hacker is crouched and exposed; taking damage **pauses** progress (doesn't reset unless knocked
   down); teammates must protect them.
4. **Security levels** (from the target, DR-056) set puzzle size, time limits and the number of layers.
5. **Tools:** hacker gear (a deck, decoders) bought or crafted; gear gives **time** or **hints**, never auto-solves.
6. **The hacker life:** XP and ranks from hacks; higher ranks unlock harder targets (bank vaults, Syndicate archives)
   and remote hacks (cameras from a nearby rooftop).

## Acceptance criteria
- **AC1:** Four puzzle types exist, each solvable in 10–40 s at base security by an average player (playtest targets).
- **AC2:** Puzzles are generated from a seed and security level on the server; the client only renders them and sends
  moves; the server validates solutions (no client-side cheating).
- **AC3:** Taking damage pauses the puzzle; being knocked down cancels the current layer only.
- **AC4:** Every puzzle has an accessible alternative (no colour-only cues; slider instead of gyro).
- **AC5:** Gear adds time or a hint; nothing auto-solves.
- **AC6:** Hacker XP and ranks are recorded through DR-020; rank gates for target types are enforced server-side.
- **AC7:** Police hackers use the same puzzles for phone dumps (with a warrant, DR-059).
- **AC8:** Puzzles work in portrait and landscape and with one hand.
- **AC9:** Translations for all puzzle text; no puzzle depends on English words.

## Edge cases
| Case | Handling |
|---|---|
| Lag during a puzzle | Puzzle input is local; the solution is validated server-side when submitted |
| A player brute-forces the code crack | Limited tries; failures trigger the alarm |
| Colour-blind players | Shapes and patterns alongside colours |
| Hacker disconnects mid-puzzle | The panel stays at its last completed layer; another player can continue |

## Safety, privacy & owner rules
- Fictional systems only; no real-world hacking instructions or real software names.
- D-94: active skill under pressure.

## Tech notes
- **Game (Lead):** `game/hacking/` with four puzzle scenes and a `HackPanel` interactable; server-side generator and
  validator (GDScript on match servers).
- **Server (Nakama):** life XP via DR-020.

## Telemetry
Puzzle times by type and level; failure rates; damage pauses; hacker rank distribution.

## Test plan
- Unit: generators produce solvable puzzles for all levels (thousands of seeds); validator rejects wrong solutions.
- Headless: bot "hacker" solves with a solver; time checks.
- Accessibility check (colour-blind palettes).

## Out of scope
The heist match (DR-055); evidence and warrants (DR-059).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** Real-looking (fictional) hardware props: wiring, LEDs, screens with scanlines.
