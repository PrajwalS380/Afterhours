from common import auto

NUM, SLUG, TITLE = 7, "licences-and-sources", "Licences and free sources (what we may use, what we may not)"

CORE = r"""
## 7.1 Rule
**Nothing enters the game without a licence that allows commercial use in a game, recorded in the manifest.** When in
doubt, don't use it. This protects the owner from takedowns and legal costs.

## 7.2 Allowed sources (free)
| Source | What | Licence | Notes |
|---|---|---|---|
| Poly Haven | Textures, models, HDRIs | CC0 | No attribution needed (we credit anyway) |
| ambientCG | PBR materials, some models | CC0 | |
| Sonniss GDC Game Audio bundles | Sound effects | Royalty-free, commercial use allowed per bundle licence | Keep each bundle's licence text in `docs/licences/` |
| Freesound | Sound effects | **CC0 only** | CC-BY possible later with credits screen; CC-BY-NC never |
| CMU Graphics Lab Motion Capture | Mocap (BVH) | Free to use, including commercially, as stated by CMU | Keep the statement in `docs/licences/` |
| MakeHuman / MPFB | Human bodies (exports) | CC0 for exported models | The add-on itself is GPL; outputs are CC0 |
| Godot engine | Engine | MIT | Credit in About |
| Google Fonts (OFL) | Fonts incl. Devanagari | SIL OFL | Include licence file |
| Mixamo | Animations, characters | Free for commercial games under Adobe's terms | Needs an Adobe login to download; owner decides (Open) |

## 7.3 Not allowed
| Source | Why |
|---|---|
| Quixel Megascans / Fab "Unreal-only" content | Free licence is limited to Unreal Engine |
| BBC sound effects | Non-commercial licence |
| CC-BY-NC, CC-BY-ND anything | Non-commercial / no derivatives |
| Ripped game assets (including BGMI/PUBG) | Copyright infringement |
| Real gun brand names, logos, real car brands | Trademarks (CLAUDE.md: fictional names only) |
| Photos of real people for faces | Privacy and consent |
| AI-generated assets trained on unknown data | Unclear rights; only with owner approval and a clear licence |
| Real landmarks copied exactly | Fictional city rule |

## 7.4 Recording what we use
- Manifest entry: source, URL, licence identifier (SPDX where possible), checksum, date.
- `docs/licences/` holds licence texts for non-CC0 sources.
- An in-game **Credits** screen lists sources and authors (even for CC0, as good practice).

## 7.5 Paid assets later
Any paid asset (human packs, sound libraries) needs owner approval (D-02), a licence stored in `docs/licences/`, and a
check that the licence covers mobile games, modification and unlimited installs.

## 7.6 Trademarks in the world
Weapons, cars, shops, brands, logos, political parties and religious symbols are invented or generic. Shrines in the
world use generic lamps and flowers only, never a specific deity image (respect + no offence).

## 7.7 CI enforcement
`assets-check` fails if: licence missing, licence not in the allow-list, domain not in the allowed sources, or an output
lacks a manifest entry.
"""


def appendices(ctx):
    return auto(ctx, "Licence compliance", 0.0, "assets with valid licences", "same licensed assets",
                "All assets added for this story have allowed licences recorded; no trademarks")
