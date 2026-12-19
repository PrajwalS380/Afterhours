# CRW-004 — Crew challenges & XP

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 17 Crews | Lead (app) + Agent B (server) | 5 | P2 | ✅ Done | — | D-1184 |

## Story
As **a crew**, we want **shared weekly challenges**, so that **we play together**.

## Why it matters
Group goals.

## Detailed flow
1. Crew XP, crew level, cosmetic rewards.
2. Weekly crew challenges from match stats.

## Acceptance criteria
- **AC1:** Crews earn crew XP from members' match results.
- **AC2:** Crew XP raises a crew level.
- **AC3:** Weekly challenges give cosmetic rewards only.
- **AC4:** No crew challenge asks for social actions.

## Edge cases
| Case | Handling |
|---|---|
| Member leaves | Contribution stays |
| Crew of 1 | Scaled |

## Safety, privacy & owner rules
- Never pay-to-win; no gambling or random paid rewards (D-93); coins never cash out.

## Tech notes
- `crews.ts`, `challenges.ts`.

## Telemetry
Crew challenge completion; members contributing per challenge.

## Test plan
- Server tests: crew XP from match reports, weekly reset, no social-action challenges.
- Contribution kept when a member leaves.

## Out of scope
Crew bank and money (DR-018).

## Status
✅ Done (2026-12-11, D-1184, L-146).

## Gap plan (2026-12-11, D-1173)
**Build now.** Crew XP from members' match results, crew levels, weekly challenges with cosmetic rewards only, none asking for social actions. Agent B: server (B-42). Lead: crew screen. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (D-1184):** the Lead wrote it in a Lead-owned file (`server/src/crew_progress.ts`) using Agent B's crews and match history, plus the crew LEVEL tab. B-42 is closed.
