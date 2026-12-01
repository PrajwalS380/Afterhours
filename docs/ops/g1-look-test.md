# G1 look test: how to run it on your phone

Gate **G1** asks one question: can Godot give AFTERHOURS a good enough look while running smoothly on Indian
phones? If not, we would switch engines before building lots of content (see `decisions.md`, G1).
The look test gives you real numbers and screenshots from your own phone.

## Run it (about 3 minutes)
1. Install the latest APK from CI (same as always).
2. Plug in the charger if the battery is below 30 %. Close other apps.
3. On the first screen, tap **Look test (G1): speed + screenshots**.
4. The camera drives through the harbour in the rain three times: **Low**, then **Medium**, then **High** quality.
5. It stops at 4 viewpoints per quality level. The top line says **"take a screenshot now"**: take a normal phone
   screenshot each time (12 in total). The app also saves its own copies, but those are hard to reach without a PC.
6. At the end a results table appears. Tap **Copy results** and paste it into our chat, then send the screenshots.

Your normal quality setting is not changed.

## What the numbers mean
| Number | Meaning | Good on your phone (iQOO Neo9 Pro) |
|---|---|---|
| avg FPS | Average smoothness | Medium ≥ 55, High ≥ 50 |
| 1 % low | How bad the worst moments (stutters) feel | ≥ 40 on Medium |
| median ms | Time for a typical frame (lower is better) | ≤ 17 ms on Medium |
| draw calls | How much work the GPU is asked to do | Under 300 |

For a budget phone (D-20), aim for Low at ≥ 30 FPS with 1 % low ≥ 24.

## What to look at in the screenshots
- **Night mood:** does the rain plus street light plus neon feel like a city at night?
- **Readability:** can you see a person on the street at 20 m?
- **Tier difference:** is Low still acceptable to play? Is High clearly nicer?

Honest note: this is still **greybox** (plain blocks, capsule people). The test shows whether the lighting,
rain and performance are good. It **can't** show final realism. The realism half of G1 needs an art test corner
(one street with proper materials and a character), which is proposed as the next step (D-43).
