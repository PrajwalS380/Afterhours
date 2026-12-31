# What we took from others

The owner allowed free recorded movements and free photographed surfaces on 26 December (D-1857). Each line says what it is, where it's from and what its licence allows. Nothing goes into the game without a line here.

| What | From | Licence, in their own words | Used for |
|---|---|---|---|
| Recordings of walking and running: 07_01, 08_04, 09_09, 09_12, 16_34, 16_55, 35_01, 35_20, 35_24, 40_02, 41_05 | CMU Graphics Lab Motion Capture Database, [mocap.cs.cmu.edu](http://mocap.cs.cmu.edu), as BVH by Bruce Hahne, [copy](https://github.com/una-dinosauria/cmu-mocap) | "This data is free for use in research and commercial projects worldwide." And of the conversion: "I place no additional restrictions" | `game/kv/people/moves/steps.json`, made by `tools/kv/moves/make.py`. The recordings themselves aren't in the game |
| Eight photographed grounds, 1k: [forrest_ground_01](https://polyhaven.com/a/forrest_ground_01) (forest grass), [forrest_ground_03](https://polyhaven.com/a/forrest_ground_03) (green undergrowth), [red_laterite_soil_stones](https://polyhaven.com/a/red_laterite_soil_stones) (red laterite), [coast_sand_02](https://polyhaven.com/a/coast_sand_02) (beach), [ganges_river_pebbles](https://polyhaven.com/a/ganges_river_pebbles) (pebbles of the river), [rock_face_03](https://polyhaven.com/a/rock_face_03) (rock of the hill), [mud_cracked_dry_03](https://polyhaven.com/a/mud_cracked_dry_03) (dry pans), [brown_mud_02](https://polyhaven.com/a/brown_mud_02) (wet mud) | [Poly Haven](https://polyhaven.com/license) | CC0. [Their FAQ](https://docs.polyhaven.com/en/faq): "absolutely any purpose, including commercial work" | `game/kv/world/scans/ground_colour.webp` and `ground_form.webp`, made by `tools/kv/scans/ground.py` |

**To thank in the credits:** "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."
