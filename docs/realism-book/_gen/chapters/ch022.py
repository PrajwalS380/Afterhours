from common import auto
NUM, SLUG, TITLE = 22, "photoscanned-materials", "Photoscanned materials: sourcing and processing"
CORE = r"""
## 22.1 Why scans
Photoscanned materials carry real micro-variation that procedural noise can't fake. They are the fastest route to
believable concrete, asphalt, brick, rust and stone.

## 22.2 Sources (CC0)
Poly Haven and ambientCG (Ch 7). Selection rules: tropical/urban look, not European snow or desert unless for Himavat
or Al Sahra; 2K–4K source; full PBR set (albedo, normal, roughness, AO, displacement).

## 22.3 Processing recipe `pbr_texture` (Ch 6.4)
1. Download, verify checksum.
2. **De-light** check: reject sources with strong baked shadows (luminance variance test on albedo).
3. Convert normals to OpenGL convention if needed.
4. Pack ORM; generate per-tier sizes; compress ASTC 6×6 (albedo/ORM), 4×4 (normal on hero).
5. Calibrate albedo into the 21.2 range (median luminance remap).
6. Generate a **mask texture** (wear from curvature/height, dirt from AO, puddle from inverted height).
7. Write `material.tres` with the master shader and defaults.

## 22.4 Kalapur adaptation
Scans are tinted and layered for local character: lime-plaster paints, monsoon water streaks (vertical dark streaks
from ledges), moss at wall bases, salt bloom near the sea, paan stains near corners (decals, Ch 24).

## 22.5 Starter library (R3 hero block)
Asphalt worn + patched, concrete pavement, cracked concrete, red brick, plaster (3), corrugated tin (galvanised,
painted, rusted), container paint (6 colours with rust), rusted steel plate, painted wood, stone setts, ceramic tiles,
mud, gravel.

## 22.6 Tests
De-light test; albedo range; tiling visibility test at 20 m; screenshot swatch board.
"""
def appendices(ctx):
    return auto(ctx, "Scanned materials", 0.0, "scan quality", "smaller texture sizes",
                "Surfaces it adds come from processed scans or approved procedural shaders")
