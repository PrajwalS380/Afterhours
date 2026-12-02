# SAF-009 — Admin & moderation console

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead (app) + Agent B (server) | 3 | P0 | ✅ Built | — | D-119 |

## Story
As **a moderator**, I want **a console to review reports and act**, so that **we enforce the rules quickly and fairly**.

## Why it matters
Reports without action are worse than none.

## Detailed flow
1. Mod tools screen (admins only) lists reports, urgent first.
2. Evidence view; actions: warn, mute, feature ban, temp ban, perm ban.
3. Every action logged with moderator and reason.
4. Grievance and trust-flag tabs.

## Acceptance criteria
- **AC1:** Queue sorted by severity.
- **AC2:** All action buttons work.
- **AC3:** Audit log of every action.
- **AC4:** Only AH_ADMIN_IDS can open it.

## Edge cases
| Case | Handling |
|---|---|
| Two moderators on one report | First action wins; second sees it resolved |
| Moderator mistake | Unban/appeal path |

## Safety, privacy & owner rules
- Moderators see only what the case needs.

## Tech notes
- `server/src/social/moderation.ts`, `game/ui/social/mod_tools_screen.gd`.

## Telemetry
Time to first action.

## Test plan
- `tests/unit/test_mod_tools.gd`; server tests.

## Out of scope
Web console.

## Status
✅ Built — #63, #89, #121
