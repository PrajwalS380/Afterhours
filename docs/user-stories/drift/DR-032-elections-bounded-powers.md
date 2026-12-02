# DR-032 — Elections and bounded powers

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 11 — Two islands | Agent B | C | P1 | World service W1, trust_level.ts, DR-029, DR-030 | D-75 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a player on an island**, I want **to vote for (or run as) the Mayor and Police Commissioner, whose powers are real but limited and logged**, so that **players run the city without anyone being able to abuse power over other people**.

## Why it matters
Elections make the World player-run. Abuse risk is high (alts, bullying, griefing), so eligibility, voting integrity and bounded powers are essential.

## Detailed flow
1. Each season: nomination week → campaign week → voting night → results applied at the next night's start.
2. Candidates need Trust Level and reputation minimums; campaigns are posters and short speeches (text, filtered).
3. One vote per character per island; votes are secret; the count is public.
4. Mayor powers: crew tax within bounds, curfews on districts, rebuild priorities, ferry/toll bounds. Commissioner: patrol focus, bounty budget, police response time ±1 min.
5. Every action of an official is logged publicly; recall votes can remove them; inactive officials are replaced by deputies after 7 days; ties → runoff the next night.

## Acceptance criteria
- **AC1:** Eligibility checks at nomination and again at voting (no bans, Trust Level).
- **AC2:** Secret ballot: votes stored without a link the public can see; moderators can audit for fraud only.
- **AC3:** Alt detection signals (B-29) can void suspicious votes before the count.
- **AC4:** Powers are a fixed menu of bounded settings; no power can ban, mute or see private data.
- **AC5:** All official actions go to a public log.
- **AC6:** Recall: a petition by X% of voters triggers a recall vote.
- **AC7:** Results apply at the next night's start atomically.
- **AC8:** All campaign text through `safetyCheck`; hate or harassment removes the campaign item.
- **AC9:** No real-world politics: real parties, politicians, slogans, religions or castes in campaign text or posters are blocked (word list + reports) and removed by moderators.

## Edge cases
| Case | Handling |
|---|---|
| A crew controls both offices | Allowed; bounded powers; recall |
| Election night server issues | Voting window extends automatically |
| Candidate harassed | Safety tools; moderators |

## Safety, privacy & owner rules
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.
- No access to private data for officials.

## Tech notes
- `server/src/world/elections.ts`: nominations, campaigns, `vote_cast`, tally in maintenance, `official_action`, `recall_petition`.

## Telemetry
Turnout, candidates, voided votes, recalls, official actions.

## Test plan
- `world_elections.test.js`: eligibility, secret ballot, tie/runoff, bounded powers, recall, deputy takeover.

## Out of scope
Two-island travel (DR-031).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
