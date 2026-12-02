# SYS-W5 — Character persistence: who you are in a World, night after night

| System | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| W5 (vision §19.3) | Agent B (Lead drafted, B refines) | B | P0 | SYS-W1, profile/progress/rank (built), economy ledger (built) | D-56, D-57 |

## Story
As a **player**, I want **my character in a World (looks, lives, skills, reputation, gear and money) to be kept
safely between nights**, so that **my progress is real and nobody can lose it to a bug or steal it**.

## Why it matters
Lives (DR-020), Heat (DR-017), crews and the economy all hang off the character record.

## Detailed flow
1. **Account** (built) → many **characters**, max **one per World** (D-56).
2. Character record: `{charId, worldId, accountId, look (avatar recipe), lives{}, skills{}, reputation, gear[], money,
   heat, created, lastSeen}`.
3. **Gear and money** at the end of a match come from the authoritative match report, never from the client.
4. **Money** uses the existing coin ledger pattern (one entry per change, a balance computed from entries) with a
   separate in-World currency (never real money, never cash-out).
5. Reads: own character in full; other players see only a public card (name, look, crew, public reputation).

## Acceptance criteria
- **AC1:** One character per World per account, enforced server-side.
- **AC2:** Every money/gear change has a ledger row with its source (match id, shop, crew bank).
- **AC3:** The client can't write character data except look and settings through validated RPCs.
- **AC4:** Account deletion (ACC-009) removes all characters; ban removes them from public views.
- **AC5:** World currency can never be bought with real money or converted (ECO-006/007, no pay-to-win).

## Edge cases
| Case | Handling |
|---|---|
| Match reports gear for a deleted character | Ignored and logged |
| Duplicate report (retry) | Idempotency key = match id + character id |

## Safety, privacy & owner rules
Personal data stays on the account; characters hold game data only.

## Tech notes
`server/src/world/character.ts`; storage per World collection.

## Telemetry
Characters per account, money supply (feeds DR-072), gear sources.

## Test plan
Server unit tests: one-per-World, ledger integrity, idempotency, delete/ban.

## Out of scope
Carry-over between islands (DR-030) and Chains (DR-084).
