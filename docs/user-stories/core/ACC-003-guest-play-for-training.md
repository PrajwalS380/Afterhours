# ACC-003 — Guest play for training

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead | 4 | P2 | 🟡 Partly built | — | — |

## Story
As **a curious player**, I want **to try the Training Range before signing in**, so that **I can see if I like the game first**.

## Why it matters
Lowering the first barrier increases installs that turn into players.

## Detailed flow
1. Before sign-in the menu offers Training Range and Bot Practice.
2. Online, social and dating features stay locked until the age gate and sign-in.
3. When the player signs in, settings and tutorial progress carry over.

## Acceptance criteria
- **AC1:** Guests reach only single-player training and practice.
- **AC2:** No social feature is reachable as a guest.
- **AC3:** Settings and tutorial progress move to the account on sign-in.
- **AC4:** No personal data collected from guests (DR-002 rules).

## Edge cases
| Case | Handling |
|---|---|
| Guest never signs in | Local data only; guest server data expires after 30 days (DR-002) |
| Guest tries Play online | Sent to the sign-in + age gate |

## Safety, privacy & owner rules
- 18+ gate still required before any online play.

## Tech notes
- `game/scenes/boot/boot.gd` gating; guest session in DR-002.

## Telemetry
Guest → account conversion.

## Test plan
- Gating unit test in `tests/unit/test_onboarding_screens.gd`.

## Out of scope
Guest online play.

## Status
🟡 Partly built — Training Range and Bot Practice work before sign-in; no guest account. Training works before sign-in; a formal guest account arrives with DR-002.
