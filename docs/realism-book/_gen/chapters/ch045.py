from common import auto
NUM, SLUG, TITLE = 45, "lod-impostors-streaming", "LOD, impostors and world streaming"
CORE = r"""
## 45.1 Streaming
- World split in 128 × 128 m chunks; a ring of chunks around the player loads (radius by tier: low 1, medium 2, high 2,
  ultra 3 rings), farther chunks as impostor blocks.
- Background loading threads; a chunk loads within its budget (≤ 4 ms per frame of main-thread work).
- Interiors stream by room.

## 45.2 LOD
| Level | Distance (high) | Content |
|---|---|---|
| LOD0 | 0–40 m | Full mesh |
| LOD1 | 40–120 m | 50% tris, merged materials |
| LOD2 | 120–300 m | 20%, simple materials |
| Impostor | 300 m+ | Octahedral impostor (12–16 views) |
Distances scale by tier (low ×0.6, ultra ×1.4). Characters have their own LOD table (Ch 55).

## 45.3 Far city
Whole districts beyond the loaded ring render as **impostor blocks** with emissive window maps, so the skyline at night is
full of lights (essential for the reveal shot, DR-003).

## 45.4 Tests
Streaming hitch test on a travel path; LOD pop visibility test (dithered crossfade); memory budget.
"""
def appendices(ctx):
    return auto(ctx, "Streaming and LOD", 0.10, "load hitches", "smaller ring, earlier impostors",
                "Places it adds are chunked with LODs and impostors and pass the hitch test")
