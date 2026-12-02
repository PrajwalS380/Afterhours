# OPS-009 — BackendService abstraction

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 1 | P1 | ✅ Built | — | T-35 |

## Story
As **the developer**, I want **every backend call behind one client interface with an offline mock**, so that **screens can be tested without a server and the provider could change later**.

## Why it matters
Testability on CI and freedom from vendor lock-in.

## Detailed flow
1. `BackendService` wraps Nakama calls (auth, RPCs, storage).
2. `SocialApi` uses `BackendService`, never the SDK directly.
3. A mock mode answers RPCs from fixtures for unit tests and offline screens.

## Acceptance criteria
- **AC1:** No Nakama SDK calls outside `BackendService`.
- **AC2:** Mock mode covers every RPC used by screens.
- **AC3:** Unit tests run offline with the mock.
- **AC4:** Errors are coded and translated (B-30).

## Edge cases
| Case | Handling |
|---|---|
| Server down | Coded network error; screens show a retry |
| Unknown RPC in mock | Test fails loudly |

## Safety, privacy & owner rules
- Session tokens never logged.

## Tech notes
- `game/autoload/backend_service.gd`, `game/social/social_api.gd`, `game/core/backend_config.gd`.

## Telemetry
RPC error rates (via LiveOps counters).

## Test plan
- `tests/unit/test_backend_service.gd`, `test_services.gd`.

## Out of scope
Switching providers.

## Status
✅ Built — `game/autoload/backend_service.gd`
