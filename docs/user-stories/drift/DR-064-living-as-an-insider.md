# DR-064 — Living as an Insider, and catching one

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 22 — The Insider | Lead | C | P1 | DR-065 (handlers, information items, marked plans), DR-066 (accusation vote), DR-015 (plans), DR-055 (heists), M5 (evidence board) | D-88, D-94 |

## Story
As a **player who secretly accepted a handler's offer**, I want **hidden tasks during my crew's plans (copy the plan,
plant a tracker, open a door at the right moment) with real risk of being traced**; and as a **crew leader**, I want
**tools to set traps and hunt the leak**, so that **trust becomes the most valuable and exciting thing in the game**.

## Why it matters
The spy game adds a layer of tension to every crew plan. It must be thrilling for the Insider, fair to the crew (they can
catch spies), and never hurt real people (no real-world data, no romance manipulation).

## Detailed flow
**The Insider's side**
1. **The offer:** a secret message on the hideout phone from a handler (police, a rival crew, the Syndicate, DR-065):
   the ask, the pay and the risk. Accept, refuse, or **tell your crew** (become a double agent with the crew's blessing).
2. **Secret UI:** a hidden "notes" app on the hideout phone (disguised icon) shows current tasks and the handler's
   messages; it closes instantly with a quick-hide gesture.
3. **Tasks inside crew activities:**
   - **Copy the plan:** open the planning table and hold "copy" for 3 s (trace chance, DR-065);
   - **Plant a tracker** on loot or a vehicle during a job (a quick action that could be seen);
   - **Open a door / disable a camera** at a handler-chosen moment during a heist;
   - **Leak a war target** by sending it through the secret app.
4. **Pay:** in-game money and protection; Insider rank with the handler's faction.

**The crew's side**
1. **Suspicion signals:** leaks show up as consequences (police waiting, a rival at the getaway) and in the crew log.
2. **Counter-intelligence tools (leaders/officers):**
   - **Marked plans:** each member sees a slightly different plan version (DR-065); a leak reveals its source;
   - **Canary meeting:** a fake plan shown to one suspect;
   - **Access controls:** new members see less until trusted (trust score, DR-065).
3. **The hunt:** the evidence board shows logs as clues (who opened the plan board and when, who was where).
4. **The vote:** an accusation vote (DR-066) with at least 2 evidence items.

## Acceptance criteria
- **AC1:** The secret app is invisible to others; screenshots of the screen in-game never show it to other players
  (it's a local UI); a quick-hide gesture closes it in < 200 ms.
- **AC2:** Insider tasks attach to real crew activities (plans, heists, wars) and are validated by the server.
- **AC3:** Every Insider action creates a server log entry with a trace chance (DR-065 values) usable by counter-intel.
- **AC4:** Marked plans display per-member variants without any visible marker to the member.
- **AC5:** Counter-intel tools are limited to leaders/officers and rate-limited (no endless canaries).
- **AC6:** **Dating, Slow Reveal, chats with matches and partner features are never part of any Insider task**;
  the server rejects any task touching them.
- **AC7:** Insider tasks never ask for real-world information (numbers, social media, names).
- **AC8:** Players can switch offers off entirely in Settings.
- **AC9:** Exposure and outcomes follow DR-066 (vote, traitor mark, compensation for false accusations).

## Edge cases
| Case | Handling |
|---|---|
| A player screenshots the secret app and shares it outside | Out-of-game leaks don't count as in-game evidence |
| A crew accuses everyone | Accusations need evidence + vote; false accusations cost crew trust (DR-066) |
| An Insider and their crew-mate are partners | Partner features are walled off; the game doesn't prevent the betrayal story in crew play, but never uses partner data |
| An Insider leaks every night | Weekly leak cap (DR-065) |

## Safety, privacy & owner rules
- Strict wall between the spy game and dating/partner data.
- No real-world info, no doxxing; harassment rules apply to "traitor" talk.
- D-94: all action (copying under risk, traps, hunts).

## Tech notes
- **Client (Lead):** secret app on the hideout phone, task prompts in job matches, counter-intel UI at the planning
  table, evidence-board log clues.
- **Server:** handlers, information items, traces, marked plans (DR-065); votes (DR-066).

## Telemetry
Offers accepted/refused/reported; tasks done; traces; marked-plan catches; false accusation rate.

## Test plan
- Server tests (with B's fakes): tasks touching partner/dating data rejected; trace logs created.
- Flow test: Insider copies a marked plan; the leak identifies the source.
- UI test: quick-hide latency.

## Out of scope
Handler and information systems (DR-065); vote and traitor mark (DR-066).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (UI).
