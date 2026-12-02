# UX-008 — Low-data mode

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 19 Audio, UX & accessibility | Lead | 4 | P2 | ⬜ Not started | — | — |

## Story
As **a player on limited mobile data**, I want **a low-data mode**, so that **I can play affordably**.

## Why it matters
Data cost in India.

## Detailed flow
1. Disable auto-downloads and lobby video.
2. Show data used per match.

## Acceptance criteria
- **AC1:** Low-data mode can be switched on and off.
- **AC2:** In low-data mode nothing downloads automatically.
- **AC3:** Data used in each match is shown.
- **AC4:** The setting is remembered.

## Edge cases
| Case | Handling |
|---|---|
| Pack needed | Ask first |
| Wi-Fi | Mode can auto-off |

## Safety, privacy & owner rules
- No personal data involved; settings stay on the phone or in the player's own account.

## Tech notes
- Settings + pack downloader (OPS-012).

## Telemetry
Low-data mode use; data per match.

## Test plan
- Data counter test; no auto-download when the mode is on.

## Out of scope
Offline maps.

## Status
⬜ Not started — Stage 4
