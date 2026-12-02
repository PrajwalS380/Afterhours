# DR-036 — Mentorship

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 12 — Joining late, coming back | Agent B | C | P1 | trust_level.ts, connections.ts, DR-035 | D-76 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a veteran who wants to help** or **a newcomer who wants a guide**, I want **an opt-in mentorship programme matched by language and play times, with rewards for the mentor and full control for the mentee**, so that **new players learn fast and safely from real people**.

## Why it matters
Mentors are the best onboarding, but also a risk (grooming, scams, bullying). Vetting, control and safety tools are essential.

## Detailed flow
1. Veterans opt in; eligibility: Trust Level ≥ 3, no recent sanctions, minimum playtime.
2. Newcomers opt in to 'find a mentor'; matching by language, play times and life interests.
3. The mentee accepts a mentor; they can party, chat (all safety rules) and do mentor missions together.
4. Mentor rewards: cosmetic titles and reputation for mentees' milestones (not for time spent).
5. Either side can end the mentorship any time; mentees can report; abuse removes the mentor from the programme.

## Acceptance criteria
- **AC1:** Eligibility checked on opt-in and periodically.
- **AC2:** Matching never pairs blocked players or players with a report history between them.
- **AC3:** Mentee controls: end, block, report always one tap.
- **AC4:** Mentor rewards based on mentee milestones; capped; can't be farmed with alts (alt signals).
- **AC5:** Contact-detail shield stays on in mentor chats regardless of Level (no off-platform pull).
- **AC6:** Max active mentees per mentor (data).

## Edge cases
| Case | Handling |
|---|---|
| Mentor pressures mentee for personal info | Contact shield + scam detection + reports → removal |
| Gender-based harassment | Women can choose women-only mentors |

## Safety, privacy & owner rules
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Contact shield always on in mentor chats.
- Women-only mentor option. Uses the gender identity the player already set privately for dating preferences (PRO-004), which is optional; players who don't set it simply don't see the filter. Gender is never shown to others or used for anything else.

## Tech notes
- `server/src/social/mentors.ts`: opt-in, match, end, rewards.

## Telemetry
Matches, mentee 30-day retention, ends, reports.

## Test plan
- `social_mentors.test.js`: eligibility, matching rules, contact shield, caps, ending.

## Out of scope
The guided Crossing (DR-034).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
