#!/usr/bin/env python3
"""UX-009 (D-1613): players look, they don't read. Counts the long sentences (8 words or more) in each part of the game and
fails when a part has more than its limit. Limits only ever go down: after shortening a screen, lower its number here.

    python3 tools/ci/check_words.py          check
    python3 tools/ci/check_words.py --list   every long sentence, longest files first
"""
import collections
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
LONG = 8
LIMITS = {
    "autoload": 5,
    "business": 20,
    "core": 1,
    "crew": 27,
    "data": 4,
    "hacking": 1,
    "hideout": 12,
    "modes": 201,
    "net": 12,
    "onboarding": 11,
    "police": 17,
    "scenes": 75,
    "social": 2,
    "tutorial": 18,
    "ui": 312,
    "world": 9,
}


def long_strings(path):
    for n, line in enumerate(path.read_text(encoding="utf8").splitlines(), 1):
        code = line.split("##")[0]
        if code.lstrip().startswith("#") or re.search(r"\b(print|push_error|push_warning|printerr|assert)\(", code):
            continue
        for s in re.findall(r'"((?:[^"\\]|\\.)*)"', code):
            if not s.startswith("res://") and len(s.replace("\\n", " ").split()) >= LONG:
                yield n, s


def main():
    found = collections.defaultdict(list)
    for p in sorted((ROOT / "game").rglob("*.gd")):
        rel = p.relative_to(ROOT / "game")
        for n, s in long_strings(p):
            found[rel.parts[0]].append((str(rel), n, s))
    if "--list" in sys.argv:
        for part, rows in sorted(found.items(), key=lambda kv: -len(kv[1])):
            print(f"\n== {part}: {len(rows)}")
            for f, n, s in rows:
                print(f"  {f}:{n}  {s[:110]}")
        return 0
    bad = 0
    for part, rows in sorted(found.items()):
        limit = LIMITS.get(part, 0)
        if len(rows) > limit:
            bad += 1
            print(f"FAIL {part}: {len(rows)} long sentences, limit {limit}. Show it instead, or shorten it (docs/plans/show-dont-tell.md).")
    print(f"words: {sum(len(r) for r in found.values())} long sentences, {bad} parts over their limit.")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
