# DR-089 — Houses, dossiers and apprentices

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 30 — Your legend | Agent B | B–C | P2 | World event log W14, DR-088, DR-090 | D-98 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Order note:** Houses and dossiers can ship in Stage B; the Last Job (DR-088) and Iron Worlds (DR-090) build on them in Stage C.

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a long-time player**, I want **a House (family name and crest) across my characters, a dossier of each character's life that I control, and apprentices who inherit contacts and story but not power**, so that **my legacy lasts beyond one character**.

## Why it matters
Legacy keeps veterans engaged and gives the Last Job its data.

## Detailed flow
1. House: name (safety-checked), crest (cosmetic), legacy level from characters' achievements.
2. Dossier: generated from the event log; the player chooses what's visible (public, friends, private).
3. Apprentice: a new character of the House starts with old contacts (NPCs who remember), the crest and a letter; no money, gear or rank.
4. One active character per World per House.
5. Account deletion removes the House.

## Acceptance criteria
- **AC1:** House names unique and filtered.
- **AC2:** Dossier visibility controls enforced.
- **AC3:** Apprentice inheritance limited to the listed items.
- **AC4:** Deletion removes House data and anonymises displays.

## Edge cases
| Case | Handling |
|---|---|
| Player wants to hide a character's past | Dossier private |
| Two players want the same House name | First claim wins; text safety and suggestions like usernames |

## Safety, privacy & owner rules
- Privacy controls.

## Tech notes
- `server/src/social/houses.ts`.

## Telemetry
Houses, dossier views, apprentices.

## Test plan
- `social_houses.test.js`: uniqueness, visibility, inheritance limits, deletion.

## Out of scope
The Last Job (DR-088).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
