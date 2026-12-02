# DR-088 — The Last Job

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 30 — Your legend | Lead | C–D | P2 | DR-089 (Houses, dossiers, apprentices), DR-090 (retirement, Iron Worlds, NPC mentors), Job engine DR-016, World event log W14, mystery builder M1 | D-98, D-94, D-65 |

## Story
As a **player retiring a character I've played for months or years**, I want **one final personal mission built from my
character's own history (an old enemy returns, an old case reopens, one last heist) that ends in a big fight**, so that
**my character's story has a real ending I chose, and it's remembered**.

## Why it matters
An ending gives meaning to long play and lets players move on without quitting the game. Because the mission is built
from the player's own history, no two Last Jobs are the same.

## Detailed flow
1. **Choosing to retire:** at the hideout, "Retire this character" explains what happens (Last Job, retirement or Iron
   fall, apprentice, legacy) and requires the character to have ≥ 3 months of history (DR-089/090 rules).
2. **Building the Last Job:** the server reads the dossier (DR-089): biggest rivals, unsolved cases, famous jobs, places,
   partners (only if both agreed). A template is chosen:
   - **The old enemy:** a rival (as an NPC built from their public profile, or a fictional stand-in if they didn't consent)
     comes for one final showdown;
   - **The case reopens:** a cop or detective's unsolved case returns with new evidence;
   - **One last heist:** the job they never pulled off;
   - **The debt:** a contact from prison or the Syndicate calls in a favour.
3. **Playing it (30–45 min):** a Job-engine mission across places from their history, with their crew invited (optional),
   ending in a big fight at the place of their biggest moment.
4. **Ending:** success → a "rode into the sunset" epilogue; failure → a "fell in the line of duty" or "lost it all"
   epilogue; both give the same legacy rewards. Then retirement (DR-090): NPC mentor, statue, apprentice (DR-089).

## Acceptance criteria
- **AC1:** The Last Job is offered only to characters with ≥ 3 months of history, once per character.
- **AC2:** The mission is generated from dossier data with a template and seed; it's checked for beatability.
- **AC3:** Other real players appear as NPCs only if they consented to appear in others' stories; otherwise fictional
  stand-ins are used.
- **AC4:** Partner content appears only if both partners agreed (two-key rule).
- **AC5:** The mission uses places from the character's history (district, HQ, a heist site), streamed normally.
- **AC6:** Crew members can be invited; it's playable solo with Meera-style companion bots.
- **AC7:** Success and failure give the same legacy rewards (titles, statue, dossier chapter); no power rewards.
- **AC8:** A 7-day undo of retirement exists (DR-090); the Last Job can't be replayed for rewards after an undo.
- **AC9:** Full realism on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| The character has little history | The template picks generic elements from their island and crew |
| The old enemy is banned | Fictional stand-in |
| Player retires by mistake | 7-day undo |
| Crew members can't join | Companion bots |

## Safety, privacy & owner rules
- Consent for appearing in others' Last Jobs; partner data only with both agreeing.
- Real-world death or self-harm is never referenced; character endings are story endings.
- D-94: all action. D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** Last Job templates on the Job engine, NPC-from-profile builder (look + codename + tactic weights),
  epilogue scenes.
- **Server:** dossiers and consent flags (DR-089), retirement and undo (DR-090).

## Telemetry
Last Jobs started and finished; template use; success vs failure; apprentice creation after retirement.

## Test plan
- Generation tests from fake dossiers (beatability, consent filters).
- Headless run of each template with bots.

## Out of scope
Houses, dossiers, apprentices (DR-089); retirement, Iron Worlds and mentors (DR-090).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P5: the retired character's NPC uses their realistic look.
