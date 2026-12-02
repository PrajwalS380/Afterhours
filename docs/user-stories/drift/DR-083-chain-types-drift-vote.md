# DR-083 — Chain types and the Drift vote

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 28 — The second Chain | Agent B | D | P1 | DR-047, World manager D1 | D-96 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a World starting its next Chain**, we want **the Chain type (Still, Steered, Wild, or Syndicate-ruled) to follow from our ending, and in Steered Chains a Drift vote plus a siege to pick where the islands go**, so that **our choices shape the future**.

## Why it matters
Different Chain types make each World's future unique and give the ending real weight.

## Detailed flow
1. Ending → type: stop → Still; control → Steered; let run → Wild; Syndicate win → Syndicate-ruled.
2. Still: no Drifts; more wars, elections, economy.
3. Steered: each chapter a Drift vote between 2 destinations + a siege; weighted like DR-047.
4. Wild: Drifts every 6 weeks; disaster rate ×2.
5. Syndicate-ruled: the World starts occupied; liberation arc.

## Acceptance criteria
- **AC1:** Type stored per World and drives the content schedule.
- **AC2:** Drift vote reuses the ending vote patterns with anti-fraud.
- **AC3:** Wild schedule and multipliers as data.
- **AC4:** Content availability checked before a vote (no destination without content).
- **AC5:** The Chain type and the reason (which ending caused it) are shown to every player at the start of the new Chain.
- **AC6:** Steered Drift votes follow DR-047 eligibility (Trust Level, days in World) and are secret; counts are public.

## Edge cases
| Case | Handling |
|---|---|
| Content not ready | Interval season with Case Files and events |
| Vote turnout very low | The siege part still decides; a minimum turnout rule makes the vote count less |

## Safety, privacy & owner rules
- Anti-fraud voting.

## Tech notes
- `server/src/world/chain.ts`.

## Telemetry
Type distribution, vote turnout.

## Test plan
- `world_chain.test.js`: mapping, votes, schedules.

## Out of scope
New island gameplay (DR-082).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
