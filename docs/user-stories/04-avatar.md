# Epic 04 — Avatar & Character Customization (AVA)

### AVA-001 — Base body pipeline
As the developer, I want realistic base bodies generated in headless Blender so that we get many body types without an artist.
- Priority: P0 · Stage: 2
- AC:
  - CI script generates base meshes from MPFB with a shared skeleton, exported to glTF.
  - Multiple body presets across genders and builds.
  - LOD0–LOD3 generated automatically.

### AVA-002 — Quick avatar
As a new player, I want to pick a ready-made look in seconds so that I can start playing fast.
- Priority: P0 · Stage: 2
- AC:
  - 12+ presets, diverse skin tones and body types; randomize button.
  - Editable later in the full creator.
  - *(Step 2.5: done on the stand-in body — 12 presets, Randomize, live 3D preview; D-47.)*

### AVA-003 — Face customization
As a player, I want to shape my face so that my avatar feels like mine.
- Priority: P1 · Stage: 4
- AC:
  - Sliders: face shape, jaw, cheeks, eyes (shape, size, color), brows, nose, lips, ears.
  - Values stored as compact numbers in the avatar recipe.

### AVA-004 — Skin
As a player, I want realistic skin tones and details so that my avatar looks real.
- Priority: P1 · Stage: 4
- AC:
  - Wide skin tone range, freckles, moles, scars toggles, age detail.

### AVA-005 — Hair & facial hair
As a player, I want realistic hairstyles and colors so that my look is distinctive.
- Priority: P0 · Stage: 2
- AC:
  - At least 10 hairstyles at Stage 2, 30+ at Stage 4; dye colors.
  - Hair cards render correctly on all tiers (no square/blocky look).
  - Facial hair options.
  - *(Step 2.5: 6 simple hair styles, 8 colours, facial hair on the stand-in body; real hair cards come with the art phase.)*

### AVA-006 — Body proportions
As a player, I want to adjust height and build within limits so that my avatar fits me.
- Priority: P1 · Stage: 4
- AC:
  - Bounded sliders; hitbox **unchanged** regardless of visuals (fairness).

### AVA-007 — Outfits & slots
As a player, I want to mix tops, bottoms, shoes, jackets, headwear, glasses and accessories so that I can style myself.
- Priority: P0 · Stage: 2
- AC:
  - Modular slots on shared skeleton; no clipping on supported body range.
  - Starter wardrobe free.

### AVA-008 — Outfit loadouts
As a player, I want saved outfits (combat, date, crew) so that I can switch fast.
- Priority: P2 · Stage: 4
- AC:
  - 3 free slots; more via membership/coins (cosmetic convenience only).

### AVA-009 — Emotes & animations
As a player, I want emotes so that I can express myself in the hub and Afterparty.
- Priority: P1 · Stage: 2
- AC:
  - Wave, toast, high-five (paired), laugh, salute, sit.
  - Paired emotes need both players to accept.
  - No mocking emotes over downed players.

### AVA-010 — Avatar recipe sync
As the platform, I want avatars sent as tiny recipes so that matches load fast.
- Priority: P0 · Stage: 2
- AC:
  - Recipe JSON ≤ 2 KB, versioned; server validates owned items only.
  - Unknown items fall back gracefully.
  - *(Step 2.5: recipe code in the profile avatar id, versioned, safe fallbacks; shared in online matches; D-47.)*

### AVA-011 — Avatar performance budget
As a player on a cheap phone, I want avatars not to lag my game so that I can play smoothly.
- Priority: P0 · Stage: 2
- AC:
  - Character texture atlas per tier; ≤ 3 draw calls at LOD1+.
  - 12 avatars on screen at Low tier holds 30 fps on reference low-end device.

### AVA-012 — Facial expressions
As a player, I want my avatar to show expressions so that social moments feel alive.
- Priority: P1 · Stage: 3
- AC:
  - Expression blend shapes (smile, laugh, surprise, sad, wink) for emotes and avatar video calls.

### AVA-013 — Masked look
As a player, I want a stylish mask shown to non-revealed players so that Slow Reveal works visually.
- Priority: P1 · Stage: 3
- AC:
  - Mask styles selectable; mask visibility rules follow Reveal Level of the viewer.
