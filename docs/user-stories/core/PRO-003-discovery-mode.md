# PRO-003 — Discovery mode

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 05 Profile & discovery | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-130 |

## Story
As **a player**, I want **to choose Just Play, Friends or Open to Dating**, so that **I control what kind of contact I get**.

## Why it matters
Consent to dating contact must be explicit.

## Detailed flow
1. Discover screen: three modes.
2. Default Just Play; change any time.
3. Open to Dating needs selfie verification (SAF-008) and accepting guidelines.

## Acceptance criteria
- **AC1:** New players start in Just Play.
- **AC2:** A change of mode takes effect at once.
- **AC3:** Open to Dating stays locked until selfie verification and the guidelines are done.
- **AC4:** Discovery respects both players' modes.

## Edge cases
| Case | Handling |
|---|---|
| Switch from Dating to Just Play mid-chat | Existing chats stay; no new date requests |
| Verification not available | Dating stays locked |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `server/src/social/discovery.ts`, `game/ui/social/discovery_screen.gd`.

## Telemetry
Mode split.

## Test plan
- `test_discovery.gd`.

## Out of scope
Preferences (PRO-004).

## Status
✅ Built — #94
