from common import standard
from dims import kelvin_rgb, wet_rough

NUM, SLUG, TITLE = 4, "rendering-architecture", "Rendering architecture in Godot 4.5 (Mobile and the Forward+ Ultra build)"

CORE = r"""
## 4.1 Current state
`project.godot` uses `rendering_method="mobile"`. Physics ticks at 30 Hz with interpolation. Quality tiers live in
`game/autoload/graphics.gd` (low/medium/high). Shaders: `brick`, `concrete`, `wet_asphalt` in `game/art/shaders/`.

## 4.2 What each Godot renderer gives us
| Feature | Mobile | Forward+ | Our use |
|---|---|---|---|
| PBR (StandardMaterial3D / ShaderMaterial) | Yes | Yes | Everything |
| LightmapGI (baked) | Yes | Yes | All static city lighting (Ch 12) |
| ReflectionProbe | Yes | Yes | Every street segment and interior (Ch 13) |
| Decals | Yes | Yes | Wear, stains, puddles, impacts (Ch 24) |
| Depth/height fog | Yes | Yes | Base haze |
| Volumetric fog | No | Yes | Ultra only; Mobile uses fog cards (Ch 17) |
| SSR (screen-space reflections) | No | Yes | Ultra only; Mobile uses the wet-road trick (Ch 13) |
| SSAO / SSIL | No | Yes | Ultra only; Mobile uses baked AO |
| SDFGI / VoxelGI | No | Yes | Not used (cost); lightmaps instead |
| Glow (bloom) | Yes | Yes | Neon, lights, muzzle flash |
| Tonemap (AgX, ACES, Filmic) | Yes | Yes | AgX (Ch 9) |
| Lights per mesh | Limited (per-object light limits) | Clustered, many | Mobile: light budgeting per object (Ch 11) |
| MSAA / FXAA / TAA | MSAA, FXAA | + TAA | Mobile MSAA 2× on high; Ultra TAA |

## 4.3 Two builds, one project
- **Mobile build (default):** tiers low, medium, high.
- **Forward+ Ultra build:** a separate export preset with a project-setting override of the rendering method,
  for flagship Vulkan phones (tier ultra). R0 tests it on real flagships; it ships only if it holds 60 fps there.
- Content is identical: Ultra adds volumetric fog, SSR, SSAO and more lights; it never adds gameplay-relevant visibility
  changes (Ch 1.7 fairness).

## 4.4 Frame anatomy (high tier, Docks at 01:30 heavy rain), target 22.2 ms
| Pass | Budget ms (GPU) | Notes |
|---|---|---|
| Depth pre-pass / opaque | 6.0 | Batched, LOD'd, impostors far away |
| Lightmaps + probes sampling | (in opaque) | Baked lighting is nearly free at runtime |
| Dynamic lights (8/object) | 2.5 | Headlights, flashlights, muzzle flashes, fire |
| Shadows (1 directional-equivalent + 4 spot) | 2.5 | Sodium poles bake; only dynamic lights cast live shadows |
| Decals | 0.8 | Clustered |
| Transparent (rain, glass, particles) | 2.0 | Rain as GPU particles + screen streaks |
| Wet-road reflection trick | 1.0 | Ch 13 |
| Post (glow, tonemap, colour) | 1.2 | Ch 20 |
| UI | 0.6 | |
| **Total** | **16.6** | 5.6 ms headroom for spikes |

## 4.5 Scene architecture
```
World (streamed regions, Ch 45)
 ├─ District chunk (128 m × 128 m)
 │   ├─ Static geometry (merged by material, 3 LODs + impostor)
 │   ├─ LightmapGI data (baked per chunk)
 │   ├─ ReflectionProbes (one per 20–30 m street segment, box projection)
 │   ├─ Decal sets (wear, puddles)
 │   ├─ Dynamic light anchors (lamps that can be shot out / power cuts)
 │   └─ Prop instances (MultiMesh for repeated props)
 ├─ Dynamic: players, vehicles, NPCs, VFX
 └─ Environment: sky, fog, tonemap, glow (per district preset + city time)
```

## 4.6 Power cuts and lights that change
Baked lightmaps can't change at runtime, so lights that can turn off (power cuts, shot-out lamps, blackout events) are
handled in two layers: the bake stores **two lightmap sets per chunk** (normal and blackout) where blackout matters, and
individual lamps that can be shot out are **dynamic** with a small radius and their baked contribution excluded.

## 4.7 Shaders we own
| Shader | Purpose | Chapter |
|---|---|---|
| `kalapur_surface.gdshader` | The master PBR surface with wetness, wear masks, puddle mask, detail normals | 21, 25 |
| `wet_road.gdshader` | Puddle reflection trick (probe + flipped-sky + light streaks) | 13 |
| `rain_glass.gdshader` | Drops and rivulets on windows and the camera | 15, 28 |
| `skin.gdshader` | Subsurface approximation, pores, specular breakup | 49 |
| `hair.gdshader` | Anisotropic highlights, alpha-to-coverage | 51 |
| `cloth.gdshader` | Sheen, wetness, folds detail | 53 |
| `water.gdshader` | Sea, canals, rivers | 27 |
| `neon.gdshader` | Emissive tubes with flicker and glow bleed | 19 |
| `impostor.gdshader` | Octahedral impostors for far buildings | 45 |

## 4.8 Rules
1. One master surface shader with features switched by uniforms, not dozens of shaders (fewer pipeline compiles).
2. **Shader pre-compilation** at first launch behind the intro (DR-001), so no hitches in play.
3. No full-screen effect without a per-tier switch.
4. Every shader has a "fallback path" uniform used by low tier.

## 4.9 Agent B
No server rendering. B needs to know that World state changes that alter lighting (power cuts, district damage) must be
expressed as **discrete states** (Ch 4.6), not free values.
"""


def appendices(ctx):
    def tdw(t, d, w):
        fx = "volumetric fog+SSR+SSAO" if t["renderer"] == "Forward+" else "fog cards+wet trick+baked AO"
        return (t["renderer"], f"{t['scale']}", fx, f"{t['lights']} lights/object", f"{t['shadow']} m shadows")
    def twt(c, w, t):
        return (f"{t['gpu_ms']} ms GPU", f"{t['cpu_ms']} ms CPU", "lightmap set: blackout" if c["street_on"] < 1 else "lightmap set: normal",
                "rain pass on" if w["rain_mm_h"] else "rain pass off")
    def slw(s, l, w):
        return ("kalapur_surface", "dynamic" if l["name"] in ("car headlight", "flashlight", "fire barrel", "lightning") else "baked",
                wet_rough(s["rough"], s["porosity"], w["wet"], w["puddle"]), kelvin_rgb(l["kelvin"]))
    def dtt(d, c, t):
        return (f"{t['tris']:,} tris", f"{t['draws']} draws", "impostors > 300 m" if t["name"] != "ultra" else "impostors > 500 m",
                f"{max(1, int(d['density'] * 12))} probes/chunk")
    def swt(s, w, t):
        return ("probe+SSR" if t["renderer"] == "Forward+" else "probe+trick", f"{t['tex']}px", "wet uniform", "fallback path" if t["name"] == "low" else "full path")
    def ltd(l, c, d):
        return ("baked+blackout set" if "street" in l["name"] else "dynamic" if l["shadow"] else "emissive", kelvin_rgb(l["kelvin"]), c["phase"])
    def wst(a, s, t):
        return ("muzzle light 0.05 s", "impact decal", "spark particles" if s["metal"] > 0.5 else "dust particles", f"{t['lights']} light cap")
    def clw(c, l, w):
        return ("skin.gdshader", "hair.gdshader", "cloth.gdshader wet" if w["wet"] > 0.5 else "cloth.gdshader dry", kelvin_rgb(l["kelvin"]))
    def device_case(dv, d):
        return (f"Renderer check: {d['name']} on {dv['name']}", "Profiler on; 01:30 heavy rain.",
                ["Capture a GPU frame", "Compare pass timings with 4.4", "Trigger a power cut and check the lightmap switch",
                 "Check shader compile hitches (none after intro)"], "Pass timings within budget; no hitches; correct lightmap set.")
    def story(sid, title):
        return "Uses the master shaders and the two-build rule; no new full-screen effect without a tier switch"
    return standard(ctx, dict(
        tdw=(["Renderer", "Scale", "Effects", "Lights", "Shadows"], tdw),
        twt=(["GPU budget", "CPU budget", "Lightmap", "Rain pass"], twt),
        slw=(["Shader", "Light path", "Wet rough", "Tint"], slw),
        dtt=(["Triangles", "Draws", "Impostors", "Probes"], dtt),
        swt=(["Reflection", "Texture", "Wet", "Path"], swt),
        ltd=(["Lighting path", "Tint", "Phase"], ltd),
        wst=(["Flash", "Decal", "Particles", "Light cap"], wst),
        clw=(["Skin", "Hair", "Cloth", "Tint"], clw),
        device_case=device_case, story=story))
