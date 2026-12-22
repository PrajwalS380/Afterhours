# Realism detail pass: every object, part by part (D-1210)

The owner's direction (2026-12-11): what we have is about 1% of BGMI's realism. Every object in the game is to be
built part by part, down to the screws, then the bigger parts, then the outer shell. This page lists every object a
player sees, in the order we rebuild them, and what "done" means for each.

## How we build (₹0, from a phone, no desktop editor)
- **PartKit** (`game/art/part_kit.gd`): code-made hard-surface parts: tubes, turned parts, lofted shells, rounded
  blocks, plates cut to an outline, hex bolts, springs, rings, wave-cut discs.
- **One material per object.** Each vertex carries its own finish (clear-coated paint, chrome, machined metal, cast
  aluminium with a sandy grain, polymer with stipple, rubber, leather), so a part-rich object stays a few draw calls.
- **Close-up layer.** Bolts, chain links, tyre tread, stitching, cables sit in a second mesh drawn only within 14 m
  (and not built on the Low tier).
- **Automatic lower-detail versions** of every main mesh, chosen by the renderer with distance.
- **Built once per model**: the second bike of a model reuses the first one's meshes (1 ms instead of ~0.4 s).
- **Check by render**: `tests/tools/vehicle_render.tscn` (studio, 9 close shots per vehicle). Each object gets
  before/after renders before it's called done.

## Order (most screen time first)

| # | Object | What "part by part" means | Status |
|---|---|---|---|
| 1 | **Tez 160 bike** | wheels (tyre, tread, rim lip, 5 twin spokes, hub, axle nuts, valve, wave discs, sprocket), steering head on the raked axis (fork, seals, clamps, bar, grips, levers, reservoir, switches, mirrors, meter, LED headlight, screen, mudguard, indicators, caliper, hose, cables), frame, finned engine with covers and bolt rings, heat-tinted exhaust, swingarm, mono-shock spring, chain links, tank with shrouds and cap, stitched seat, tail lamp, plate, pegs, pedals, stand | **Built** (D-1210) |
| 2 | Guns in hand: Kestrel AR, Mamba SMG, Vesper 9 pistol, Breaker shotgun, Longshot rifle, Volt T2 taser | receiver halves with pins and screws, barrel with muzzle device, handguard with vents, rails with slots, sights, bolt/charging handle, trigger and guard, grip with texture, stock with buttpad, magazine with ribs and follower, sling points; attachments (red dot, compensator, vertical grip, extended mag) as real parts; held with both hands, stock in the shoulder; first-person gun and hands, aiming through the real sight or scope | **Built** (D-1211, D-1212) |
| 3 | Cars: Pikoo hatch, Saranga sedan, Dabba van; Tuk-Lite auto-rickshaw | panels with shut-lines, door handles, mirrors, wipers, grille, lamps with reflectors, glass with frames, interior (seats, dash, wheel), wheels as on the bike, exhaust, number plates; on the auto: front panel, canvas hood on hoops with seams, single-sided front fork, louvred engine cover, spare wheel | **Built** (D-1213) |
| 4 | Boats: Bijli 330, Doonga 15 | hull planking/strakes, rubbing strip, cleats, rails, outboard motor (cowl, leg, prop), seats, fuel tank; banded paint, strakes, rubbing strip, cockpit, consoles, windscreens; dinghy planks, ribs, thwarts, oars | **Built** (D-1214) |
| 5 | Loot on the ground: ammo boxes, meds (bandage, medkit, adrenaline), grenades (frag, smoke, flash), attachments, cash | each a real object (printed box with flaps, roll of bandage, kit case with latches, syringe, grenade body with lever and pin) instead of a coloured box; also weapons, attachments, cash, vests, helmets, partner tags and clues, all resting on the ground | **Built** (D-1215) |
| 6 | Gear on people: helmet, vest, backpack, holster | shells with straps, buckles, pouches, stitching (ground versions D-1215; worn vest and helmet D-1216; backpack and holster wait for those items to exist) | **Built** (D-1216) |
| 7 | Street props: lamps, barrels, crates, barriers, poles, bins, gas cylinders, carts, AC units, signs | Poly Haven models where they exist; the rest part by part (D-1217) | **Built** (D-1217) |
| 8 | Buildings: doors, windows, shutters, railings, stairs, wiring, pipes, balconies | frames, glass, hinges, handles, gutters (D-1218; balconies left out, see there) | **Built** (D-1218) |
| 9 | Inside rooms: ceiling fans, tube lights, switchboards, wall shelves, calendars, wall clocks | only things on walls and ceilings, so nothing blocks movement or hides loot; one instanced mesh per kind | **Built** (D-1219) |
| 10 | Street surface: kerbs, manhole covers, storm-drain grates, road markings, speed breakers | flat or kerb-height only, so cars and people are not affected | **Built** (D-1220; speed breakers left out) |
| 11 | Litter and wear: paper and plastic litter, leaves, cigarette ends, wet stains, torn posters on walls, damp moss (paan stains were taken out: they read as blood, D-1554) | flat decals only, merged per stretch; fits the ~40 draw calls left on Medium | **Built** (D-1221; no extra draw calls) |
| 12 | Moving details: ceiling fans turning, tube lights flickering, wires and cloth swaying | vertex shaders on the existing meshes, no new draw calls | **Built** (D-1222 fans and tubes; D-1257 wires and stall cloth) |
| 13 | People: shoes, then clothes (collars, plackets, buttons, pockets, cuffs, hems, belts, zips, seams) | shoes built (D-1223); clothes built (D-1224: zips, collars, plackets, buttons, pockets, yokes, hems, drawstrings) and the body's inside-out winding fixed; fingers, palm-in hands and sleeve cuffs (D-1225); jaw, chin, standing collars and sloped normals (D-1226); the face part by part (D-1227); round shoulders, long hair's fall (D-1228); cross-body sling (D-1229); the face's bone structure and shaped ears (D-1248); shoulders and long hair (D-1249); beards (D-1250); relaxed hands with nails (D-1251); skin detail (D-1254) (belts skipped: every top is worn untucked and covers them) | **Built** |
| 14 | Weather: rain streaks, splashes, drips, and no rain or puddles under roofs | soft streaks (D-1230); splashes on the road (D-1231); dry under cover (D-1237); drips off the roofs (D-1253) | **Built** |
| 15 | Buildings: windows on blank walls, curtains, lit rooms, then balconies, grilles, AC units, signs | blind windows with curtained lit/dark panes (D-1232); AC units and grilles (D-1252); shop signs (D-1256); box grilles with plants or washing in place of balconies (D-1261) | **Built** |
| 16 | Market and loose props: stalls, fish counters, crates and pallets, the bar counter | stalls built (D-1233); loaded pallets for the loose boxes (D-1234); container frames and doors (D-1241); the gantry crane (D-1242); parked cars are the real cars (D-1235); fish counters (D-1236); the fountain, bar counter and metro kiosks (D-1244) | **Built** |
| 17 | Vehicles in the world: parked cars, the metro train, delivery trucks, boats | parked cars (D-1235); the metro train and its rails (D-1238); the station's void and lit platform (D-1239); the extraction trawler (D-1240); the fish market's delivery trucks are the parked vans (D-1235) | **Built** |
| 18 | Things you use in LAST CALL: payphones, vault doors and terminals | built (D-1243) | **Built** |
| 19 | Fixed fittings: the Market fountain, the Nightclub bar, the metro kiosks | built (D-1244) | **Built** |
| 20 | Sector lamp posts: base, pole, lantern lit in its colour | built (D-1245) | **Built** |
| 21 | The waterfront: sea wall bays, pier railings and piles | built (D-1246) | **Built** |
| 22 | The map's boundary wall: precast bays, stains, barbed and razor wire | built (D-1247) | **Built** |
| 23 | People's faces: brow, sockets, cheekbones, lips, chin; real ears; hair without glare | built (D-1248) | **Built** |
| 24 | People's shoulders (deltoid, trapezius) and the fall of long hair | built (D-1249) | **Built** |
| 25 | Facial hair: beard, stubble, moustache grown over the jaw and lip | built (D-1250) | **Built** |
| 26 | Hands: curled fingers, knuckles and joints, fingernails | built (D-1251) | **Built** |
| 27 | The training range: pallets, concrete walls, platform, tunnel, boundary bays | built (D-1255) | **Built** |
| 28 | Eyes: wet ball, ringed iris and pupil, lids that close along the eye, lashes, brow hairs | built (D-1258) | **Built** |
| 29 | Nose: blended into the face, bridge, rounded tip, nostril wings and creases, nostrils | built (D-1259) | **Built** |
| 30 | Hair: scalp shell to a real hairline (temples, ears, sideburns, nape), strands and clumps | built (D-1260) | **Built** |
| 31 | Building walls: photoscan repeat broken; rising damp, ledge streaks, plaster patches, cracks | built (D-1262) | **Built** |
| 32 | People standing still: breathing, weight shifts from leg to leg, arms hanging unevenly | built (D-1263) | **Built** |
| 33 | People's feet: ankle bones, heel strike, flat stance, toe-off, toes up in the swing, flat when standing | built (D-1264) | **Built** |
| 34 | Window glass: a room behind each blind window (walls, tiles, fan, doorway, calendar, almirah, bulb or tube light, a TV in some dark rooms); wavy, dusty old glass | built (D-1265) | **Built** |
| 35 | Clothes: creases behind the knees, inside the elbows, across the lap, stacked at the hem, round the waist | built (D-1266) | **Built** |
| 36 | Walking and running: knee bends in the swing, gives at heel strike; pelvis dips; steady head; running bob, knee drive, lean, bent arms | built (D-1267) | **Built** |
| 37 | Training range: target mannequins (scoring rings, tape patches, steel stand), trestle tables, steel ramp, slab roof, marker posts | built (D-1268) | **Built** |
| 38 | Shooting: spent cases thrown, bouncing and lying on the ground; a muzzle flash shaped as petals and a tongue of flame | built (D-1269) | **Built** |
| 39 | Bullet impacts by surface: sparks only off metal, dust in the surface's colour, chips and splinters, thrown out of the surface | built (D-1270) | **Built** |
| 40 | Night sky: rolling cloud deck lit from below, dark gaps, rain shafts at the horizon, darker over the sea, no banding | built (D-1271) | **Built** |
| 41 | Rooftop hoardings: printed face lit in pools by three flood lamps, braced steel truss, walkway; no more glowing boxes | built (D-1272) | **Built** |
| 42 | Roof water tanks (ribbed drum, lid, pipes, valve, plinth) and window AC units as shared instanced part models | built (D-1273) | **Built** |
| 43 | Beach bonfire: lumpy ring stones, ash, glowing charcoal, split-log teepee with charred feet, shader flame tongues and smoke, grooved driftwood seats | built (D-1274) | **Built** |
| 44 | Night-market date lane: twelve part-built stalls (counter, bamboo frame, tarp, produce, scale, slate, bulb), instanced | built (D-1275) | **Built** |
| 45 | Ferris wheel: double laced rims, hub and crossed spokes, bulbs/neon/LED, lattice A-frame towers, fifteen gondolas hanging level | built (D-1276) | **Built** |

Phone budget per object (Medium tier): ≤ ~35k triangles beyond 14 m, ≤ ~8 draw calls; the first build of a model is
done during the map's loading screen.

## Round 3 — the whole game to the level of the royal entry (D-1558)

**A. People move like people (L-517).** Movement speed, hitboxes and netcode stay as they are (T-19: only
`PlayerBody.apply_command()` moves a body); this is what the body *looks* like while it moves.
1. The realistic body in matches: a lighter version for phones, wearing the player's own look.
   **Next, before sitting and sleeping** (owner, 2026-12-22, saw the old body in the movement test and asked why).
2. Turning: head and eyes first, then chest, then hips, then feet stepping round; full 360° with no sliding.
3. Starting, stopping and changing direction: lean into it, plant a foot, shift weight.
4. Walk, run, sprint, strafe and backpedal in every direction, feet locked to the ground, slopes and stairs.
5. Crouch, prone and crawl; sit on chairs, ledges and the floor; lie down on the back or side to sleep; getting up from each.
6. Jump, land, vault, climb, enter and leave vehicles, carry; breathing and tiredness after a sprint.
7. A free-look camera round your own character, and a movement check scene that measures foot sliding and joint limits.

**B. Every place (L-518)**, in the order a player meets them: LAST CALL streets, Harbour docks, Chawl Lanes and hideout,
Night Market, Glass Towers, train, prison, fight club, businesses, crew HQ, tutorial docks. For each: sky and light
first, then ground, buildings, windows, vehicles, props, people, weather; one picture before and one after.

**C. Everything held or driven:** weapons, bikes, cars, autos, part by part to the same close-up standard.
