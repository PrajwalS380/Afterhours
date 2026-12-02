# DATE-011 — Meet-in-real-life checklist

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 14 Date Night | Lead | 5 | P1 | ⬜ Not started | — | — |

## Story
As **a pair considering meeting**, we want **a safety checklist**, so that **we meet safely**.

## Why it matters
Real-world safety.

## Detailed flow
1. Checklist: verified, video call done, public place, trusted contact.
2. No location sharing.

## Acceptance criteria
- **AC1:** The checklist appears before a pair marks that they plan to meet.
- **AC2:** It links to the safety center.
- **AC3:** It never asks for or shares a location.
- **AC4:** It is translated.

## Edge cases
| Case | Handling |
|---|---|
| Skips checklist | Shown again |
| Not verified | Warning |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.
- Consent both ways; either person can stop at any time; no sexual content.

## Tech notes
- Checklist screen.

## Telemetry
Checklist completion.

## Test plan
- Screen test.

## Out of scope
Location sharing (never); verified venues (FUT-012).

## Status
⬜ Not started — Stage 5
