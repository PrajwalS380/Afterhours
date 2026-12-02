# DR-034 — "While you were gone" and the guided Crossing

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 12 — Joining late, coming back | Lead | C | P0 | DR-035 (catch-up, protection, re-gear), DR-036 (mentors), DR-026 (convoys, guides), World event log W14, DR-011 (World cards) | D-76, D-65, D-94 |

## Story
As a **player who returns after three months, or who joins a World in month six**, I want **a short personal recap of
what happened to my crew, my turf and the people I know, and a guided way to reach my friends at the front**, so that
**I can jump back into the action within minutes instead of feeling lost or left behind**.

## Why it matters
Late joiners and returners are the biggest growth and retention opportunity, and the biggest risk: a huge persistent
world can feel impossible to enter. The recap makes the story personal; the guided Crossing gets them to the action fast.

## Detailed flow
**Returning player**
1. On login after ≥ 14 days away, the hideout opens on a **"While you were gone"** sequence (60–90 s, skippable,
   playable in parts): a newspaper-style recap built from the World event log:
   - **Your crew:** wins, losses, new members, who leads now, where the HQ is;
   - **Your turf and properties:** what you still hold, what was taken;
   - **The World:** the Drift(s), new islands, the current Great Mystery progress;
   - **Your people:** connections who are still active (only those who allow it), new messages waiting.
2. **A re-gear package** (DR-035) sized to their island's minimum is in the stash box.
3. **Move offer:** "Your crew is now in Al Sahra. Move your hideout there?" (one tap; free once for returners).
4. **A welcome-back job:** a short, high-action contract on their current island to re-learn controls (adaptive, like DR-007).

**New player in an old World**
1. Steps 1–4 unchanged (Kalapur), then settler content (contracts, legends, Kalapur police) while they grow.
2. **Guided Crossing:** when ready (a level gate) or when friends invite them, they join a **convoy** led by a guide or
   escorted by their friends (DR-026); the friends' camp counts as a safe spawn; the route is shortened for the convoy.
3. **The Pioneer pass quest:** a quest chain that teaches climbing and survival along the way and ends at the front
   with the friends' crew.

## Acceptance criteria
- **AC1:** The recap appears only after ≥ 14 days away, is skippable at any time, and can be reopened from the hideout phone.
- **AC2:** The recap uses only World-log events and public data; connections appear only if their privacy settings
  allow it; no private chats, dates or reports appear.
- **AC3:** The recap is personal (crew, turf, people) first and World news second, and fits in ≤ 90 s.
- **AC4:** The re-gear package and the free hideout move are granted once per return (DR-035 rules).
- **AC5:** The welcome-back job starts in ≤ 2 taps after the recap and adapts difficulty to recent performance.
- **AC6:** New players see a "Guided Crossing" option when they meet the level gate or are invited by a friend.
- **AC7:** In a guided convoy, the friends' camp is a safe spawn, the route is shortened (data), and protection rules
  for newcomers apply (DR-035).
- **AC8:** A blocked player can never be the guide or escort of the person who blocked them.
- **AC9:** Translations for all recap templates; recap text built from templates, not free text.
- **AC10:** Full realism in the recap scenes (newspaper, photos from the event log); automatic fallback (D-65).

## Edge cases
| Case | Handling |
|---|---|
| Their crew no longer exists | The recap says so plainly and offers crews (DR-014) or rebuilding under the old name |
| They were in a war when they left | War results are in the recap; no penalty for absence |
| Their island no longer exists in the active Chain (Legend World) | The recap explains; they keep legacy and can start in the new Chain |
| The friends invite, but the newcomer is very weak | Convoy protection; mentors (DR-036) offered |
| Very long absence (1 year+) | A short "previously on" film of the World's chapters before the personal recap |

## Safety, privacy & owner rules
- Privacy: only public or permitted data in recaps.
- Healthy engagement: no guilt ("we missed you" is fine; "you lost everything because you left" is not).
- D-94: the recap is short, skippable and ends in an action (the welcome-back job or the convoy).

## Tech notes
- **Game (Lead):** `game/hideout/recap.tscn` with template cards; Pioneer pass quest chain; convoy join UI.
- **Server:** recap data from the event log (W14) filtered per player (B's endpoint under DR-035); convoys (DR-026).

## Telemetry
Recap completion/skip; time to first action after return; 7-day retention of returners; guided Crossing completion.

## Test plan
- Recap generation tests with fake event logs (privacy filters asserted).
- Flow test: returner → recap → re-gear → welcome-back job.
- Convoy join test with a blocked pair (must be refused).

## Out of scope
Catch-up XP and protection rules (DR-035); mentorship (DR-036).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (recap UI uses real in-game photos).
