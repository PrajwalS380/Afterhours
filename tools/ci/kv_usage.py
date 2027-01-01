#!/usr/bin/env python3
"""Once a second: processor (share of one core) and memory (MB) of one process, until it ends."""
import os, sys, time
pid, out = sys.argv[1], open(sys.argv[2], "w")
hz = os.sysconf("SC_CLK_TCK")
was, at = None, time.time()
while True:
    try:
        f = open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split()
        rss = next(int(l.split()[1]) for l in open(f"/proc/{pid}/status") if l.startswith("VmRSS"))
    except (OSError, StopIteration):
        break
    now, t = time.time(), (int(f[11]) + int(f[12])) / hz
    if was is not None:
        out.write(f"{(t - was) / (now - at):.3f} {rss / 1024:.1f}\n")
        out.flush()
    was, at = t, now
    time.sleep(1)
