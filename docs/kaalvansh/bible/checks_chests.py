"""Coins and chests of chapter 65, played 2,000 times: how long does a player need, and is every promise kept?  python3 checks_chests.py"""
import random, statistics as st
GRADES = ["Painted", "Carved", "Storied", "Living"]
POOL = {"Painted": 102, "Carved": 67, "Storied": 36, "Living": 0}      # looks and clothes at the start; Living ones are in no chest (chapter 69)
NEW = {"Painted": 8, "Carved": 5, "Storied": 3, "Living": 0}            # and more each month
# chest: price in (shells, pearls), chance of each grade in %, promise: (at least this grade, at the latest every n-th)
CHEST = {"Bronze": ((600, 0), [80, 18, 2, 0], ("Carved", 5)),
         "Silver": ((2000, 0), [0, 77, 23, 0], ("Storied", 5)),
         "Gold":   ((0, 60), [0, 0, 100, 0], ("Storied", 1))}
SHELLS_NIGHT = (60, 140)        # out early … last one in
NIGHTS_DAY = 4                  # about 50 minutes
PEARLS_WEEK = 12                # weekly tasks
PEARLS_FIRST = {3: 20, 7: 20, 14: 20}      # the first levels: everybody gets a Gold chest within two weeks
GIFTS = {2: "Storied", 5: "Storied", 14: "Storied", 30: "Storied"}      # chapter 67: by level, or on this day at the latest
PEARLS_MILE = 3                 # each milestone, about one in 6 nights

def open_(name, own, dry, r, pool):
    _, odds, (least, every) = CHEST[name]
    want = r.choices(range(4), odds)[0]
    if dry[name] + 1 >= every: want = max(want, GRADES.index(least))
    for g in list(range(want, 4)) + list(range(want - 1, -1, -1)):      # nothing twice: an empty grade gives the next better one
        if own[GRADES[g]] < pool[GRADES[g]]:
            own[GRADES[g]] += 1; dry[name] = 0 if g >= GRADES.index(least) else dry[name] + 1; return g
    return None

def life(days, r):
    own, dry = dict.fromkeys(GRADES, 0), dict.fromkeys(CHEST, 0); shells = pearls = 0; first = {}
    opened = dict.fromkeys(CHEST, 0)
    turn = 0
    for d in range(1, days + 1):
        pool = {g: POOL[g] + NEW[g] * (d // 30) for g in GRADES}
        for _ in range(NIGHTS_DAY):
            shells += r.randint(*SHELLS_NIGHT); pearls += PEARLS_MILE if r.random() < 1 / 6 else 0
        pearls += PEARLS_FIRST.get(d, 0) + (PEARLS_WEEK if d % 7 == 0 else 0)
        if d in GIFTS and own[GIFTS[d]] < pool[GIFTS[d]]:
            own[GIFTS[d]] += 1; first.setdefault(GIFTS[d], d)
        while pearls >= 60 and sum(own.values()) < sum(pool.values()):
            pearls -= 60; opened["Gold"] += 1; first.setdefault("Gold chest", d); first.setdefault(GRADES[open_("Gold", own, dry, r, pool)], d)
        while True:                                  # three of bronze, then saves for one of silver
            n = "Silver" if turn % 4 == 3 else "Bronze"
            if shells < CHEST[n][0][0] or sum(own.values()) >= sum(pool.values()): break
            shells -= CHEST[n][0][0]; turn += 1; opened[n] += 1; first.setdefault(GRADES[open_(n, own, dry, r, pool)], d)
        assert all(dry[c] < CHEST[c][2][1] for c in CHEST), "a promise is broken"
    return own, first, opened

r = random.Random(317)
for days in (7, 30, 90, 365):
    runs = [life(days, r) for _ in range(2000 if days < 365 else 300)]
    print(f"{days:3} days: " + ", ".join(f"{g} {st.mean(x[0][g] for x in runs):.1f}" for g in GRADES) + " | opened " + ", ".join(f"{c} {st.mean(x[2][c] for x in runs):.1f}" for c in CHEST)
          + f" | all {st.mean(sum(x[0].values()) for x in runs):.0f}")
more = [life(300, r)[1] for _ in range(500)]
print("first Gold chest: by day", max(x["Gold chest"] for x in more))
assert not any("Living" in x for x in more)

# the wreck of the month: ten hatches, one great thing, 149 each
at = [r.randint(1, 10) for _ in range(20000)]
print("wreck: hatches until the great one", round(st.mean(at), 1), ", Mohar", round(st.mean(at) * 149), ", at most", 1490)
