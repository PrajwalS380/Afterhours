"""Draws pass 7: wires in clips, pipes, meter, switches, lamps, drums. Small, so few triangles each."""
from math import cos, pi, sin, sqrt

from draw import X, Y, Z, add, cross, dot, mul, unit
from services import METER, OUTSIDE

P = lambda q: (q[0], q[1], -q[2])


def tube(m, mat, points, r, n=6, shelter=1.0):
    """A round pipe through points (x, y, d). Each piece is a little longer, so bends close."""
    m.element += 1
    if m.detail:
        n = 3 if r < 0.02 else min(n, 5)
    for a, b in zip(points, points[1:]):
        a, b = P(a), P(b)
        v = add(b, mul(a, -1))
        if dot(v, v) < 1e-8:
            continue
        w = unit(v)
        a, b = add(a, mul(w, -r * 0.6)), add(b, mul(w, r * 0.6))
        s = unit(cross(w, Y if abs(w[1]) < 0.9 else X))
        t = cross(w, s)
        ring = [add(mul(s, cos(2 * pi * k / n)), mul(t, sin(2 * pi * k / n))) for k in range(n)]
        for k in range(n):
            p, q = ring[k], ring[(k + 1) % n]
            nm = unit(add(p, q))
            m.poly(mat, [add(a, mul(p, r)), add(a, mul(q, r)), add(b, mul(q, r)), add(b, mul(p, r))], unit(add(q, mul(p, -1))), w, shelter, normal=nm)
        for c, f in ((a, -1), (b, 1)) if not m.detail or r > 0.02 else ():
            pts = [add(c, mul(q, r)) for q in ring]
            m.poly(mat, pts if f > 0 else pts[::-1], s if f > 0 else mul(s, -1), t, shelter, normal=mul(w, f))


def barrel(m, mat, at, r, h, n=14, shelter=1.0):
    """A drum or tank that stands, with two rims."""
    m.element += 1
    x, y, z = P(at)
    rows = [(0, r), (h * 0.32, r), (h * 0.34, r * 1.035), (h * 0.36, r), (h * 0.64, r), (h * 0.66, r * 1.035), (h * 0.68, r), (h, r)]
    if m.detail:
        rows, n = [(0, r), (h, r)], 10
    ring = [(cos(2 * pi * k / n), sin(2 * pi * k / n)) for k in range(n + 1)]
    vs, ix = m.parts.setdefault(mat, ([], []))
    for (h0, r0), (h1, r1) in zip(rows, rows[1:]):
        at_ = len(vs)
        for c, s in ring:
            nm = unit((c, (r0 - r1) / (h1 - h0), -s))
            for hh, rr in ((h0, r0), (h1, r1)):
                vs.append(((x + c * rr, y + hh, z - s * rr), nm, (-s, 0.0, -c), (atan(c, s) * r, -(y + hh)), shelter, 255, m.element))
        for k in range(n):
            a = at_ + 2 * k
            ix.extend((a, a + 2, a + 3, a, a + 3, a + 1))
    m.poly(mat, [(x + c * r, y + h, z - s * r) for c, s in ring[:-1]], X, mul(Z, -1), shelter)


def atan(c, s):
    from math import atan2
    a = atan2(s, c)
    return a if a >= -1e-9 else a + 2 * pi


def plate(m, mat, at, way, wide, high, deep, shelter=1.0):
    """A box on a wall. at: the middle of its back."""
    w = P(way)
    right = cross(Y, w)
    m.obox(mat, add(P(at), mul(w, deep / 2)), right, w, Y, wide, deep, high, shelter)


def fittings(m, b):
    s, p = b["services"], b["plot"]
    index = {w["id"]: k for k, w in enumerate(w for w in s["wires"])}
    shared = {}
    for w in s["wires"]:
        for a, c, kind in w["parts"]:
            key = (a, c) if a < c else (c, a)
            shared.setdefault(key, (kind, []))[1].append(index[w["id"]])
    # pieces in one line with the same wires become one
    ends = {}
    for key, (kind, who) in shared.items():
        for q in key:
            ends.setdefault(q, []).append(key)
    for q in sorted(ends):
        ks = ends[q]
        if len(ks) != 2:
            continue
        (a0, b0), (a1, b1) = ks
        if shared[ks[0]] != shared[ks[1]]:
            continue
        e0, e1 = a0 if b0 == q else b0, a1 if b1 == q else b1
        d0, d1 = add(q, mul(e0, -1)), add(e1, mul(q, -1))
        if abs(dot(unit(d0), unit(d1)) - 1) > 1e-6:
            continue
        new = (e0, e1) if e0 < e1 else (e1, e0)
        what = shared[ks[0]]
        for k in ks:
            del shared[k]
            for z in k:
                ends[z].remove(k)
        shared[new] = what
        for z in new:
            ends[z].append(new)
    for (a, c), (kind, who) in sorted(shared.items()):
        _wire(m, a, c, kind, sorted(who))
    for q in s["meters"]:
        x, y, d = q["at"]
        plate(m, "painted_steel", (x, y, d), (0, 0, -1), 0.24, 0.34, 0.13, 0.3)
        plate(m, "window_old", (x, y + 0.05, d - 0.13), (0, 0, -1), 0.13, 0.1, 0.004, 0.3)
        x, y, d = q["fuses"]
        plate(m, "teak_door", (x, y, d), (0, 0, 1), 0.3, 0.36, 0.03)
        for k in range(3):
            plate(m, "bakelite", (x - 0.09 + 0.09 * k, y + 0.02, d + 0.03), (0, 0, 1), 0.055, 0.12, 0.05)
    for q in s["ports"]:
        if q["id"] == "line/city":
            x, y, d = q["at"]
            m.bar("painted_steel", (x, y, 0.0), (x, y, d), 0.035, 0.035, 0.0)
            for z in (d + 0.02, d + 0.16):
                tube(m, "enamel", [(x, y + 0.015, z), (x, y + 0.075, z)], 0.024, 6, 0.0)
    for q in s["switches"]:
        plate(m, "teak_door", add(q["at"], mul(q["way"], -0.011)), q["way"], 0.11, 0.15, 0.022)
        plate(m, "bakelite", add(q["at"], mul(q["way"], 0.011)), q["way"], 0.045, 0.06, 0.016)
    for l in s["lamps"]:
        x, y, d = l["at"]
        if l["hangs"] == "cord":
            wx, wy, wd = l["wire"]
            tube(m, "bakelite", [(wx, wy + 0.01, wd), (wx, wy - 0.03, wd)], 0.035, 6)
            m.bar("bakelite", (wx, wy, wd), (x, y + 0.06, d), 0.006, 0.006)
            tube(m, "bakelite", [(x, y + 0.07, d), (x, y + 0.03, d)], 0.018, 6)
            _bulb(m, (x, y, d))
        elif l["what"] == "tube":
            side = cross(Y, P(l["way"]))
            plate(m, "enamel", add(l["wire"], mul(l["way"], -0.011)), l["way"], 1.26, 0.07, 0.045)
            c = add(l["wire"], mul(l["way"], 0.055))
            a, e = (add(c, mul((side[0], 0, -side[2]), z)) for z in (-0.6, 0.6))
            tube(m, "lamp_glass", [a, e], 0.014, 6)
            for z in (a, e):
                plate(m, "bakelite", add(z, mul(l["way"], -0.03)), l["way"], 0.025, 0.05, 0.05)
        else:
            w = l["wire"]
            plate(m, "teak_door", add(w, mul(l["way"], -0.011)), l["way"], 0.09, 0.09, 0.02)
            m.bar("bakelite", w, add(w, mul(l["way"], 0.08)), 0.02, 0.02)
            tube(m, "bakelite", [(x, y + 0.01, d), (x, y - 0.03, d)], 0.018, 6)
            _bulb(m, (x, y - 0.06, d))
    for q in s["pipes"]:
        tube(m, "cast_iron" if q["what"] == "drain" else "painted_steel", q["points"], q["r"], 8 if q["r"] > 0.03 else 5, 0.2)
    for q in s["taps"]:
        x, y, d = q["at"]
        tube(m, "brass", [(x, y, d), (x, y, d - 0.09), (x, y - 0.04, d - 0.09)], 0.011, 6)
        plate(m, "brass", (x, y + 0.012, d - 0.045), (0, 0, -1), 0.05, 0.012, 0.012)
    for q in s["tanks"]:
        x, y, d = q["at"]
        barrel(m, "drum_blue", q["at"], q["r"], q["h"])
        r = q["r"]
        if q["stand"] == "bricks":
            for dx in (-0.6, 0.6):
                m.box("brick", x + dx * r - 0.06, x + dx * r + 0.06, q["foot"], y, d - r * 0.9, d + r * 0.9)
        elif q["stand"] == "pillar":
            m.box("brick", x - 0.35, x + 0.35, q["foot"] - 0.3, y, d - 0.35, d + 0.35, shelter=0.0)


def _bulb(m, at, r=0.03):
    """Pear shaped, as bulbs were."""
    m.element += 1
    x, y, z = P(at)
    rows, n = [(0.035, 0.013), (0.012, 0.024), (-0.012, r), (-0.032, 0.02), (-0.04, 0.0)], 7
    if m.detail:
        rows, n = [(0.035, 0.013), (-0.008, r), (-0.04, 0.0)], 5
    vs, ix = m.parts.setdefault("lamp_glass", ([], []))
    at_ = len(vs)
    for h, q in rows:
        for k in range(n + 1):
            c, s = cos(2 * pi * k / n), sin(2 * pi * k / n)
            vs.append(((x + c * q, y + h, z - s * q), unit((c, h * 12, -s)), (-s, 0.0, -c), (k / n, h), 1.0, 255, m.element))
    for j in range(len(rows) - 1):
        for k in range(n):
            a = at_ + j * (n + 1) + k
            c = a + n + 1
            ix.extend((a, c, c + 1, a, c + 1, a + 1))


def _wire(m, a, c, kind, who):
    """Wires lie side by side. More than four go into one wooden cover."""
    v = add(c, mul(a, -1))
    long_ = sqrt(dot(v, v))
    w = unit(v)
    if kind == "arm":
        return
    cover = len(who) > 4 and kind in ("wall", "ceiling")
    across = Y if abs(w[1]) < 0.5 else (X if kind == "outside" or abs(m.face(a)) == 1 else Z)
    if kind == "ceiling":
        across = X if abs(w[2]) > 0.5 else Z
    across = (across[0], across[1], abs(across[2]))
    if cover:
        m.bar("teak_door", a, c, *((0.05, 0.022) if across != Y else (0.022, 0.05)), 1.0)
        return
    if m.detail:                                         # a few wires side by side are one flat band, seen from three sides
        wide = 0.013 + 0.011 * (len(who) - 1)
        if m.detail == 1 or (kind == "outside" and long_ > 0.6):
            m.bar("bakelite", a, c, *((wide, 0.012) if across != Y else (0.012, wide)), 1.0, skip="eE")
        return
    for k, _ in enumerate(who):
        o = mul(across, (k - (len(who) - 1) / 2) * 0.011)
        m.wire(add(a, o), add(c, o), 0.0065)
    if kind in ("wall", "ceiling", "outside") and long_ > 0.5:          # clips
        n = int(long_ / (0.8 if kind != "outside" else 0.9))
        wide = 0.02 + 0.011 * (len(who) - 1)
        for k in range(n):
            q = add(a, mul(v, (k + 0.5) / n))
            size = [0.012] * 3
            for j in range(3):
                if abs(across[j]) > 0.5:
                    size[j] = wide
                elif abs(w[j]) > 0.5:
                    size[j] = 0.014
                else:
                    size[j] = 0.02 if kind != "outside" else 0.05
            if kind == "outside":
                q = (q[0], q[1], q[2] + OUTSIDE / 2 - 0.004)
                size[2] = OUTSIDE + 0.012
            m.clip("bakelite" if kind == "outside" else "teak_door", q, size)
