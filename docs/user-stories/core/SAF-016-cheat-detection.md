# SAF-016 — Cheat detection

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead (app) + Agent B (server) | 4 | P1 | 🟡 Partly built | — | — |

## Story
As **a player**, I want **cheaters caught**, so that **matches are fair**.

## Why it matters
Cheating kills shooters.

## Detailed flow
1. The server is authoritative (T-26): movement and hits are decided there.
2. Server flags impossible movement, fire rate and aim snaps.
3. Flags + match data reviewed by moderators.
4. Confirmed cheats → device ban.

## Acceptance criteria
- **AC1:** Server authority (done).
- **AC2:** Flags for movement, fire rate, aim snaps.
- **AC3:** Review tool shows match data.
- **AC4:** Device ban for confirmed cheats.

## Edge cases
| Case | Handling |
|---|---|
| Lag looks like cheating | Thresholds account for ping |
| False flag | Review before ban |

## Safety, privacy & owner rules
- Device data minimal.

## Tech notes
- `game/net/server_match.gd`, `lag_compensation.gd`; flags into moderation.

## Telemetry
Flags, confirmed cheats.

## Test plan
- Sim with injected cheating inputs.

## Out of scope
Kernel anti-cheat.

## Status
🟡 Partly built — server authority (T-26), vouch/Chemistry abuse checks #115; no cheat detector yet. Server authority done; flags not yet.
