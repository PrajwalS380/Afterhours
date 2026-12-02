from common import auto
NUM, SLUG, TITLE = 82, "destruction-glass-doors-cover", "Destruction: glass, doors, cover, props"
CORE = r"""
## 82.1 Destruction levels
| Level | Examples | Method | Authority |
|---|---|---|---|
| Cosmetic | Bottles, cans, posters, small signs | Client physics + particles | Client |
| Breakable | Glass panes, wooden crates, plastic chairs, light bulbs | Pre-fractured pieces / shatter + server state "broken" | Server state, client visuals |
| Gameplay | Doors (blow open/off hinges), barricades, breach points in walls, cover that chips into smaller cover | Damage states (100%, 60%, 30%, destroyed) with mesh swaps | Server |
| Structural | Siege walls, bridges in events | Scripted state changes | Server/World |
## 82.2 Cover chipping
Concrete barriers and walls lose chunks at hit locations (decals + mesh state), reducing cover height in steps so long
fights change the battlefield.
## 82.3 Persistence
Breakables reset per match; World-level damage persists (DR-068) via district states.
"""
def appendices(ctx):
    return auto(ctx, "Destruction", 0.04, "state sync", "fewer debris pieces",
                "Breakable objects it adds use the destruction levels with correct authority")
