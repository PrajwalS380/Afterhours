from common import auto
NUM, SLUG, TITLE = 100, "realism-roadmap", "The realism roadmap from R0 to launch and beyond"
CORE = r"""
## 100.1 Milestones (from `docs/realism-plan.md`)
| Milestone | Content | Chapters | Exit criteria |
|---|---|---|---|
| R0 | Pipeline, licences, renderer test, lightmap bake test | 4–10 | Manifest + licence CI live; Ultra test on a flagship; a baked test chunk |
| R1 | Gunplay feel | 71–80 | Ballistic table tests pass; blind test ≥ 70% |
| R2 | Sound | 86–92 | Every weapon/material has layered sound; blind test ≥ 70% |
| R3 | The Docks hero block | 11–45 (subset) | Look score ≥ 7 for world shots; budgets held |
| R4 | Realistic human v1 | 46–70 | Look score ≥ 7 for humans (free assets) |
| R5 | Destruction | 81–85 | Destruction states synced; budgets held |
| R6 | Living street | 93–96 | Crowds/traffic/witnesses in the hero block |
| R7 | Look test | 3, 97, 98 | Overall ≥ 8; ≥ 6/10 signals beat BGMI targets (Ch 1.4) |
## 100.2 After R7
Repeat the hero-block method across Kalapur districts; then the islands as the story reaches them; paid upgrades when
approved.
## 100.3 How to use this book
Before building a feature: read its chapters' cores, implement, then run the generated scenario IDs as the QA checklist.
"""
def appendices(ctx):
    return auto(ctx, "Roadmap", 0.0, "milestone progress", "same milestones",
                "Its realism work is scheduled into the right milestone R0–R7")
