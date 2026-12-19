# DATE-002 — Rooftop date spot

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead | 3 | P0 | ⬜ Not started | — | — |

## Story
As **a pair**, we want **a private rooftop at midnight**, so that **our first date feels special**.

## Why it matters
First date spot; realism showcase.

## Detailed flow
1. Private instance for two on a realistic rooftop (R3 recipe).
2. Sit, walk, emotes, text chat (voice if Level 2).
3. Conversation cards (DATE-004).
4. End date always visible.

## Acceptance criteria
- **AC1:** Only the two invited players can enter the rooftop instance.
- **AC2:** They can sit, walk, use emotes and text chat; voice if both are Level 2.
- **AC3:** "End date" is visible on screen at every moment.
- **AC4:** The rooftop meets the realism bar on every tier.

## Edge cases
| Case | Handling |
|---|---|
| One disconnects | Rejoin within 2 min |
| Harassment | End + report |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- New scene `game/scenes/dates/rooftop.gd` on game servers.

## Telemetry
Date length.

## Test plan
- Scene test; screenshot test.

## Out of scope
More spots (DATE-006).

## Status
⬜ Not started — Stage 3

## Gap plan (2026-12-11, D-1173)
**Owner / Realism.** Voice follows the PHN-004 plan; AC4 realism pass on the rooftop after the Build list. Whole list: `docs/plans/2026-12-gap-plan.md`.

**Built (2026-12-11, D-1190):** AC4 screenshot review: the rooftop already meets the bar (lit towers, wet roof, string lights, the CHAI sign), so nothing changed there. Voice still follows PHN-004.

**Voice built (2026-12-11, L-162, D-1199), switched off:** "Voice: off/on" in every date spot. Each person switches
their own on; you hear each other only when both did, at Reveal Level 2. It stops at once on End date, a block, or
stepping back to Level 1. The audio goes through our own server and is never recorded.
