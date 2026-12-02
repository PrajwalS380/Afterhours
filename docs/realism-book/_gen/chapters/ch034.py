from common import auto
NUM, SLUG, TITLE = 34, "docks-cranes-containers", "The Docks, cranes and container yards"
CORE = r"""
## 34.1 Elements
Container stacks (20 ft and 40 ft, up to 5 high, 6 paint colours with rust, chalk/stencil numbers), gantry and ship
cranes with red aviation lights, reach stackers, trucks, bollards, ropes, fenders, warehouses with tin roofs, a customs
building, tea stalls, fish crates, oil drums, a jetty with fishing boats.

## 34.2 Layout rules
Container rows with 2–3 m corridors (the maze for Clue Hunts and DR-009), forklift lanes 6 m, stacks varying 1–5 high
for vertical play, gaps for flanking, sodium masts every 40 m with dark pools between.

## 34.3 Container asset
One container mesh with door, corrugation, corner castings; variation by material instance (colour, rust amount, dents,
company names fictional, number seeded); doors openable on some (interiors with goods).

## 34.4 Hero details
Wet asphalt with oil rainbows (thin-film decal), rust streaks, gulls, ropes on bollards, steam from tea, fog from the sea.

## 34.5 Tests
Maze navigation for bots; sightline variety; the north-star scene is here (Ch 1.5).
"""
def appendices(ctx):
    return auto(ctx, "Docks", 0.0, "container variety", "instanced containers with fewer decals",
                "Docks areas it adds follow the layout rules and container variation")
