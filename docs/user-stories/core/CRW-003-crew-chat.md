# CRW-003 — Crew chat

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 17 Crews | Lead (app) + Agent B (server) | 4 | P1 | ✅ Built | — | D-110, D-125 |

## Story
As **a crew member**, I want **a crew chat**, so that **we can plan sessions**.

## Why it matters
Coordination.

## Detailed flow
1. Crew screen → Chat: group chat for members only.
2. The same filters, contact shield and scam warning as 1:1 chat; mute and report per member.

## Acceptance criteria
- **AC1:** Crew chat uses the same filters, contact shield and scam warning as 1:1 chat.
- **AC2:** A muted member's messages are hidden for the person who muted them.
- **AC3:** Any message can be reported.
- **AC4:** Older messages can be loaded page by page.

## Edge cases
| Case | Handling |
|---|---|
| Kicked member | Loses access |
| Spam | Rate limits |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `crews.ts` (`crew_chat_*`).

## Telemetry
Crew chat messages per active crew; reports from crew chat.

## Test plan
- Server tests.

## Out of scope
Voice for crews (FUT-009).

## Status
✅ Built — #68, #78
