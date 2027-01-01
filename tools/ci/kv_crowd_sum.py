#!/usr/bin/env python3
"""The numbers of a load test (LB-4), and what has to be true of them. Usage: kv_crowd_sum.py <dir> <phones>"""
import glob, json, re, sys
d, want = sys.argv[1], int(sys.argv[2])
parts = [json.load(open(f)) for f in sorted(glob.glob(d + "/part*.json"))]
ph = [p for q in parts for p in q["phones"]]
secs = max([q["seconds"] for q in parts] or [1])
wrong = []
def say(name, ok, text):
    print(("   " if ok else "!! ") + name + ": " + text)
    if not ok: wrong.append(name)
def spread(v, f="%.1f"):
    v = sorted(v) or [0]
    return ("half " + f + ", nine in ten " + f + ", worst " + f) % (v[(len(v) - 1) // 2], v[-(-(len(v) - 1) * 9 // 10)], v[-1])
came = [p for p in ph if p["joined_ms"] >= 0]
good, bad = [p for p in came if not p["bad"]], [p for p in came if p["bad"]]
say("phones in the night", len(came) == want, "%d of %d (%s)" % (len(came), want, ", ".join(sorted({p["ends"] for p in ph}))))
if came:
    say("ms until they stand in it", True, spread([p["joined_ms"] for p in came], "%d"))
    for who, l in (("good lines", good), ("bad lines", bad)):
        if not l: continue
        print("-- " + who + " (%d)" % len(l))
        say("  kB/s down", max(p["in_b"] / 1000 / max(p["on_s"], 1) for p in l) < 25, spread([p["in_b"] / 1000 / max(p["on_s"], 1) for p in l]) + "; worst second %.1f" % (max(p["peak"] for p in l) / 1000))
        say("  kB/s up", max(p["out_b"] / 1000 / max(p["on_s"], 1) for p in l) < 6, spread([p["out_b"] / 1000 / max(p["on_s"], 1) for p in l]))
        say("  snapshots that came", min(p["snaps"] / max(p["on_s"] * 15, 1) for p in l) > (.95 if l is good else .8), "%.0f%% at the least, %.0f%% on average" % (100 * min(p["snaps"] / max(p["on_s"] * 15, 1) for p in l), 100 * sum(p["snaps"] / max(p["on_s"] * 15, 1) for p in l) / len(l)))
        say("  longest silence, s", max(p["gap"] for p in l) < (1.0 if l is good else 2.0), spread([p["gap"] for p in l], "%.2f") + "; over half a second %d times" % sum(p["gaps"] for p in l))
        say("  ms there and back", True, spread([p["ping"] for p in l], "%d") + "; 99 in 100: %d" % max(p["ping_99"] for p in l))
        say("  lines lost", sum(p["lost"] for p in l) == 0, str(sum(p["lost"] for p in l)))
    gone = [p for p in ph if p["dropped"]]
    say("back after the line was cut", all(p["back"] in ("same", "out") for p in gone), "%d of %d in the same body, %d were out meanwhile; ms: %s" % (sum(p["back"] == "same" for p in gone), len(gone), sum(p["back"] == "out" for p in gone), spread([p["back_ms"] for p in gone if p["back"] == "same"], "%d")))
    did = {}
    for p in ph:
        for k, v in p["did"].items(): did[k] = did.get(k, 0) + v
    say("what they did", True, ", ".join("%s %d" % kv for kv in did.items()) + "; walked %d m each; saw %.1f at once, %d at the most; up at the end %d" % (sum(p["walked"] for p in ph) / len(ph), sum(p["seen"] for p in came) / len(came), max(p["most"] for p in ph), sum(p["state"] == "up" for p in ph)))
log = open(d + "/server").read()
rows = re.findall(r"tick \d+ (\w+) (\d+) s, players (\d+).*?([\d.]+) kB/s out; whole tick ([\d.]+) ms mean, ([\d.]+) ms 99%, ([\d.]+) ms worst, (\d+) late", log)
print("-- server")
print("   %-7s %6s %8s %7s %7s %7s %6s" % ("phase", "night s", "players", "mean ms", "99%", "worst", "late"))
step = max(len(rows) // 24, 1)
for r in rows[::step]: print("   %-7s %6s %8s %7s %7s %7s %6s" % (r[0], r[1], r[2], r[4], r[5], r[6], r[7]))
# The ten seconds in which a night is built and everybody comes are counted apart: nobody walks yet.
first = [i == 0 or float(r[1]) < float(rows[i - 1][1]) for i, r in enumerate(rows)]
start, rows = [r for r, f in zip(rows, first) if f], [r for r, f in zip(rows, first) if not f]
if start: say("while a night begins", True, "%.1f ms mean, worst %.0f ms" % (max(float(r[4]) for r in start), max(float(r[6]) for r in start)))
if rows:
    say("whole tick", max(float(r[5]) for r in rows) < 33.3, "%.1f ms mean, 99%% under %.1f ms in the worst ten seconds, worst %.1f ms; %d ticks took too long" % (sum(float(r[4]) for r in rows) / len(rows), max(float(r[5]) for r in rows), max(float(r[6]) for r in rows), sum(int(r[7]) for r in rows)))
u = [tuple(map(float, l.split())) for l in open(d + "/usage")]
if u:
    c = sorted(x[0] for x in u[5:] or u)
    say("one core", c[len(c) // 2] < .8, "half the time under %.0f%%, worst second %.0f%%" % (100 * c[len(c) // 2], 100 * c[-1]))
    say("memory", u[-1][1] < 1000, "%.0f MB at first, %.0f MB at the end, %.0f MB at the most" % (u[0][1], u[-1][1], max(x[1] for x in u)))
print("   the crowd's own longest picture: %.2f s (above 0.2 the silences are partly its own)" % max([q["worst_dt"] for q in parts] or [0]))
print("KV CROWD " + ("PASS" if not wrong else "FAIL: " + ", ".join(w.strip() for w in wrong)))
sys.exit(1 if wrong else 0)
