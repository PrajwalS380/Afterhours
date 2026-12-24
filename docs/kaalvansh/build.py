#!/usr/bin/env python3
"""Builds page.html (story + the full book) and levels.md from content.py, bible/, page.src.html."""
import html, json, pathlib, re, sys
H = pathlib.Path(__file__).parent; B = H / "bible"; sys.path.insert(0, str(B))
import content as c, levels, survival
PARTS = [("World", 1), ("Living in it", 8), ("Nights and growing", 16), ("Looks, shop, events", 18), ("Screens, sound, picture", 23), ("Building it: technology", 27), ("Money, safety, law", 31), ("Proof and work", 34), ("Written out in full", 41), ("The built world, and who builds it", 45), ("Every land and screen", 54), ("The approved game: start here", 58)]

def inline(s):
    keep = []
    def code(m): keep.append(f"<code>{html.escape(m[1])}</code>"); return f"\0{len(keep)-1}\0"
    s = html.escape(re.sub(r"`([^`]+)`", code, s), quote=False)
    s = re.sub(r"\[([^\]]+)\]\((https?://[^)\s]+)\)", r'<a href="\2">\1</a>', s)
    s = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", s); s = re.sub(r"(?<![\w*])\*(?!\s)([^*]+?)\*(?!\w)", r"<i>\1</i>", s)
    s = re.sub(r"\b([Cc]hapter) (\d+)\b", r'<a href="#c\2">\1 \2</a>', s)
    return re.sub("\0(\\d+)\0", lambda m: keep[int(m[1])], s)

def md(t):
    L, o, i = t.split("\n"), [], 0
    cells = lambda r: [x.strip() for x in re.split(r"(?<!\\)\|", r.strip().strip("|"))]
    while i < len(L):
        l = L[i]
        if not l.strip(): i += 1; continue
        if l.startswith("```"):
            j = i + 1
            while not L[j].startswith("```"): j += 1
            x = chr(10).join(L[i+1:j]); o.append(f"<div class='scroll'>{x}</div>" if l == "```svg" else f"<pre>{html.escape(x)}</pre>"); i = j + 1; continue
        m = re.match(r"(#{1,4}) (.+)", l)
        if m: n = len(m[1]) + 1; o.append(f"<h{n}>{inline(m[2])}</h{n}>"); i += 1; continue
        if l.startswith("|"):
            j = i
            while j < len(L) and L[j].startswith("|"): j += 1
            hd, rows = cells(L[i]), [cells(r) for r in L[i+2:j]]
            assert re.match(r"^\|[\s:|-]+\|?$", L[i+1]), L[i+1]
            for r in rows: assert len(r) == len(hd), (hd, r)
            lab = [re.sub(r"<[^>]+>|\*", "", x) for x in hd]
            o.append('<div class="scroll"><table class="stack"><thead><tr>' + "".join(f"<th>{inline(x)}</th>" for x in hd) + "</tr></thead><tbody>" + "".join("<tr>" + "".join(f'<td data-l="{html.escape(a)}">{inline(x)}</td>' for a, x in zip(lab, r)) + "</tr>" for r in rows) + "</tbody></table></div>"); i = j; continue
        m = re.match(r"([-*]|\d+\.) ", l)
        if m:
            tag, x = ("ul" if m[1] in "-*" else "ol"), []
            while i < len(L) and (re.match(r"([-*]|\d+\.) ", L[i]) or L[i].startswith("  ")):
                if L[i].startswith("  "): x[-1] += " " + L[i].strip()
                else: x.append(re.sub(r"^([-*]|\d+\.) ", "", L[i]))
                i += 1
            o.append(f"<{tag}>" + "".join(f"<li>{inline(y)}</li>" for y in x) + f"</{tag}>"); continue
        x = []
        while i < len(L) and L[i].strip() and not re.match(r"#|\||```|([-*]|\d+\.) ", L[i]): x.append(L[i]); i += 1
        assert x, l
        o.append(f"<p>{inline(' '.join(x))}</p>")
    return "\n".join(o)

lands = levels.load(); at = 1
for l in lands: assert l["start"] == at; at += len(l["m"])
assert at == 721 and sum(len(g[1]) for g in c.IDEAS) == 110
data = dict(lands=[{"name": l["name"], "from": l["start"], "hour": l["hour"], "m": l["m"]} for l in lands], ideas=c.IDEAS, out=c.OUT, care=c.CARE)

# chapter 5: all 720 levels in full, folded by land
FOLD = {42, 54, 55}
nights = survival.nights(); assert len(nights) == 720
full = [(d["n"], d["title"], survival.rows(d)) for d in nights]
one = lambda n, t, r, q: f"<details><summary>{n}. {html.escape(t)} <span style='color:var(--soft);font-weight:400'>{levels.clock(n)}</span></summary><ul>" + "".join(f"<li><b>{k}:</b> {inline(v)}</li>" for k, v in r) + "</ul></details>"
lv = "".join(f"<details><summary>{html.escape(l['name'])}, levels {l['start']}–{l['start']+len(l['m'])-1}</summary><p>{html.escape(l['line'])}</p>" + "".join(one(*full[l['start']-1+j], "") for j in range(len(l["m"]))) + "</details>" for l in lands)
fold = lambda h: re.sub(r"<h4>(.*?)</h4>(.*?)(?=<h[1-4]>|\Z)", r"<details><summary>\1</summary>\2</details>", h, flags=re.S)  # long lists open one by one

ch = sorted(p for p in B.glob("[0-9][0-9]-*.md")); arts, toc, opts = [], [], []
for n, p in enumerate(ch, 1):
    assert p.name.startswith(f"{n:02d}-")
    t = p.read_text().replace("[[GUNS]]", (B / "guns_table.md").read_text().strip()); assert "[[" not in t, p
    title = re.match(rf"# {n}\. (.+)", t)[1]
    for r in re.findall(r"[Cc]hapter (\d+)", t): assert 1 <= int(r) <= len(ch), (p, r)
    arts.append(f'<article id="c{n}"{"" if n == 1 else " hidden"}>{fold(md(t)) if n in FOLD else md(t)}{lv if n == 5 else ""}</article>')
    for name, first in PARTS:
        if first == n: toc.append(f"<b>{name}</b>")
    toc.append(f'<a href="#c{n}">{n}. {html.escape(title)}</a>'); opts.append(f'<option value="{n}">{n}. {html.escape(title)}</option>')
page = (H / "page.src.html").read_text()
for a, b in (("/*NCH*/", str(len(ch))), ("/*OPTS*/", "".join(opts)), ("/*TOC*/", "".join(toc)), ("/*DATA*/", json.dumps(data, ensure_ascii=False).replace("</", "<\\/")), ("/*BOOK*/", "\n".join(arts))):
    assert page.count(a) == 1, a; page = page.replace(a, b)
ids = re.findall(r'\bid="([^"]+)"', page); assert len(ids) == len(set(ids)), "double id"
for h in re.findall(r'href="#([^"$]+)"', page): assert h in ids, h
(H / "page.html").write_text(page)

m = ["# The 720 levels and the ideas", "", "Made by `build.py` from `bible/survival.py`. One line: people / places, minutes: first wave, second wave, great storm.", ""]
for l in lands: m += [f"## {l['name']} ({l['hour']}). {l['line']}", ""] + [f"{d['n']}. **{d['title']}** {d['people']}/{d['places']}, {d['mins']} min: {d['first']}, {d['second']}, {d['storm']}" for d in nights[l['start']-1:l['start']-1+len(l['m'])]] + [""]
k = 0; m += ["# Ideas (all approved, 2026-12-22)", ""]
for g, xs in c.IDEAS:
    m += [f"## {g}", ""]
    for x in xs:
        k += 1; m.append(f"{k}. {x}" + (" **(left the game with the mysteries)**" if k in c.OUT else "") + (f" Rule: {c.CARE[k]}." if k in c.CARE else ""))
    m.append("")
(H / "levels.md").write_text("\n".join(m))
words = len(re.sub(r"<[^>]+>", " ", "".join(arts)).split())
print("page", len(page.encode()) // 1024, "KB,", len(ch), "chapters,", words, "words")

# what the game itself reads: the same numbers
game = [dict(level=d["n"], land=d["land"], people=d["people"], places=d["places"], minutes=d["mins"], last=d["last"]) for d in nights]
(H.parents[1] / "game/kv/survive/levels.json").write_text("[\n" + ",\n".join(json.dumps(g) for g in game) + "\n]\n")
