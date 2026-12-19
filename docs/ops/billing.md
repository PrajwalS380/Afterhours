# Buying coins with Google Play (ECO-003, ECO-004, ECO-009) — owner guide

Decision: **D-1186** (Recommended). Everything is built and **switched off**. Nothing here costs money until you
buy Play Console, which is already planned near Stage 2 (one-time USD 25, D-02). Do not switch this on before gate
**G4** (prices approved).

## What players get
- Store → **Get coins**: fixed packs (for example 100 coins), each with the price Google Play shows in the player's
  country. Nothing random, no "limited time" pressure, coins never turn back into money, coins only buy looks.
- The server adds the coins **only after Google confirms the receipt**, and **one receipt adds coins once**.
- A payment that is still pending (for example UPI waiting for approval) adds the coins when it goes through.
- If Google refunds a purchase, the coins come back out. If some were already spent, the rest is owed and is paid
  from the next coins the player buys (Agent B's B-45 also blocks spending while something is owed).
- Account → Your purchases lists every pack with the amount paid, and refunds (ECO-011).

## Your steps (when G4 is approved)
1. **Play Console** (near Stage 2): create the app, then *Monetise → Products → In-app products*. Make one
   *consumable* product per pack, for example `coins_100`, `coins_550`, `coins_1200`. Set prices with Play's
   **pricing templates** so every country gets a local price (ECO-009). The game server never stores prices.
2. **Service account** so the server can check receipts: Play Console → *Setup → API access* → create a service
   account with "View financial data" and "Manage orders". Download its JSON key.
3. Give the key to Nakama (never commit it): on the server, set in Nakama's config
   `iap.google.client_email` and `iap.google.private_key` from the JSON. Keep the file only on the server.
4. **Refund notifications** (optional but recommended): Play Console → *Monetisation setup* → Real-time developer
   notifications → a Pub/Sub topic that pushes to the Nakama endpoint named in Nakama's in-app purchase guide
   (section on Google notifications). Pub/Sub's free tier covers this. Without it, refunds are not taken back
   automatically.
5. **Switch it on** with remote config (Admin → Live config): add
   `"coin_packs": [{"product_id": "coins_100", "coins": 100}, {"product_id": "coins_550", "coins": 550}]`.
   Remove the line to switch buying off again at any time.
6. The app needs the **AfterhoursBilling** Android plugin in the build (below). Without it the section stays hidden.

## Android plugin contract (`AfterhoursBilling`)
A small Godot Android plugin (Kotlin, Google Play Billing Library 7+) exposing one singleton:

| Method | Emits | Payload (JSON string) |
|---|---|---|
| `queryProducts(ids: PackedStringArray)` | `products_ready(json)` | `[{id, price_text, price_micros, currency}]` |
| `purchase(product_id: String)` | `purchase_done(json)` | `{state: purchased/pending/cancelled/error, receipt, product_id, purchase_token, error}` |
| `queryPurchases()` | `purchases_ready(json)` | `[{receipt, product_id, purchase_token}]` — purchased but not consumed |
| `consume(purchase_token: String)` | `consume_done(ok: bool)` | — |

`receipt` is the JSON Nakama's Google validation expects: `{"json": <purchase originalJson>, "signature": <signature>}`.
The plugin must never consume a purchase by itself: the app consumes only after the server has added the coins.
Wrapper: `game/net/play_billing.gd`. Server: `server/src/billing.ts` (`coin_packs_get`, `coin_pack_verify`, refund hook).
