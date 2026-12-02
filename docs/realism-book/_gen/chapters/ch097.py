from common import auto
NUM, SLUG, TITLE = 97, "performance-optimisation", "Performance optimisation and profiling on Indian phones"
CORE = r"""
## 97.1 Method
Profile first (Godot profiler, GPU frame capture tools on devices, frame-time logs), fix the biggest cost, re-measure.
## 97.2 Common wins
Batch by material, MultiMesh for repeats, LOD/impostors, bake lighting, cap dynamic lights, reduce overdraw (rain,
smoke, foliage), texture compression and streaming, shader variants minimised, physics sleeping, animation rate by
distance, audio voice caps.
## 97.3 Thermal
Sustained performance matters more than peak: test 20-minute sessions; the governor (Ch 5.6) steps down before throttling.
## 97.4 Budgets
Every chapter's appendices list its budget share; the sum per tier must be ≤ 100% (tracked in the scorecard).
"""
def appendices(ctx):
    return auto(ctx, "Optimisation", 1.0, "frame time", "governor steps",
                "Features it adds are profiled on every tier and fit the budgets")
