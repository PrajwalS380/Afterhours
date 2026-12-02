from common import auto
NUM, SLUG, TITLE = 98, "realism-qa", "Realism QA: tests, look tests, regressions"
CORE = r"""
## 98.1 Test suite
Screenshot goldens (Ch 3.2), plausibility checks (3.3), frame-budget regressions, sound coverage checks (every material
and weapon has sounds), licence checks (Ch 7), metric checks (Ch 8), fairness tests (visibility equality across tiers).
## 98.2 Look-test cadence
At each milestone R1–R7 and before every public test.
## 98.3 Regression policy
Blocks merges on failures (Ch 3.8).
## 98.4 The generated appendices
Every appendix row in this book is a test scenario ID (RBxxx-…); QA reports reference these IDs.
"""
def appendices(ctx):
    return auto(ctx, "Realism QA", 0.0, "tests passing", "same tests",
                "Each feature it adds has screenshot, plausibility, budget and fairness tests")
