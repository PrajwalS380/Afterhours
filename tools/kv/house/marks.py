"""The marks that passes 1 to 6 already know (contract 1): doors, ways out, holds outside, where it stays dry. Pass 12 adds
clue spots, people and sounds. A list for KvMarks.from_json: at and out are in the house's own room, x right, y up, -z into it."""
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
            for d, s, deep in ((0.0, -1, h["balcony"]), (p["d"], 1, 0.9 if u["back"] else 0.0)):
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
    return out
