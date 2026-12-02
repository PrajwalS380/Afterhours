from common import auto
NUM, SLUG, TITLE = 99, "team-roles-costs", "Team, roles, costs and when to spend money"
CORE = r"""
## 99.1 Today
Two AI agents (Lead, Agent B) and the owner; ₹0 infrastructure in Stages 0–1 (D-02).
## 99.2 Biggest realism gains per rupee (owner approval, priced first)
1. Realistic human base assets or a character artist.
2. Recorded weapon sound library or a field-recording day.
3. A mocap session (local studio).
4. An environment artist for landmarks (Fort, Docks, Sea Face).
5. Voice actors for Hinglish/Hindi/English lines.
6. A GPU runner for lightmap baking (if CI can't bake).
7. A device lab (a few reference phones) for testing.
## 99.3 Rules
Every spend: written price, what realism score it improves, alternatives, owner approval in `docs/decisions.md`.
"""
def appendices(ctx):
    return auto(ctx, "Costs", 0.0, "spend justification", "free path",
                "Any paid asset it needs is priced and approved first")
