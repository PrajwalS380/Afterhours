# DR-018 — Crew bank, loot payout and HQ upgrades

| Step | Owner | Stage | Priority | Depends on | Decisions |
|---|---|---|---|---|---|
| 6 — The crew's first big night | Agent B | A–B | P0 | crews.ts, economy.ts (coin ledger, built), DR-013, DR-016 | D-70, D-93 |

> Drafted by the Lead from Agent B's brief so that all 90 stories exist (owner request, D-99). **Agent B owns this story**:
> it reviews and refines it (Round 6), then builds it.

## Story
As **a crew**, we want **a crew bank with a clear ledger, loot split rules we choose, two-key withdrawals for big sums and HQ upgrades paid from it**, so that **we share rewards fairly and nobody can empty the bank alone**.

## Why it matters
Shared money is where crews break up. A transparent ledger, rules set by the crew and two-key protection keep trust, and HQ upgrades give the money a purpose.

## Detailed flow
1. Loot from jobs arrives in the bank (dirty money marked separately, laundered later by DR-071).
2. Split rules chosen by the leader: equal, by role, by contribution stats, or a % to the bank and the rest to members.
3. Withdrawals: members up to a rank limit per day; above a threshold, a second officer must approve within 24 h (two-key).
4. HQ upgrades (DR-013) are purchased from the bank by the leader or with two officers' approval.
5. Ledger: every entry (in, out, split, upgrade) with who, when, why; visible to officers; members see their own entries and totals.

## Acceptance criteria
- **AC1:** The bank is in-game money only; no real-money deposits or cash-out ever.
- **AC2:** Split rules are applied server-side at payout time and logged.
- **AC3:** Withdrawal limits by rank are enforced; above-threshold withdrawals need a second key.
- **AC4:** Dirty and clean balances are tracked separately.
- **AC5:** Upgrades deduct from the bank atomically with the upgrade state change.
- **AC6:** If a crew disbands, the bank splits by the current rule; dirty money is split as dirty.
- **AC7:** A member stealing (within limits) is visible in the ledger; officers can freeze a member's withdrawals.
- **AC8:** All amounts use integer units; no floating-point drift.

## Edge cases
| Case | Handling |
|---|---|
| Leader goes rogue | Two-key rules for big sums; officers can vote to replace a leader |
| Payout during a crew member's ban | Their share is held and released or forfeited per moderation outcome |
| Concurrent withdrawals | Versioned writes prevent overdraft |

## Safety, privacy & owner rules
- D-93 and no real money.
- Ledger privacy: members see their own entries.

## Tech notes
- Extends `crews.ts`/`economy.ts`: `crew_bank_get`, `crew_bank_withdraw`, `crew_bank_approve`, `crew_split_set`, `crew_upgrade_buy`.

## Telemetry
Bank flows; withdrawal approvals; freezes; disband splits.

## Test plan
- `social_crew_bank.test.js`: splits, limits, two-key, overdraft race, disband, dirty/clean separation.

## Out of scope
Laundering (DR-071); HQ scenes (DR-013).

## Realism bar
Pillars from `docs/realism-plan.md` (P1 gunplay · P2 light/weather · P3 materials/density · P4 animation · P5 humans · P6 destruction · P7 AI · P8 sound · P9 living world · P10 performance). **Done only when:** None directly (server).
