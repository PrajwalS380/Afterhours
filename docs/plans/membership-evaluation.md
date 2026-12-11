# AFTERHOURS+ membership — evaluation (ECO-010)

Status: **Recommended** (D-1201). Nothing here is built or on sale. The owner decides at gate G4, after we have retention data.
Cost to us today: ₹0. If launched, Google Play takes its service fee from each payment; no new server cost (one entitlement flag).

## What problem would it solve?
Coin packs bring money from a few big spenders. A small monthly plan gives steadier income from regular players.
It is only worth it if players who would pay already come back most weeks (see "When to say yes" below).

## What a member could get (cosmetic or convenience only — AC2)
| Benefit | Type | Notes |
|---|---|---|
| Monthly coin allowance (e.g. 300 coins, paid out daily as 10 a day when you open the game) | Convenience | Worth **less** than buying the same coins in a pack, so packs stay fair. Unclaimed days are lost (no hoarding). |
| One exclusive monthly cosmetic (outfit, frame or date spot theme) | Cosmetic | Kept for ever once claimed, even after cancelling. Never a weapon skin with a gameplay effect (there are none). |
| Extra saved outfit slots (5 → 15) | Convenience | Outfits stay saved if the membership ends; you just can't add new ones beyond 5 until you delete some. |
| Premium hideout and date spot themes | Cosmetic | Lighting and decor only. The other person always sees the date spot the same way; it gives them no information about you. |
| 10% off the Night Pass premium track | Convenience | Same pass, same rewards, lower price. |
| Member badge (optional, off by default) | Cosmetic | The player chooses whether to show it. |

## What membership never includes (AC4 — never, at any price)
- Better or faster matchmaking, a higher place in any queue, or a softer lobby.
- More connections, more date requests, or a higher place in Discovery.
- Seeing who liked you, who viewed your profile, or anything else about other people.
- Skipping or speeding up Reveal levels, photo reveal or voice.
- XP or rank boosts in ranked, weapons or attachments with stats.
- Random rewards of any kind (D-93). Coins never cash out.
These are the same lines as "What money can never buy" in `docs/game-design/economy.md`. A schema test (like ECO-006's) will check every membership item is cosmetic or convenience before any launch.

## How it sits next to the Night Pass (D-1077)
The Night Pass is per season and is earned by playing. Membership is monthly and gives small daily value.
They must not overlap: membership never unlocks premium pass tiers by itself, only a discount.
A player should never feel they need both.

## Prices to test (examples only)
- ₹99 per month, ₹899 per year (about 25% off).
- India regional price points from Google Play; GST and the Play fee come out of this.
- No free trial at first (trials attract refunds). Reconsider after one month of data.

## Rules for cancelling, lapsing and price changes
- **Cancel any time in Google Play (AC3)**; benefits run to the end of the paid period. The game shows a "Manage in Google Play" button, never its own cancel flow.
- **Lapsed membership:** claimed cosmetics and coins are kept. Unclaimed allowance days are lost. Outfit slots above 5 become read-only, not deleted.
- **Price change:** existing members keep their price (grandfathering) through Google Play's price-change flow; they are told in the game and by Google before any rise.
- **Refunds:** handled like coin refunds (ECO-003): the server removes unspent allowance coins; claimed cosmetics stay.

## When to say yes at G4 (AC1)
Recommended bar (owner to confirm):
1. Day-30 retention at least 10% for the soft-launch group.
2. At least 2% of weekly players have bought coins or the pass.
3. Safety numbers are healthy (reports per 1,000 matches not rising).
If these are not met, don't launch membership; spend effort on the game instead.

## If launched: how we would build it (about 1 week)
- Google Play subscription product `afterhours_plus_monthly` / `_yearly`, verified on the server like coin purchases (ECO-003).
- Server entitlement flag `member_until` in the economy record, checked by `economy.ts` when granting allowance or slots.
- Client: a store card, a "Members" row in Settings, the daily allowance claim in the daily login screen.
- Telemetry: sign-ups, cancellations, member vs non-member retention (no personal data beyond the account id).
