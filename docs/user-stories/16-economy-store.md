# Epic 16 — Economy, Store & Membership (ECO)

### ECO-001 — Wallet & ledger
As the platform, I want every coin change recorded in an append-only ledger so that balances are always correct and auditable.
- Priority: P0 · Stage: 4
- AC:
  - Nakama wallet + ledger entries with reason, source, timestamp; no client-side balance changes.
  - *(Agent B, B-15: server side done — Nakama wallet with reason/source on every change, `wallet_get` (D-124).)*

### ECO-002 — Earn free coins
As a player, I want to earn AFTER COINS from play, logins and events so that I can get cosmetics without paying.
- Priority: P0 · Stage: 4
- AC:
  - Sources and caps defined in data; single-player caps enforced (SP-005).
  - *(Agent B, B-15: match coins (daily cap 150) + daily claim (D-124). Single-player caps when Bot Practice reports results.)*

### ECO-003 — Buy coins
As a player, I want to buy coin packs through Google Play so that purchases are safe.
- Priority: P0 · Stage: 5
- AC:
  - Google Play Billing; server-side receipt validation; coins credited once (idempotent).
  - Prices finalized only at gate G4.

### ECO-004 — Refunds & chargebacks
As the platform, I want refunds to reverse coins so that fraud is prevented.
- Priority: P0 · Stage: 5
- AC:
  - Play Real-time Developer Notifications processed; negative balance blocks spending until resolved.

### ECO-005 — Cosmetic store
As a player, I want a store with outfits, hair, weapon skins and emotes so that I can style myself.
- Priority: P0 · Stage: 4
- AC:
  - Exact item shown with preview on my avatar; price in coins; no random rewards.
  - Rotating featured items, server-driven.
  - *(Agent B, B-15: server side done — `store_list`, `store_buy` (test mode, soft coins), featured from remote config (D-124).)*

### ECO-006 — No pay-to-win guard
As a player, I want guarantees that money never buys power or people so that the game stays fair.
- Priority: P0 · Stage: 4
- AC:
  - Store catalog schema has no stat fields; review checklist for every new item.
  - No items affecting matchmaking, visibility, connections or Reveal Levels.
  - *(Agent B, B-15: enforced in code + test: only id/type/name/price and cosmetic types are sellable (D-124).)*

### ECO-007 — No gifting or trading at launch
As the platform, I want coins and items non-transferable so that scams and money-game risks are avoided.
- Priority: P0 · Stage: 4
- AC:
  - No trade/gift endpoints exist; coins never redeemable for money.
  - *(Agent B, B-15: a test checks no such endpoint exists (D-124).)*

### ECO-008 — Date spot & couple cosmetics
As a pair, we want optional themes and couple outfits so that we can personalize dates.
- Priority: P2 · Stage: 5
- AC:
  - Cosmetic only; free spots stay fully usable.

### ECO-009 — Regional pricing
As a player outside India later, I want local prices so that purchases feel fair.
- Priority: P2 · Stage: 6
- AC:
  - Play Console price templates per country.

### ECO-010 — AFTERHOURS+ membership (evaluation)
As the owner, I want a membership experiment so that we learn if it's worth offering.
- Priority: P2 · Stage: 5
- AC:
  - Decision after retention data (G4); benefits cosmetic/convenience only per economy.md.

### ECO-011 — Purchase history
As a player, I want to see my purchases so that I can track spending.
- Priority: P1 · Stage: 5
- AC:
  - List with date, item, coins, real-money amount for paid packs.
