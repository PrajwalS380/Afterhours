# ACC-005 — Consent & terms

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 02 Onboarding & account | Lead (app) + Agent B (server) | 2 | P0 | ✅ Built | — | D-46 |

## Story
As **a player**, I want **clear terms, privacy notice and community rules with separate optional choices**, so that **I know how my data is used and agree freely**.

## Why it matters
Valid consent (DPDP Act) and trust.

## Detailed flow
1. Consent screen: plain summary + links to full texts.
2. One required agreement; optional statistics and news ticks, off by default.
3. Versions and time stored; a changed paper asks again only for that paper.
4. Optional choices can be changed later in Profile.

## Acceptance criteria
- **AC1:** Summary + full texts shown.
- **AC2:** Optional consents off by default and separately changeable.
- **AC3:** Version + timestamp stored per paper.
- **AC4:** Analytics only when the optional tick is on (D-117).

## Edge cases
| Case | Handling |
|---|---|
| Paper updated | Next launch asks only for the changed paper |
| Player declines required agreement | No online play; offline training still works |

## Safety, privacy & owner rules
- Texts need legal review before launch.

## Tech notes
- `game/ui/social/consent_screen.gd`, `game/data/legal_texts.gd`, `server/src/account.ts`.

## Telemetry
Opt-in rates for optional choices.

## Test plan
- Onboarding screen tests; server consent tests.

## Out of scope
Legal review itself (owner task, gate G3).

## Status
✅ Built — #46
