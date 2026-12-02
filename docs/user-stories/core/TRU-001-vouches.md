# TRU-001 — Vouches

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 12 Trust, Chemistry & Reveal | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-107 |

## Story
As **a player**, I want **to vouch for great teammates and opponents**, so that **good behaviour is recognised**.

## Why it matters
Positive-only signals build a kind community and feed Trust Level.

## Detailed flow
1. After an online match, vouch buttons on each real player.
2. Categories: Great teammate, Clutch, Respectful, Good comms, Funny.
3. One vouch per person per match, within 24 h; badges count different people.

## Acceptance criteria
- **AC1:** Positive only; real players only.
- **AC2:** One per person per match, 24 h window.
- **AC3:** Badges count unique vouchers.
- **AC4:** Shown on the profile.

## Edge cases
| Case | Handling |
|---|---|
| Vouch rings (friends vouching each other) | Abuse checks (B-29) |
| Bot | Not vouchable |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/trust.ts`, `after_match_screen.gd`.

## Telemetry
Vouches per match.

## Test plan
- Server tests; `test_after_match.gd`.

## Out of scope
Negative ratings (never).

## Status
✅ Built — #38, #51
