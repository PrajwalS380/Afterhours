# DR-078 — Partner safety: clean endings, blocks, controlling behaviour

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 26 — Relationships over months | Agent B | B | P0 | DR-077, safety.ts, moderation.ts, DR-036 patterns | D-92 |

> **Review 2026-12** (`../REVIEW-2026-12.md` §4.3): **Safety first:** this P0 safety story does **not** wait for mentors (DR-036, Stage C). Its rules stand alone; it only reuses DR-036 patterns once they exist.

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a partner who wants out or feels unsafe**, I want **to end it instantly, split everything cleanly, block in one tap, and report controlling behaviour**, so that **leaving is always easy and safe**.

## Why it matters
Safety is non-negotiable; relationship features must never become tools of control or harassment.

## Detailed flow
1. End partnership: instant; the vault splits (each item to its owner; shared funds 50/50); shared memories move to private archives.
2. Optional one-tap block after ending.
3. A blocked ex can't see presence, posts, venues, safehouse or World location; can't place bounties or accuse.
4. Location sharing between partners off by default; can be turned off any time.
5. 'I feel unsafe' and reports with a 'controlling behaviour' category; moderators prioritise.

## Acceptance criteria
- **AC1:** Ending needs no confirmation from the other person.
- **AC2:** Split is atomic and logged.
- **AC3:** Block effects cover every system (presence, posts, venues, safehouse, bounties, accusations, matchmaking).
- **AC4:** Location sharing default off; toggles take effect immediately.
- **AC5:** Reports with the new category route to priority queue.

## Edge cases
| Case | Handling |
|---|---|
| Ex creates a new account to follow | Alt signals; block extends by device signals where lawful |
| Shared business or crew | Leaving those follows their own rules; block prevents interactions |

## Safety, privacy & owner rules
- Non-negotiable safety.
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- Extends `partners.ts`, `safety.ts` checks across modules.

## Telemetry
Endings, blocks after ending, reports by category.

## Test plan
- `social_partner_safety.test.js`: instant end, split, block coverage across modules, location default.

## Out of scope
Partner status (DR-077).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
