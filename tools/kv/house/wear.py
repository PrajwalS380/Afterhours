"""Pass 11, wear (chapter 46): what rain, hands, smoke and years left. Each trace has a cause that is really there, and lies where
that cause can come: damp from the ground to 90 cm, rust below iron, hands at 0.9 to 1.2 m beside doors, soot above a flame.
The phone lays them over the wall and draws their ragged edges (kv_wear.gdshader)."""
from math import exp

import things
from common import Dice, refuse
from draw import pieces
from plan import street_at

# how light is taken away: red, green, blue
TINT = {"damp": (112, 100, 80), "algae": (92, 122, 78), "rust": (190, 112, 58), "hands": (128, 106, 80), "soot": (66, 62, 60), "drip": (140, 138, 132)}
FORM = {"damp": 0, "algae": 0, "rust": 1, "hands": 2, "soot": 3, "drip": 1}
OUT = {"front": (0, 0, -1), "back": (0, 0, 1)}


def worn(inp, b):
    """How deep every tread is worn, in metres, and on which side people put their feet."""
    years = 2026 - inp["built"]
    deep = min(0.02, years * 0.000115)                    # wood. Concrete stays
    left = b["person"]["people"][0].get("hand", "left" if Dice(inp["number"] + 77).roll() < 0.5 else "right") == "left"
    for s in b["stairs"]:
        for k, t in enumerate(s["steps"]):
            t["worn"] = 0.0 if b["plot"]["concrete"] else round(deep * (1.0 if s["floor"] == 0 and 3 <= k + 1 <= 6 else 0.45), 4)       # where people turn to look who comes in
            t["side"] = -1 if left == (t["dir"] > 0) else 1
    return deep


def wear(inp, b):
    dice = Dice(inp["number"] + 1500)
    p, h, life = b["plot"], b["plan"], b["person"]
    W, D, H, n = p["w"], p["d"], p["storey"], 6 - inp["upkeep"]
    out = []

    def holes(face):
        return [o for o in b["openings"] if o["wall"].startswith(face + "/")]

    def on(what, face, u0, u1, y0, y1, strong, why, **more):
        """face: front, back, or the id of a room and its side."""
        out.append(dict(what=what, face=face, u=(round(u0, 3), round(u1, 3)), y=(round(y0, 3), round(y1, 3)), strong=round(strong, 2), why=why, **more))

    worn(inp, b)
    # damp climbs from the ground where a drain or a tap is near
    rooms = [r for r in h["rooms"] if r["floor"] == 0]
    low = 0.0
    for r in rooms:
        wet = r["place"] == "wet"
        if r["place"] == "street" or wet or r["d1"] > D - 0.5:
            side = "x0" if r["x0"] < 0.5 else "x1"
            corner = r["d0"] if r["place"] == "street" else r["d1"]
            long_ = min(2.6, (r["d1"] - r["d0"]) * 0.75)
            u = (corner, corner + long_) if corner == r["d0"] else (corner - long_, corner)
            on("damp", r["id"] + "/" + side, *u, 0.0, 0.9 if not wet else 0.7, 0.85, "the drain runs behind this corner" if r["place"] == "street" else "water every day", corner=corner)
            a = "d0" if r["place"] == "street" else "d1"
            w = min(1.7, r["x1"] - r["x0"])
            on("damp", r["id"] + "/" + a, *((r["x0"], r["x0"] + w) if side == "x0" else (r["x1"] - w, r["x1"])), 0.0, 0.72, 0.7, "the drain runs behind this corner" if r["place"] == "street" else "water every day", corner=r[side])
    # algae: outside, where no sun comes, and below water that runs down
    north = inp.get("north", "back")
    on("algae", north, 0.0, W, low, low + 0.55 + 0.1 * n, min(1.0, 0.6 + 0.1 * n), "no sun on this side")
    for q in b["services"]["tanks"]:
        if q["foot"] > 0.5 and abs(q["at"][2] - D) < 1.6:
            on("algae", "back", q["at"][0] - 0.3, q["at"][0] + 0.3, 0.0, q["foot"], 0.8, "the drum runs over")
    # rust runs down from iron: window bars, brackets of the balcony, the meter, the patch on the roof
    for face in ("front", "back"):
        for o in holes(face):
            if o["kind"] in ("window", "vent"):
                for k in range(2 + int(dice.roll() * n * 0.7)):
                    u = dice.between(o["u0"] + 0.1, o["u1"] - 0.1)
                    on("rust", face, u - 0.08, u + 0.08, max(0.02, o["y0"] - 0.09 - dice.between(0.35, 1.0)), o["y0"] - 0.075, dice.between(0.6, 1.0), "window bars", iron=(u, o["y0"] - 0.075))
                on("drip", face, o["u0"] - 0.1, o["u0"] + 0.02, max(0.02, o["y0"] - 1.0), o["y0"] - 0.07, 0.9, "rain from the end of the sill")
                on("drip", face, o["u1"] - 0.02, o["u1"] + 0.1, max(0.02, o["y0"] - 0.8), o["y0"] - 0.07, 0.9, "rain from the end of the sill")
    for q in b["services"]["meters"]:
        x, y, _ = q["at"]
        for u in (x - 0.09, x + 0.09):
            on("rust", "front", u - 0.03, u + 0.03, y - 0.17 - 0.5, y - 0.17, 0.75, "bolts of the meter", iron=(u, y - 0.17))
    # hands: beside every door on the side of its handle, and round the switches
    for d in h["doors"]:
        for r in h["rooms"]:
            if r["id"] not in (d["a"], d["b"]):
                continue
            o = next((o for o in b["openings"] if o["kind"] in ("door", "shutter") and o["floor"] == d["floor"] and abs((o["u0"] + o["u1"]) / 2 - d["mid"]) < 0.02 and {o["a"], o["b"]} == {d["a"], d["b"]}), None)
            side = life["rooms"][r["id"]].side(next(s for s in b["frame"]["solids"] if s["id"] == o["wall"])) if o else None
            if side:
                y = r["floor"] * H
                on("hands", r["id"] + "/" + side, o["u1"] + 0.02, o["u1"] + 0.2, y + 0.88, y + 1.24, 0.55 + 0.09 * n, "the door", door=o["u1"])
    for q in b["services"]["switches"]:
        room = life["rooms"][q["room"]]
        side = room.near_side(q["at"])
        if side:
            u = q["at"][0] if side[0] == "d" else q["at"][2]
            on("hands", q["room"] + "/" + side, u - 0.14, u + 0.14, q["at"][1] - 0.17, q["at"][1] + 0.12, 0.55 + 0.08 * n, "the switch", switch=q["at"][1])
    # soot above a flame that stands near a wall
    for t in life["things"]:
        if t["what"] in ("stove", "candle", "lantern") and t["kind"] == "small":
            r = life["rooms"][t["room"]].r
            x, y, d = t["at"][0], t["at"][1], -t["at"][2]
            gap = {"x0": x - r["x0"], "x1": r["x1"] - x, "d0": d - r["d0"], "d1": r["d1"] - d}
            side = min(gap, key=gap.get)
            if gap[side] < 0.6:
                u, big = (x if side[0] == "d" else d), t["what"] == "stove"
                on("soot", r["id"] + "/" + side, u - (0.45 if big else 0.1), u + (0.45 if big else 0.1), y + 0.25, min(r["floor"] * H + H - 0.25, y + (1.7 if big else 0.6)), 0.9 if big else 0.5, "the " + t["what"], flame=(u, y))
    return out


def traces(inp, b):
    """Tiny things that a detective finds: they are shapes, not stains."""
    out, dice = [], Dice(inp["number"] + 1600)
    life = b["person"]
    first = life["people"][0]
    if first["work"] == "tailor":
        o = next((o for o in b["openings"] if o["kind"] == "door" and o["a"] == "0.0.front" and o["b"] != "street"), None)
        if o:                                            # a thread caught in the door frame
            s = things.Shape().pen(first["colour"], things.CLOTH)
            s.rod([(0, 0, 0), (0.004, -0.012, 0.004), (-0.003, -0.05, 0.008), (0.006, -0.085, 0.005), (0.0, -0.12, 0.009)], 0.0006, 3)
            wall = next(w for w in b["frame"]["solids"] if w["id"] == o["wall"])
            out.append(dict(what="thread in the door frame", shape=s, at=(o["u0"] + 0.055, 1.04, -(wall["d0"] + 0.05)), turn=0.0, where="0.0.front"))
        t = next((t for t in life["things"] if t["what"] == "counter"), None)
        if t:                                            # a row of needle marks along the edge where she pins cloth
            s = things.Shape().pen((26, 18, 12), things.MATT)
            x0, x1, y, z0, z1, _ = t["shape"].tops[0]
            for k in range(46):
                x, z = x0 + (x1 - x0) * (0.12 + 0.6 * k / 46 + 0.02 * dice.roll()), z1 - 0.05 - 0.05 * dice.roll()
                s.face([(x, y + 0.0006, z), (x, y + 0.0006, z + 0.002), (x + 0.002, y + 0.0006, z + 0.002), (x + 0.002, y + 0.0006, z)])
            out.append(dict(what="needle marks", shape=s, at=t["at"], turn=t["turn"], where=t["room"]))
    return out


def check_wear(inp, b, list_):
    p = b["plot"]
    irons = [(face, o["u0"] - 0.01, o["u1"] + 0.01, o["y0"]) for face in ("front", "back") for o in b["openings"] if o["wall"].startswith(face + "/") and o["kind"] in ("window", "vent")]
    irons += [("front", q["at"][0] - 0.13, q["at"][0] + 0.13, q["at"][1] - 0.17) for q in b["services"]["meters"]]
    flames = [t for t in b["person"]["things"] if t["what"] in ("stove", "candle", "lantern")]
    for w in list_:
        refuse(w["what"] in TINT, "nobody knows the trace '%s'", w["what"])
        outside = w["face"] in OUT
        room = None if outside else b["person"]["rooms"][w["face"].rsplit("/", 1)[0]]
        floor = 0.0 if outside else room.y
        lo, hi = w["y"]
        if w["what"] == "damp":
            refuse(room and room.r["floor"] == 0, "damp in %s, but no wet ground is there", room.r["use"] if room else w["face"])
            refuse(abs(lo - floor) < 0.02 and hi - lo <= 0.901, "damp climbs from the ground to 90 cm, not from %.2f to %.2f", lo, hi)
            refuse(room.r["place"] in ("street", "wet") or room.r["d1"] > p["d"] - 0.5, "no drain is near %s", room.r["use"])
        elif w["what"] in ("algae", "drip"):
            refuse(outside, "%s inside a room, where rain never comes", w["what"])
            if w["what"] == "algae":
                refuse(w["face"] == inp.get("north", "back") or "drum" in w["why"], "algae on the sunny side")
        elif w["what"] == "rust":
            refuse(outside, "rust inside, where rain never comes")
            m = sum(w["u"]) / 2
            refuse(any(f == w["face"] and a <= m <= c and 0 <= y - hi < 0.15 for f, a, c, y in irons), "rust at %.2f, %.2f, but no iron above it", m, hi)
        elif w["what"] == "hands":
            m, y = sum(w["u"]) / 2, (lo + hi) / 2 - floor
            refuse(room, "hands on an outer wall")
            by_switch = any(abs(q["at"][1] - (lo + hi) / 2) < 0.1 and q["room"] == room.r["id"] for q in b["services"]["switches"])
            refuse(by_switch or 0.9 <= y <= 1.2, "hands at %.2f m. They touch a wall between 0.9 and 1.2 m", y)
            side = w["face"].rsplit("/", 1)[1]
            refuse(by_switch or any(abs(m - e) < 0.3 for o in room.walls[side] for e in (o[0] + 0.08, o[1] - 0.08)), "hands where there is no door")
        elif w["what"] == "soot":
            refuse(room, "soot outside")
            m = sum(w["u"]) / 2
            a = 0 if w["face"].rsplit("/", 1)[1][0] == "d" else 2
            refuse(any(t["room"] == room.r["id"] and abs(abs(t["at"][a]) - m) < 0.1 and 0 <= lo - t["at"][1] < 0.4 for t in flames), "soot, but no flame below it")
    for s in b["stairs"]:
        for t in s["steps"]:
            refuse(0 <= t["worn"] <= 0.0201, "a step worn %.0f mm deep", t["worn"] * 1000)


def drawn(b):
    """The traces as pieces that lie on the walls. UV: metres. UV2: from side to side −1 to 1 and 4 for each form, and up 0 to 1."""
    p, vs, ix = b["plot"], [], []
    for w in b["wear"]:
        face, (u0, u1), (y0, y1) = w["face"], w["u"], w["y"]
        if face in OUT:
            n = OUT[face]
            at = -0.004 if face == "front" else p.get("back_at", p["d"]) + 0.004
            P = (lambda u, y: (u, y, -at))
            holes = [o for o in b["openings"] if o["wall"].startswith(face + "/")]
            right = (1.0, 0.0, 0.0) if face == "front" else (-1.0, 0.0, 0.0)
        else:
            rid, side = face.rsplit("/", 1)
            r = b["person"]["rooms"][rid].r
            e = r[side] + (0.004 if side[1] == "0" else -0.004)
            P = (lambda u, y: (u, y, -e)) if side[0] == "d" else (lambda u, y: (e, y, -u))
            n = {"x0": (1, 0, 0), "x1": (-1, 0, 0), "d0": (0, 0, -1), "d1": (0, 0, 1)}[side]
            right = {"x0": (0, 0, -1.0), "x1": (0, 0, 1.0), "d0": (-1.0, 0, 0), "d1": (1.0, 0, 0)}[side]
            holes = []
            for o in b["openings"]:
                s = next(q for q in b["frame"]["solids"] if q["id"] == o["wall"])
                if b["person"]["rooms"][rid].side(s) == side:
                    holes.append(o)
        same = (right[0] if (face in OUT or face.rsplit("/", 1)[1][0] == "d") else -right[2]) > 0        # u grows to the right
        colour = (*TINT[w["what"]], int(w["strong"] * 255))
        form = FORM[w["what"]] * 4
        cut = [dict(o, u0=max(o["u0"], u0), u1=min(o["u1"], u1), y0=max(o["y0"], y0), y1=min(o["y1"], y1)) for o in holes if o["u0"] < u1 and o["u1"] > u0 and o["y0"] < y1 and o["y1"] > y0]
        for a, c, e0, e1 in pieces(dict(axis="x", x0=u0, x1=u1, y0=y0, y1=y1), cut):
            q = [(a, e1), (a, e0), (c, e0), (c, e1)]
            q = q if same else q[::-1]
            at_ = len(vs)
            for u, y in q:
                if w.get("corner") is not None:
                    side_ = abs(u - w["corner"]) / (u1 - u0)          # strongest in the corner
                else:
                    side_ = 2 * (u - u0) / (u1 - u0) - 1
                vs.append((P(u, y), n, right, (u, -y), colour, (form + side_, (y - y0) / (y1 - y0))))
            ix += (at_, at_ + 1, at_ + 2, at_, at_ + 2, at_ + 3)
    return vs, ix


def dip(t, x, z):
    """How much lower a tread is: x across, z from the back to its edge, both 0 to 1."""
    c = 0.5 + 0.2 * t.get("side", 0)
    return t.get("worn", 0.0) * exp(-((x - c) / 0.2) ** 2) * (0.35 + 0.65 * z)
