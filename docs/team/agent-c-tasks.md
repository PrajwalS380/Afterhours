# Agent C — tasks (written by the Lead, 2026-12-22)

> **2026-12-23: the order below is on hold after C-15.** Read [`agent-c-new-plan.md`](agent-c-new-plan.md) first.

You are **Agent C: World & Machines**. You make everything that is not a person or a menu look real: vehicles, guns,
props, streets, buildings, rooms, sky and light. The **Lead** makes people, movement, screens, game rules and online play.
Work through the tickets **in order, without stopping to ask**, until none are left.

---

## 1. What we are building
**The game:** an 18+ multiplayer game for Android phones, India first. One rain-soaked Indian port city, **Kalapur**, at
night. You arrive, meet people and play: LAST CALL (12 players, grab cash and get out before 4:00 AM), heists, cases,
races, prison escapes, fight club, businesses, crews, and safe ways to meet people. It is called AFTERHOURS in the code
today and will be renamed **KAALVANSH** later by the Lead (L-519). Don't rename anything.

**The goal, in the owner's words:** "must be bgmi like realism, our goal is to beat bgmi realistic and cinematic experience"
and "focus on each part … starting from screw in it till engine, then outer parts". BGMI is the bar, and we are behind it
on size and polish. We win by being **better per metre**: every street, vehicle and room built part by part.

**The owner** is Prajwal. They work only from an Android phone, look at pictures and install the APK. Write to them in
short, simple English. Refer to other agents by role, never by name or model.

**Newest direction (2026-12-22):** players don't read. No explaining text in the world or on screens (`docs/plans/show-dont-tell.md`).

## 2. Rules that never bend
| Rule | Detail |
|---|---|
| Cost | ₹0. No paid services, assets or tools (D-02). |
| Everything is ours | Build it in code (GDScript meshes, shaders). **No images, models or sounds from the internet, no AI-generated pictures.** People come from MakeHuman and belong to the Lead. The Poly Haven files already in use are being replaced (C-12, C-13); never add new ones. |
| Names | Fictional brands, guns and vehicles only. No real logos, car badges, police names or emblems. |
| No red cross | It is a protected emblem. White cross on green, or the Star of Life (D-1450). |
| No gore | No blood, and nothing that **looks** like blood: no red-brown stains, red puddles or red specks on floors and walls (D-1554). |
| Safety | 18+ rules in `docs/safety-and-compliance.md`. Nothing sexual, no gambling, no real-money betting anywhere, not even as a sign on a wall. |
| Secrets | Never print, commit or paste keys, tokens or personal data. Never put the owner's details in a web request. |
| Looks only | You don't change speed, damage, hitboxes, map layout, cover, doors, loot places or net code. New props **don't collide** and don't block a path, unless a ticket says so. |
| Tests | Never skip, disable or loosen a test to get green. If a test is wrong, say why in your PR. |
| Git | Never force-push. Never push to another agent's branch, to `core/realism-bonfire` or to `main`. |

**Phone limits (checked by CI):**
- Draw calls in any view: **Low 150, Medium 350, High 450**.
- One vehicle or big object: up to about 35,000 triangles beyond 14 m and 8 draw calls (Medium).
- The bot match must stay under **16 ms a tick**; the APK under **150 MB** (it is ~140 MB, so no big files: ask before adding any file over 200 KB).
- The phone uses Godot's **mobile** renderer: no SDFGI, SSR or volumetric fog.

## 3. Branches and pull requests
```
main                      old; CI and the APK run on pull requests to it
└─ core/realism-bonfire   what the APK is built from (PR #295 → main). Lead only.
   └─ core/menu-look      the newest work. YOU START HERE and your PRs go HERE.
      └─ agentc/C-02-auto-cockpit   one branch per ticket
```
1. **`main` is hundreds of commits old. Never start from it.** Your clone opens on it, so:
   ```
   git fetch origin core/menu-look
   git checkout -b agentc/C-02-auto-cockpit origin/core/menu-look
   ```
   If your session forces its own branch name, use that name, but still start it from `origin/core/menu-look`.
2. Small commits, imperative mood ("Add dials to the auto's meter").
3. Before the PR: `git fetch origin core/menu-look && git merge --no-edit origin/core/menu-look`, then test again.
4. **PR: base `core/menu-look`**, title `C-02: The auto's cockpit`. The owner has asked for these PRs, so open them
   without asking. Only `gh api` works in the cloud sessions:
   ```
   gh api repos/PrajwalS380/Afterhours/pulls -f title="C-02: The auto's cockpit" \
     -f head=agentc/C-02-auto-cockpit -f base=core/menu-look -F body=@/path/to/body.md
   ```
5. **CI does not run on these PRs** (it only runs on PRs to `main`, to save build minutes). So you run the checks in
   section 6 yourself and paste the results. Don't start CI by hand.
6. **The Lead reviews and merges.** You never merge. Don't wait: start the next ticket. If it needs code from an unmerged
   PR of yours, branch from that branch and write "on top of #123" in the new PR.
7. After merging a few PRs, the Lead runs the full check and moves them to PR #295, which builds the APK for the owner.

**PR body:** what changed (3 lines) · before and after pictures (paths) · draw calls before and after · check results ·
anything you noticed but did not fix.

## 4. Who owns which files
| **You (Agent C) may edit** | **Lead only: don't edit** |
|---|---|
| `game/actors/vehicles/*_look.gd`, `car_dash.gd` | `vehicle.gd`, `vehicle_data.gd`, `game/data/**` (how things drive and shoot) |
| `game/art/weapons/gun_look.gd`, `game/art/loot_look.gd` | `game/camera/**` (hands, first-person view), `game/actors/player_body.gd` |
| `game/art/props/**`, `game/art/part_kit.gd` | `game/art/characters/**` (people) |
| `game/art/shaders/**` except the right-hand ones | shaders `person_*`, `hero_skin`, `royal_*` |
| `game/world/**` except the right-hand ones | `way_light.gd`, `night_clock.gd`, `play_today.gd`, `weather_rules.gd`, `life/crowd.gd` |
| Place builders: `last_call/harbour_map.gd`, `last_call/shop_rows.gd`, `glass_towers_map.gd`, `last_train_map.gd`, `train_line.gd`, `prison_venue.gd`, `fight_club_venue.gd`, `heist_building.gd`, `heist_rooms.gd`, `fort_map.gd`, `territory_map.gd`, `business_venue.gd`, `hub_district.gd`, `crew_den.gd`, `crew_parts.gd` | every `*_scene.gd`, `*_match.gd`, `*_rules.gd`, `*_config.gd`, `hub.gd`, `boot.gd`, `game/ui/**`, `game/tutorial/**`, `game/hideout/**`, `game/net/**`, `game/autoload/**` |
| `game/fx/night_kit.gd`: **add** functions; don't change what existing ones return without checking every place that uses them | rain, muzzle flash and impact effects elsewhere in `game/fx/` |
| `tests/unit/` for the files above, `tests/tools/*_render.gd`, `draw_call_check.gd` (`PLACES`, `ROAD_VIEWS`) | all other tests, `.github/`, `tools/`, `infra/`, `server/`, `project.godot`, `CLAUDE.md` |
| `docs/team/status-agent-c.md`, `docs/team/renders/` | all other docs |

Need a change on the right-hand side? Write it under "Asks for the Lead" in `status-agent-c.md` and carry on with what you can do.

**Not yours at all:** people, faces, clothes, animation, menus, HUD, loading, results, tutorial, hideout, intro, online, server, app name.

## 5. Set up (once per session)
Your cloud environment must allow `github.com`, `pypi.org`, `*.ubuntu.com`, `api.polyhaven.com` and `dl.polyhaven.org`
(use the same environment as the Lead's session). If the last two are blocked, tell the owner; many props would be missing from your pictures.
```
git fetch origin core/menu-look && git checkout -b agentc/C-01-baseline origin/core/menu-look
tools/dev/setup_agent.sh          # Godot 4.5.1, virtual screen, Python packages, assets, import, compile
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
```
**Read, in this order:** `CLAUDE.md` · this file · `docs/team/README.md` · `docs/plans/realism-detail-pass.md` (what is
already built, and how) · `docs/plans/bigger-than-bgmi.md` · in `docs/realism-book/`: `001`, `002-art-bible-kalapur`,
`005-device-tiers-budgets`, `011-night-lighting-design` · then only the chapters and decisions your ticket names. In
`docs/decisions.md` read a single row with `grep "^| D-1579 " docs/decisions.md`; the file is very long.

**How things are built here**
- **`PartKit`** (`game/art/part_kit.gd`): tubes, turned parts, lofted shells, rounded blocks, cut plates, bolts, springs, rings.
  Every vertex carries its finish (paint, chrome, machined, cast, polymer, rubber, leather), so a detailed object is still few draw calls.
- **Main mesh + close-up mesh:** bolts, stitching and cables go in the close-up mesh, drawn within 14 m and not on Low.
- **Build once, share:** the second copy of a model reuses the first one's meshes. Many copies → one `MultiMesh`.
- **Merge** things that never move into one mesh per material. Switch far rooms and the insides of closed buildings off.
- **Code style:** GDScript with types, tabs, `##` doc comments that say why, short functions, names a reader understands. Copy the style of the file you are in.

**The machine:** 16 GB. The unit tests use ~7 GB, the draw check up to ~10 GB, one picture ~3.5 GB. Never run the draw
check together with the unit tests, and take one picture at a time. A picture tool that ends with "Killed" is fine: it stops itself.

## 6. Checks
**While you work (seconds to a minute):**
```
godot --headless --path . --import                                                     # after a new file or class
godot --headless --path . --script res://tests/tools/compile_all.gd | grep COMPILE     # want: 0 failed
godot --headless --fixed-fps 30 --path . res://tests/test_runner.tscn -- --only car_look,vehicles
```
**Before every PR, all of these, one after the other:**
```
# 1  want: 0 failed
godot --headless --path . --script res://tests/tools/compile_all.gd | grep COMPILE
# 2  want: no problems
python3 tools/ci/check_imports.py; python3 tools/ci/check_lods.py; python3 tools/ci/check_words.py; python3 tools/i18n/extract.py --check
# 3  want: "0 failed" AND "No script errors" (passing tests with an engine error in the log still fail CI). About 6 minutes.
godot --headless --fixed-fps 30 --path . res://tests/test_runner.tscn > /tmp/tests.log 2>&1
grep -E "^TESTS|^FAIL" /tmp/tests.log; tools/ci/check_log.sh /tmp/tests.log
# 4  want: DRAW CALL CHECK PASS (start it after 3 has finished: both need a lot of memory)
xvfb-run -a godot --path . --resolution 320x180 res://tests/tools/draw_call_check.tscn 2>&1 | grep "^DRAW CALL"
```
**Only if you touched a map, venue or anything in `game/world/`:**
```
# 5  want: every line PASS. About 5 minutes.
python3 tools/ci/run_sims.py . small
```
**Only if you touched `harbour_map`, `shop_rows` or `game/world/`:**
```
# 6  want: every line PASS. About 11 minutes with NOTHING else running: they measure time.
python3 tools/ci/run_sims.py . timed
#    then the streaming check (want STREAMING CHECK PASS) and the far-away versions of buildings
godot --headless --fixed-fps 30 --path . res://tests/tools/streaming_check.tscn
godot --headless --path . res://tests/tools/bake_impostors.tscn && git status --short game/world/cells   # commit if changed
```
The checks write logs named `*sim*.log` into the folder. Don't commit them.

If you add words on a sign, run `python3 tools/i18n/extract.py` and commit `translations/`.
**Every new object gets a test** in the style of `tests/unit/test_car_look.gd`: it builds, its parts exist, it stays inside its size and triangle limit, and it has no collision unless it should.

## 7. Pictures
Look at your own work after every step, not only at the end. **Before you change anything, take the "before" picture.**
All tools: `xvfb-run -a godot --path . --resolution 1280x720 res://tests/tools/<tool>.tscn -- <options>`
| Tool | Shows | Example options |
|---|---|---|
| `drive_render` | driver's view, hands and controls, outside with people in it | `--vehicle tuk --out /tmp/c --shots "fpp;down;left;right;-2.6,1.6,-2.8,0,0.9,0"` |
| `vehicle_render` | studio close-ups of a vehicle | `--vehicle tez --out /tmp/c --shots cockpit,engine,side_r` |
| `view_render` | a gun in your own hands: hip, aimed, reload | `--gun breaker --out /tmp/c` |
| `gun_render` | studio views of a gun | `--guns breaker --views side,q34,top --out /tmp/c` |
| `place_render` | a venue, from any spot. For places whose `build()` needs nothing: businesses, prison, fight club, Glass Towers, train. The others: see `PLACES` in `draw_call_check.gd` for how each is built, and extend this tool | `--script res://game/business/business_venue.gd --kind garage --out /tmp/c --shots "a,6,1.8,4.2,-4,1.2,-3"` |
| `sector_renders` | the LAST CALL map from any spot (map coordinates) | `--out /tmp/c --shots "road,96,1.7,112,104,3,200"` |
| `sector_renders` | one of its nine sectors' standard view (slow: up to 5 min) | `--only apartments --out /tmp/c` |
| `hub_render` | the Night Market | `--view plaza --out /tmp/c` |
| `python3 tools/dev/sheet.py out.png before.png after.png` | pictures side by side | |

**What to check in every picture:** parts floating or passing through each other · black or blown-out areas · repeating
patterns · anything flat, empty or box-shaped · wrong size next to a person (1.7 m) · red that could be blood · one place the light comes from.
Would a BGMI player believe this is a real place? If not, it is not done.

**Save** one before/after sheet per ticket as `docs/team/renders/C-02.webp` (at most 1600 px wide and 250 KB), and send it to the owner in chat.

## 8. Decisions, status and "done"
- You make the art decisions. Write each one in `docs/team/status-agent-c.md` as `D-3001`, `D-3002` … marked **Recommended**. The Lead copies them into
  `docs/decisions.md`. Don't edit that file. Only the owner says **Confirmed**.
- Product questions (rules, money, safety, who sees what) are never yours: write them under "Asks for the Lead".
- Update your row in `status-agent-c.md` in the same PR as the ticket.
- **A ticket is done when** its acceptance list is true, the checks in section 6 pass on the exact commit you push, the picture sheet is saved, the PR is open and your status row says so.
- **Report honestly.** If something looks worse than you hoped or a check failed, say so.

---

# Tickets
| # | Ticket | Size | Needs |
|---|---|---|---|
| C-01 | Set up and take the baseline | S | – |
| C-02 | The auto-rickshaw's cockpit | M | C-01 |
| C-03 | The motorbikes from the rider's eyes | M | C-01 |
| C-04 | Guns close up, the shotgun first | L | C-01 |
| C-05 | Watch every place's draw calls; find the texture error | M | C-01 |
| C-06 | Night Market: brighter and warmer | M | C-05 |
| C-07 | LAST CALL's streets: shutters, posters, lamps in the rain | L | C-05 |
| C-08 | LAST CALL's plain main buildings | L | C-07 |
| C-09 | Rain and dark edges indoors | S | C-05 |
| C-10 | One moon | M | C-05 |
| C-11 | Loot and grenades in the hand | M | C-04 |
| C-12 | Our own props instead of the 12 downloaded ones | L | C-08 |
| C-13 | Our own surfaces instead of the 9 downloaded ones | L | C-12 |
| C-14 | Prison | M | C-05 |
| C-15 | Glass Towers and the heist targets | L | C-05 |
| C-16 | Cars, van and boats: second pass | L | C-03 |
| C-17 | Train, fight club, businesses, crew HQ, Fort, Pier Zero | L | C-14 |

"Seen" below means the Lead saw it in a picture on 2026-12-22. "Reported" means it is on the Lead's list from earlier: **take a picture first**; if it is already fixed, say so and move on.

## C-01 · Set up and take the baseline
**Why:** you need to know the tools work, and what "before" looks like.
**Do:** section 5; read the listed files; run checks 1–4 once on the untouched branch and write down the numbers. Take one picture of each:
all vehicles (`game/data/vehicles/`: tez, garuda, tuk, pikoo, saranga, dabba, bijli, doonga) with `drive_render`; all six guns with
`view_render`; the hub; all nine sectors; each entry of `PLACES` in `draw_call_check.gd`; every business kind (`game/business/business_config.gd`).
**Deliver:** `status-agent-c.md` filled in: check results, draw-call numbers, and your own **top 20 things that look worst**, each with file and picture.
Two or three contact sheets in `docs/team/renders/` (`C-01-vehicles.webp` …). If a check fails on the untouched branch, tell the Lead at once under "Asks".
**Done when:** the PR holds only docs and pictures. If your top 20 shows something worse than a ticket below, propose a ticket for it at the end of your status file.

## C-02 · The auto-rickshaw's cockpit
**Why:** the auto is *the* vehicle of an Indian city, and in first person you look at this all the time. Cars got theirs in D-1605; the auto did not.
**Seen:** the meter is one blank grey rectangle. The switch panel is a plain strip with three black cubes and a red dot. There is no key, no fare meter,
nothing personal. The windscreen has no visible glass. The floor and footwell are almost black. The mirror housings are plain blocks.
**Files:** `auto_look.gd` (cockpit), `car_dash.gd` and `car_cluster.gdshader` (how the cars' live dials work), `vehicle_look.gd` (how looks are updated).
**Read:** D-1213, D-1353, D-1605, D-1606; realism book `039-vehicle-models`.
**Build:**
1. A real meter: round speedometer with a moving needle and numbers, fuel gauge, odometer, warning lamps (neutral, indicator, high beam), lit at night. Drive it from the same values as the cars' cluster.
2. A mechanical **fare meter** on the left with its "for hire" flag and a small lit display (it shows the time or a fixed fare; it does nothing).
3. Key with a key ring, real toggle switches with bezels, horn button, choke knob, grips with ribs, brake and clutch levers with cables, throttle housing.
4. Glass you can tell is there: faint reflection, dusty wiper arc, wiper with arm, blade and motor. It must never hide the road.
5. Life: a string of marigolds, a small fan, a cloth on the dash, a photo card with a drawn landscape. No gods or religious images, no real brands, no party symbols.
6. Floor with a ribbed rubber mat, foot-brake pedal, tool-box lid under the seat; enough light to see it at night. Mirrors with a rounded shell, stem and glass.
**Don't** move the seat, the bar or the grips: people's hands are placed on them (`auto_look.gd`, D-1606).
**Render:** `drive_render --vehicle tuk` with `fpp;down;left;right` and one outside, at `--steer 0` and `--steer 0.5`; then `--tier low`.
**Test:** extend `test_vehicles.gd` or add `test_auto_look.gd`: dial parts exist, the needle turns with speed, hands still reach the grips, triangle limit. Run `--only vehicles,auto,car_look,traffic`.
**Done when:** you can read your speed from the seat, nothing on the dash is a plain box, the road view is clear, at most 3 more draw calls than before.

## C-03 · The motorbikes from the rider's eyes
**Why:** the owner's own example was a bike, "starting from screw in it till engine".
**Seen (Tez):** looking straight ahead you see **no bike at all**, only road. Looking down, the hands are cut off at the bottom of the picture, the bar is out of view and the meter is a thin blue strip. From outside the bike is good.
**Files:** `bike_look.gd` (Tez and Garuda). **Read:** D-1210, D-1606; realism book `039`.
**Build:**
1. The part you see from the seat: triple clamp with stem nut, bar and clamps, switchgear with small raised symbols, brake reservoir with fluid window, clutch and brake levers with pivots, cables that curve properly, mirrors showing glass, key in its slot.
2. A real cluster angled at the rider's eyes: Tez a modern panel (speed, gear, fuel bars), Garuda two round dials with needles. Live like the cars'.
3. Tank top: cap with hinge and lock, a seam, reflections that run along it, slight wear where knees and a belt touch.
4. Engine side: check each bolt, hose and wire at `vehicle_render --shots engine,engine_l,wheel,tail` and fix whatever is floating, doubled or plain.
**Eye height is the Lead's** (`seated_eye()` in `player_body.gd`). If the bar still can't be seen from the seat, work out the camera height or tilt that shows it, with pictures, and put the exact numbers under "Asks for the Lead". Don't edit it.
**Render:** `drive_render` for `tez` and `garuda` (`fpp;down;left;right` + one outside); `vehicle_render` for both.
**Test:** `--only bike_look,vehicles,traffic`; new checks for the cluster and that hands still reach the grips.
**Done when:** in the "down" picture the bar, both grips and a readable cluster are there and right for each bike; no floating part in any engine shot.

## C-04 · Guns close up, the shotgun first
**Why:** a gun fills a third of the screen for the whole match.
**Seen:** the **Breaker** shotgun's metal body is a plain grey block with one screw. The Kestrel is better, but its stock and top are smooth and toy-like, and its rear sight is thick when aiming.
**Files:** `gun_look.gd`. **Read:** D-1211, D-1212, D-1309, D-1609; realism book `029-metals-rust-paint-tin`.
**Build, one gun per commit:** Breaker → Kestrel AR → Mamba → Longshot → Vesper 9 → Volt T2.
1. Shapes: machined cuts, chamfers, ejection port with the bolt inside, pins, selector with small marks, takedown levers, magazine well, trigger group, rail slots, vents you can see through.
2. Breaker: loading gate, action bars, magazine tube with clamp, bead sight, ribbed pump, real shells in the side holder, wood or polymer grain.
3. Finish: edges worn to bare metal, fine scratches, slightly different blacks for steel, aluminium and polymer, oil sheen, rain drops when outside.
4. Made-up maker's marks, calibre and serial number. **Never a real gun, maker or model name.**
5. Aiming: thin, crisp sights with a clear picture through them. The sight line must not move (`test_view_model.gd` checks it).
**Don't** move the grip, magazine or muzzle points: hands, reloads and shots use them (Lead's files). Damage and recoil are not yours.
**Render:** `view_render` for every gun, `gun_render --views side,q34,top,rear`; before/after sheet with all six.
**Test:** `--only gun_look,view_model,weapons,loot_look`.
**Done when:** no face larger than a palm is empty and flat; the aimed picture is clean; triangle and draw limits hold; the gun looks right lying on the ground too.

## C-05 · Watch every place's draw calls; find the texture error
**Why:** build 402 failed because one place went one draw call over its limit. Everything after this ticket adds detail, so every place must be measured first.
**Files:** `tests/tools/draw_call_check.gd` (`PLACES`), `streaming_check.gd`, `game/world/streaming/`. **Read:** D-1590, D-1594, D-1597, D-1555.
**Build:**
1. Add to `PLACES` what is missing: every business kind, each crew HQ level, the training range, the tutorial docks and lane, the Drift. Two views each: the widest one and the busiest one. If a place needs a small setup function, write it in the check, not in the game.
2. Fix any place that is over (merge meshes, switch off what can't be seen). Lead-only place → "Asks".
3. **Reported:** the streaming check sometimes prints a texture error in its log (rare). Run it up to 10 times, catch the exact line, find the cause and fix it, or write down exactly what you saw. Don't hide it in `check_log.sh`.
**Keep the check under about 3 minutes.** If it grows longer, let it be run in parts by tier.
**Done when:** the check covers every place a player can stand in, all pass, and the numbers are listed in your status file.

## C-06 · Night Market: brighter and warmer
**Why:** this is where people meet. It must be the most inviting place in the game.
**Seen:** the lanterns and shop signs are lovely, but the ground between the stalls, the goods on them and the buildings above are nearly black, and faces are dark a few metres from a lamp.
**Files:** `hub_district.gd`, `hub_parts.gd`, `market_lights.gd`, `market_parts.gd`, `bazaar_parts.gd`. **Read:** D-1233, D-1572, D-1578; realism book `011`, `019`.
**Build:** warm bulbs and tubes **inside** the stalls lighting the goods and the seller's side; pools of light on the ground under each; lit shop fronts spilling onto the pavement; more lit windows above; steam from tea and food stalls; reflections of all of it in the wet stone. Keep it night: dark sky, dark lanes at the edges, contrast.
Real lights are expensive on phones: use the shared light-pool and halo shaders first and few real lights (see how `market_lights.gd` does it).
**Room to spend (Medium):** see C-05's number; Low was **145 of 150**, so on Low you must save elsewhere before you add.
**Render:** `hub_render --view plaza` and `--view lane`, Medium and Low. **Test:** `--only hub,market_lights`; draw check.
**Done when:** you can recognise a face 4 m away anywhere on the main path, see what each stall sells, and all three tiers are inside their limit.

## C-07 · LAST CALL's streets: shutters, posters, lamps in the rain
**Why:** the most played map, seen at walking pace.
**Seen:** corner houses show a big blank side wall to the street; closed shutters shimmer in curved lines (moiré) from across the road; the same poster sheet repeats on many walls.
**Reported:** shop shutters are flat up close; torn poster scraps look like cut paper stuck on; rain streaks are missing or wrong in the light under street lamps.
**Files:** `shop_rows.gd`, `shop_face.gd`, `wall_wear.gd`, `street_props.gd`, `sector_lamps.gd`, `light_shaft.gdshader`, `rain_streak.gdshader`, `street_surface.gd`. **Read:** D-1256, D-1262, D-1563, D-1564; realism book `015`, `024`, `032`, `040`, `041`.
**Build:**
1. Shutters: real slats with depth, side rails, bottom bar with handle and padlock, box above, dents, faded painted shop names, some half open with light behind.
2. Posters: layers, curled and torn edges with thickness, washed-out print, glue marks, all fictional (films, coaching classes, "room for rent"). No real people, phone numbers that work, parties or betting.
3. Rain in the lamp's cone: fine streaks lit only inside the cone, fading at its edge, falling with the wind; mist close to the lamp.
4. Corner houses: side walls with windows, pipes, a painted advert (fictional), meter boxes, stains. Shutter slats must fade to a plain tone with distance instead of shimmering.
5. Between shops: meter boxes, cable bundles, pipes with drips, a chai glass on a step, a bucket, slippers by a door, a bicycle against a wall.
Everything looks-only, merged per stretch of street.
**Render:** `sector_renders --only` market, rooftops, apartments, metro; close shots from 2 m with `sector_renders --shots`. **Test:** `--only shop,harbour,street`; checks 5 and 6.
**Done when:** you can stand 2 m from any shop front and find no flat or repeated thing in view, the match sims pass, and Medium stays under 350 in every road view.

## C-08 · LAST CALL's plain main buildings
**Reported:** next to the new street fronts, some of the big buildings players fight in are still plain: walls with few details, repeated windows, empty rooms.
**Files:** `harbour_map.gd` (looks only), `harbour_detail.gd`, `harbour_dressing.gd`, `building_parts.gd`, `room_parts.gd`, `club_front.gd`, `metro_front.gd`. **Read:** D-1196, D-1218, D-1219, D-1232, D-1567, D-1568, D-1573; realism book `033`, `034`, `037`.
**Do:** walk every sector with `sector_renders --shots`; list the five plainest buildings with pictures; do them one by one. Outside: entrance, signs, pipes, stairs, stains, lit rooms. Inside: what the building is for (a warehouse's racks, a club's sofas, a flat's kitchen).
**Careful:** cover, doors, stairs, windows you shoot through and loot spots stay **exactly** where they are. Nothing new may hide a player or loot. If in doubt, put it on a wall or the ceiling.
**Test:** checks 5 and 6; `map_check.tscn`. **Done when:** all five have before/after pictures, the sims still pass and the tick stays under 16 ms.

## C-09 · Rain and dark edges indoors
**Reported:** stray rain streaks inside some businesses; black strips where a hall's floor meets its wall; one concrete puddle look on a dry floor.
**Files:** `business_venue.gd`, `indoor_floor.gdshader`, `rain_cover.gdshaderinc`, `night_kit.gd`, hall floors in `harbour_map.gd`. **Read:** D-1237, D-1576, D-1584.
**Do:** picture every business kind and every hall from two corners, list what is wrong, fix the cause once (not per place). Add a test that no rain is drawn under a roof in any business. Rain effects outside your files → "Asks" with the exact line.
**Done when:** no rain, puddle or black edge in any indoor picture.

## C-10 · One moon
**Reported:** in some places the moon in the sky is not where the moonlight comes from (fixed for date spots in D-1600).
**Files:** `night_kit.gd`, `night_sky.gdshader`, the place builders. **Read:** D-1271, D-1563, D-1600; realism book `011`, `014`.
**Do:** one shared direction for moon and moonlight; every place uses it, or has a written reason. Then judge the light in every place: can you see a player in dark clothes at 25 m without turning the brightness up? The owner was asked whether the streets are bright enough on their phone and has not answered yet, so change street brightness by small steps and show both pictures.
**Test:** a unit test that compares moon and light direction for each place. **Done when:** they match everywhere and no place got darker.

## C-11 · Loot and grenades in the hand
**Files:** `loot_look.gd`. **Read:** D-1215, D-1609, D-1610.
**Build:** second pass on everything you pick up or throw, seen from 30 cm: grenades (body casting, lever, ring and pin, painted bands), ammo boxes with visible cartridges, bandage weave, medkit latches and pouches (white cross on green), adrenaline pen, cash bundles with paper bands (made-up notes), vests and helmets with stitching. Same marks as the guns from C-04.
**Render:** add a `--loot` option to `gun_render` or a small `loot_render` tool. **Test:** `--only loot_look,weapons`. **Done when:** each item is recognisable in a 200 px picture and holds up at full screen.

## C-12 · Our own props instead of the 12 downloaded ones
**Why:** the owner: "everything should belong to ours and we should build". It also makes the APK smaller (L-520).
**Replace:** `street_lamp_01, barrel_03, wooden_crate_02, plastic_crate_01, concrete_road_barrier, plastic_monobloc_chair_01, old_tyre, trashbag, metal_trash_can, propane_tank, utility_box_01, hand_truck` (find the uses: `grep -rn polyhaven game --include=*.gd`).
**Files:** new parts in `game/art/props/`, `game/world/streaming/` (it streams these), `docks_dressing.gd`, `harbour_dressing.gd`. **Read:** D-1135, D-1217, D-1565; realism book `038`.
**Rule:** never look worse than what it replaces. Show old and new side by side from 1.5 m and 10 m. Same size and same collision as before. Three variants of each (dents, colour, age).
When nothing uses a model any more, mark it under "Asks": the Lead removes it from `tools/assets/polyhaven.manifest.json`.
**Test:** `--only street_props,harbour`, checks 5 and 6, `streaming_check`. **Done when:** no Poly Haven model is used outside `hero_docks`, and the side-by-side sheet shows ours equal or better.

## C-13 · Our own surfaces instead of the 9 downloaded ones
**Replace:** `asphalt_02, cracked_concrete, container_side, green_metal_rust, concrete_wall_008, dirty_concrete, coast_sand_01, weathered_planks, metal_plate`.
**How:** shaders like the ones we have (`concrete`, `plaster`, `corrugated`, `wet_asphalt`, `old_ground`): several sizes of noise, cracks, stains, aggregate, wetness, no visible repeat, a cheaper version on Low. **Read:** D-1262, D-1565, D-1568; realism book `021`, `023`, `025`, `029`.
**Same rule as C-12.** Compare at 1 m, 5 m and 30 m, dry and wet. Watch shimmer in the distance.
**Done when:** nothing outside `hero_docks` loads a Poly Haven texture, and frame cost did not rise (measure before and after with `res://game/scenes/look_test/look_test.tscn`; it's a rough guide on this machine).

## C-14 · Prison
**Seen:** the yard outside is a plain grey block with a row of windows and big black puddles; good bones, little life. Medium 149 draw calls, so there is room; Low is close to its limit.
**Files:** `prison_venue.gd`, `prison_parts.gd`. **Read:** D-1582, D-1590.
**Build:** outside: buttresses, downpipes, stains under sills, cage lamps, a painted wing letter, watchtower with a sweeping light, laundry behind bars, cracks and weeds, fence posts with footings. Inside: worn paint at shoulder height, cell doors with hatches and scratches, bunks with folded blankets, books, a calendar with crossed days.
Escape routes, guards' sight lines and hiding places must not change (`escape_match.gd` uses them).
**Render:** the `prison` views in `PLACES` + each room. **Test:** `--only prison,escape`; check 5. **Done when:** every room says what it is without a label, Low is under 150.

## C-15 · Glass Towers and the heist targets
**Files:** `glass_towers_map.gd`, `heist_building.gd`, `heist_rooms.gd`, `heist_front.gd`, `bank_parts.gd`, `heist_parts.gd`, `heist_room_parts.gd`. **Read:** D-1579, D-1593, D-1594; realism book `036`, `037`.
**Do:** Glass Towers: lobby with stone, desk, lifts and plants; revolving door; street furniture; wet stone reflecting the glass. Heist rooms: picture all 47 room types in contact sheets, rank them, lift the weakest 15. The vault door is the hero object: bolts, wheel, dials, thickness.
**Careful:** guards' and cameras' routes are checked by CI (`heist_sim` seeds 3 and 4). **Test:** `--only heist,job`; check 5. **Done when:** the 15 have before/after pictures and the sims pass.

## C-16 · Cars, van and boats: second pass
**Files:** `car_look.gd`, `car_dash.gd`, `boat_look.gd`. **Read:** D-1213, D-1214, D-1605; realism book `029`, `039`.
**Build:** paint with depth (metallic flake, orange peel, clear-coat reflections), panel gaps that change in light, headlamps with real reflectors and lenses, dirt and spray behind the wheels, rain beads on paint and glass, tyre wall lettering (made up), under-body seen from low angles. Boats: wet deck, rope coils, fenders, reflections on the hull, instrument lights. Damage that shows as the vehicle is hit, if `vehicle_look` already gets the health value.
**Render:** all car and boat shots in `vehicle_render`, plus `drive_render`. **Test:** `--only car_look,boat,vehicles,traffic`. **Done when:** the three-quarter picture holds up next to a phone photo of a parked car at night, limits hold.

## C-17 · Train, fight club, businesses, crew HQ, Fort, Pier Zero
One PR per place, in that order. For each: sky and light first, then ground, walls, windows, props, small life, weather.
**Read:** D-1583, D-1581, D-1584, D-1587, D-1588, D-1589. Use your C-01 pictures to decide what matters most in each.
**Limits:** no layout, cover or spawn changes; draw calls inside the tier; sims in check 5 pass. **Done when:** each place has a before/after sheet the owner would choose the "after" from.

---
When all tickets are done, or if you are blocked on every one that is left, write that at the top of `status-agent-c.md` and tell the owner in one short message.
