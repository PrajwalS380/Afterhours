"""Pass 12, the marks (contract 1): doors, ways out, holds, dry places, and since K-09 where a clue can lie, where a person sits,
sleeps, hides, and what they do tonight. A body of 1.45 m must reach every spot. A list for KvMarks.from_json: at and out are in the house's own room, x right, y up, -z into it."""
from common import refuse
from plan import street_at


def marks(b):
    p, h, r = b["plot"], b["plan"], b["roof"]
    who, out, count = b["input"]["id"], [], {}
    walls = {s["id"]: s for s in b["frame"]["solids"] if s["kind"] == "wall"}

    def add(kind, at, way, **data):
        count[kind] = count.get(kind, 0) + 1
        out.append(dict(at=[round(at[0], 3), round(at[1], 3), round(-at[2], 3)], out=[round(way[0], 3), round(way[1], 3), round(-way[2], 3)],
                        mark=dict(kind=kind, id="%s/%s/%d" % (who, kind, count[kind]), **data)))

    place = lambda w, u, y, t: (u, y, t) if w["axis"] == "x" else (t, y, u)
    for o in b["openings"]:
        w = walls[o["wall"]]
        s = w["out"] or -1
        face = w["at"] + s * w["thick"] / 2
        way = place(w, 0, 0, s)
        mid = (o["u0"] + o["u1"]) / 2
        if o["kind"] in ("door", "shutter"):
            add("door", place(w, mid, o["y0"], face), way, width=round(o["u1"] - o["u0"], 2), height=round(o["y1"] - o["y0"], 2), hinge="slide" if o["kind"] == "shutter" else "left",
                opens="both" if o["kind"] == "shutter" else "in", lock=1 if w["out"] else 0, to="%s/%s" % (who, o["b"].replace(".", "_")), surface="wood")
            if w["out"]:
                add("way", place(w, mid, o["y0"], face), way, what="foot", width=round(o["u1"] - o["u0"], 2), safe=o["b"] in ("street", "back", "yard"), to="%s/%s" % (who, o["b"]))
        elif w["out"] and o["kind"] == "window":
            old = not p["concrete"]
            add("hold", place(w, mid, o["y0"], face + s * 0.07), way, length=round(o["u1"] - o["u0"] + 0.16, 2), depth=0.07, grip_dry=0.8 if old else 0.7, grip_wet=0.5, strength=200.0, use="edge")
    for u in h["units"]:
        x = (u["x0"] + u["x1"]) / 2
        for fl in range(1, p["storeys"]):
            y = fl * p["storey"]
            for d, s, deep in ((0.0, -1, h["balcony"]), (p["d"], 1, h["behind"])):
                if deep:
                    add("hold", (x, y + 1.0, d + s * (deep - 0.05)), (0, 0, s), length=round(u["x1"] - u["x0"], 2), depth=0.06, grip_dry=0.8, grip_wet=0.5, strength=150.0, use="rail")
        if h["balcony"] and p["storeys"] > 1:            # rain stays off the street under a balcony
            add("dry", (x, street_at(p, x), -h["balcony"] / 2), (0, 0, -1), width=round(min(12.0, u["x1"] - u["x0"]), 2), depth=max(0.8, round(h["balcony"], 2)), open_side=0.0,
                fire=False, smoke_out=True, people=min(12, max(1, int(u["x1"] - u["x0"]))))
    for d in h["doors"]:
        if d["b"] == "roof":
            u = h["units"][d["unit"]]
            at = next(((c["x"], r["y"], c["d"]) for c in r.get("hatches", []) if c["unit"] == u["i"]), None)
            if not at:
                c = next(c for c in r["cabins"] if c["unit"] == u["i"])
                at = (c["x0"] if c["door_left"] else c["x1"], c["y0"], sum(c["entry"]) / 2)
            add("way", at, (-1, 0, 0) if u["left"] is False else (1, 0, 0), what="roof", width=round(d["w"], 2), safe=False, to="%s/roof" % who)
    for d in h["doors"]:
        if d["b"] == "street" and -street_at(p, d["mid"]) >= 0.4:
            add("seat", (d["mid"], 0.0, -0.15), (0, 0, -1), height=round(min(1.1, -street_at(p, d["mid"]) * 0.6), 2), what="seat")
    s = b.get("services", {})
    for q in s.get("meters", ()):
        add("power", (q["at"][0], q["at"][1], -0.13), (0, 0, -1), meter=q["id"], lamps=[l["id"] for l in s["lamps"] if l["meter"] == q["id"]], can_cut=True)
    for q in s.get("taps", ()):
        add("water", q["at"], (0, 0, -1), what="tap", litres=0.0)
    for q in s.get("tanks", ()):
        x, y, d = q["at"]
        add("water", (x, y + q["h"], d - q["r"]), (0, 0, -1), what="tank", litres=float(q["litres"]))
    for q in s.get("pipes", ()):
        if q["what"] == "drain":
            add("water", q["points"][-1], (0, 0, 1), what="drain", litres=0.0)
    if "person" in b:
        _life(b, add)
        for q in spots(b):
            add("spot", q["at"], q["way"], what=q["what"], width=q["size"][0], height=q["size"][1], depth=q["size"][2], opens_with=q["with"], known_by=q["by"], seconds=q["s"])
    return out


def _front(t, out=0.0, up=0.0, side=0.0):
    """A point before a thing: x, y, d, and the way it looks."""
    from person import turn
    q, w = turn((side, up, out), t["turn"]), turn((0, 0, 1), t["turn"])
    return (t["at"][0] + q[0], t["at"][1] + q[1], -(t["at"][2] + q[2])), (w[0], w[1], -w[2])


def _life(b, add):
    """Where somebody sits, lies, hides, and what the people of this house do in the forty minutes of a night."""
    from person import WORK
    life = b["person"]
    list_ = life["things"]
    for t in list_:
        deep = t["shape"].size()[1][2]
        if t["what"] in ("stool", "chair"):
            at, way = _front(t, 0.18 if t["what"] == "stool" else 0.25, 0.45)
            add("seat", at, way, height=0.45, what="seat")
        elif t["what"] in ("bed", "sick_bed"):
            at, way = _front(t, deep / 2, 0.5)
            add("seat", at, way, height=0.5, what="bed")
            if t["what"] == "sick_bed" or b["input"]["income"] < 5:
                at, way = _front(t, deep / 2)
                add("hide", at, way, width=1.8, depth=round(deep, 2), height=0.4, people=1, stance="lie")
        elif t["what"] == "counter":
            w = t["shape"].size()[1][0] * 2
            at, way = _front(t, -0.35)
            add("hide", at, way, width=round(w, 2), depth=0.5, height=0.86, people=2 if w > 1.2 else 1, stance="crouch")
        elif t["what"] == "screen":
            at, way = _front(t, 0.15)
            add("hide", at, way, width=1.4, depth=0.4, height=1.7, people=1, stance="stand")
    for p in life["people"]:
        day = p.get("day") or WORK[p["work"]]["day"]
        for a, z, what in day:
            asleep = "sleep" in what
            mine = [t for t in list_ if t["of"] == p["id"]]
            t = next((t for t in mine if t["what"] in ("bed", "mat", "sick_bed", "chair")), None) if asleep else next((t for t in mine if t["why"] == "work" and t["kind"] == "furniture" and t["what"] in ("machine", "bench", "table", "stool", "counter", "crate")), None)
            t = t or next((t for t in mine if t["kind"] == "furniture"), None) or list_[0]
            at, way = _front(t, 0.4 if asleep else t["shape"].size()[1][2] + 0.25)
            add("life", at, (-way[0], 0, -way[2]), work=what, who=p["id"], from_minute=a, to_minute=z)


ENTER, FRONT = 6, 2                               # so many spots in a house you enter, and in one that is only a front


def spots(b):
    """Where something can be hidden, first where this person would: each is a real thing in this house, and can be reached."""
    from person import WORK, reached
    life, p = b["person"], b["plot"]
    first = life["people"][0]
    list_, got = life["things"], []
    all_ = [q["id"] for q in life["people"]]

    def spot(what, at, way, size, open_, by, s, where, room=None):
        if room is not None:
            if not reached(b, life, at[0], at[1], at[2], life["rooms"][room]):
                return
        got.append(dict(what=what, at=at, way=way, size=size, by=by, s=s, where=where, room=room, **{"with": open_}))

    _asked(b, spot, got)
    if b["input"].get("enter", True):
        for s in b["stairs"][:1]:                 # under step 4
            t = s["steps"][3]
            u = 1 if t["dir"] > 0 else -1
            got.append(dict(what="under_floor", at=((t["x0"] + t["x1"]) / 2, t["y"] - s["rise"] / 2, t["d0"] if u > 0 else t["d1"]), way=(0, 0, -u), size=(0.5, 0.11, 0.22), by=[first["id"]], s=4.0, where="under step 4", room=None, step=3, **{"with": "hand"}))
        for t in list_:
            if t["what"] == WORK[first["work"]]["spot"][0] and t["kind"] == "furniture":
                what = WORK[first["work"]]["spot"][1]
                at, way = _front(t, t["shape"].size()[1][2] * 0.85, 0.05 if t["what"] == "machine" else min(0.4, t["high"] * 0.5), 0.36 if t["what"] == "machine" else 0.0)
                spot(what, at, way, (0.05, 0.05, 0.16), "tool" if what == "in_machine" else "hand", [first["id"]], 6.0, "inside the " + t["what"], t["room"])
                break
        behind = 0
        for t in list_:
            if t["what"] in ("mirror", "photo", "calendar", "wall_clock", "eye_chart") and behind < 3:
                at, way = _front(t, 0.03, 0.0)
                n = len(got)
                spot("in_clock" if t["what"] == "wall_clock" else "behind_picture", at, way, (0.16, 0.2, 0.02), "hand", [t["of"]], 2.0, "behind the " + t["what"], t["room"])
                behind += len(got) - n
        t = next((t for t in list_ if t["what"] == "coat"), None)
        if t:
            at, way = _front(t, 0.09, -0.92)
            spot("in_lining", at, way, (0.3, 0.03, 0.01), "tool", [t["of"]], 5.0, "the hem of a coat", t["room"])
        t = next((t for t in list_ if t["why"] == "secret"), None)
        if t:
            at, way = _front(t, 0.08, 0.02)
            spot("furniture", at, way, (0.18, 0.05, 0.12), "hand", [first["id"]], 2.5, t.get("name", "a tin box"), t["room"])
        for q in b["changes"]:
            if q["what"] == "closed window":
                r = life["rooms"][q["room"]].r
                spot("loose_brick", (sum(q["u"]) / 2, q["y"][0] + 0.25, r["d1"] - 0.02), (0, 0, -1), (0.22, 0.09, 0.1), "tool", [first["id"]], 8.0, "behind the closed window", q["room"])
        more = [("trunk", "furniture", 0.2, (0.6, 0.2, 0.3)), ("round_tin", "in_food", 0.06, (0.09, 0.1, 0.09)), ("sack", "in_food", 0.4, (0.3, 0.3, 0.3)), ("book", "in_book", 0.01, (0.12, 0.02, 0.18)), ("crate", "furniture", 0.15, (0.5, 0.25, 0.3)),
                ("drum", "in_water", 0.6, (0.4, 0.3, 0.4)), ("mat", "in_lining", 0.1, (0.6, 0.1, 0.1)), ("jar", "in_food", 0.08, (0.08, 0.1, 0.08)), ("shelf", "furniture", 0.5, (0.4, 0.1, 0.05)), ("stool", "furniture", 0.4, (0.2, 0.05, 0.2)), ("table", "furniture", 0.6, (0.4, 0.08, 0.1))]
        for what, kind, up, size in more:
            t = next((t for t in list_ if t["what"] == what), None)
            if t and len(got) < 9:
                at, way = _front(t, min(0.3, t["shape"].size()[1][2] * 0.6), up)
                spot(kind, at, way, size, "hand", [t["of"]], 2.5, "in the " + what, t["room"])
    # outside, for every house
    q = next((q for q in b["layers"]["broken"] if q["face"] == "front" and q["deep"] > 0.9 and q["y"] < 1.2), None)
    if q:
        at = (min(p["w"] - 0.2, max(0.2, q["u"])), max(0.12, min(q["y"], 1.2)), -0.01)
        got.append(dict(what="loose_brick", at=at, way=(0, 0, -1), size=(0.22, 0.09, 0.1), by=[first["id"]], s=5.0, where="a loose brick at the corner", room="street", **{"with": "hand"}))
    d = next((d for d in b["plan"]["doors"] if d["b"] == "street"), None)
    if d and -street_at(p, d["mid"]) > 0.15:
        got.append(dict(what="under_floor", at=(d["mid"] + d["w"] / 2 - 0.1, street_at(p, d["mid"]) + 0.08, -0.3), way=(1, 0, 0), size=(0.2, 0.08, 0.3), by=all_, s=3.0, where="under the door step", room="street", **{"with": "hand"}))
    for q in b["services"]["meters"][:1]:
        if q["at"][1] - street_at(p, q["at"][0]) <= 1.77:
            got.append(dict(what="furniture", at=(q["at"][0], q["at"][1] - 0.19, -0.06), way=(0, 0, -1), size=(0.12, 0.03, 0.06), by=all_, s=2.0, where="on top of the meter's pipe", room="street", **{"with": "hand"}))
    return got


def _asked(b, spot, got):
    """The places that a story has already named come first and in its order, so spot 1 of this house is always the same one.
    [kind, thing, which of them (-1 the last), room's use, height on it, out of it, size, opens with], or for a place without a thing
    [kind, "", 0, "roof", height, [x, d], size, opens with]."""
    life = b["person"]
    for what, thing, k, use, up, out, size, open_ in b["input"].get("asked", ()):
        n = len(got)
        if not thing:
            got.append(dict(what=what, at=(out[0], b["plot"]["storeys"] * b["plot"]["storey"] + up, out[1]), way=(0, 1, 0), size=tuple(size), by=[life["people"][0]["id"]], s=4.0, where="up on the roof", room=None, **{"with": open_}))
        else:
            all_ = [t for t in life["things"] if t["what"] == thing and life["rooms"][t["room"]].r["use"] == use]
            for t in [all_[k]] if -len(all_) <= k < len(all_) else []:
                at, way = _front(t, out, up)
                spot(what, at, way, tuple(size), open_, [t["of"]], 4.0, "asked for: %s %d in the %s" % (thing, k, use), t["room"])
        refuse(len(got) == n + 1, "the story hides something in %s %d of the %s, and nobody finds it there", thing or "a place", k, use)


def check_marks(b, list_):
    """Six spots, two ways out and one person's day in a house you enter. A front: two spots, a person, a way past or over it."""
    from person import reached
    n = lambda kind, **more: sum(m["mark"]["kind"] == kind and all(m["mark"].get(k) == v for k, v in more.items()) for m in list_)
    enter = b["input"].get("enter", True)
    refuse(n("spot") >= (ENTER if enter else FRONT), "%d places to hide something. It takes %d", n("spot"), ENTER if enter else FRONT)
    refuse(n("life") >= 1, "a house without a person")
    refuse(n("way") + n("hold") >= (2 if enter else 1) and (n("way") >= 2 or not enter), "%d ways out", n("way"))
    for m in list_:
        q = m["mark"]
        if q["kind"] == "life":
            refuse(q["who"] in {p["id"] for p in b["person"]["people"]}, "%s doesn't live here", q["who"])
            refuse(0 <= q["from_minute"] < q["to_minute"] <= 40, "%s from minute %d to %d", q["work"], q["from_minute"], q["to_minute"])
    for q in b.get("spots") or spots(b):
        x, y, d = q["at"]
        if q["room"] == "street":
            h = y - street_at(b["plot"], x)
            refuse(-0.05 <= h <= 1.77, "%s: %.2f m above the street, out of reach for 1.45 m", q["where"], h)
        elif q["room"]:
            refuse(reached(b, b["person"], x, y, d, b["person"]["rooms"][q["room"]]), "%s: out of reach for 1.45 m", q["where"])

