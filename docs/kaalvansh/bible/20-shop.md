# 20. The shop and real money

**All prices here are starting points for tests.** Nothing is on sale during development. A checker refuses to publish an item with price 0 or without the owner's approval.

## What we sell, in order of importance
| # | Product | Starting price to test | You get | Never includes |
|---|---|---|---|---|
| 1 | **Direct buying** | Pieces ₹29–199, sets ₹299–799, Vansh Suit ₹1,499 | Exactly what you saw, for ever | A rush: things come back at least once a year |
| 2 | **Night Pass** (every 8 weeks) | ₹249 | 60 steps of looks, a free track with 24, all shown before buying | Expiry of what you earned. An unfinished pass can be finished later |
| 3 | **Kaalvansh Plus** (subscription) | ₹99 a month | 300 coins across the month, 1 exclusive set, 5 extra outfit slots, photo studio, 2 more homes to visit | Any power, faster growth, better places in a queue |
| 4 | **Story albums** | ₹99–199 | Art, music and the making of a land | Story itself |
| 5 | **The wreck of the month** (chapter 69; the older name here is Vault) | 149 coins a hatch | See chapter 69 | – |
| 6 | **Gifts to friends** | Same prices | After 14 days of friendship, daily limit | Resale |

1 coin is planned as about ₹1. Packs: 99, 249, 499, 999, 1,999, with a small bonus on larger ones. Prices are always shown in both rupees and coins, never only in coins.

## The Vault: a crate that keeps its promises
**Chapter 69 replaces the show and the weights below: every closed hatch has the same chance. The promise and the rules for India stay.**

You turn a great dial, the clock stops, a door opens.

| Turn | Coins so far | Chance that you already have the top item |
|---|---|---|
| 1 | 149 | 2.0% |
| 3 | 447 | 6.8% |
| 5 | 745 | 13.3% |
| 7 | 1,043 | 23.5% |
| 9 | 1,341 | 48.6% |
| **10** | **1,490** | **100%** |

*Calculated, not guessed: ten items, no item twice, weights 2, 4, 6, 8, 10, 12, 13, 14, 15, 16.* The average player who wants the top item needs 8.4 turns.

**The promise:** the vault can never cost more than the same suit bought directly, because after ten turns it's empty and everything in it is yours. No other rule is as simple or as fair.

Also always true: all chances on the first screen; a running total of what you spent; no "almost won" tricks, no fast repeat button, no countdown under 7 days; your monthly limit counts it; free turns for solving and never as bait; 18+ only; no trading, no cash.

### Where chance isn't allowed: the Ordered Vault
India's 2025 gaming law bans games where people pay "in expectation of winning". Lawyers' articles say "stakes" may be read widely. So my decision is:
- **In India the vault starts in *Ordered* mode.** The ten items and their order are shown in full. Every turn gives exactly the next one. No chance at all, same price, same show.
- The chance version stays off by setting until a lawyer says yes in writing, country by country.
- The game's income plan doesn't count on the chance version.

## Protecting players from us
| Rule | Setting |
|---|---|
| Monthly limit for everyone | Starts at ₹2,000. Lowering is at once, raising waits 24 h |
| First purchase | Waits until the player has finished level 2 |
| Big purchase | Over ₹999: a second screen in plain words |
| After losing | No shop message within 10 minutes of being robbed or knocked out |
| At night | A soft reminder after 2 hours |
| Doubt about age | All buying locked |
| Change of mind | Unused items can be returned within 48 h for coins |
| Whale watch | Someone spending far above their habit gets a message and a pause, not an offer |
| Words we don't use | "Last chance", "hurry", "only you", "don't miss" |

## Where a rupee goes (rough, a CA must confirm)
Of ₹100 paid inside the Android app: about ₹15 GST (18% included), then about ₹13 to the store at a 15% fee, leaving about **₹72**. On our own website with Razorpay, about ₹82 is left after GST and roughly 2–3% fee. The website may never be pushed in ways a store forbids.

## Income model for planning
| Players each month | Share who buy | Average per buyer | Before costs |
|---|---|---|---|
| 1,000 | 2% | ₹180 | ₹3,600 |
| 10,000 | 2.5% | ₹200 | ₹50,000 |
| 100,000 | 3% | ₹220 | ₹6.6 lakh |
| 1,000,000 | 3.5% | ₹240 | ₹84 lakh |

These are assumptions for planning, not forecasts. Real numbers replace them after the first month.

## The checkout: 14 states
Browse → preview on me → price screen → limit check → company choice (by settings) → order made → paying → waiting → paid → coins added → item given → receipt. Side exits: cancelled, failed, waiting too long, refunded, disputed. Each has its own screen text, own log entry and an automatic hourly repair.
