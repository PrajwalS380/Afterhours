#!/usr/bin/env python3
"""Print the story totals from the rows of STATUS.md (run from the repo root or anywhere).

The totals used to be typed into STATUS.md by hand; every PR that changed a row also changed that one line, so
open PRs kept conflicting with each other. The rows are the truth; this counts them.
"""
import os, re

path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "STATUS.md")
rows = [l for l in open(path, encoding="utf-8").read().splitlines() if re.match(r"^\| [A-Z]+-\d+ \|", l)]
marks = ["✅", "🟡", "⬜", "➡️"]
count = {m: sum(1 for l in rows if l.split("|")[5].strip() == m) for m in marks}
print("Totals: " + " · ".join("%s %d" % (m, count[m]) for m in marks) + " (of %d)" % len(rows))
