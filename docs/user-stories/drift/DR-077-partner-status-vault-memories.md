# DR-077 — Partner status, two-key vault and shared Memory Book

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 26 — Relationships over months | Agent B | B | P1 | dates.ts, reveal.ts, memories.ts (built), DR-076, DR-078 | D-92 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **two players who chose each other**, we want **a mutual partner status either of us can end with one tap, a two-key vault and a shared Memory Book where a memory stays only if we both keep it**, so that **our partnership is real, private and equal**.

## Why it matters
Partners are the long-term heart of a dating-and-action game; equality and consent must be built into the data.

## Detailed flow
1. Partner request after at least one completed duo mission and Slow Reveal stage (built); both must confirm.
2. Status private by default; public only if both choose.
3. Two-key vault: big withdrawals need both present (or both approving within a window).
4. Shared Memory Book: each memory needs both 'keep'; otherwise it stays only in each person's private book.
5. Ending: one tap by either, instant, no confirmation from the other (DR-078 handles the clean split).

## Acceptance criteria
- **AC1:** Mutual confirmation required; requests rate-limited; blocked pairs can't request.
- **AC2:** Privacy flag needs both to be public.
- **AC3:** Vault rules enforced server-side.
- **AC4:** Two-key memory logic enforced; restoring after a reunion needs both.
- **AC5:** Partner data never available to Insider tasks (DR-065 wall) or to any other player.

## Edge cases
| Case | Handling |
|---|---|
| One partner banned | Partnership ends with a neutral message |
| Request spam | Rate limits and blocks |

## Safety, privacy & owner rules
- 18+, consent, privacy; no sexual content.
- All user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/partners.ts`.

## Telemetry
Partnerships formed, length, shared memories kept.

## Test plan
- `social_partners.test.js`: mutual flow, privacy, vault, two-key memories, wall from insider.

## Out of scope
Safehouse and duo missions (DR-076); endings and safety (DR-078).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
