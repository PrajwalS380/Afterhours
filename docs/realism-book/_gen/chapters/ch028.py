from common import auto
NUM, SLUG, TITLE = 28, "glass-windows-screens", "Glass, windows and screens"
CORE = r"""
## 28.1 Glass types
Clear (shop windows), dirty (old buildings: dust + streak masks), frosted (bathrooms), tinted (Glass Towers, cars),
wired (old factory), broken (cracks + missing panes). Car glass: tinted, raindrops, wipers clearing the windscreen.

## 28.2 Rendering
- Glass uses F0 0.04 with Fresnel; reflections from probes (SSR on ultra); thickness tint for edges.
- Interior mapping behind windows (Ch 19.3).
- Rain drops and rivulets via `rain_glass.gdshader`.
- Transparent sorting kept simple: windows are mostly opaque-with-reflection (fake interiors), true transparency only for
  shop fronts near the player.

## 28.3 Breaking (Ch 82)
Glass panes break into shards (pre-fractured meshes or a shatter shader + particles), leave frames with jagged edges,
crunch underfoot (Ch 90).

## 28.4 Tests
Fresnel check; interior mapping parallax; break test; sorting artefacts check in rain.
"""
def appendices(ctx):
    return auto(ctx, "Glass", 0.03, "glass look", "no interior mapping, same breakability",
                "Windows it adds follow the glass types, breaking and rain rules")
