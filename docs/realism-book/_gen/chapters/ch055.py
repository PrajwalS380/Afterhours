from common import auto
NUM, SLUG, TITLE = 55, "character-lods-crowds", "Character LODs and crowds of people"
CORE = r"""
## 55.1 LOD table (high tier; scale by tier)
| LOD | Distance | Tris | Bones | Shaders |
|---|---|---|---|---|
| LOD0 | 0–8 m | 25–35k | Full + face | Full skin/hair/cloth |
| LOD1 | 8–25 m | 12k | No fingers detail, reduced face | Simplified hair |
| LOD2 | 25–60 m | 5k | Body only | Simple |
| LOD3 | 60–120 m | 1.5k | 20 bones | Simple |
| Impostor | 120 m+ | card | animated impostor frames | |

## 55.2 Crowds
Crowd NPCs use LOD2/3 with GPU-skinned instancing where possible, animation sharing (a few playback groups), and
variety through material tints and outfit swaps.

## 55.3 Players
Players always get at least LOD1 within 60 m (fairness: no tier hides players by LOD popping).
"""
def appendices(ctx):
    return auto(ctx, "Character LOD", 0.06, "LOD transitions", "earlier LOD switch for NPCs only",
                "People it adds use the LOD table; players keep fair LODs")
