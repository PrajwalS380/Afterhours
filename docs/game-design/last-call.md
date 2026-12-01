# First Mode: LAST CALL

Status: **Delegated** (D-14). Owner asked Claude to design the first mode.

## Pitch
At 4:00 AM the city's grid goes down for good — *last call*. Six duos drop into the Harbour District to grab what they can and get out before the lights die. Only some extraction seats exist. Everyone is armed. Your partner is the only person you can trust — and often a stranger.

## Why this is the right first mode
| Need | How LAST CALL meets it |
|---|---|
| Lethal, BGMI-level tension | Realistic gunfights, high stakes, one life (plus a rescue chance). |
| Works with few players online | 12 players per match; AI duos fill empty slots. |
| Social core | The **duo** is the social unit. Strangers paired as duos is where Chemistry starts. |
| One developer can build it | One map district, one mode, ~10 weapons. |
| Grows into bigger modes | Same systems scale into Blackout (32 → 100 players). |

## Format
- **12 players = 6 duos.** Solo queue (paired with a stranger) or duo queue (with a friend).
- **Match length:** 15–18 minutes.
- **Map:** Harbour District at night, roughly 800 m × 800 m: docks, container yard, a fish market, apartment blocks, a nightclub, rooftops, a metro station.
- **Weather/time:** rain, night, neon and sodium lights. Lightning briefly lights the map.

## Match flow
1. **Insertion (0:00).** Duos spawn at separate insertion points with a sidearm and basic armor.
2. **Scavenge.** Collect **Cash** (score) and **gear** (weapons, armor, meds, gadgets) from buildings, safes and couriers.
3. **Two-Key Vaults.** High-value vaults need **both partners** to hold keys at two terminals at the same time while exposed. Teamwork moment.
4. **Power cuts.** Every ~4 minutes a sector blacks out permanently. Blacked-out sectors are dark, dangerous and drain health slowly. This is the shrinking zone.
5. **Bounty.** The richest duo is pinged on everyone's map every 90 seconds.
6. **Extraction windows.** From minute 8, extraction points open briefly: a boat at the docks (2 seats), a rooftop helicopter (2 seats), the last metro train (4 seats). Seats are limited and contested.
7. **Last Call (final minute).** Final extraction opens at the metro. Anyone not extracted at 4:00 AM loses their run.

## Death & rescue
- **Downed** at 0 HP: you crawl and can be revived by your partner (5 s).
- **Eliminated** if finished or bleed out (30 s).
- **Payphone Rescue:** your partner can pick up your **tag** and call you back at a payphone (one use per match, 10 s exposed). Creates hero moments and loyalty.
- If both partners are eliminated, the duo is out → spectate partner/killer → Afterparty.

## Scoring & rewards
- **Extracted Cash** = main score; placement by extracted value.
- XP from: extraction, Cash, eliminations, revives, rescues, vault opens, objectives.
- Match MMR changes are based on placement + performance, separate from level XP.
- Failing to extract keeps XP for actions taken but loses Cash.

## Chemistry signals recorded (for the Afterparty and matching)
Revives, payphone rescues, shared vaults, trade kills (avenging each other), ping responses, time spent close together, joint extraction. See [social-systems.md](social-systems.md).

## Bots
- AI duos fill empty slots so matches start in < 60 s.
- **Rule:** bots never appear in the Afterparty, connection requests, Vouches or Chemistry. We never let someone try to connect with a bot.
- Bot difficulty scales with MMR.

## Loadout & items (first set, fictional names)
- Sidearm: **Vesper 9** (pistol)
- SMGs: **Mamba**, **Hornet**
- Assault rifles: **Kestrel AR**, **Tusk-7**
- DMR: **Longshot**
- Shotgun: **Breaker**
- Gadgets: flash, smoke, frag, door breach charge, motion sensor
- Armor: 3 levels; helmets: 3 levels
- Meds: bandage, medkit, adrenaline

## Out of scope for the first version
Vehicles, voice chat (pings + quick chat instead), ranked queue, more districts.

## Single-player link
- **Training Range** (weapons, movement, recoil practice).
- **LAST CALL vs Bots** (practice mode, capped XP, no Cash rewards that enter the economy).
- **Solo Contracts** — scripted challenges on the same map (e.g., "extract with 5,000 Cash under 8 minutes").
