# SAF-015 — Safety center

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 03 Safety & moderation | Lead | 3 | P1 | ⬜ Not started | — | — |

## Story
As **a player**, I want **a safety center**, so that **I can find tools and real-world meeting tips in one place**.

## Why it matters
Help must be easy to find in the moment.

## Detailed flow
1. Settings → Safety center.
2. Sections: how to block/mute/report, meeting safely checklist, scam examples, helpline links (India).
3. Links into the actual tools.

## Acceptance criteria
- **AC1:** All four sections present and translated.
- **AC2:** Helplines correct for India.
- **AC3:** Reachable in two taps from anywhere.
- **AC4:** Works offline.

## Edge cases
| Case | Handling |
|---|---|
| Helpline numbers change | Content as data, updated by config |
| Player in danger | Emergency number shown first |

## Safety, privacy & owner rules
- Content reviewed before launch.

## Tech notes
- New screen `game/ui/social/safety_center.gd`.

## Telemetry
Opens, tool taps from the center.

## Test plan
- Screen test.

## Out of scope
In-person support.

## Status
⬜ Not started — Stage 3
