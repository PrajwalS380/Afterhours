from common import auto
NUM, SLUG, TITLE = 94, "traffic", "Traffic"
CORE = r"""
## 94.1 Indian traffic realism
Mixed traffic: autos, scooters weaving, buses, trucks at night, taxis honking, cars stopping anywhere, lane discipline loose
but not chaotic for gameplay; signals at major crossings; traffic thins after midnight; trucks enter the Docks at night.
## 94.2 Tech
Lane graph per road with spawn/despawn out of view; simple vehicle agents (kinematic) that switch to physics when hit;
reactions to gunfire (stop, flee, abandon vehicle).
## 94.3 Budgets
Visible cars by tier (dims), physics only for nearby/hit cars.
"""
def appendices(ctx):
    return auto(ctx, "Traffic", 0.05, "cars visible", "fewer cars",
                "Roads it adds have lane graphs and traffic rules")
