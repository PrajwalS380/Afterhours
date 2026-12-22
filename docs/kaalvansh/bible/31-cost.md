# 31. From free to paid

## Four profiles, one product
| | dev-free (now) | beta | launch | scale |
|---|---|---|---|---|
| People at once | 1–50 | 200 | 1,000 | 10,000+ |
| Host | Free Oracle machine, or a PC, or GitHub test machines | One small paid server in Mumbai | Three to eight | Automatic fleet |
| Database | Same machine | Same, copy elsewhere | Own machine and a spare | Managed, with readers |
| Files | Cloudflare R2: 10 GB free each month, no fee for data out | same | R2 paid part | CDN |
| Errors, graphs | Sentry and Grafana free plans | same | Paid small | Paid |
| Voice | Own relay on the same machine | same | LiveKit on own machine | LiveKit group |
| Payment | Play money | Google Play test cards | Google Play and Razorpay on the web | By country |
| Builds | GitHub free minutes, few builds | same | Paid minutes or own runner | Own runners |
| Monthly cost | **₹0** | By this estimate about ₹4,500 for 50 at once and ₹8,500 for 200. **More than today's ₹1,000 limit**, so it needs the owner's yes, or a smaller beta: evenings only, on the free machine | Paid by income, after approval | Paid by income |

## A change I found while planning
Oracle is reported to have **halved** its free machine in June 2026: from 4 cores and 24 GB to **2 cores and 12 GB**. Reports disagree on who is affected, so we check your account when the card works. What it means for us:
- One island (1 core, 1 GB) plus brain, database and voice still fits in 2 cores for development. Two islands would be tight.
- `dev-free` therefore gets a smaller setting: 40 awake residents, one warm island.
- We don't depend on it: the same stack starts on any machine with Docker, and step 1 needs **no server at all**.

## What it might cost later
| At once (peak) | Islands | Cores for islands | Data out, TB a month | Brain and database | Rough servers a month | Traffic at ₹0.8/GB (big cloud, assumed ₹8/GB) |
|---|---|---|---|---|---|---|
| 50 | 2 | 3 | 1.1 | ₹1,500 | ₹4,500 | ₹907 (₹9,072) |
| 200 | 5 | 6 | 4.5 | ₹2,500 | ₹8,500 | ₹3,629 (₹36,288) |
| 1,000 | 25 | 29 | 22.7 | ₹12,000 | ₹41,000 | ₹18,144 (₹1.8 lakh) |
| 10,000 | 250 | 288 | 226.8 | ₹90,000 | ₹3.8 lakh | ₹1.8 lakh (₹18.1 lakh) |
| 100,000 | 2,500 | 2,876 | 2,268.0 | ₹7.0 lakh | ₹35.8 lakh | ₹18.1 lakh (₹1.8 crore) |

*Assumptions: 25 KB a second for each player on average, 35% of the peak through the month, islands 80% full, ₹1,000 a month for a server core. They're for planning only. Real prices are checked before any spending, and D-02 (₹1,000 a month) stays until the owner changes it.*

**What this teaches us:** at size, *data out* costs as much as servers, and at a big cloud it can cost several times more. So we choose hosts with cheap traffic for islands, keep the brain wherever it's convenient, and every kilobyte saved per second is real money. The network budget in chapter 29 is therefore also a money budget.

## Does it pay for itself?
With chapter 20's planning numbers, 100,000 monthly players bring about ₹6.6 lakh before fees, about ₹4.7 lakh after. They'd be about 5,000 to 8,000 at once at the peak, costing roughly ₹3 to 5 lakh at low-cost hosts, traffic included. So it's possible but not automatic. The strongest levers are: fewer bytes, fuller islands, solo nights that need no server, and more players who love it enough to buy something.

## Spending rules
1. Nothing is bought without a price, a reason and the owner's yes.
2. Every company has an alarm at 50%, 80% and 100% of its budget. At 100% the game gets smaller (fewer warm islands, solo first) and doesn't get a surprise bill.
3. Before each paid step: 14 days of measured use, two offers, and the way back tested.

## One-time costs to expect
| What | About | When |
|---|---|---|
| Google Play account | $25, about ₹2,200 | Before step 4 |
| Apple account | $99 a year | Before step 6 |
| Lawyer: vault, privacy, terms | Ask for offers | Before money is switched on |
| CA: GST, income | Ask for offers | Before money is switched on |
| Trademark search for the name | Ask for offers | Before launch |
| Voice actors, native writers | Ask for offers | Before step 4 |
| PC for the engine look-off, if rented | Ask for offers | Before step 2 |
| Security test by outsiders | Ask for offers | Before launch |
