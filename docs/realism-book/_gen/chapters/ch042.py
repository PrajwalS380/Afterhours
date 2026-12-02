from common import auto
NUM, SLUG, TITLE = 42, "terrain-landscapes", "Terrain, heightmaps and natural landscapes"
CORE = r"""
## 42.1 Terrain system
Heightmap-based terrain per region (Hills, Himavat, Al Sahra dunes, Vanagiri canyons), 1 m resolution near play areas,
splat-mapped materials (up to 4 per tile on Mobile), cliffs as meshes (heightmaps can't do overhangs), rocks as scanned props.

## 42.2 Generation
Heightmaps from scripted noise + erosion (hydraulic/thermal) in Python; hand-guided by spline masks for roads and
rivers; outputs committed as 16-bit PNG and Godot terrain resources.

## 42.3 Realism details
Erosion gullies, scree at cliff bases, tyre ruts on dirt roads, wet mud in rain, snow accumulation (Himavat), dune ripples
(Al Sahra).
"""
def appendices(ctx):
    return auto(ctx, "Terrain", 0.08, "terrain detail", "lower-res splat, same shape",
                "Natural areas it adds use the terrain system with erosion and correct materials")
