# DR-081 — Villain bosses from real players

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 27 — The Syndicate career | Lead | D | P2 | DR-080 (Board), DR-083/084 (next Chain), BotBrain (T-21), DR-039 (squad tactics), avatars (W15) | D-95, D-96, D-94 |

## Story
As a **Syndicate Board member at the end of a Chain**, I want **my character (look, codename and signature tactics) to
become a boss of the next Chain, which I can play live on big nights or let a bot play**; and as **any player**, I want
**to fight bosses that were real legends**, so that **the best villains live on in the story**.

## Why it matters
Turning top villain players into bosses is a unique long-term hook: legacy for the villain, and a story where the World's
history becomes the next World's enemies.

## Detailed flow
1. **Consent:** at the end of a Chain, Board members are asked if their character can become a boss. They can choose a
   fictional face instead of their look, and can withdraw later (the boss then gets a fictional face and codename).
2. **Boss profile:** the server builds a profile from their play: weapons they used most, tactic weights (aggressive,
   sniper, flanker, defensive), signature moves (smoke-and-push, ambush from water), and their codename.
3. **The boss in the next Chain:** each boss gets a lair (part of a new island), a mission chain leading to them, and a
   final fight with phases based on their style; their Syndicate squads use their preferred tactics.
4. **Live boss nights:** on scheduled nights the real player can **play the boss live** (with boosted, fixed boss stats
   that are the same for everyone, not their personal gear); otherwise a bot plays the boss using the profile.
5. **Defeat:** defeating a boss gives titles and story clues; the boss player gets legacy titles when their boss is
   fought (win or lose).

## Acceptance criteria
- **AC1:** Boss conversion needs explicit consent; withdrawal is possible any time and replaces face and codename.
- **AC2:** The boss profile stores look reference, codename and tactic weights only; never account data or chats.
- **AC3:** Boss bots use BotBrain with profile weights (T-21); boss stats are fixed per boss tier for fairness.
- **AC4:** Live boss play is scheduled; the boss player uses the boss kit, not their own items; they can't gain items.
- **AC5:** Each boss has a lair, a mission chain and a multi-phase fight checked for beatability (a 4-player crew of
  average skill can win in bot sims within target rates).
- **AC6:** Boss players are protected by public-figure tools (DR-074 / Step 25) by default.
- **AC7:** If a boss player is banned, their boss gets a fictional face and codename and live play is disabled.

## Edge cases
| Case | Handling |
|---|---|
| Boss player griefs players during live nights | Same rules; moderators; live play revoked |
| Boss too hard because the profile is extreme | Fixed stats per tier; tactic weights clamped |
| Boss player is offline on their live night | The bot plays |
| Players harass the real person behind a boss | Public-figure protections; harassment rules |

## Safety, privacy & owner rules
- Consent and withdrawal; privacy of the real player.
- D-94: boss fights are action.

## Tech notes
- **Game (Lead):** boss controller over BotBrain, profile import, lair maps, phase scripts, live-boss session mode.
- **Server:** profiles and consent (stored with the Board data, DR-080; carried by DR-084).

## Telemetry
Consent rate; boss fights and win rates; live boss nights attendance; reports during live nights.

## Test plan
- Bot sim: crews vs a boss bot with different profiles (win-rate bands).
- Consent/withdrawal tests (face and codename replaced).

## Out of scope
Ranks and Board (DR-080); Chain rules (DR-083/084).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** P5/P7: bosses use the realistic human pipeline and real squad AI.
