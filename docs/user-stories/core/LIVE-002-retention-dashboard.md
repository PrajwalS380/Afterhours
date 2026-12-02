# LIVE-002 — Retention dashboard

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 20 Analytics & live ops | Lead (app) + Agent B (server) | 4 | P1 | 🟡 Partly built | — | D-02 |

## Story
As **the owner**, I want **D1/D7/D30 retention and funnels**, so that **I know if the game works**.

## Why it matters
Product health.

## Detailed flow
1. Retention counters on the server.
2. Simple dashboard viewable on the phone (admin screen).

## Acceptance criteria
- **AC1:** D1/D7/D30.
- **AC2:** Funnels.
- **AC3:** Free/self-hosted.
- **AC4:** Phone-viewable.

## Edge cases
| Case | Handling |
|---|---|
| Few players | Show counts, not % |
| Consent gaps | Noted |

## Safety, privacy & owner rules
- Aggregates only.

## Tech notes
- `server/src/social/retention.ts`; admin screen.

## Telemetry
—

## Test plan
- Server tests.

## Out of scope
—

## Status
🟡 Partly built — retention counters on the server. Counters exist; dashboard not yet.
