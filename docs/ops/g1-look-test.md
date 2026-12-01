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

Honest note: the harbour is still **greybox** (plain blocks, capsule people). The look test shows whether the
lighting, rain and performance are good. It **can't** show final realism. That's what the art corner is for.

## Art corner (the realism half, D-43)
On the results screen, tap **Art corner →** (about 1 minute). It's one harbour street made with realistic
materials: wet asphalt with puddles and rain ripples, brick fronts with lit windows, concrete pavements,
sodium street lamps, neon signs, a parked car, and four stand-in people (two walking).
It shows 4 camera shots at Low, Medium and High: take a screenshot at each. Then it gives a results table
(**Copy results**) and slowly circles the street so you can look around.

What to judge: put the screenshots next to 2–3 reference photos of the look we want (a rainy Mumbai or
Kolkata street at night, a neon side street). Is this direction good enough to build on, with proper 3D
models and characters replacing the simple shapes? The materials, lighting and rain are what Godot
gives us. The people and objects are deliberately simple stand-ins.

Everything is made from code and shader text (no downloads, ₹0). Shaders: `game/art/shaders/`.
The stand-in person: `game/art/characters/stand_in_human.gd`.
