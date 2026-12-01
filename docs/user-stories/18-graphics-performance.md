# Epic 18 — Graphics & Performance (GFX)

### GFX-001 — Quality tiers
As a player, I want the game to pick the right quality for my phone so that it runs smoothly.
- Priority: P0 · Stage: 1
- AC:
  - Low (Compatibility renderer), Medium, High (Mobile renderer); auto-detect by GPU/RAM; manual override. *(Step 1.6: done with the T-24 deviation for Low.)*

### GFX-002 — Rain-night lighting
As a player, I want realistic night lighting so that the city looks cinematic.
- Priority: P0 · Stage: 1
- AC:
  - Baked GI/lightmaps, neon emissives, reflection probes for wet ground, fog; lightning flashes. *(Step 1.6: neon, fog, rain, wet materials, lightning + thunder. Lightmaps/probes in the art pass, T-25.)*

### GFX-003 — Frame budgets
As a player, I want stable frame rates so that combat is fair.
- Priority: P0 · Stage: 1
- AC:
  - Low 30 fps on reference low-end device; Medium 30/60; High 60.
  - Performance test scene in CI captures frame time on headless where possible; device checks each release. *(Step 1.6: CI checks simulation ms/tick in the full-match sim; in-game performance overlay for device checks.)*

### GFX-004 — Battery & heat
As a player, I want the game not to overheat my phone so that I can play longer.
- Priority: P1 · Stage: 2
- AC:
  - Frame cap options; lower rendering in lobby/menus; thermal state reduces effects.

### GFX-005 — LOD & culling
As the developer, I want LODs and occlusion culling so that big scenes run on phones.
- Priority: P0 · Stage: 1
- AC:
  - LODs auto-generated in CI; occluders in map; draw calls budgeted per tier. *(Step 1.6: 100 m map pieces with tiered fade distances; LODs/occluders arrive with real meshes.)*

### GFX-006 — Texture compression & size
As a player, I want a small download so that I don't waste data.
- Priority: P1 · Stage: 2
- AC:
  - ASTC; per-tier texture sizes; base APK < 150 MB.

### GFX-007 — Realism review (gate G1)
As the owner, I want a realism review on real phones so that we decide the engine before content scales.
- Priority: P0 · Stage: 1
- AC:
  - Captures from low/mid/high devices compared to target references; decision recorded in decisions.md. *(Step 1.9: the look test (boot menu) measures FPS / 1 % low / frame time / draw calls per tier on the phone, stops at 4 viewpoints for screenshots, and gives a "Copy results" report. Owner guide: `docs/ops/g1-look-test.md`. Step 1.10: art test corner (wet asphalt/brick/concrete shaders, lamps, neon, car, walking stand-in people), same 3-tier shots + FPS report (D-43).)*

### GFX-008 — Weather system
As a player, I want rain intensity and lightning that change so that matches feel different.
- Priority: P2 · Stage: 4
- AC:
  - Server-synced weather states; tier-appropriate effects.
