# 52. The engine: limits, ways round, and the fair comparison

We use Godot 4.5.1 with its *mobile* renderer. These limits come from its official manual and from our own project settings. What we couldn't confirm is marked.

| What chapter 25 wants | What the engine gives | Our way |
|---|---|---|
| Many lamps in one lane | At most 8 round lamps and 8 spot lamps for each mesh, and 256 of each in view ([manual](https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html)). The manual contradicts itself on whether this can be raised | The street is cut into 8 m pieces. The first lane needs at most 4. Most light is stored |
| Stored light | Can be shown on phones, but made only in the desktop editor, not on Android and not in the finished game ([manual](https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/using_lightmap_gi.html)) | Our own light calculation inside the house maker. It also makes us independent of the engine |
| Mirrors in wet streets | 8 pictures of surroundings for each mesh ([manual](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)). Mirroring from the screen: not confirmed for mobile, so we plan without it | Calculated lamp streaks plus those pictures |
| Thick air with light in it | Volumetric fog isn't supported on mobile ([manual](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)) | Fog calculated per surface, light cones as shapes below lamps |
| Dark corners | Screen-based corner shading: not confirmed for mobile | Stored with our light, and finer along inner edges (chapter 49). A soft dark patch below every person and thing |
| Skin with depth | Not confirmed for mobile | Own skin surface: light wraps around, red at the edge of shadow. The Lead's work |
| Far houses | Weaker versions made on import, and by distance ([manual](https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html)). Soft change costs, because it turns the house see-through | Change by a dot pattern, not see-through |
| Hidden houses not drawn | Occluder shapes | The house maker writes one simple block for each house |
| Heavy calculation on the phone's graphics chip | The mobile renderer avoids it | Everything heavy is made before, on our machines |
| Many small things | Groups of the same thing in one draw | Things are sorted by kind for each 8 m piece |

## Tried first, because everything depends on it
Two early tickets (chapter 53) answer five questions, K-01 the first, third, fourth and fifth, K-02 the second, with numbers from **real phones**, not from our test machine:

1. How many milliseconds do 60 houses' worth of triangles, 200 draws and 8 lamps take?
2. Does our stored light look right on wet stone at 1 m and at 20 m?
3. How long until the phone gets hot?
4. How fast can one square of the city be loaded while walking?
5. Which of the *not confirmed* lines above are true?

The owner's phone is one. We need two more: one for about ₹10,000 and one strong. Borrowed is fine. Until then we report only what one phone can tell.

## The fair comparison
| Rule | Value |
|---|---|
| What is built | The lane from 14 to 34 m: D'Souza Building's front and stair hall, Rukmini's shop, the flower house. 20 m, one person walking, one watching, rain |
| In both engines | The same glTF pieces, the same light values, the same camera path of 40 s |
| Time | Same number of working days for both. The second engine isn't helped by the first one's mistakes, and neither gets extra |
| Phones | The same three, no change of settings between them |
| Judges | Ten people who play BGMI, two films without names, and then both in their hands |
| Asked | Which is more real? Which would you play? What gave it away? |
| Changes the engine | 7 of 10 or more for the other one, **and** it holds 30 frames on the weak phone, **and** its cost to us stays ₹0 until we earn |
| Who builds the Unreal corner | Needs a strong PC, which we don't have. This is an open question for the owner before step 2, not now |

## What we never tie to an engine
Houses, things, light values, marks, cases, words, sounds, rules and tests are stored in open formats. Only surfaces, screens and movement code would be written again. That's what makes the comparison honest: we could really change.
