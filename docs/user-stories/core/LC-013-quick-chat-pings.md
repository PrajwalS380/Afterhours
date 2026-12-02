# LC-013 — Quick chat & pings

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 09 LAST CALL | Lead | 1 | P0 | ✅ Built | — | D-39, T-33 |

## Story
As **a duo with a stranger**, I want **pings and quick messages**, so that **we coordinate without voice**.

## Why it matters
Strangers rarely use voice; safety too.

## Detailed flow
1. Ping enemy/loot/location.
2. Quick chat wheel: "Need meds", "On my way", "Nice shot" …
3. Shown in each player's language.
4. Server relays only preset phrases and real pings; spam limit.

## Acceptance criteria
- **AC1:** Players can ping an enemy, loot or a place.
- **AC2:** A quick-chat wheel offers at least the 4 preset phrases.
- **AC3:** Each receiver sees phrases in their own language.
- **AC4:** Ping and phrase spam is rate-limited by the server.

## Edge cases
| Case | Handling |
|---|---|
| Ping spam | Rate limit |
| Muted player | Phrases hidden once the in-match mute button exists (SAF-002) |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- `combat_hud.gd`, `net_protocol.gd`.

## Telemetry
Ping/phrase use.

## Test plan
- HUD and net tests.

## Out of scope
Voice (FUT-009).

## Status
✅ Built — #13, #26
