from common import auto
NUM, SLUG, TITLE = 13, "reflections-wet-roads", "Reflections: probes, wet roads and puddles"
CORE = r"""
## 13.1 Why reflections matter most at night
A wet night street is lit as much by **reflections** as by lights. Long streaks of sodium and neon in the road are the
single most recognisable sign of a real rainy night.

## 13.2 Reflection layers
| Layer | Mobile (low/medium/high) | Forward+ (ultra) |
|---|---|---|
| Reflection probes (box-projected) | Yes, every 20–30 m and each interior | Yes |
| Screen-space reflections | No | Yes, half-res, roughness cutoff 0.3 |
| **Wet-road trick** | Yes (medium half-res, high full) | Combined with SSR |
| Planar reflection | No (too costly) | Only for the hero canal (Port Verona) on ultra |

## 13.3 The wet-road trick (our signature, Mobile-friendly)
In `wet_road.gdshader` / the wet branch of `kalapur_surface`:
1. **Probe sample** with box projection for the base reflection.
2. **Light streaks:** for the N nearest bright lights (from a light list uniform), add a vertically stretched highlight
   on the road toward the camera (anisotropic stretch by puddle roughness and camera angle). This is how real wet roads
   show long streaks under each lamp.
3. **Sky/fog reflection** with a flipped sky colour gradient where puddles face the sky.
4. **Fresnel** (Schlick) with water's F0 = 0.02 so reflections grow at grazing angles.
5. **Ripples:** a normal map scrolled and animated by rain intensity (rings when raining, calm after rain).
Cost target: 1.0 ms on high (Ch 4.4).

## 13.4 Puddles
- A puddle mask (texture channel B, Ch 10.4) plus a world-space noise defines where water collects (ruts, low spots,
  potholes, along kerbs).
- Puddle level rises with weather `puddle` value (dims) over 5–10 minutes of rain and dries over 20–40 minutes.
- Inside puddles: roughness 0.02–0.05, albedo darkened, normals flattened, ripples on.

## 13.5 Probe rules
- Box projection matching the street corridor; blend distance 2 m.
- Interior probes for every enterable room.
- Probes are baked with the normal and blackout lightmap sets (two probe sets where needed).
- Update mode: once (static); a few "live" probes only on ultra near the player for moving lights.

## 13.6 Tests
- Golden screenshots of the Docks road in heavy rain show 3+ light streaks per visible sodium pole.
- A metric test: average road reflection luminance under heavy rain is 2–4× dry.
"""
def appendices(ctx):
    return auto(ctx, "Reflections", 0.08, "streaks per light", "probe + simple sheen",
                "Wet surfaces it adds use the wet-road trick or probes and show light streaks in rain")
