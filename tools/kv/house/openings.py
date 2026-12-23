"""Pass 5, doors and windows. Each one gets a lintel that lies in the wall on both sides."""
from common import refuse
from plan import BRICK

BEAR = 0.15


def openings(inp, p, h, f):
    out = []
    stone = not p["concrete"]
    walls = {s["id"]: s for s in f["solids"] if s["kind"] == "wall"}

    def add(id_, wall, mid, w, y0, tall, kind, **more):
        high = max(0.15, round((w + 2 * BEAR) / 15 + 0.005, 2))
        out.append(dict(id=id_, wall=wall, u0=mid - w / 2, u1=mid + w / 2, y0=y0, y1=y0 + tall, kind=kind,
                        lintel=dict(bear=BEAR, high=high, mat="timber" if stone and w < 1.6 else "concrete"), floor=walls[wall]["floor"], **more))

    for d in h["doors"]:
        w = next(s for s in walls.values() if s["floor"] == d["floor"] and s["axis"] == d["axis"] and abs(s["at"] - d["at"]) < 0.01
                 and (s["x0"] <= d["mid"] <= s["x1"] if d["axis"] == "x" else s["d0"] <= d["mid"] <= s["d1"]))
        add(d["id"], w["id"], d["mid"], d["w"], d["floor"] * p["storey"], d["h"], "shutter" if d.get("way") == "shutter" else "door", given=bool(inp.get("given")), a=d["a"], b=d["b"], way=d.get("way"))
    if "windows" in h:                                   # a plan by hand names each window
        for k, (room, wall, mid, w, sill, high) in enumerate(h["windows"]):
            add("%s.w%s%d" % (room, wall[0], k), wall, mid, w, walls[wall]["floor"] * p["storey"] + sill, high, "stall" if w > 1.5 else "window", sill=sill, given=True)
            if h.get("way_out") and out[-1]["id"].startswith(h["way_out"]):
                out[-1]["free"] = True                   # somebody climbs out here: no iron bars
        return out
    for r in h["rooms"]:
        y = r["floor"] * p["storey"]
        u = h["units"][r["unit"]]
        if r["place"] == "hall":
            if not u["back"] and u["kind"] == "turning":       # a small light on the turn
                add(r["id"] + ".light", "back/%d" % r["floor"], (r["x0"] + r["x1"]) / 2, 0.6, y + p["storey"] / 2 + 0.55, 0.55, "vent", sill=0.55)
            continue
        for face, at in (("front", r["d0"] < p["t"] + 0.01), ("back", r["d1"] > p["d"] - p["t"] - 0.01)):
            if at:
                _row(p, h, out, add, r, "%s/%d" % (face, r["floor"]), r["x0"], r["x1"], y, inp)
        for side, x in (("left", r["x0"] < p["t"] + 0.01), ("right", r["x1"] > p["w"] - p["t"] - 0.01)):
            over = p["party"][side]["height"] - p["up"]        # the neighbour's height, seen from our floor
            if x and y + 0.6 > over and p["party"][side].get("shared") is not True:
                mid = (r["d0"] + r["d1"]) / 2
                if r["d1"] - r["d0"] > 1.6:
                    add("%s.%s" % (r["id"], side), "%s/%d" % (side, r["floor"]), mid, 0.9, y + 0.9, 1.2, "window", sill=0.9)
    if p["shut"]:                                        # windows of the closed part are closed
        for o in out:
            w = walls[o["wall"]]
            o["shut"] = o["wall"].startswith("back/") or w["axis"] == "d" and o["u0"] > h["units"][0]["d1"]
    return out


def _row(p, h, out, add, r, wall, x0, x1, y, inp):
    """Windows of one room in one outer wall, with doors left alone and at least 45 cm of wall between."""
    if inp.get("given") and wall.startswith("front/"):   # the lane's plan says where its windows are. A wide one is a stall with folding shutters
        for n, (_, a, w, sill, high) in enumerate(o for o in inp["given"] if o[0] == r["floor"] and o[3] and x0 <= o[1] + o[2] / 2 <= x1):
            add("%s.wf%d" % (r["id"], n + 1), wall, a + w / 2, w, y + sill, high, "stall" if w > 1.5 else "window", sill=sill, given=True)
        return
    doors = [o for o in out if o["wall"] == wall and o["kind"] in ("door", "shutter") and o["u1"] > x0 and o["u0"] < x1]
    if r["place"] == "wet":
        sizes = (0.6, 1.5, 0.6, "vent")
    else:
        sizes = (float(inp.get("window_wide", 1.0)), 0.9, 1.2, "window")
    free, a = [], x0 + 0.3
    for o in sorted(doors, key=lambda o: o["u0"]):
        free.append((a, o["u0"] - 0.45))
        a = o["u1"] + 0.45
    free.append((a, x1 - 0.3))
    k = 0
    for lo, hi in free:
        n = int((hi - lo + 0.75) / (sizes[0] + 0.75))
        if r["place"] == "wet":
            n = min(n, 1)
        for j in range(n):
            k += 1
            add("%s.w%s%d" % (r["id"], wall[0], k), wall, lo + (hi - lo) * (j + 0.5) / n, sizes[0], y + sizes[1], sizes[2], sizes[3], sill=sizes[1])


def check_openings(p, h, f, list_):
    walls = {s["id"]: s for s in f["solids"] if s["kind"] == "wall"}
    meet = {}                                            # on each floor: posts first, then walls
    for s in sorted((s for s in f["solids"] if s["kind"] in ("post", "wall")), key=lambda s: s["kind"] != "post"):
        meet.setdefault(s["floor"], []).append(s)
    same = {}
    for o in list_:
        same.setdefault(o["wall"], []).append(o)
    for o in list_:
        w = walls[o["wall"]]
        wide, tall = o["u1"] - o["u0"], o["y1"] - o["y0"]
        a0, a1 = (w["x0"], w["x1"]) if w["axis"] == "x" else (w["d0"], w["d1"])
        refuse(a0 - 1e-6 <= o["u0"] and o["u1"] <= a1 + 1e-6 and o["y1"] <= w["y1"] - 0.05, "%s doesn't fit in its wall", o["id"])
        if o["kind"] == "door":
            refuse(0.75 - 1e-6 <= wide <= 1.0 + 1e-6 and 2.0 - 1e-6 <= tall <= 2.1 + 1e-6, "%s is %.2f × %.2f m. A door is 0.75–1.0 × 2.0–2.1", o["id"], wide, tall)
        if o["kind"] == "window" and not o.get("given"):
            refuse(abs(o["sill"] - 0.9) < 0.011, "the sill of %s is at %.2f m. It belongs at 0.9", o["id"], o["sill"])
        l = o["lintel"]
        refuse(l["bear"] >= 0.15 - 1e-6, "the lintel of %s lies %.0f mm in the wall. It needs 150 on both sides", o["id"], l["bear"] * 1000)
        ends = (o["u0"] - l["bear"], o["u1"] + l["bear"])
        long_ = (a0 - 0.2, a1 + 0.2) if w["axis"] == "d" or w["role"] != "outer" else (a0, a1)      # inner walls are toothed into the next one
        refuse(long_[0] <= ends[0] and ends[1] <= long_[1], "the lintel of %s has no wall to lie on", o["id"])
        for s in meet[o["floor"]]:                                                                  # posts, and walls that meet this one
            if s is w:
                continue
            c0, c1 = (s["x0"], s["x1"]) if w["axis"] == "x" else (s["d0"], s["d1"])
            t0, t1 = (s["d0"], s["d1"]) if w["axis"] == "x" else (s["x0"], s["x1"])
            touches = t0 <= w["at"] + w["thick"] / 2 + 0.01 and t1 >= w["at"] - w["thick"] / 2 - 0.01
            if touches and c0 < o["u1"] - 0.001 and c1 > o["u0"] + 0.001:
                refuse(False, "%s cuts %s %s", o["id"], "the post" if s["kind"] == "post" else "the wall", s["id"])
        for q in same[o["wall"]]:
            if q is not o and q["u0"] < o["u1"] + BRICK - 0.01 and q["u1"] > o["u0"] - BRICK + 0.01 and q["y0"] < o["y1"] and q["y1"] > o["y0"]:
                refuse(False, "between %s and %s there's less than one brick of wall", o["id"], q["id"])
