"""Writes chapters 54 (every land), 55 (launch case sheets) and 56 (all screens) from lands.txt, cases.txt, screens.txt."""
from pathlib import Path
import levels
H = Path(__file__).parent
def rows(f, n):
    r = [l.split("|") for l in (H/f).read_text().strip().split("\n")]
    for x in r: assert len(x) == n, (f, x[0], len(x))
    return r
L = levels.load(); title = [m[0] for l in L for m in l["m"]]
o = ["# 54. Every land: how it's built and lived in", "", "Chapter 4 says what each district is for. This says what makers need to build a land: its shape, materials, light, animals, food, people, first minute and how to keep it light enough for a phone. Kalapur has its own chapters (47, 51).", "", "**Before a land is started:** two people who know the culture it borrows from read its page and its levels, are paid, and can say no. Names are checked again then.", ""]
K = ["Shape", "Built from", "Light and weather", "What moves you", "Animals", "Food", "Clothes", "People", "The first minute", "Robbing here", "The great job", "Shelter", "Fighting", "Music", "How it stays light", "What stays changed"]
R = rows("lands.txt", 17); assert [r[0] for r in R] == [l["name"] for l in L][1:]
for r, l in zip(R, L[1:]):
    o += [f"### {r[0]}, levels {l['start']}–{l['start']+len(l['m'])-1}", "", "| Part | What it is |", "|---|---|"] + [f"| {k} | {v} |" for k, v in zip(K, r[1:])] + [""]
o += ["## The order of making a land", "| # | Work | Done when |", "|---|---|---|", "| 1 | One place, grey, with its rule and one level | 10 of 15 testers want one more night |", "| 2 | The first minute, finished | It could be a film shot |", "| 3 | Materials and 12 building or rock types for the house maker | 100 made by machine, none looks like its neighbour |", "| 4 | People: keeper, ally, enemy, twelve residents with days | They're recognised by walk alone |", "| 5 | All levels in frames, five cases each, checked | Checker passes 1,000 cases a level |", "| 6 | Sound and music | Known with eyes shut |", "| 7 | 50 on it, weakest phone | 30 pictures a second for 20 minutes |", "| 8 | The great job and the last level | Played by 30 people, five times |"]
(H/"54-lands-in-full.md").write_text("\n".join(o)+"\n")

o = ["# 55. Working sheets for launch cases 2 to 43", "", "Level 1 is written minute by minute in chapter 44. These are the sheets for the other 42. The case builder mixes them: it picks one truth, gives the clues to that truth, swaps who and where, and checks that there's exactly one answer. Two friends on the same level meet different cases, with different answers. Chapter 6 shows how many cases that makes and how it's proven.", "", "Lines show how people talk. They're drafts: written again in Hindi first, and nothing is recorded before you approve it.", ""]
K = ["Places", "Who's in it", "What may be true", "Clues and their sense", "The lie, and what breaks it", "False clue", "Three ways: talk, quiet, hard", "If you get it wrong", "A line", "Another line", "Playing alone"]
for r in rows("cases.txt", 12):
    n = int(r[0]); o += [f"### {n}. {title[n-1]}", "", "| Part | |", "|---|---|"] + [f"| {k} | {v} |" for k, v in zip(K, r[1:])] + [""]
o += ["## How levels 44 to 720 get their sheet", "Each already has its opening, rule, big moment, differences and lasting change in chapter 5. Its sheet is this same table, filled in when its land is built, because its people and places must be the finished ones. No level is built without one."]
(H/"55-launch-cases.md").write_text("\n".join(o)+"\n")

S = rows("screens.txt", 7); assert len(S) == 118
o = ["# 56. All 118 screens in their five states", "", "For each: what's there on a normal day, when it's empty, while it loads, when something fails, and the very first time. \"–\" means that state can't happen there. The twelve most important are drawn in chapter 43.", "", "**House rules for all of them:** back is always the same gesture. Nothing important sits under a thumb by accident. A failure says what's safe, not what broke. No screen sells anything unless you walked into the shop.", ""]
N = {"Start": "Starting", "Room": "Your room", "Case": "The case", "Island": "On the island", "Fight": "Fighting and moving", "Home": "Your shelter", "People": "People", "Looks": "Looks", "Shop": "The shop", "World": "The world", "Settings": "Settings", "System": "When something's wrong"}
for g, t in N.items():
    o += [f"## {t}", "| Screen | Normal | Empty | Loading | Failed | First time |", "|---|---|---|---|---|---|"] + ["| " + " | ".join([f"**{r[1]}**"] + r[2:]) + " |" for r in S if r[0] == g] + [""]
(H/"56-all-screens.md").write_text("\n".join(o))
