from common import standard
from dims import wet_albedo, wet_rough, kelvin_rgb

NUM, SLUG, TITLE = 2, "art-bible-kalapur", "The art bible: Kalapur's look, references and mood boards"

CORE = r"""
## 2.1 Purpose
This chapter defines **how Kalapur looks**, so that every model, material, light and prop made by anyone (the Lead, Agent B,
a future artist, a script) lands in the same world. Kalapur is a **fictional Indian coastal megacity**: think of the
feeling of Mumbai's old docks, chawls, sea face and local trains, Kolkata's old facades, Chennai's harbour light and
Hyderabad's old-city lanes, combined into a place that is nowhere and everywhere. No real landmark is copied.

## 2.2 One sentence
> **"A monsoon city at 2 AM: orange sodium light on wet black roads, pink and green neon in puddles, rust and
> peeling paint everywhere, laundry and wires overhead, steam from a tea stall, and danger in every lane."**

## 2.3 The visual pillars of Kalapur
| Pillar | What it means | Never |
|---|---|---|
| **Monsoon wet** | Roads are dark and reflective most nights; walls have water streaks and moss at the base | Dry, dusty "desert" look in Kalapur |
| **Sodium orange + cool accents** | 2,000 K sodium is the base; LED white, neon pink/green/blue and screens are accents | Uniform white daylight at night |
| **Layered decay** | 3–5 layers on every wall: plaster, paint, repaint, posters, stains | Clean single-colour walls |
| **Vertical clutter** | Wires, cables, laundry lines, water tanks, AC units, signboards between 3 m and 12 m | Empty air above the street |
| **Human traces** | Slippers at doors, buckets, scooters, plastic chairs, tiffin boxes, shrine niches (generic, non-denominational lamps and flowers only) | Abandoned "post-apocalyptic" emptiness |
| **Sea presence** | Salt stains, rust, gulls, horns, fog rolling in from the harbour | Inland feel in coastal districts |

## 2.4 Colour script through the night (D-83)
| City time | Key light | Fill | Accents | Mood |
|---|---|---|---|---|
| 20:00 | Last blue sky 9,000 K at 3 lux | Shop interiors 3,000 K | Neon turning on | Busy, warm, hopeful |
| 21:00–23:59 | Sodium 2,050 K | Windows 3,000 K, sky 0.2–0.5 lux | Neon, screens, headlights | Working night |
| 00:00 | Sodium | Fewer windows (45%) | Event lights (police blue/red, fires) | Tension |
| 01:00–02:59 | Sodium + LED | Moon 0.2 lux | Sirens, muzzle flashes, lightning | Danger, peak |
| 03:00–03:16 | Sodium | 20% windows | Cache flares | Rush |
| 03:17 | Sodium dimming to 60% (power cuts) | Moon | Red siren wash | Lockdown |
| 04:00 | Pre-dawn sky 12,000 K at 2 lux | Street lights fading | First kettle steam | Exhaustion, relief |

## 2.5 District looks (mood boards described in words)
### Docks
Rusted containers in 6 faded colours (oxide red, navy, teal, mustard, grey, white with rust bleed); chalk numbers;
puddles in tyre ruts; cranes as silhouettes with red aviation lights; sodium on tall poles; fog from the sea; tea stalls
with blue tarps; diesel stains; rope coils; fish crates. **Ground:** cracked concrete and asphalt patches.

### Chawl Lanes
Three- to five-storey chawls with long shared balconies; green and blue painted wooden railings; laundry on every
balcony; tube lights in corridors; mosaic tile stairs; water tanks on roofs; wires in bundles; small shops at ground
level with roll-up shutters painted with shop names in Hindi and English; scooters parked tight; open drains with
metal grates. **Ground:** broken paver blocks, puddles, chalk hopscotch marks.

### Old City
Colonial-era stone and lime-plaster facades, carved wooden balconies, arched windows, bazaar lanes under cloth awnings,
brass and copper shops, hand-painted signboards, pigeons on cornices, overhead tangled cables, old cinema hall with a
neon sign. **Ground:** stone setts and asphalt patches.

### Fort
Basalt stone walls, the clock tower (always 3:17), cannons, moss, a dry moat, sodium floodlights on the walls, banyan
roots breaking stone. **Ground:** stone paths, grass, mud.

### Glass Towers
Glass and steel offices, LED strip lighting, digital billboards, wet plaza tiles, security booths, a metro station
entrance; contrast of new wealth against old city below.

### Fish Market
Wet floors at all hours, ice crates, blue plastic, hanging tube lights, gutters, gulls, steel tables, salt-stained
everything; extremely dense; the loudest district.

### Rail Yard
Tracks, sleepers, ballast stones, parked local train rakes, overhead catenary wires, signal lights (red/green/yellow),
sodium floodlights on masts, graffiti on train sides (fictional tags only).

### Sea Face
A long sea wall promenade, tetrapods, street-food carts, sodium lamps in a curved line ("necklace" view at night),
high-rises behind, crashing waves spraying the road in storms.

### Tunnels
Concrete, LED strips every 5 m, water seepage, cable trays, maintenance doors, echoes; very dark beyond the lights.

### Hills
Bungalows, trees, steep roads, viewpoints over the city, fewer lights, more moonlight.

## 2.6 Materials list (the Kalapur library, see Ch 21–30)
Asphalt (fresh, worn, patched), concrete (cast, cracked, stained), red brick (exposed, plastered-over), lime plaster
(painted in 8 Kalapur colours), corrugated tin (galvanised, painted, rusted), rusted steel, painted steel (container
paints), stone (basalt, sandstone), ceramic and mosaic tiles, old wood (painted, raw), cloth (awnings, laundry, tarps),
blue plastic tarp, glass (clear, dirty, frosted, broken), water.

**The 8 Kalapur wall paints** (linear albedo after sun fading):
| Paint | sRGB (faded) | Where |
|---|---|---|
| Chawl green | #6E8F6A | Chawl railings and walls |
| Sky blue | #7FA4C2 | Chawl walls, shutters |
| Ochre | #C49A4E | Old City facades |
| Salmon pink | #D08F84 | Residential walls |
| Lime white | #D9D4C7 | Old City, Fort buildings |
| Turquoise | #4FA3A0 | Shop fronts |
| Oxide red | #8C3B2E | Doors, railings, containers |
| Dust grey | #9A9690 | Everything after 20 monsoons |

## 2.7 Signage and text
- Bilingual signs (Devanagari + English) in hand-painted styles; fictional shop names only ("Laxmi Tea House" style
  generic names are allowed only when not a real chain; prefer invented names like "Kesar Chai Corner").
- No real brands, logos or political symbols. Election posters show fictional candidates (Step 11 elections can reuse them).
- Text must be legible at 10 m on high tier and remain as shapes on low tier (Ch 40).

## 2.8 People look (Ch 46–60)
Indian body types and skin tones from fair to deep brown with warm and olive undertones; everyday clothing: shirts,
kurtas, sarees, salwar kameez, jeans and T-shirts, rain jackets, plastic slippers, sneakers, workers' uniforms
(fictional), police uniforms (fictional insignia). Wet hair and clothes in rain. **No exaggeration**: no superhero
bodies, no cartoon faces.

## 2.9 Do and don't (quick rules for every asset)
| Do | Don't |
|---|---|
| Use measured real sizes | Scale "by eye" |
| Add 3 layers of wear | Ship clean, factory-new assets |
| Check under sodium, LED, neon, flashlight | Approve under a white editor light |
| Check wet | Approve dry only |
| Add sound for every material | Leave a material silent |
| Use fictional names | Use real brands or landmarks |
| Keep silhouettes readable | Hide players with tier-only effects |

## 2.10 Reference gathering from a phone
Real-world reference is collected as **written descriptions plus measurements** (owner or testers may add phone photos
later to `docs/art-reference/` if they choose; photos of people are never stored). For each asset, the reference note
records: real size, materials, colours, wear patterns, where it appears and its sound.

## 2.11 Approval process
1. The asset's reference note is written.
2. The asset is made (script/CI pipeline).
3. Screenshot test renders it under the four key lights, dry and wet, at two tiers.
4. The Lead compares with the reference note and the north-star scene (Ch 1.5).
5. Approved assets enter the manifest (Ch 6, 7).
"""

PAINTS = ["Chawl green", "Sky blue", "Ochre", "Salmon pink", "Lime white", "Turquoise", "Oxide red", "Dust grey"]


def appendices(ctx):
    def tdw(t, d, w):
        return (d["props_per_100m2"], f"{d['sodium']:.0%}/{d['led']:.0%}/{d['neon']:.0%}",
                "streaks+moss" if w["wet"] > 0.4 else "dust+stains", f"{t['tex']} px",
                "fog sea-side" if d["name"] in ("Docks", "Sea Face", "Fish Market") else "haze")
    def twt(c, w, t):
        return (c["phase"], f"{c['sky_k']} K", kelvin_rgb(c["sky_k"]), f"{c['windows']:.0%}",
                "mood holds on tier" if t["name"] != "low" else "mood holds (simplified)")
    def slw(s, l, w):
        return (wet_albedo(s["albedo"], s["porosity"], w["wet"]), wet_rough(s["rough"], s["porosity"], w["wet"], w["puddle"]),
                kelvin_rgb(l["kelvin"]), "3 wear layers", "approve under this light")
    def dtt(d, c, t):
        return (f"{c['windows']:.0%} windows", f"{int(t['crowd'] * d['people'] * c['crowd'])} people",
                "laundry, wires, tanks" if d["density"] > 0.7 else "sparse clutter", d["height_m"])
    def swt(s, w, t):
        return (PAINTS[hash(s["name"]) % 8] if s["name"] == "lime plaster" else "native colour",
                wet_rough(s["rough"], s["porosity"], w["wet"], w["puddle"]), f"{t['tex']} px", "Kalapur palette")
    def ltd(l, c, d):
        return (kelvin_rgb(l["kelvin"]), "key" if l["name"] in ("sodium streetlight",) else "accent",
                f"{d['sodium'] if 'sodium' in l['name'] else d['led'] if 'LED' in l['name'] else d['neon'] if 'neon' in l['name'] else 1:.2f}",
                "colour script row " + c["t"])
    def wst(a, s, t):
        return ("fictional markings", s["sound"], "wear on grip and edges", "no real brand")
    def clw(c, l, w):
        return ("everyday Indian clothing", "wet hair" if w["wet"] > 0.6 else "dry hair", kelvin_rgb(l["kelvin"]),
                "skin tone range check")
    def device_case(dv, d):
        return (f"Art bible check: {d['name']} on {dv['name']}", "Tier from the device; 21:30 steady rain; camera at eye height.",
                [f"Compare against the {d['name']} description in 2.5", "Count wear layers on 5 walls",
                 "Check the Kalapur paints and signage rules", "Check sodium/LED/neon mix", "Take a screenshot for the look test"],
                "The district is recognisable from the description; no clean walls; no real brands; mood holds on this tier.")
    def story(sid, title):
        return "All new places, props and characters follow the district look, palette and do/don't rules"
    return standard(ctx, dict(
        tdw=(["Props/100 m²", "Sodium/LED/neon", "Wall wear", "Textures", "Atmosphere"], tdw),
        twt=(["Phase", "Sky K", "Sky tint", "Windows lit", "Mood"], twt),
        slw=(["Wet albedo", "Wet rough", "Light tint", "Wear", "Approval"], slw),
        dtt=(["Windows", "People", "Clutter", "Height m"], dtt),
        swt=(["Paint", "Wet rough", "Texture", "Rule"], swt),
        ltd=(["Tint", "Role", "District share", "Colour script"], ltd),
        wst=(["Markings", "Impact sound", "Wear", "Rule"], wst),
        clw=(["Clothing", "Hair", "Light tint", "Check"], clw),
        device_case=device_case, story=story))
