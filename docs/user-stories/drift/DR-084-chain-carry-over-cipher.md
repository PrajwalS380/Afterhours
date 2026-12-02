# DR-084 — Chain carry-over and the seeded cipher language

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 28 — The second Chain | Agent B | D | P1 | DR-048, mystery builder M1/M2 | D-96 |

> **Approved by the Lead (tech lead), 2026-12-02.** Agent B builds it. Questions go in `docs/team/status-agent-b.md`;
> only the Lead changes the story.

## Story
As **a veteran entering a new Chain**, I want **my name, looks, titles, Memory Book, skill rating and reputation tier to come with me, with money capped**, and as **a detective**, I want **a seeded cipher language per World**, so that **the new Chain is fair and its mystery can't be solved from guides**.

## Why it matters
Fair carry-over and per-World ciphers keep new Chains fresh and fair.

## Detailed flow
1. Carry-over once per character, cap money at 10% of the Chain 1 average.
2. Cipher: per World seed → glyph set, simple grammar, vocabulary; clues placed across the season.
3. Checker proves the cipher is learnable from placed clues (coverage of glyphs and grammar).

## Acceptance criteria
- **AC1:** Carry-over idempotent and auditable.
- **AC2:** Cipher generator deterministic; checker sweeps in CI.
- **AC3:** Cipher answers never sent to clients until earned.
- **AC4:** Carried-over money is capped at 10 % of the old Chain's average; items and power never carry over.
- **AC5:** The checker proves every glyph and grammar rule can be learned from clues placed in the season before it is needed.
- **AC6:** Music or visual alternatives exist so the cipher never depends on colour alone (accessibility).

## Edge cases
| Case | Handling |
|---|---|
| Players share glyph tables across Worlds | Different per World |
| A player joins mid-season | Glyphs learned so far by the crew are on the crew board; solo players get a starter glyph sheet |

## Safety, privacy & owner rules
- Fictional script; no real languages mocked.

## Tech notes
- `chain.ts` carry-over; `server/src/mystery/cipher.ts` (uses the SYS-M1 builder and SYS-M2 checker).

## Telemetry
Carry-over amounts; cipher solve time.

## Test plan
- `social_cipher.test.js`: generator, coverage checker, secrecy.

## Out of scope
Chain types (DR-083).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
