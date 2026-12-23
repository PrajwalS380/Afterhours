"""Checks the hand-written first case (chapter 44) against the rules of chapter 6."""
from itertools import combinations
S = {"Baba Kale", "Rukmini", "Farid", "Mrs D'Souza"}
OUT = {"left": "Rukmini", "bare hands": "Farid", "borrowed shawl": "Mrs D'Souza"}      # what each fact rules out
C = {"key": None, "past": "left", "lever mark": "left", "wax print": "bare hands", "burn story": "bare hands", "thank-you note": "borrowed shawl", "phone call": "borrowed shawl", "red pin": None, "stopped clock": None}
HAND = {"Baba Kale": "left", "Farid": "left", "Mrs D'Souza": "left", "Rukmini": "right"}
assert [w for w in S if HAND[w] != HAND["Baba Kale"]] == [OUT["left"]]      # a hand may clear one person, not three
ans = lambda cs: S - {OUT[C[c]] for c in cs if C[c]}
assert ans(C) == {"Baba Kale"}; print("one answer with all nine clues")
assert all(ans(set(C) - {c}) == {"Baba Kale"} for c in C); print("any one clue can be lost")
sets = list(combinations(C, round(.4 * len(C)))); open_ = sum(len(ans(s)) > 1 for s in sets)
print(f"{open_} of {len(sets)} sets of 40% leave more than one answer: {open_/len(sets):.0%}"); assert open_ / len(sets) >= 2/3
need = min(n for n in range(10) if any(len(ans(s)) == 1 for s in combinations(C, n))); print("fewest clues that solve it:", need); assert need == 3
