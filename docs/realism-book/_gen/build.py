"""Builds the Realism Book chapters from their hand-written cores plus generated appendices.

Usage:  python3 docs/realism-book/_gen/build.py [chapter numbers...]
Each chapter module in chapters/ defines NUM, SLUG, TITLE, CORE (markdown) and appendices(ctx) -> list of
(title, intro, lines). The builder writes docs/realism-book/<NNN>-<slug>.md and checks the 5,000-line minimum
(owner decision, 2026-12-02). Generated appendices come from the rules in the core and dims.py; they are QA data.
"""
import importlib, itertools, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
BOOK = os.path.dirname(HERE)
MIN_LINES = 5000


def table(headers, rows):
    out = ["| " + " | ".join(headers) + " |", "|" + "---|" * len(headers)]
    for r in rows:
        out.append("| " + " | ".join(str(x) for x in r) + " |")
    return out


def matrix(ch, code, headers, dims, fn):
    """Every combination of the given dimension lists becomes one row with a test ID."""
    rows = []
    for i, combo in enumerate(itertools.product(*dims), 1):
        rows.append([f"RB{ch:03d}-{code}-{i:04d}"] + list(fn(*combo)))
    return table(["Test ID"] + headers, rows)


def cases(ch, code, items, fn):
    """Each item becomes a multi-line test case block: ID, setup, steps, expected, tiers."""
    out = []
    for i, it in enumerate(items, 1):
        title, setup, steps, expected = fn(it)
        out.append(f"#### RB{ch:03d}-{code}-{i:04d} — {title}")
        out.append(f"- **Setup:** {setup}")
        out.append("- **Steps:**")
        for j, s in enumerate(steps, 1):
            out.append(f"  {j}. {s}")
        out.append(f"- **Expected:** {expected}")
        out.append("")
    return out


def render(mod):
    lines = []
    lines.append(f"# Chapter {mod.NUM} — {mod.TITLE}\n")
    lines.append("> Part of the AFTERHOURS Realism Book (`docs/realism-book/README.md`). Hand-written core first; the")
    lines.append("> appendices after it are **generated** by `_gen/build.py` from this chapter's rules and `_gen/dims.py`,")
    lines.append("> and serve as the QA scenario catalogue. Edit the rules, not the generated tables.\n")
    lines.extend(mod.CORE.strip("\n").split("\n"))
    lines.append("")
    lines.append("---\n")
    lines.append("# Generated appendices (QA scenario catalogue)\n")
    ctx = dict(table=table, matrix=matrix, cases=cases, ch=mod.NUM)
    for title, intro, body in mod.appendices(ctx):
        lines.append(f"## {title}\n")
        if intro:
            lines.append(intro + "\n")
        lines.extend(body)
        lines.append("")
    return lines


def main(nums):
    chapters_dir = os.path.join(HERE, "chapters")
    mods = sorted(f[:-3] for f in os.listdir(chapters_dir) if f.startswith("ch") and f.endswith(".py"))
    for name in mods:
        mod = importlib.import_module(f"chapters.{name}")
        if nums and mod.NUM not in nums:
            continue
        lines = render(mod)
        path = os.path.join(BOOK, f"{mod.NUM:03d}-{mod.SLUG}.md")
        open(path, "w", encoding="utf-8").write("\n".join(lines) + "\n")
        core = len(mod.CORE.strip("\n").split("\n"))
        status = "OK" if len(lines) >= MIN_LINES else "SHORT"
        print(f"{mod.NUM:03d} {mod.SLUG}: {len(lines)} lines (core {core}) {status}")
        if len(lines) < MIN_LINES:
            sys.exit(f"chapter {mod.NUM} is below {MIN_LINES} lines")


if __name__ == "__main__":
    main([int(a) for a in sys.argv[1:]])
