# Art Direction & Asset Pipeline

Status: Realistic target **Confirmed** (D-05). Pipeline **Delegated** (T-10).

## Visual identity: "Rain-soaked realism"
Realistic, grounded, cinematic **night** city: wet asphalt reflections, neon signage, sodium streetlights, fog, rain, lightning.

**Why night is a smart choice for realism on phones:** darkness hides low detail, emissive neon looks premium for cheap, fewer dynamic shadows are needed, and wet-surface reflections can be faked with baked probes. Night realism is reachable on mid-range phones in a way that sunlit realism is not.

## Quality tiers
| Tier | Target phones | Renderer | Look |
|---|---|---|---|
| Low | 3–4 GB RAM | Compatibility | Baked light, no rain reflections, 30 fps |
| Medium | 6 GB, mid GPUs | Mobile (Vulkan) | Baked GI + dynamic key light, probe reflections, 30/60 fps |
| High | Flagships | Mobile (Vulkan) | More shadow casters, volumetric fog, higher texture res, 60 fps |

## Characters & avatars
- **Base humans:** generated with **MPFB/MakeHuman** (CC0 output) inside headless Blender in CI → realistic proportions, many body and face morphs.
- **One shared skeleton** for every body type → all outfits and animations work on everyone.
- **Face customization:** blend shapes (face shape, eyes, brows, nose, lips, jaw) + skin texture sets.
- **Hair:** alpha hair cards (real-looking on mobile), many styles, dye colors.
- **Outfits:** modular slots (top, bottom, shoes, jacket, headwear, glasses, accessories), fitted to the shared body with shape-key correction.
- **Animations:** Mixamo (free) + retargeting in CI; later motion capture via phone-based mocap tools.
- **Network sync:** avatar stored as a compact recipe (IDs + morph values, ~1 KB JSON), not meshes.
- **Performance:** LOD0–LOD3, texture atlases per outfit, max 2–3 draw calls per character at LOD1+.

## Sources (cost order)
1. **CC0:** Poly Haven (textures, HDRIs, models), ambientCG (materials), Kenney (UI/prototype).
2. **Free with account:** Mixamo animations.
3. **AI 3D generation:** props and clutter (free tiers / small credits).
4. **Paid packs (within budget):** realistic weapons, vehicles, city kits — buy only glTF/FBX with licenses allowing commercial games.
5. **Later (funded):** contract 3D artists for hero characters, weapons and signature outfits.

## Asset rules
- Every asset logged in `assets/LICENSES.md` with source and license.
- glTF 2.0 as the interchange format.
- Texture budget per platform tier; ASTC compression on Android.
- No real brands, logos or firearm trademarks.

## Can we look attractive without hiring artists?
- **Yes for environments and props** at prototype/beta quality (CC0 + paid kits + night lighting).
- **Partly for characters** — MPFB bases + good shaders + hair cards can look good but will feel generic. Hero character quality will eventually need a paid artist.
- **"More realistic than BGMI"** needs artists, money and possibly Unreal — reviewed at gate G1.
