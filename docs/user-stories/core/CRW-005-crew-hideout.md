# CRW-005 — Crew Hideout

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 17 Crews | Lead | 6 | P2 | ➡️ Replaced | — | — |

> **Replaced by DR-013 crew HQ.** This file is kept as the complete record of the original intent; build the replacement story, which supersedes it where they differ.

## Story
As **a crew**, we want **a shared hideout**, so that **we have our own space**.

## Why it matters
Belonging.

## Detailed flow
1. A crew-only instance the crew can decorate.
2. Members hang out and host crew parties there.

## Acceptance criteria
- **AC1:** Only crew members can enter the hideout instance; kicked members lose access at once.
- **AC2:** Members can place and move decor items the crew owns.
- **AC3:** A member can host a crew party that other members join from the crew screen.
- **AC4:** Block, mute and report work inside the hideout.

## Edge cases
| Case | Handling |
|---|---|
| Kick | Loses access |
| Disband | Hideout closed |

## Safety, privacy & owner rules
- 18+ only; all user text through `safetyCheck`; every action between two players checks `isBlocked`.

## Tech notes
- Replaced by DR-013 crew HQ.

## Telemetry
See DR-013.

## Test plan
- See DR-013 test plan.

## Out of scope
Everything in DR-013, which replaces this story.

## Status
➡️ Replaced — DR-013 crew HQ
