#!/usr/bin/env python3
"""Builds page.html, stories.md and mysteries.md from content.py + page.src.html + machine.js."""
import json, pathlib
import content as c
H = pathlib.Path(__file__).parent
lands = [dict(name=n, **{"from": f}, hour=h, line=l, m=[x.split("|") for x in m.strip().split("\n")]) for n, f, h, l, m in c.LANDS]
assert [l["from"] for l in lands] == [1 + sum(len(k["m"]) for k in lands[:i]) for i in range(len(lands))]
assert sum(len(l["m"]) for l in lands) == 150 and sum(len(g[1]) for g in c.IDEAS) == 110
assert [len(set(c.PIECES[k])) for k in ("hour", "fake", "liar", "how", "why", "who")] == [5, 10, 10, 15, 12, 20] and len(c.PIECES["place"]) * len(c.PIECES["spot"]) == 60
data = dict(lands=lands, ideas=c.IDEAS, first=c.FIRST, care=c.CARE, eps=c.EPISODES, edge=c.EDGE, epics=c.EPICS, pieces=c.PIECES)
page = (H / "page.src.html").read_text().replace("/*DATA*/", json.dumps(data, ensure_ascii=False).replace("</", "<\\/")).replace("/*MACHINE*/", (H / "machine.js").read_text())
(H / "page.html").write_text(page)
s = ["# KAALVANSH user stories", "", "Made by `build.py` from `content.py`. Step = order of work (README.md). Today: New / Part / Built.", ""]
for i, (n, why, st) in enumerate(c.EPICS):
    s += [f"## KV-{i+1} {n}", "", why, "", "| ID | Story | Done when | Hard case | Step | Today |", "|---|---|---|---|---|---|"]
    s += [f"| KV-{i+1}{j+1:02d} | {t} | {d} | {e} | {p} | {['New','Part','Built'][k]} |" for j, (t, d, e, p, k) in enumerate(st)] + [""]
s += ["## Hard cases", "", "| Area | What happens | What we do |", "|---|---|---|"] + ["| " + " | ".join(e) + " |" for e in c.EDGE]
(H / "stories.md").write_text("\n".join(s) + "\n")
m = ["# The 150 mysteries, the 110 ideas and the first 12 episodes", "", "Made by `build.py` from `content.py`. These frames are shared by everyone; who, why, where and how come from the case builder.", ""]
for l in lands:
    m += [f"## {l['name']} (hour {l['hour']}). {l['line']}", ""] + [f"{l['from']+j}. **{a}** — {b}" for j, (a, b) in enumerate(l["m"])] + [""]
k = 0; m += ["# Ideas (all approved, 2026-12-22)", ""]
for g, xs in c.IDEAS:
    m += [f"## {g}", ""]
    for x in xs:
        k += 1; m.append(f"{k}. {x}" + (" **(first night)**" if k in c.FIRST else "") + (f" Rule: {c.CARE[k]}." if k in c.CARE else ""))
    m.append("")
m += ["# Episodes", ""] + [f"{i+1}. **{a}**: {b}. Changes for ever: {d}." for i, (a, b, d) in enumerate(c.EPISODES)]
(H / "mysteries.md").write_text("\n".join(m) + "\n")
print("page", len(page) // 1024, "KB")
