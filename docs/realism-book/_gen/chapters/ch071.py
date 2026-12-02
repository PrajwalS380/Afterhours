from common import auto
NUM, SLUG, TITLE = 71, "fictional-weapons-design", "Designing fictional weapons that feel real"
CORE = r"""
## 71.1 Rule
Every weapon is **fictional** (name, logo, exact shape) but built from **real engineering logic**: a believable action
type, calibre class, mass, length, ergonomics and sound. No real trademarks (CLAUDE.md).

## 71.2 The starter arsenal (from `dims.py`)
| Name | Class | Calibre class | Muzzle velocity | Fire | Mag | Effective range | Mass (loaded) |
|---|---|---|---|---|---|---|---|
| Kestrel 9 | Pistol | 9×19 class | 360 m/s | Semi | 15 | 50 m | 0.9 kg |
| Bastion .45 | Pistol | .45 class | 260 m/s | Semi | 8 | 40 m | 1.1 kg |
| Viper SMG | SMG | 9×19 class | 400 m/s | 900 rpm | 30 | 80 m | 3.0 kg |
| Monsoon SMG | SMG | .45 class | 280 m/s | 700 rpm | 25 | 60 m | 3.6 kg |
| Raptor AR | Rifle | 5.56 class | 920 m/s | 750 rpm | 30 | 400 m | 3.6 kg |
| Ironwood AR | Rifle | 7.62×39 class | 715 m/s | 600 rpm | 30 | 350 m | 4.1 kg |
| Harbor DMR | DMR | 7.62×51 class | 840 m/s | Semi | 20 | 600 m | 4.8 kg |
| Longwatch | Sniper | .338 class | 900 m/s | Bolt | 5 | 1,000 m | 7.0 kg |
| Breaker 12 | Shotgun | 12 gauge | 400 m/s | Pump | 6 | 35 m | 3.5 kg |
| Anvil LMG | LMG | 5.56 class | 900 m/s | 800 rpm | 100 | 450 m | 8.5 kg |

## 71.3 Design sheet (each weapon)
Action type, parts list (receiver, barrel, stock, grip, sights, rails), materials (polymer, steel, wood for older
designs), wear areas (edges, grip, mag well), sounds (Ch 87), reload steps (Ch 65), attachments supported (Ch 79),
handling stats (Ch 74), story (who uses it in Kalapur: police, crews, Syndicate).

## 71.4 Balance with realism
Realistic differences (velocity, recoil, mass) are kept; balance is tuned through damage, recoil magnitude and handling,
never by unrealistic behaviour (e.g. no pistol out-ranging a rifle).
"""
def appendices(ctx):
    return auto(ctx, "Weapon design", 0.0, "design sheet completeness", "same weapons",
                "Weapons it adds have fictional names and a complete design sheet")
