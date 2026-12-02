# PRO-001 — Player profile

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 05 Profile & discovery | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-102 |

## Story
As **a player**, I want **a profile with my avatar, level, rank, favourite mode and vouches**, so that **people know me through how I play**.

## Why it matters
Play-first identity is the core of AFTERHOURS dating.

## Detailed flow
1. Profile shows avatar, username, level/rank, vouch badges, favourite mode, crew, joined date, vibe tags.
2. No real name, photo, age or city unless revealed.
3. Blocked = "not found".

## Acceptance criteria
- **AC1:** Listed fields shown.
- **AC2:** No personal data unless revealed to that viewer.
- **AC3:** Blocked players get not found.
- **AC4:** Player card from any list.

## Edge cases
| Case | Handling |
|---|---|
| Profile of a deleted player | Not found |
| Privacy hides crew | Field hidden |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/profile.ts`, `game/ui/social/profile_screen.gd`, `player_card.gd`.

## Telemetry
Profile views.

## Test plan
- `test_player_card.gd`; server tests.

## Out of scope
Frames (PRO-008).

## Status
✅ Built — #44, #57
