# DR-058 — Police life: academy, patrol, arrest and crime scenes

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 20 — Law and order | Lead | B | P0 | DR-020 (lives, ranks), DR-059 (evidence, warrants), DR-060 (courts), DR-062 (sentences), DR-017 (Heat), vehicles W12 | D-86, D-65, D-94 |

## Story
As a **player who joins the police**, I want **an academy night, patrols and calls, non-lethal arrests, and crime scenes
where I collect real evidence**, so that **being a cop is a full, respected game with its own skill, not just "the other team"**.

## Why it matters
Cops vs Crews only works if police play is fun and fair. Evidence-based policing rewards detectives; non-lethal tools
and arrest rules make it different from crew combat; ranks give a career.

## Detailed flow
1. **The academy (one training night, ~15 min):** shooting range, pursuit driving, arrest procedure (cuffs on a downed
   or surrendering suspect), evidence handling (gloves, bagging, camera), and the rules (no shooting surrendering
   suspects, warrants for searches).
2. **On duty:** a duty toggle at the station; patrol cars and beats; radio calls from NPCs and players (robbery,
   fight, heist alarm, race in progress); dispatch shows calls on the map with priority.
3. **Tools by rank:** Constable (cuffs, taser, radio, patrol car), Head Constable (roadblocks), Sub-Inspector (raids
   with warrants), Inspector (tactical unit, helicopter call), Detective (case files, phone dumps with warrants).
4. **Arrest:** down a suspect (any weapon) or get them to **surrender** (a surrender gesture for suspects); cuff them;
   transport them to the station (or a van). Suspects can ask for a lawyer.
5. **Crime scenes:** after a crime, evidence objects appear (casings, prints on touched objects, camera footage,
   dropped items, witness NPCs); detectives scan, bag and photograph them; quality depends on care and time
   (rain degrades prints).
6. **Reports:** an arrest report and evidence list feed the case file (DR-059) → trial (DR-060).

## Acceptance criteria
- **AC1:** Police is a life (DR-020) with ranks and rank-gated tools enforced server-side.
- **AC2:** The academy is required once before going on duty; it teaches each tool with an action.
- **AC3:** On duty, players receive dispatch calls generated from real World events (crimes by players and NPCs).
- **AC4:** Cuffing works only on downed or surrendered suspects; a cuffed player can't act except talk and request a lawyer.
- **AC5:** Shooting a surrendered or cuffed suspect is a police violation: logged, internal-affairs case, reputation
  loss; repeated violations remove the badge.
- **AC6:** Evidence objects appear from crime events (DR-059 types) with quality that degrades over time and weather.
- **AC7:** Bagging and photographing evidence are timed actions; contamination (no gloves, running over a scene) lowers quality.
- **AC8:** Arrest cooldown on the same player (2 city nights unless a new crime) is enforced (DR-059/062 data).
- **AC9:** Logging out with Heat leaves the character in the city for 2 minutes; a cuffed player stays cuffed.
- **AC10:** Full realism (police lights in rain, station interiors) on strong phones; automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Police harass one player | Arrest cooldowns; complaints to internal affairs and moderators |
| Few police online | AI police respond to calls; police pay bonus for active duty |
| Corrupt cop takes bribes | Allowed in-story; internal affairs can investigate (evidence trail) |
| Suspect blocks the cop (block list) | Blocked players can't be matched as cop/suspect in contracts; in open-city crimes, the arrest still works but no chat between them |

## Safety, privacy & owner rules
- Policing is in-game only; real-world accusations go to reports, never to in-game police.
- No excessive force content; tasers and cuffs are stylised.
- D-94: patrols are active (calls, chases); no "stand guard" idle duty without events.
- D-65: full realism first; automatic fallback.

## Tech notes
- **Game (Lead):** academy scene, police tools (`game/police/`), cuff/surrender states in the character, dispatch UI,
  crime-scene evidence interactables.
- **Server:** dispatch call generation from the World log; evidence (DR-059); ranks (DR-020).

## Telemetry
Police population; calls answered; arrests; violations; evidence quality averages.

## Test plan
- Unit: cuff/surrender rules; violation detection; evidence quality decay.
- Bot sim: police bots answer a robbery call and arrest a bot suspect.
- Translations; compile check.

## Out of scope
Evidence rules, warrants (DR-059); trials (DR-060); sentences (DR-062).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P7/P4: real arrest poses, cuffing animation, police radio chatter (recorded lines in Hinglish).
