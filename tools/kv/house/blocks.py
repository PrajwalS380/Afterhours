"""What bodies and feet touch: plain blocks, named as KvLanePlan names them, so that KvRamps lays its smooth ramps over
everything that ends with "step" (answer 28). [name, x0, x1, y0, y1, z0, z1, rise for each metre of z]"""
from math import ceil

from draw import pieces
from plan import STAIR, street_at


def outside_steps(p, d):
    """Treads up to an outer door: centre x, half width, and for each tread bottom, top, from d, to d."""
    back = d["b"] != "street"
    x, w, high = d["mid"], min(d["w"] + 0.4, 1.8), -street_at(p, d["mid"])
    n = max(1, ceil(high / 0.19))
    g = min(0.29, min(1.1, p["narrow"] - 0.02) / max(1, n - 1))
    out = []
    for k in range(1, n):
        y, far = -high + k * high / n, g * (n - k)
        out.append((y - high / n - (0.3 if k == 1 else 0.0), y, *((p["d"], p["d"] + far) if back else (-far, 0.0))))
    return x, w / 2, out, g


def blocks(b):
    p, h, r = b["plot"], b["plan"], b["roof"]
    out = []

    def add(name, x0, x1, y0, y1, d0, d1, lean=0.0):
        out.append([name] + [round(v, 4) for v in (x0, x1, y0, y1, -d1, -d0, lean)])

    top = p["storeys"] * p["storey"]
    t = p["t"]
    add("base", 0, p["w"], min(street_at(p, 0), street_at(p, p["w"])) - 0.5, 0.0, 0, p["d"])
    for s in b["frame"]["solids"]:
        if s["kind"] == "wall":
            w = dict(s, y0=max(s["y0"], 0.0))
            for a0, a1, y0, y1 in pieces(w, [o for o in b["openings"] if o["wall"] == s["id"]]):
                add("wall", *((a0, a1, y0, y1, s["d0"], s["d1"]) if s["axis"] == "x" else (s["x0"], s["x1"], y0, y1, a0, a1)))
        elif s["kind"] in ("slab", "boards"):
            add("floor", s["x0"], s["x1"], s["y0"] - (0.0 if s["kind"] == "slab" else 0.1), s["y1"], s["d0"], s["d1"])
        elif s["kind"] == "post":
            add("post", s["x0"], s["x1"], max(s["y0"], 0.0), s["y1"], s["d0"], s["d1"])
    # door sills lie in the wall, so the floor goes on through every door upstairs
    for o in b["openings"]:
        w = next(s for s in b["frame"]["solids"] if s["id"] == o["wall"])
        if o["kind"] == "door" and o["floor"] > 0:
            y = o["y0"]
            add("sill", *((o["u0"], o["u1"], y - 0.12, y, w["d0"], w["d1"]) if w["axis"] == "x" else (w["x0"], w["x1"], y - 0.12, y, o["u0"], o["u1"])))
    for d in h["doors"]:
        if d["b"] in ("street", "back", "yard"):
            x, half, treads, g = outside_steps(p, d)
            for y0, y1, d0, d1 in treads:                 # each tread alone, not the block below the next one
                add("door step", x - half, x + half, y0, y1, *((d1 - g, d1) if d["b"] != "street" else (d0, d0 + g)))
    for s in b["stairs"]:
        for q in s["steps"]:
            add("step", q["x0"], q["x1"], q["y"] - s["rise"] - 0.02, q["y"], q["d0"], q["d1"])
        l = s["landing"]
        if l:
            add("landing", l["x0"], l["x1"], l["y"] - 0.15, l["y"], l["d0"], l["d1"])
            u = h["units"][s["unit"]]
            mid = sum(u["hall"]) / 2
            add("rail", mid - 0.02, mid + 0.02, l["y"] - 0.6, (s["floor"] + 1) * p["storey"] + 0.9, u["c0"] + u["entry"] + s["going"], l["d0"])
    for q in b.get("services", {}).get("tanks", ()):
        x, y, d = q["at"]
        add("drum", x - q["r"] * 0.9, x + q["r"] * 0.9, q["foot"], y + q["h"], d - q["r"] * 0.9, d + q["r"] * 0.9)
    if "changes" in b:
        from changes import change_blocks
        for q in change_blocks(b):
            add(*q)
    for own in b.get("person", {}).get("things", ()):     # furniture that stops a body
        if own["kind"] == "furniture" and own["what"] not in ("wall_shelf", "broom", "umbrella", "shoes", "stool", "chair"):
            q, y = own["rect"], own["at"][1]
            add("furniture", q[0], q[1], y, y + min(own["high"], 0.5 if own["what"] == "bed" else 9.0), q[2], q[3])
    last = p["storeys"] - (0 if r["kind"] == "flat" and not p["sealed"] else 1)
    for u in h["units"]:
        for fl in range(1, p["storeys"]):
            y = fl * p["storey"]
            for d0, d1, edge in ((-h["balcony"], 0.0, -h["balcony"]), (p["d"], p["d"] + h["behind"], p["d"] + 0.85)):
                if d1 - d0 > 0.1:
                    add("floor", u["x0"] - 0.05, u["x1"] + 0.05, y - 0.13, y, d0, d1)
                    add("rail", u["x0"] - 0.05, u["x1"] + 0.05, y, y + 1.0, edge, edge + 0.05)
                    for x in (u["x0"] - 0.05, u["x1"]):
                        add("rail", x, x + 0.05, y, y + 1.0, d0, d1)
        if u["kind"]:
            h0, h1 = u["hall"]
            e = u["c0"] + u["entry"]
            a = (h0, h0 + STAIR) if u["left"] else (h1 - STAIR, h1)
            add("rail", *a, last * p["storey"], last * p["storey"] + 1.0, e - 0.06, e - 0.02)
            if u["kind"] == "straight":
                x = h0 + STAIR + 0.03 if u["left"] else h1 - STAIR - 0.07
                run = next(s for s in b["stairs"] if s["unit"] == u["i"])["runs"][0]
                for fl in range(1, last + 1):
                    add("rail", x, x + 0.04, fl * p["storey"], fl * p["storey"] + 1.0, run["d0"], run["d1"])
    if r["kind"] == "flat":
        q = r["planes"][0]
        line = lambda d: q["y1"] + r["fall"] * (q["d1"] - d)
        xs = sorted({0.0, p["w"], *[v for c in r["cabins"] for v in (c["x0"], c["x1"])]})
        ds = sorted({0.0, p["d"], *[v for c in r["cabins"] for v in (c["d0"], c["d1"])]})
        for x0, x1 in zip(xs, xs[1:]):
            for d0, d1 in zip(ds, ds[1:]):
                if not any(c["x0"] < (x0 + x1) / 2 < c["x1"] and c["d0"] < (d0 + d1) / 2 < c["d1"] for c in r["cabins"]):
                    add("roof", x0, x1, line(d1) - 0.2, line(d1), d0, d1, r["fall"])
        g = r.get("gable")
        if g:                                            # two leaning sides: the last number is the rise along x
            y = lambda x: g["top"] - g["pitch"] * abs(x - g["mid"])
            for x0, x1, s in ((g["x0"] - g["over"], g["mid"], 1), (g["mid"], g["x1"] + g["over"], -1)):
                add("roof", x0, x1, y(x0) - 0.08, y(x0), -0.25, p["d"] + 0.25)
                out[-1].append(round(g["pitch"] * s, 4))
        for x0, x1, d0, d1 in r["edges"]:
            add("parapet", x0, x1, top, top + 0.98, d0, d1)
        for c in r["cabins"]:
            a, z = c["entry"]
            m = (a + z) / 2
            for x, has in ((c["x0"], c["door_left"]), (c["x1"] - 0.115, not c["door_left"])):
                for d0, d1, y0 in (((c["d0"], m - 0.375, c["y0"]), (m + 0.375, c["d1"], c["y0"]), (m - 0.375, m + 0.375, c["y0"] + 2.0)) if has else ((c["d0"], c["d1"], c["y0"]),)):
                    add("wall", x, x + 0.115, y0, c["y1"], d0, d1)
            for d in (c["d0"], c["d1"] - 0.115):
                add("wall", c["x0"], c["x1"], c["y0"], c["y1"], d, d + 0.115)
            add("roof", c["x0"] - 0.25, c["x1"] + 0.25, c["y1"], c["y1"] + 0.1, c["d0"] - 0.25, c["d1"] + 0.25)
            door = c["x0"] if c["door_left"] else c["x1"] - 0.115
            add("sill step", *((door, door + 0.32) if c["door_left"] else (door - 0.205, door + 0.115)), top - 0.1, line(c["entry"][0]) + 0.01, m - 0.375, m + 0.375)      # keeps the rain out
    else:
        for q in r["planes"]:
            s = 1 if q["d1"] > q["d0"] else -1
            d0, d1 = sorted((q["d0"], q["d1"]))
            # y is the height at the smaller z, which is the larger d
            low = q["y0"] - r["pitch"] * abs(d1 - q["d0"])
            for x0, x1 in _beside(r["hatches"], t, p["w"] - t, d0, d1):
                add("roof", x0, x1, low - 0.06, low, d0, d1, r["pitch"] * s)
            for hh in r["hatches"]:
                if d0 < hh["d"] < d1:
                    for a, z in ((d0, hh["d"] - 0.42), (hh["d"] + 0.42, d1)):
                        y = q["y0"] - r["pitch"] * abs(z - q["d0"])
                        add("roof", hh["x"] - 0.38, hh["x"] + 0.38, y - 0.06, y, a, z, r["pitch"] * s)
    if p["shut"]:                                        # one block instead of all that nobody can reach
        end = b["frame"]["shut"]
        inner = lambda q: q[1] > t - 0.2 and q[2] < p["w"] - t + 0.2 and -q[6] > end - 0.01 and -q[5] < p["d"] + 0.01 and q[4] < top + 0.95 and q[0] not in ("roof", "parapet", "door step", "base")
        out = [q for q in out if not inner(q)]
        add("closed", t, p["w"] - t, 0.0, top - 0.2, end, p["d"])
    return out


def _beside(hatches, x0, x1, d0, d1):
    out, x = [], x0
    for hh in sorted(hatches, key=lambda q: q["x"]):
        if d0 < hh["d"] < d1:
            out.append((x, hh["x"] - 0.38))
            x = hh["x"] + 0.38
    return out + [(x, x1)]


def walk(b):
    """The way of a person from the street up to the highest floor (or out onto a flat roof), as points for a test to walk."""
    if b.get("own"):
        return b["own"].walk(b)
    p, h = b["plot"], b["plan"]
    u = h["units"][0]
    door = next(d for d in h["doors"] if d["b"] == "street" and d["unit"] == 0)
    pts = [(door["mid"], street_at(p, door["mid"]), -1.8), (door["mid"], 0.0, 0.7)]
    if not u["kind"]:
        return [[round(v, 3) for v in (x, y, -d)] for x, y, d in pts]
    inner = next(d for d in h["doors"] if d["a"] == "0.0.front" and d["b"] == "0.0.hall")
    e, h0, h1 = u["c0"] + u["entry"], *u["hall"]
    a, z = (h0 + STAIR / 2, h1 - STAIR / 2) if u["left"] else (h1 - STAIR / 2, h0 + STAIR / 2)
    pts += [(inner["mid"], 0.0, u["d1"] - 0.6), (inner["mid"], 0.0, u["c0"] + 0.45)]
    for s in b["stairs"]:
        if s["unit"]:
            continue
        y, up = s["floor"] * p["storey"], (s["floor"] + 1) * p["storey"]
        if u["kind"] == "turning":
            l = s["landing"]
            d = (l["d0"] + l["d1"]) / 2
            pts += [(a, y, e - 0.45), (a, l["y"], d), (z, l["y"], d), (z, up, e - 0.45)]
        else:
            z = (h0 + STAIR + 0.1 + h1) / 2 if u["left"] else (h0 + h1 - STAIR - 0.1) / 2
            end = s["runs"][0]["d1"] + 0.45
            pts += [(a, y, e - 0.45), (a, up, end), (z, up, end), (z, up, e - 0.45)]
    if b["roof"]["kind"] == "flat" and b["roof"]["cabins"]:
        c = b["roof"]["cabins"][0]
        m, top = sum(c["entry"]) / 2, p["storeys"] * p["storey"]
        x = c["x0"] - 0.9 if c["door_left"] else c["x1"] + 0.9
        pts += [((c["x0"] + 0.6 if c["door_left"] else c["x1"] - 0.6), top, m), (x, top + 0.12, m)]
    return [[round(v, 3) for v in (x, y, -d)] for x, y, d in pts]
