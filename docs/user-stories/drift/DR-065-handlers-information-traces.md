# DR-065 — Handlers, information items, traces and marked plans

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 22 — The Insider | Agent B | C | P1 | DR-064, DR-015, DR-055, World event log W14 | D-88 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **the game**, I want **handler offers, information items with trace chances, weekly leak caps and per-member marked plans**, so that **the spy game is exciting, catchable and never touches dating or real-world data**.

## Why it matters
This is the engine behind DR-064. It must keep secrets, leave fair evidence and enforce strict walls.

## Detailed flow
1. Offers: NPC handlers (police, rival crew, Syndicate) send max 1 offer per player per week; opt-out setting.
2. Information items: plans, war targets, vault codes as server objects; copying creates a trace with chance 15–40% (skill and care).
3. Leak cap: 3 per Insider per week.
4. Marked plans: per-member variants (one detail differs) remembered by the server; a leaked variant identifies its viewer.
5. Trust score per member: rises with time and shared risk; low-trust members see less.
6. Walls: any task touching dating, Slow Reveal, partner features or private chats is rejected.

## Acceptance criteria
- **AC1:** Offer rate and opt-out enforced.
- **AC2:** Traces stored in the World log with links usable as evidence by the crew.
- **AC3:** Leak cap enforced.
- **AC4:** Variant generation guarantees uniqueness per member and invisibility of markers.
- **AC5:** Wall checks on every task type (tested).
- **AC6:** Moderators can audit all Insider activity.

## Edge cases
| Case | Handling |
|---|---|
| Crew with 1 member | No marked plans needed; no Insider tasks |
| A leak via outside-game chat | Not traceable in-game; doesn't count |

## Safety, privacy & owner rules
- Strict wall from dating/partner data.
- No real-world data.

## Tech notes
- `server/src/social/insider.ts`: `insider_offer`, `insider_accept`, `info_copy`, `plan_variant_get`, `trust_score`.

## Telemetry
Offers, accepts, traces, catches.

## Test plan
- `social_insider.test.js`: rates, caps, traces, variant uniqueness, wall checks.

## Out of scope
Client UI (DR-064); votes (DR-066).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
