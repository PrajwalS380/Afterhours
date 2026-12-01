# AFTERHOURS — working rules for Claude

Product owner: Prajwal (works from an Android phone via Claude Code; no PC assumed).

## Before doing anything
1. Read `docs/decisions.md`. Only items marked **Confirmed** are fixed. Never present a recommendation or assumption as confirmed.
2. Never silently make an important product or technical decision. Propose it, add it to `docs/decisions.md` as **Open** or **Recommended**, and ask.
3. Explain technical choices in simple English.

## Constraints that always apply
- Budget: ₹2,000/month baseline, up to ₹3,000/month with approval (see D-02). Flag any change that adds recurring cost.
- Development happens from a phone: prefer text-authored assets (GDScript, `.tscn`, `.tres`, scripts) and CI builds over anything that needs a desktop editor.
- 18+ product. Safety, consent and privacy rules in `docs/safety-and-compliance.md` are non-negotiable.
- Never sell competitive advantage, ranks, or access to other people.
- Use fictional weapon, vehicle and brand names. No real firearm trademarks.

## Repo conventions
- Docs in `docs/`, user stories in `docs/user-stories/` with IDs like `LC-012`.
- Branch per change, PR for review. Commit messages in imperative mood.
