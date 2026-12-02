from common import auto
NUM, SLUG, TITLE = 20, "post-processing-camera-lens", "Post-processing and the camera lens"
CORE = r"""
## 20.1 Philosophy
Post-processing imitates **how a camera and an eye see at night**, lightly. Heavy filters look fake.

## 20.2 Stack (in order)
| Effect | Value | Tiers |
|---|---|---|
| Exposure + adaptation | Ch 9.3 | All |
| Glow (bloom) | Threshold 1.2, intensity by humidity | All (low: lower res) |
| Tonemap AgX | Ch 9.2 | All |
| Colour grade LUT per district | Ch 9.5 | All |
| Vignette | 0.15 subtle | All |
| Film grain | Very subtle (0.02), more in very dark scenes | Medium+ |
| Chromatic aberration | 0.0 by default; tiny on ultra in scopes only | Ultra |
| Lens dirt | Only when looking at strong lights, very subtle | High+ |
| Depth of field | Only in photo mode, scopes (outer blur) and cutscenes | High+ |
| Motion blur | Off by default (player option on ultra) | Ultra option |
| Rain drops on lens | Ch 15 (FPP, medium+) | Medium+ |
| Sharpen (after upscaling) | Light, when render scale < 1 | Low/medium |

## 20.3 Camera
- FOV default 80° horizontal (third person), 75° (first person), adjustable 70–100°.
- No camera shake beyond gameplay needs; reduced-motion option removes shake.
- Third-person camera collides softly with walls and never clips into lanes.

## 20.4 Tests
Toggle tests per tier; screenshot comparisons with and without stack to confirm subtlety (SSIM between 0.85–0.97).
"""
def appendices(ctx):
    return auto(ctx, "Post-processing", 0.07, "post cost", "lower-res glow, no grain",
                "Scenes it adds use the shared post stack; no new heavy filters")
