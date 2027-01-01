# 69. The wreck of the month: where ultra premium comes from

**The owner, 26 December:** ultra-premium looks aren't free. There are events every month which people play with bought coins. The Gold Chest gives good premium things, guns and clothes, but none of the ultra-premium ones.

**So from now on:** a Living look (chapter 67) comes from one place only, the wreck of the month. It's in no chest, it's no gift and it can't be had by deeds. This replaces everything older that says otherwise.

## What it is
The old ship at your cove is the event. Each month another ship lies there, with another name and other things in her. Ten numbered hatches are in her side. Behind each lies one thing: one Living gun and nine Storied looks.

| | The crates of other games | Our wreck |
|---|---|---|
| What you see before | A list of many things, tiny chances | All ten things. Touch one and your person holds it, before it's yours |
| Twice the same | Often | Never |
| Most it can cost | No limit, or far away | **Ten hatches, 1,490 Mohar.** Then she's empty and all is yours |
| Without luck | Seldom | "All": take what is left at once, at the same price |
| What you own already | Paid again | Its hatch is open from the start and costs nothing |
| Your place in it | Draws from a list | What lies behind each hatch is settled on the first visit and never changes |

A hatch costs 149 Mohar. Each closed one has the same chance: 1 in 10, then 1 in 9, and so on. That number stands on the page. Half of all people find the great one by the fifth or sixth hatch (824 Mohar on average, played 20,000 times by `checks_chests.py`).

## The first three ships
| Month | Ship | Living gun | With her |
|---|---|---|---|
| December 2026 | The Rainkeeper | Cloudburst, on the Kestrel | Clockmaker, Ferryman, Bird Watcher, Tram Driver and five that change with your deeds |
| January 2027 | The Tin Circus | Tin Tiger, on the Breaker | Tea Seller, Lorry Driver, Radio Mender, Tailor and five more |
| February 2027 | The Paper Sail | Kite Cutter, on the Vesper | Projectionist, Lighthouse Keeper, Map Maker, Fisher and five more |

After them 3:17 and Last Tram, and then one new Living gun each month. A ship comes back when all have been there. Clothes sculpted for one ship take the place of some gun looks as soon as they exist.

## The rules that stay
1. **An outfit can lie behind a hatch too** (D-1963): a whole sculpted set, never in a chest. Single sculpted pieces do lie in the Gold Chest (D-1975): five of them now. One of them may be worn over an outfit.
1. **Looks only.** Nothing in her helps in a fight. The nine wakings of a Living gun are still earned by playing.
2. **No rush.** The days that are left stand there small. No "last chance", no "almost", no blinking.
3. **More than one hatch at a time needs two touches.** The button asks "Sure?".
4. **Limits.** 18+, at most ₹2,000 a month, a running total of what was spent. No trade, no cash, no way to give things on.
5. **What is paid is written down before the hatch opens.** Without room on the phone nothing is paid and nothing is got.

## The law, plainly
India's gaming law of 2025 forbids games where people pay hoping to win something. Paying for a hatch without knowing what is behind it could be read that way. So there are three settings, in `game/kv/purse/wrecks.json`:

| Setting | What people see |
|---|---|
| `off` | No ship. **Every release has this until a lawyer has answered in writing** |
| `ordered` | The hatches open in a fixed order that is shown, the great one last. No chance at all. Planned for India |
| `drawn` | As above. Test builds have this, with 3,000 test Mohar that cost nothing |

Real money also needs the owner's Google Play or Razorpay account and a server on the internet. The server's part exists: a pack of coins is checked with Google, gives Mohar once, and a refund takes them back.

## Coins, chests and gifts now
| | |
|---|---|
| Kauri, Moti | Earned only. For the three chests |
| Mohar | Bought. For the wreck, and later for looks bought directly |
| Gold Chest, 60 Moti | Always Storied: 70% gun looks, 30% clothes |
| Silver, 2,000 Kauri | 77% Carved, 23% Storied, clothes among them |
| Bronze, 600 Kauri | 80% Painted, 18% Carved, 2% Storied, clothes among them |
| Gifts at levels 2, 5, 10 and 20 | One Storied look each |

Clothes in the chests are those of the Lantern Trail. A chest only brings them sooner. If the Trail reaches a piece you already have, you get 10 Moti for it.

## Edge cases
| What if | Then |
|---|---|
| Two phones open the same hatch | One order number, one payment |
| The month ends while the page is open | You may finish on this page. The next visit shows the new ship |
| The phone's clock is wrong | The first ship. Later the server's clock counts |
| The file on the phone is broken or changed | What isn't one of her ten things is ignored and laid out again. Later the server keeps it |
| You own nine of ten | One hatch is closed, "1 in 1" |
| Somebody wants only the great one | "All" is the sure way: never more than 1,490 |

## Work
| Row | Who | What |
|---|---|---|
| S-36b | Lead | The film of the great find: dark, still rain, the gun wakes and speaks (done on the phone, 26 December, D-1946) |
| S-36 | Lead | The page, the poster at home, chests and gifts without Living (done on the phone, 26 December) |
| S-37 | Lead | On the server: month, contents, order numbers, running total, monthly limit (done and tested, 26 December; `server/src/kv/wreck.ts`). Still to do: the page asks the server as soon as there is one on the internet |
| S-38 | Lead | Payment by setting: Play, Razorpay, Apple; needs the owner's accounts |
| K-54 | Agent C | One Living gun with its nest for each month; then sculpted clothes for each ship; then the ship herself as a model you can walk up to |
