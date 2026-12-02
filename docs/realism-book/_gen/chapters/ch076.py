from common import auto
NUM, SLUG, TITLE = 76, "damage-model-medical", "The damage model, injuries and medical realism"
CORE = r"""
## 76.1 Hit zones
Head (×2.2), neck (×1.6), upper torso (×1.0), lower torso (×0.9), arms (×0.6), legs (×0.7), hands/feet (×0.4).
Armour (vest levels 1–3) reduces torso damage by 30/45/60% and degrades with hits; helmets reduce head damage.

## 76.2 Injuries (gameplay effects, no gore)
| Injury | Cause | Effect | Treatment |
|---|---|---|---|
| Bleeding (shown as a status, not blood) | Rifle/pistol hits without armour | Slow health loss | Bandage (3 s) |
| Leg injury | Leg hits, falls | Limp, no sprint | Splint/medkit |
| Arm injury | Arm hits | More sway, slower reload | Medkit |
| Concussion | Explosions nearby | Blurred hearing (ringing), slower aim briefly | Time/medkit |
| Frostbite / heat | Survival (Ch DR-027) | Slower hands | Camp/medic |
Medics heal faster and fully; kits partial.

## 76.3 Downed and revive (built)
Downed after lethal damage in squads; bleed-out timer; revive 6 s (medic 4 s).

## 76.4 Presentation
No gore. Damage shows through animation (Ch 68), fabric/dust puffs, screen edge desaturation, heartbeat audio,
bandage visuals on the character after healing.
"""
def appendices(ctx):
    return auto(ctx, "Damage model", 0.0, "injury consistency", "same rules",
                "Combat it adds uses hit zones, armour and injuries without gore")
