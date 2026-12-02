# The AFTERHOURS Realism Book — 100 chapters

**Status:** all 100 chapters written (2026-12-02), each over 5,000 lines. Each chapter = a hand-written core specification (the part to read first) + generated QA appendices (scenario matrices, device test cases, story mapping) built by `_gen/build.py` from the chapter's rules and `_gen/dims.py`. To change numbers, edit `_gen/` and run `python3 docs/realism-book/_gen/build.py`. Read together with
`docs/realism-plan.md` (pillars P1–P10, roadmap R0–R7), `docs/vision-the-drift.md` and the 90 stories in
`docs/user-stories/drift/`. Both agents read this book. The Lead owns the client, art, animation, audio and rendering
chapters; Agent B reads them for context and owns the simulation and server parts named in each chapter.

## How every chapter is written
Each chapter is a working specification, not an essay. It covers:
1. **Goal:** what realism means for this topic, and the bar we must reach (with reference descriptions).
2. **What BGMI does / where we beat it.**
3. **Architecture:** systems, files, data and how they connect to the rest of the game.
4. **Specification:** exact numbers, parameters, shader inputs, asset budgets, naming, units.
5. **Pipeline:** how it is made from a phone (scripts, CI, free licensed sources).
6. **Scenarios & edge cases:** every situation the system must handle, including weak phones.
7. **Performance budget per tier** (D-65: full realism first, automatic fallback only).
8. **Tests & acceptance:** screenshot tests, frame budgets, sims, look-test criteria.
9. **Stories it serves** (DR-0xx) and the roadmap milestone (R0–R7).
10. **Later, with money** (priced first, owner approval, D-02).

Owner rules everywhere: 18+ safety, D-93 (no casino or gambling), D-94 (no passive content), fictional names and
brands, never pay-to-win.

## Table of contents

### Part I — Foundations
1. Realism vision, principles and the realism formula
2. The art bible: Kalapur's look, references and mood boards (described in words)
3. Measuring realism: look tests, blind tests, screenshot comparisons
4. Rendering architecture in Godot 4.5 (Mobile and the Forward+ Ultra build)
5. Device tiers, frame budgets and automatic fallback
6. The asset pipeline from a phone: manifests, CI, Blender and Godot headless
7. Licences and free sources (what we may use, what we may not)
8. World scale, units, metrics and grid standards
9. Colour management, HDR, tonemapping and exposure
10. Naming, folders and asset standards

### Part II — Light and atmosphere
11. Night lighting design for an Indian city
12. Baked lightmaps and light probes
13. Reflections: probes, wet roads and puddles
14. Sky, sun, moon and city time
15. The rain system
16. Monsoon, storms and lightning
17. Fog, haze, dust and volumetrics
18. Fire, smoke, sparks and explosions (VFX)
19. Neon, signage light and emissive windows
20. Post-processing and the camera lens

### Part III — Materials and surfaces
21. The PBR material standard
22. Photoscanned materials: sourcing and processing
23. Procedural shaders (brick, concrete, asphalt and more)
24. Decals, dirt, wear and storytelling details
25. Wetness on every surface
26. Vegetation and foliage
27. Water surfaces: sea, canals, rivers, puddles
28. Glass, windows and screens
29. Metals, rust, paint and corrugated tin
30. Fabric, leather, plastic and paper

### Part IV — Building the world
31. Kalapur city plan: districts, roads, heights, landmarks
32. The Indian street generator
33. Chawls and old residential buildings
34. The Docks, cranes and container yards
35. The Old City and the Fort
36. Towers, malls and commercial streets
37. The interiors kit (homes, shops, offices, HQs, prisons)
38. The Indian props catalogue
39. Vehicle models (cars, bikes, autos, trucks, boats)
40. Signage, typography and Hindi/English text in the world
41. Wires, clutter, laundry, posters: density without lag
42. Terrain, heightmaps and natural landscapes
43. The Himavat Range and the Ashfall Rift
44. Al Sahra, Port Verona, the Drowned Shelf, Shinrai and Vanagiri
45. LOD, impostors and world streaming

### Part V — Realistic humans
46. Human anatomy, proportions and body types
47. The MPFB/MakeHuman pipeline in CI
48. Faces and Indian diversity
49. Skin shading
50. Eyes and teeth
51. Hair and hair cards
52. Facial hair, brows and lashes
53. Clothing, folds and cloth movement
54. Wet, dirty and damaged characters
55. Character LODs and crowds of people
56. The character creator: realistic choices
57. NPC variety: civilians, police, guards, Syndicate
58. Facial animation and lip sync (Hinglish, Hindi, English)
59. Hands and fingers
60. Lighting characters at night

### Part VI — Animation and movement
61. Animation architecture (state machines, blend trees, layers)
62. Motion capture sources and retargeting
63. Locomotion: walk, run, sprint, crouch, prone, slide
64. Inverse kinematics: feet, hands, look-at, lean
65. Combat animations: aim, fire, reload, switch, throw
66. Climbing, swimming, grappling, rappelling
67. Driving, riding and boat animations
68. Hit reactions, downed, revive and death
69. Ragdoll and physical animation
70. The first-person rig and camera motion

### Part VII — Weapons and combat
71. Designing fictional weapons that feel real
72. Weapon models and first-person viewmodels
73. Ballistics: drop, travel time, wind, range
74. Recoil, sway, handling and inertia
75. Penetration, ricochet and material responses
76. The damage model, injuries and medical realism
77. Grenades, explosives and blast physics
78. Melee and hand-to-hand
79. Attachments and how they change real behaviour
80. Tuning and testing gunplay

### Part VIII — Physics and destruction
81. Jolt physics setup and rules for an online game
82. Destruction: glass, doors, cover, props
83. Vehicle physics
84. Water, buoyancy and boats
85. Ropes, cloth and soft bodies

### Part IX — Sound
86. Audio architecture and mixing
87. Weapon audio: layers, distance, crack and thump
88. Ambience of an Indian city at night
89. Reverb, occlusion and sound propagation
90. Footsteps, foley and surfaces
91. Voices, callouts and dialogue (Hinglish, Hindi, English)
92. Music that follows the action (never passive listening)

### Part X — AI and the living world
93. Crowds and civilian behaviour
94. Traffic
95. Police, guards and squad AI
96. Witnesses, evidence and world memory

### Part XI — Production
97. Performance optimisation and profiling on Indian phones
98. Realism QA: tests, look tests, regressions
99. Team, roles, costs and when to spend money
100. The realism roadmap from R0 to launch and beyond
