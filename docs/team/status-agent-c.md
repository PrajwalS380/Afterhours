# Agent C — status

Updated by Agent C in the same PR as each ticket. Tickets: [`agent-c-tasks.md`](agent-c-tasks.md).

**Now:** C-01 to C-15 in review. C-16 was finished when the new plan cancelled it, so it is only saved on its branch (section 6 checks not run).

| Ticket | Status | PR | Draw calls before → after (Medium, worst view) | Notes |
|---|---|---|---|---|
| C-01 | in review | #296 | no change (docs and pictures only) | baseline below; pictures `renders/C-01-vehicles.webp`, `C-01-guns.webp`, `C-01-places.webp` |
| C-02 | in review | #297, on top of #296 | driver's view 22 → 23, looking down 19 → 20, from outside 28 → 29 | `renders/C-02.webp` (left before, right after) |
| C-03 | in review | #298, on top of #297 | rider's view 23 → 24, looking down 25 → 26, from outside 25 → 26 | Tez only (see Asks). `renders/C-03.webp` (left before, right after; the outside picture on the right has the bar turned) |
| C-04 | in review | #299, on top of #298 | same number of surfaces per gun as before (1 to 4) | All six guns, one commit each. `renders/C-04.webp`: before and after from the side, then before and after when aiming (Longshot: at the hip) |
| C-05 | in review | #300, on top of #299 | nothing in the game changed | 22 more places in the draw check, all inside their limits (table below); the texture error found and fixed |
| C-06 | in review | #301, on top of #300 | Low 148 → 141, Medium 339 → 335, High 406 → 426 | `renders/C-06.webp`: left before, right after; bottom row: close looks at the new market |
| C-07 | in review | #302, on top of #301 | unchanged: Low 141, Medium 334, High 425 at the busiest view | `renders/C-07.webp`: left before, right after: real shutters, posters, a painted end wall, a shutter left half open, rain in the lamp's light |
| C-08 | in review | on top of #302 | Low 149 (prison, as before), Medium 335, High 421 | `renders/C-08.webp`: outside before, after, inside before, after. The five plainest: godowns, metro hall, homes, tower, nightclub. Every other main hall got the same treatment |
| C-09 | in review | on top of #303 | unchanged | `renders/C-09.webp`: left before, right after: courier, workshop, prison, crew HQ, bank, loft. No rain, puddles or black skirting indoors |
| C-10 | in review | on top of #304 | see the PR | `renders/C-10.webp`: left before, right after: bank, prison yard, Pier Zero, shops in Rooftops, a café's street, the Fort |
| C-11 | in review | on top of #305 | 2 to 3 per item up close, as before | `renders/C-11.webp`: before and after side by side, 14 of the 30 items. New picture tool `loot_render` |
| C-12 | in review | on top of #306 | see the PR | `renders/C-12.webp`: in every picture the downloaded model is on the left, our three are on the right; the last four at night. New picture tool `props_render` |
| C-13 | in review | on top of the C-12 PR | see the PR | `renders/C-13.webp`: first row the beach before and after; below, in every picture the download is on the left half and ours on the right (from 1 m and 5 m). New picture tool `surface_render`, which also measures cost |
| C-14 | in review | on top of the C-13 PR | yard 149 → 130, cell hall 148 → 135; escape on Low: yard 166 → 139, street 221 → 147 | `renders/C-14.webp`: left before, right after: yard, cell hall, a cell, mess, workshop. The escape was over the Low limit and not in the draw check; now it is in it |
| C-15 | in review | on top of the C-14 PR | heist rooms unchanged (Low 29 to 76, Medium 75 to 177); bank street 113 → 179, hall 63 → 118 on Medium | `renders/C-15.webp`: before, after, before, after. Six of the Glass Towers bank, then the 15 weakest heist rooms. All 47 room kinds got their own things. New tool `heist_room_render`. Building a heist takes about 0.3 s longer in this container; phones not measured |
| C-16 | saved, no PR: cancelled by the new plan of 2026-12-23 | on top of the C-15 PR | unchanged: a car with two people 34 on Medium, the boat 22 | `renders/C-16.webp`: before, after, before, after. Includes the Dabba van's driving position (proposed as C-18) and the Bijli's dials, which were sunk in its dashboard. `vehicle_render` got `--hurt`, `--off` and three close-ups |

## Baseline (C-01), on `core/menu-look` at 2326670, 2026-12-22
| Check | Result |
|---|---|
| 1 compile | 741 scripts, 0 failed |
| 2 imports, LODs, words, i18n | 0 problems (116 textures, 16 models, 152 long sentences, 2359 strings) |
| 3 unit tests | 1258 passed, 0 failed, no script errors |
| 4 draw calls | PASS on Low, Medium and High |

**How checks 3 and 4 are run here:** the same tests, split over processes side by side, each with its own settings folder.
Unit tests: all 256 files, each run once, in 4 blocks that keep the normal file order (100 s instead of ~6 min). Draw calls: one process per tier, never more than two at once (memory).

Worst view per place (limits 150 / 350 / 450):

| Place | Low | Medium | High |
|---|---|---|---|
| warehouses | 13 | 108 | 108 |
| metro | 25 | 180 | 180 |
| rooftops | 26 | 194 | 183 |
| apartments | 14 | 164 | 173 |
| market | 12 | 150 | 248 |
| nightclub | 64 | 283 | 298 |
| containers | 41 | 138 | 161 |
| fish_market | 52 | 298 | 354 |
| docks | 67 | 321 | 381 |
| road_ns_east | 39 | 189 | 189 |
| road_ns_west | 46 | 231 | 231 |
| road_ew_north | 49 | 176 | 176 |
| road_crossing | 45 | 187 | 221 |
| date:rooftop | 59 | 98 | 98 |
| date:night_market | 38 | 84 | 84 |
| date:bonfire | 118 | 162 | 162 |
| date:ferris_wheel | 27 | 41 | 31 |
| hub | 146 | 337 | 375 |
| glass_towers | 125 | 217 | 217 |
| last_train | 32 | 39 | 39 |
| prison | 149 | 149 | 149 |
| heist:0 | 84 | 186 | 186 |
| heist:9 | 66 | 181 | 181 |
| heist:12 | 79 | 160 | 160 |
| fight_club | 78 | 78 | 78 |
| fort | 94 | 178 | 178 |
| pier_zero | 103 | 186 | 186 |

Closest to its limit: prison on Low (149 of 150), the Night Market on Low (146) and Medium (337), the docks on Medium (321).

## Top 20 that look worst today
Pictures: V = `C-01-vehicles.webp`, G = `C-01-guns.webp`, P = `C-01-places.webp`.

| # | What is wrong | File | Picture | Ticket |
|---|---|---|---|---|
| 1 | **Dabba van:** from the driver's seat the dashboard fills the view; the wheel, the dials and your hands are out of sight | `car_look.gd`, `car_dash.gd` | V row 3, right | done with C-16 |
| 2 | **Tez bike:** looking ahead there is no bike at all; looking down the grips are cut off | `bike_look.gd`, seat eye (Lead) | V row 1, right | C-03 |
| 3 | **Mamba:** when you aim, the back of the red-dot sight is a solid block, so you aim at plastic | `gun_look.gd` | G row 2, 3rd | C-04 |
| 4 | **Auto:** the meter is a blank grey rectangle, the dash an empty strip | `auto_look.gd` | V row 1, left | C-02 |
| 5 | **Breaker:** the aimed view is one flat grey block and one flat green one | `gun_look.gd` | G row 2, 1st | C-04 |
| 6 | **Night Market:** the stalls and the ground between them are nearly black | `hub_district.gd`, `market_lights.gd` | P row 2, last | C-06 |
| 7 | **Glass Towers lobby:** a huge empty hall, small counters, a pattern of hard white squares above | `glass_towers_map.gd` | P row 3 | C-15 |
| 8 | **Prison yard:** a plain grey block with rows of the same window | `prison_venue.gd` | P row 3, last | C-14 |
| 9 | **Metro building:** 100 m of blank blue wall with one door | `harbour_map.gd`, `metro_front.gd` | P row 1 | C-08 |
| 10 | **Bijli boat:** the helm is an empty panel with no dials; the hands do not touch the wheel | `boat_look.gd` | V row 4, left | C-16 |
| 11 | **Skyline from the market:** lit windows hang in the air because the houses behind them can't be told from the ground | `game/world/` (far city) | P row 1, last | C-10 |
| 12 | **Shop walls:** the same torn poster sheet again and again, looks like cut paper | `shop_rows.gd`, `wall_wear.gd` | P row 1, 3rd | C-07 |
| 13 | **Doonga:** rowing, your own hair hangs in the picture and nobody holds the oars | `boat_look.gd`; hair is the Lead's | V row 4, right | C-16, Asks |
| 14 | **Fort courtyard:** a very large empty stone floor, a flat dark lawn outside | `fort_map.gd` | P row 5 | C-17 |
| 15 | **Kestrel:** the rear sight is thick and covers what you aim at; smooth toy-like stock | `gun_look.gd` | G row 2, 2nd | C-04 |
| 16 | **Businesses:** all seven share one shell with the same stains in the same places; bare floors | `business_venue.gd` | P last rows | C-09, C-17 |
| 17 | **Cell block:** a rain streak indoors, a long bare wall | `prison_venue.gd` | P row 4, 1st | C-09, C-14 |
| 18 | **Cars from outside:** paint has no depth, body looks like one plastic piece | `car_look.gd` | V rows 2 and 3 | C-16 |
| 19 | **Containers:** flat colours, no dents, rust or dirt, on three maps | `harbour_map.gd`, `territory_map.gd` | P row 2 | C-08, C-13 |
| 20 | **Longshot, Vesper, Volt:** large smooth faces with no marks or wear | `gun_look.gd` | G rows 1 and 2 | C-04 |

## Decisions (D-3001 and up; the Lead copies them to `docs/decisions.md`)
| ID | What | Why | Status |
|---|---|---|---|
| D-3001 | **The auto-rickshaw has a real cockpit** (`auto_dash_look.gd`). A padded dash with a meter pod: round speedometer, fuel gauge, odometer and four warning lamps, all live; a fare meter with its flag showing a fixed 28.50; switches, key with ring, choke; ribbed grips, levers and cables; a windscreen you can see, dusty outside the arc its wiper cleans; round-backed mirrors; a ribbed mat, brake pedal and tool box. A driver's own things: marigolds, a clip-on fan, a checked cloth, a drawn landscape card. | The auto is the vehicle of the city and its meter was a blank rectangle | Recommended |
| D-3002 | **One small roof lamp in an auto that a person drives** (range 1.5 m, no shadow, Medium and High only, never in passing traffic) | The footwell was black at night | Recommended |
| D-3003 | **The Tez has a real handlebar** (`bike_dash_look.gd`): a live phone-sized meter (speed, gear, revs, fuel, odometer, arrows) angled at the rider, switch pods with small symbols, blade levers with pivots, a brake reservoir, key, curved cables and round-backed mirrors. The meter is about a third bigger than a real one so its figures can be read on a phone. | Looking ahead you saw no bike at all, and the old meter was a thin blue strip | Recommended |
| D-3004 | **The Tez rider sits up** instead of leaning far forward, as on a commuter bike. Only the pose changed (`seating()` in `bike_look.gd`), not the camera, the speed or the hit shapes. | From the old pose the eyes were past the handlebar, so no camera angle could show it | Recommended |
| D-3005 | **Guns have their own surface** (`gun_finish.gdshader`): edges worn to bare metal, fine scratches, checkering, wood grain, and drops in the rain. Shapes are cut blocks with real windows (`PartKit.slab`), so you see the bolt and the round in the port. Largest gun: 25,000 triangles up close, 13,000 beyond 14 m. | A gun fills a third of the screen for the whole match | Recommended |
| D-3006 | **The Breaker is walnut and steel** instead of green plastic, and the guns carry a made-up maker, "SAGARKOT ARMS CO., KALAPUR", with a calibre and serial number. The Volt has a warning label. | Real guns are marked; each gun should be told apart at a glance | Recommended |
| D-3007 | **Without a screen, map props load one at a time on one thread.** The rare `Parameter "t" is null` (texture_2d_initialize) is a Godot bug: its stand-in renderer for headless runs gives out texture numbers without a lock, and `CellLoader` loaded models on several threads. Loading our 16 models that way over and over gave that exact line and a crash within 25 s; one at a time, 270 rounds gave none. Phones have a real renderer and still load on several threads. | The streaming check failed about once in 60 runs | Recommended |
| D-3008 | **The Night Market lights itself** (`market_glow.gd`). Bulbs inside each stall light its goods and canopy; every other shop is open and shows a room behind its door, stocked by what its sign says; the wet stone carries pools of light and mirror images of lamps, signs and lanterns; steam over hot food (Medium and High). All in shaders. The 7 real lights stay 7 but stand in a zigzag where people walk instead of in a line down the middle, and a weak warm light stands for the street's own glow. | The goods, the ground and faces were nearly black a few metres from a lamp | Recommended |
| D-3009 | **One printed sheet for every poster, painted wall and shutter name** (`street_print.gd`, drawn in code once per match, 1024 × 1024). Ten made-up posters (films, coaching classes, a room to let, a lost dog …), two painted adverts (Kalapur Cement, Harbour Chai) and eight shop names. The shader tears, fades and curls each copy differently and leaves glue marks. No real people, phone numbers, parties or betting. | The same sheet was on many walls and its torn edges looked like cut paper | Recommended |
| D-3010 | **Shutters have real slats** (`shutter.gdshader`): five paints, dents, rust, side rails, a bottom bar with a padlock, faded names on more than half, and about one in six pulled down only part of the way with light behind. Far away the slats fade into one plain tone. The gap is a look only: it is still a solid wall. | They were flat up close and shimmered in curved lines from across the road | Recommended |
| D-3011 | **Rain is lit only inside a lamp's cone** (`light_shaft.gdshader`): two curtains of falling streaks and a fine spray near the lamp, stronger when it rains harder, none when it is dry. | There was hardly any rain to see under the lamps | Recommended |
| D-3012 | **The main halls are lit by a shader, not by lamps** (`hall_light.gdshaderinc`): rows of tube lights worked out per pixel, one in four dead, a few that flicker, all dark in a power cut. Fittings stand along the walls, at most 40 cm deep, or hang above 1.95 m. The middle of every hall stays open, so nobody can hide where they could not before. | The phone has no light slots left there. The halls were nearly black. They are brighter now, so people inside are easier to see | Recommended |
| D-3013 | **Every place tells the rain where its roofs are** (`NightKit.roofs`). Drops, wet floors and lamp rain stop under a roof, seen from inside or from the street. Before, only LAST CALL did this, and only on Medium and High; elsewhere the rain was simply switched off when you stepped inside. | Rain fell in rooms whenever you looked in from outside | Recommended |
| D-3014 | **One moon for every place** (`NightKit.MOON_TURN`, `moonlight()`): 30° up in the north-north-east, behind the bank, the prison and Pier Zero as you arrive. Its light now comes from there, so it runs over the wet ground towards you. The light is stronger because it falls at a lower angle, so the ground gets the same. The date spots keep their own moon (D-1600). | The moon stood in the north and the moonlight came from the south | Recommended |
| D-3015 | **Loot has the guns' surface and shows what is in it.** Open ammo boxes with their rounds, grenades with lever, split pin and ring, banknotes of a made-up Bank of Kalapur (lighthouse, no real money's design), first aid with a white cross on green. One shared surface with the guns (weave, gauze, printed card, chipped paint). | Everything you pick up was smooth plastic shapes from 30 cm | Recommended |
| D-3016 | **The Harbour's twelve small props are ours** (`dock_props.gd`): same sizes and places, three kinds each, one shared surface with rust, chipped paint, zinc, concrete, timber and wet shine. The lamp posts are zinc street posts with a sodium lantern instead of an English gas lamp drawn 2.3 times too big; the bins include the city's green and blue pair (wet and dry waste). Made-up names only. | The owner: "everything should belong to ours and we should build" (L-520) | Recommended |
| D-3017 | **The nine downloaded surfaces have our own version** (`own_surfaces.gd`, six shaders working in metres): sand, planks, chequer plate, painted steel, concrete, asphalt. Nothing repeats. `DocksDressing.surface()` gives ours under the old names, so the date places changed by themselves. The beach is now sand with ripples and footsteps, not gravel. | The owner: "everything should belong to ours and we should build" (L-520) | Recommended |
| D-3018 | **The prison is limewashed cream over green, not bare grey concrete**, with the jail's name, wing letter and room signs painted on, and the things in each room that say what it is (`prison_dressing.gd`). The yard's floodlights now really light the yard: their own housings shaded them and the rooms' tubes used up their places. | "A plain grey block … little life" (C-14 brief); a phone lights each mesh with at most 8 lamps | Recommended |
| D-3019 | **Every heist room hangs, lays down and lights what its job needs** (`heist_dressing.gd`): looks only, flat on walls, floor and ceiling, never over a door. **The Glass Towers bank is a warm marble hall** with a round steel vault door in a closed wall (before, there was an open gap above the door), lifts, a revolving door and a canopy; the yard behind it is old concrete lit by two floodlights. The floodlights make the back of the bank brighter; what guards see did not change | Recommended |
| D-3020 | **Cars and boats have their own surfaces** (`vehicle_finish`, `car_glass`, `car_lamp`): metallic paint, shut lines, road dirt behind the wheels, rain beads. **Damage shows:** dents, chipped paint and cracked glass follow the health the vehicle already has; nothing about damage itself changed. Number plates start with "KV", our own made-up code for Kalapur | Recommended |

## Draw calls of every place (C-05, highest view)
| Place | Low (150) | Medium (350) | High (450) |
|---|---|---|---|
| hub | 148 | 339 | 406 |
| fish_market | 47 | 296 | 348 |
| docks | 52 | 281 | 312 |
| nightclub | 62 | 262 | 286 |
| road_ns_west | 45 | 238 | 240 |
| range | 88 | 232 | 232 |
| practice | 79 | 222 | 225 |
| crime_scene | 84 | 216 | 216 |
| glass_towers | 111 | 196 | 196 |
| pier_zero | 103 | 186 | 186 |
| road_crossing | 45 | 183 | 210 |
| heist:9 | 70 | 182 | 182 |
| tutorial_lane | 135 | 179 | 179 |
| metro | 22 | 178 | 178 |
| road_ew_north | 45 | 175 | 175 |
| apartments | 14 | 165 | 165 |
| road_ns_east | 31 | 163 | 163 |
| date:bonfire | 118 | 162 | 162 |
| rooftops | 19 | 159 | 166 |
| heist:0 | 57 | 158 | 158 |
| fort | 82 | 151 | 151 |
| prison | 149 | 149 | 149 |
| tutorial_docks | 109 | 147 | 147 |
| drift | 96 | 142 | 142 |
| heist:12 | 61 | 141 | 141 |
| containers | 37 | 138 | 147 |

The rest (Low/Medium/High): market 5/112/112 · warehouses 13/108/108 · date:rooftop 59/98/98 · business:warehouse 81/92/92 · business:cafe 70/84/84 · date:night_market 38/84/84 · business:garage 72/83/83 · business:courier 72/83/83 · fight_club 78/78/78 · business:workshop 67/78/78 · business:tea_stall 63/77/77 · business:shop 58/69/69 · crew_hq:4 69/69/69 · safehouse:boat 67/68/68 · safehouse:basement 67/68/68 · crew_hq:3 68/68/68 · safehouse:loft 66/67/67 · crew_hq:2 58/58/58 · hideout 40/50/50 · date:ferris_wheel 27/41/39 · last_train 32/39/39 · crew_hq:1 36/36/36 · train_ride 35/35/35.

How it is counted now: all props of the map must be loaded, things behind walls get time to drop out, and the highest of four frames counts. Before, the same view gave 46 in one run and 16 in the next. **The full market is the tightest place: 148 of 150 on Low and 339 of 350 on Medium.** The prison has 1 to spare on Low.

## Asks for the Lead
- **The Job sim fails at random, about 1 time in 15 to 30, also on the untouched base.** Its step needs one win from seeds 11, 7 and 12, and in practice only seed 11 wins. Seed 11 should always play the same but does not: it lost 2 of 32 runs on aed24e1 and 1 of 32 on C-15. My guess, not proven: the navigation map updates on a side thread after a door opens (`glass_towers_map.gd`, `job_sim`). I did not change the test.
- **Two places are brighter now, by looks only:** the prison yard (C-14) and the yard behind the Glass Towers bank (C-15). I did not touch what guards can see. Please check on a phone that hiding there still feels right.
- **The nine downloaded surfaces are only used by `hero_docks.gd` now** (C-13): please mark them test-only in `tools/assets/polyhaven.manifest.json` too. `OwnSurfaces.make(id, options)` takes the same names and options if you want `hero_docks` on ours. The old comment in `date_spots.gd` (`_photo`, "photoscanned") is out of date.
- **Twelve downloaded models are only used by `hero_docks.gd` now** (C-12): `street_lamp_01, barrel_03, wooden_crate_02, plastic_crate_01, concrete_road_barrier, plastic_monobloc_chair_01, old_tyre, trashbag, metal_trash_can, propane_tank, utility_box_01, hand_truck`. If that test scene stays out of the phone build, please mark them test-only in `tools/assets/polyhaven.manifest.json` (as in D-1565). Or use `DockProps.build(id, variant)` in `hero_docks.gd` too; then nobody needs them.
- **Two moons are left, in your files:** `intro.gd:629` and `hero_docks.gd:170` turn their moonlight to (-38, 35, 0), but the sky draws the moon at (-30, 150, 0). Please use `NightKit.moonlight(self, energy, color, shadows)`, or set the sky's `moon_dir` to `moon.transform.basis.z` if the picture needs its own moon. Then take both out of `OWN` in `test_one_moon.gd`.
- **Lights that should have no shadow get one:** `Graphics.apply` (`graphics.gd:259`) turns shadows on for every DirectionalLight3D, also the soft fill lights. I worked around it for two of them.
- **Rain can stay on when you are indoors:** with D-3013 no drop is drawn under a roof, so the lines `weather.indoors = …` in the scenes (`business_scene.gd:234`, `raid_scene.gd:105`, `heist_scene.gd:226`, `job_scene.gd:159`, `territory_scene.gd:178`, `prison_scene.gd:225`, `escape_scene.gd:237`, `last_train_scene.gd:165`) only make the rain outside the door vanish. If you take them out, you see it rain through doors and windows. Not needed for this PR. `lane_garage.gd` and `crew_hq.gd` have no roofs in the map yet, so keep theirs.
- **A test that sometimes fails when the computer is busy:** `test_heist_building.gd :: test_building_blocks_locked_doors_and_navigates_when_open` ("the street to the vault"). It waits a fixed 60 frames for the navigation map. Failed 1 of 15 runs on your `aed24e1` too, with five running at once. Waiting for the map's own `map_changed` signal should settle it.
- **Rain streaks that lean with the wind (`game/fx/weather.gd`, one line):** please set `particle_flag_align_y = true` on the rain's `ParticleProcessMaterial`. `rain_streak.gdshader` now draws each streak along the way it falls; without this line it stays upright, as before.
- **Two shop signs use names of gods:** "GANESH TEA" and "LAXMI HARDWARE" (`fixture_parts.gd`, SIGNS). They were there before and are common shop names in India, so I left them. If the owner prefers other names, tell me and I change them.
- **CI needs a small change before this reaches `main` (`ci.yml`, the draw-call step):** the check now measures 95 views instead of 45 and will not fit in its 900 seconds in one go. Please run it once per tier, for example `for t in low medium high; do timeout 900 xvfb-run -a godot --path . --resolution 320x180 res://tests/tools/draw_call_check.tscn -- --tier $t 2>&1 | tee drawcalls_$t.log; grep -q "DRAW CALL CHECK PASS" drawcalls_$t.log; done`. `--places` and `--no-places` halve a tier again. Here a whole tier takes 5 to 8 minutes, half a tier 1.5 to 5.
- **Drops on guns indoors:** guns show rain drops whenever it rains. To dry them under a roof, set the instance shader parameter `wet` to 0 on the gun's meshes (as `tint` is set for skins) where `weather.indoors` is known.
- **Scope crosshair:** in the 1280 × 720 pictures only the lower post of the crosshair is visible; the two thin lines (0.12 mm in `view_model.gd`, `_make_reticle()`) are thinner than a pixel. About 0.3 mm would show.
- **The brief calls the Garuda a motorbike; in the game it is an SUV** (`garuda.tres`, `car_look.gd`, D-1369). So C-03 will do the Tez only, and its two-round-dial idea is left out unless you want a second bike.
- **A test that depends on its neighbours:** `test_weather_rules.gd :: test_a_car_stops_sooner_on_a_dry_road` failed once ("dry road 1 ticks < snow 1 ticks") when it ran straight after `test_weapons.gd` instead of in the normal order. Alone and in the normal order it passes. My guess, not proven: something left at the map's origin by the test before stops the car at once. Not caused by any change here.
- **Low tier, driving:** the driver's hands stay open and hover over the grips (seen in the auto); on Medium they close.
- **Doonga, first person:** the driver's own hair is drawn in front of the camera.

## Noticed, not fixed
- `sector_renders` and `seen_render`: the standard Fish Market view stands inside a parked vehicle.

## Proposed ticket
- **C-18 · The Dabba van's driving position (S).** Worse than most tickets above: you can't see the wheel, the dials or your hands. Lower the dash or bring it forward for this model so all three are in view, as in the other cars. **Done with C-16.**
- **C-19 · LAST CALL on the Low setting (L).** On Low the whole Harbour is still plain coloured boxes without surfaces (`Greybox.use_realism()` is off, decided in D-1055 when Low had no room). It draws only 62 of its 150 calls today, so there is room for real surfaces and the nearest details. This is what players with cheap phones see. Picture: `renders/C-05-low.webp`.
