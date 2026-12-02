# DR-041 — Family reputation and the hidden faction choice

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 14 — Port Verona | Agent B | D | P1 | World service W1, crews, DR-040, DR-079/080 (Syndicate) | D-78 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a crew in Port Verona**, we want **favour and fear with five powerful families that open districts, safehouses and secrets**; and as **a player**, I want **a secret choice to join the Syndicate or swear against it**, so that **politics and secrets drive the island**.

## Why it matters
Families give small and big crews different paths; the hidden faction choice starts the Syndicate career (Step 27) and must be truly secret.

## Detailed flow
1. Five fictional families with favour and fear values per crew (−100…100).
2. Quests, gifts, betrayals and fights change values; families grant access (districts, safehouses, clues, unique jobs).
3. Caps and diminishing returns keep big crews from owning every family; small crews get unique family jobs.
4. The hidden faction choice: a one-time secret choice per character (Syndicate / Resistance / neither) stored server-only; exposure consequences only in-game.

## Acceptance criteria
- **AC1:** Family values per crew are server-only writes from validated events.
- **AC2:** Caps and diminishing returns as data.
- **AC3:** Access unlocks computed from values; checked on every gated action.
- **AC4:** The faction choice is never sent to other clients; only the player and moderators can see it.
- **AC5:** Changing the faction later is possible once per season with story consequences.
- **AC6:** Families never act against a single real player outside crew-level rules.

## Edge cases
| Case | Handling |
|---|---|
| Crew farms gifts for favour | Diminishing returns; daily caps |
| Faction leaked out of game | Not valid in-game evidence |

## Safety, privacy & owner rules
- Secret data protected; moderators can see all.

## Tech notes
- `server/src/social/families.ts`; faction flag in character storage (server-only read).

## Telemetry
Favour distribution; faction choice split; exposure events.

## Test plan
- `social_families.test.js`: value updates, caps, gating, faction secrecy in payloads.

## Out of scope
Boats and infiltration gameplay (DR-040).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
