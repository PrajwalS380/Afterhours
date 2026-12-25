"""Pass 10, changes (chapter 46): what people added since the house was built, 1 to 6 by years and upkeep. The input may name
them (changes=[{what, of, from}]). Every one has a year and a reason, and is drawn where it does its work."""
from common import Dice, refuse
from layers import NOW
from plan import street_at

WHY = {"tin patch": "the rain came in here", "lantern hook": "the power goes out every night", "aerial": "voices from the other islands", "closed window": "the wind came in with the rain",
       "awning": "customers don't wait in the rain", "outer shelf": "no room left inside", "clothes line": "nothing dries indoors", "flower tins": "something green"}
SINCE = {"aerial": 1938, "awning": 1900}


def possible(b):
    """Which changes this house has a place for."""
    p, h, r = b["plot"], b["plan"], b["roof"]
    got = ["lantern hook"]
    if r["kind"] == "tin":
        got.append("tin patch")
    if _spare_window(b):
        got.append("closed window")
    got.append("aerial")
    if any(o["kind"] == "shutter" for o in b["openings"]):
        got.append("awning" if not h["balcony"] else "outer shelf")
    if h["balcony"]:
        got += ["clothes line", "flower tins"]
    return got


def _spare_window(b):
    """A back window of a room that has another one, so that air and light still come in."""
    back = [o for o in b["openings"] if o["wall"].startswith("back/") and o["kind"] == "window"]
    rooms = {}
    for o in back:
        m = (o["u0"] + o["u1"]) / 2
        r = next((r for r in b["plan"]["rooms"] if r["floor"] == o["floor"] and r["x0"] <= m <= r["x1"] and abs(r["d1"] - b["plot"]["d"]) < 0.4), None)
        if r:
            rooms.setdefault(r["id"], []).append(o)
    return next(((k, max(v, key=lambda o: o["u0"])) for k, v in sorted(rooms.items()) if len(v) > 1), None)


def changes(inp, b):
    dice = Dice(inp["number"] + 1300)
    may = possible(b)
    if inp.get("changes"):
        list_ = [dict(q) for q in inp["changes"]]
    else:
        n = max(1, min(6, len(may), int((NOW - inp["built"]) / 45 + (5 - inp["upkeep"]) * 0.7 + dice.roll() * 1.5)))
        left = list(may)
        list_ = [dict(what=left.pop(int(dice.roll() * len(left)))) for _ in range(n)]
    p, r = b["plot"], b["roof"]
    W, top = p["w"], p["storeys"] * p["storey"]
    for q in list_:
        refuse(q["what"] in may, "no place for this change: %s", q["what"])
        q.setdefault("year", int(max(inp["built"] + 8, SINCE.get(q["what"], 0)) + dice.roll() * 0.8 * (NOW - max(inp["built"] + 8, SINCE.get(q["what"], 0)))))
        q["why"] = WHY[q["what"]]
        w = q["what"]
        if w == "tin patch":
            k = r["planes"][int(dice.roll() * len(r["planes"]))]
            s = 1 if k["d1"] > k["d0"] else -1
            long_ = abs(k["d1"] - k["d0"])
            a = dice.between(0.3, max(0.35, long_ - 1.6))
            wide = dice.between(0.8, 1.15)
            for _ in range(20):                           # not over the hatch
                x = dice.between(0.4, W - 0.4 - wide)
                if not any(x - 0.45 < hh["x"] < x + wide + 0.45 and min(k["d0"] + s * a, k["d0"] + s * (a + 1.3)) - 0.5 < hh["d"] < max(k["d0"] + s * a, k["d0"] + s * (a + 1.3)) + 0.5 for hh in r["hatches"]):
                    break
            line = lambda d: k["y0"] - r["pitch"] * abs(d - k["d0"])
            q.update(us=(x, x + wide), hi=(k["d0"] + s * a, line(k["d0"] + s * a)), lo=(k["d0"] + s * (a + 1.3), line(k["d0"] + s * (a + 1.3))), out=s)
        elif w == "lantern hook":
            bal = b["plan"]["balcony"] if p["storeys"] > 1 else 0
            shop = next((o for o in b["openings"] if o["wall"].startswith("front/0") and o["kind"] in ("shutter", "door")), None)
            x = min(W - 0.25, shop["u1"] + 0.35) if shop else W * 0.8
            q["at"] = (x, p["storey"] - 0.2, -bal * 0.55) if bal else (x, 2.6 if inp.get("narrow") else 2.25, -0.3)
            q["bal"] = bool(bal)
        elif w == "aerial":
            x = W - 0.12 if q.get("of") else dice.between(0.3, W - 0.3)
            if r["kind"] == "tin":
                k = r["planes"][-1]
                d = p["d"] * 0.7
                y = k["y0"] - r["pitch"] * abs(d - k["d0"]) + (0.25 if q.get("of") else 0.0)
            else:
                d, y = p["d"] - 0.06, top + 1.05
                if any(c["x0"] - 0.3 < x < c["x1"] + 0.3 and c["d1"] > d - 0.3 for c in r["cabins"]):
                    x = 0.12
            q.update(at=(x, y, d), high=1.9 + dice.roll())
        elif w == "closed window":
            room, o = _spare_window(b)
            q.update(room=room, wall=o["wall"], u=(o["u0"], o["u1"]), y=(o["y0"], o["y1"]))
        elif w == "awning":
            o = next(o for o in b["openings"] if o["kind"] == "shutter")
            q.update(u=(o["u0"] - 0.25, o["u1"] + 0.25), y=o["y1"] + 0.3, deep=1.1)
        elif w == "outer shelf":
            o = next(o for o in b["openings"] if o["kind"] == "shutter")
            room = max((o["u0"], (0.05, o["u0"] - 0.08)), (W - o["u1"], (o["u1"] + 0.08, W - 0.05)))
            u0, u1 = room[1]
            m = b["services"]["meters"]
            q.update(u=(u0, u1), y=0.95, meter=any(u0 - 0.15 < k["at"][0] < u1 + 0.15 for k in m))
        elif w in ("clothes line", "flower tins"):
            u = b["plan"]["units"][int(dice.roll() * len(b["plan"]["units"]))]
            fl = 1 + int(dice.roll() * (p["storeys"] - 1))
            q.update(u=(u["x0"], u["x1"]), y=fl * p["storey"], d=-b["plan"]["balcony"])
    return list_


def check_changes(inp, b, list_):
    refuse(1 <= len(list_) <= 6, "%d changes. A house has 1 to 6", len(list_))
    refuse(len({q["what"] for q in list_}) == len(list_), "the same change twice")
    for q in list_:
        refuse(inp["built"] < q["year"] <= NOW, "%s of %d on a house of %d", q["what"], q["year"], inp["built"])
        if q["what"] == "closed window":
            room = next(r for r in b["plan"]["rooms"] if r["id"] == q["room"])
            left = [o for o in b["openings"] if o["wall"] == q["wall"] and o["kind"] in ("window", "vent") and o["u0"] != q["u"][0] and room["x0"] < (o["u0"] + o["u1"]) / 2 < room["x1"]]
            refuse(left, "%s would have no window left", room["use"])
        if q["what"] == "awning":
            refuse(q["y"] - street_at(b["plot"], q["u"][0]) > 2.05, "heads hit the awning")


def draw_changes(m, b):
    """Shapes from draw.py: they are part of the house."""
    import things
    from draw import tin_plane
    from fittings import tube
    p = b["plot"]
    rod = lambda pts, r, s=0.0: tube(m, "painted_steel", pts, r, 5, s)
    dice = Dice(b["input"]["number"] + 1400)
    out = []                                              # small coloured shapes: lantern, washing, flowers
    def small(what, at, turn_, **o):
        out.append(dict(shape=things.shape(what, o, dice), at=(at[0], at[1], -at[2]), turn=turn_))
    for what, x, y, off, o in b["input"].get("hand", ()):  # what somebody put on this one house and no other: place along the wall, height, metres before it
        out.append(dict(shape=things.shape(what, {k: tuple(v) if isinstance(v, list) else v for k, v in o.items() if k not in ("turn",)}, dice), at=(x, y, off), turn=o.get("turn", 0.0)))
    for q in b["changes"]:
        w = q["what"]
        if w == "tin patch":
            tin_plane(m, q["us"], q["hi"], q["lo"], True, q["out"], lift=0.012, mat="rusted_tin", rise=0.02)
            for u in q["us"]:                             # stones hold it as well as nails do
                d, y = q["lo"][0] * 0.8 + q["hi"][0] * 0.2, q["lo"][1] * 0.8 + q["hi"][1] * 0.2
                m.box("brick", u + (0.1 if u == q["us"][0] else -0.32), u + (0.32 if u == q["us"][0] else -0.1), y + 0.02, y + 0.1, d - 0.055, d + 0.055, shelter=0.0)
        elif w == "lantern hook":
            x, y, d = q["at"]
            if q["bal"]:
                rod([(x, y + 0.06, d), (x, y - 0.1, d), (x + 0.03, y - 0.14, d), (x + 0.05, y - 0.1, d)], 0.006)
                small("lantern", (x + 0.03, y - 0.13 - 0.31, d - 0.08), 0.0)
            else:
                rod([(x, y, 0.0), (x, y, d), (x, y - 0.05, d), (x, y - 0.05, d + 0.05)], 0.007)
                rod([(x, y - 0.25, 0.0), (x, y, d * 0.8)], 0.005)
                small("lantern", (x, y - 0.05 - 0.31, d + 0.03 - 0.08), 0.0)
        elif w == "aerial":
            x, y, d = q["at"]
            top = y + q["high"]
            rod([(x, y - 0.35, d), (x, top, d)], 0.016)
            rod([(x - 0.5, top - 0.1, d), (x + 0.5, top - 0.1, d)], 0.009)
            for k in range(6):
                l = 0.36 - 0.045 * k
                rod([(x - 0.45 + 0.17 * k, top - 0.1, d - l), (x - 0.45 + 0.17 * k, top - 0.1, d + l)], 0.005)
            for a in (-1, 1):
                m.wire((x, top - 0.45, d), (max(0.1, min(p["w"] - 0.1, x + 0.9 * a)), y - 0.1, d + 0.35 * a), 0.0025)
            m.wire((x + 0.02, top - 0.15, d), (x + 0.02, y - 0.1, d), 0.004)
            if q.get("of"):                               # it stands here, but the wire goes to the neighbour
                m.wire((x + 0.02, y - 0.1, d), (p["w"] + 0.6, y - 1.6, d + 0.2), 0.004)
        elif w == "closed window":
            (u0, u1), (y0, y1) = q["u"], q["y"]
            wall = next(s for s in b["frame"]["solids"] if s["id"] == q["wall"])
            m.box("brick", u0 + 0.05, u1 - 0.05, y0 + 0.05, y1 - 0.05, wall["d0"] + 0.03, wall["d0"] + 0.13)
            n = 5                                         # and boards over it, one of them loose
            for k in range(n):
                y = y0 + 0.06 + (y1 - y0 - 0.12) * k / n
                m.box("boards", u0 - 0.06, u1 + 0.05, y, y + (y1 - y0) / n - 0.035, wall["d0"] - 0.022, wall["d0"] - 0.002, grain="x")
        elif w == "awning":
            y, d = q["y"], -q["deep"]
            tin_plane(m, q["u"], (0.02, y), (d, y - 0.33), True, -1, mat="rusted_tin" if b["input"]["upkeep"] < 4 else "tin")
            for u in (q["u"][0] + 0.06, q["u"][1] - 0.06):
                m.bar("beam_adze", (u, y - 0.03, 0.0), (u, y - 0.34, d + 0.05), 0.04, 0.05, 0.5)
                m.bar("beam_adze", (u, y - 0.75, 0.0), (u, y - 0.33, d * 0.75), 0.035, 0.04, 0.5)
        elif w == "outer shelf":
            u0, u1 = q["u"]
            for y in ((0.32,) if q["meter"] else (0.35, q["y"])):
                m.box("boards", u0, u1, y - 0.028, y, -0.26, -0.005, grain="x", shelter=0.4)
                for u in (u0 + 0.08, u1 - 0.08):
                    m.bar("beam_adze", (u, y - 0.2, -0.01), (u, y - 0.03, -0.2), 0.03, 0.03, 0.6)
                x = u0 + 0.16
                while x < u1 - 0.14:
                    small(("basket", "jar", "small_box", "bucket")[int(dice.roll() * 4)] if y > 0.4 else ("jar", "small_box")[int(dice.roll() * 2)], (x, y, -0.03), 3.1416)
                    x += 0.24 + 0.16 * dice.roll()
        elif w == "clothes line":
            y, d = q["y"] + 1.75, q["d"] + 0.1
            m.wire((q["u"][0] + 0.02, y, d), (q["u"][1] - 0.02, y, d), 0.004)
            from person import CLOTHS
            x = q["u"][0] + 0.6
            while x < q["u"][1] - 0.6:
                what = ("towel", "sari", "coat")[int(dice.roll() * 3)]
                small(what, (x, y, d - 0.05), 0.0, colour=CLOTHS[int(dice.roll() * 12)], pattern=int(dice.roll() * 4))
                x += 0.7 + 0.5 * dice.roll()
        elif w == "flower tins":
            y, d = q["y"] + 0.0, q["d"] + 0.24
            for k in range(3 + int(dice.roll() * 3)):
                x = q["u"][0] + 0.25 + 0.34 * k
                if x < q["u"][1] - 0.2:
                    small("plant", (x, y, d), 0.0, colour=things.PAINT_TINS[int(dice.roll() * 4)])
    return out


def change_blocks(b):
    """What of it bodies touch: name, x, y, d from and to."""
    out = []
    for q in b["changes"]:
        if q["what"] == "closed window":
            wall = next(s for s in b["frame"]["solids"] if s["id"] == q["wall"])
            out.append(("wall", *q["u"], *q["y"], wall["d0"] - 0.02, wall["d1"]))
        elif q["what"] == "awning":
            out.append(("roof", *q["u"], q["y"] - 0.2, q["y"] - 0.12, -q["deep"], 0.0))
    return out
