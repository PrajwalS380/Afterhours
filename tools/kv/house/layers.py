"""Pass 8, layers (chapter 46): every wall is brick, 12 to 15 mm of plaster, and one to five coats of paint, each from its own
year. Where a wall is broken you look through them in the right order. The shape carries only how deep a place is broken; the
phone draws the ragged edges (kv_coats.gdshaderinc)."""
from math import sqrt

from common import Dice, refuse

NOW = 2026
MOST, LISTS = 5, 8                               # coats on a wall, and different walls in one house: what the shader has room for
# since when it was sold here, colour on a screen, and how rough: 0.95 is lime, 0.5 is oil paint
COLOURS = {
    "white": (0, (214, 208, 192), 0.95), "ochre": (0, (196, 152, 84), 0.95), "pale blue": (0, (150, 178, 186), 0.95), "rose": (1900, (196, 138, 122), 0.92),
    "green": (1925, (104, 142, 112), 0.85), "blue": (1925, (74, 120, 158), 0.85), "cream": (1935, (222, 202, 158), 0.85), "sea green": (1950, (98, 158, 146), 0.6),
    "yellow": (1960, (214, 178, 92), 0.7), "grey": (1960, (150, 152, 148), 0.8), "turquoise": (1965, (62, 150, 160), 0.5), "pink": (1970, (208, 142, 146), 0.6),
    "tile white": (1920, (226, 226, 218), 0.12), "tile green": (1930, (120, 164, 146), 0.12), "red oxide": (0, (128, 58, 44), 0.55),
}
TILE_HIGH = 1.2


def layers(inp, p, h):
    dice = Dice(inp["number"] + 500)
    out = dict(coats=[], of={}, broken=[], bare=[])

    def coats(years, colours, reach=99.0, tiles=False, plaster=None):
        c = dict(plaster=round(plaster or dice.between(12, 15), 1), coats=[dict(year=y, colour=n) for y, n in zip(years, colours)], reach=reach, tiles=tiles)
        for k, q in enumerate(out["coats"]):
            if q["coats"] == c["coats"] and q["reach"] == reach and q["tiles"] == tiles:
                return k
        out["coats"].append(c)
        return len(out["coats"]) - 1

    def years(rest):
        """Painted again every 10 to 30 years. The last five can still be seen."""
        y, got = inp["built"], []
        while y <= NOW - 2:
            got.append(y)
            y += max(4, int((6 - inp["upkeep"]) * 5 * dice.between(0.8, 1.4) * rest) + 4)
        return got[-MOST:]

    def pick(list_, ys):
        """A colour for each year, not one that was there just before: that would look like a target when it breaks."""
        got = []
        for y in ys:
            may = [n for n in list_ if COLOURS[n][0] <= y and n not in got[-2:]] or ["white"]
            got.append(may[int(dice.roll() * len(may))])
        return got

    if inp.get("paint"):
        given = inp["paint"]
        last = given[-1]
        out["of"]["front"] = coats([q[0] for q in given], [q[1] for q in given], last[2] if len(last) > 2 else 99.0)
    else:
        ys = years(1.0)
        reach = 2.1 if inp["income"] <= 2 and len(ys) > 1 else 99.0           # the last coat only as high as an arm goes
        out["of"]["front"] = coats(ys, pick(("white", "ochre", "pale blue", "green", "blue", "cream", "yellow", "turquoise", "pink"), ys), reach)
    ys = years(1.7)
    out["of"]["back"] = coats(ys, pick(inp["rear"], ys) if "rear" in inp else ["white" if dice.roll() < 0.7 else "pale blue" for _ in ys])
    for s in h.get("faces", ()):                         # walls that only a house by hand has
        out["of"][s] = out["of"]["back"]
    ys = years(1.3)
    out["of"]["hall"] = coats(ys, pick(("white", "cream", "green", "grey"), ys))
    ys = years(1.3)
    if inp["income"] >= 3 and inp["built"] >= 1920:
        out["of"]["wet"] = coats([ys[0], ys[-1]] if len(ys) > 1 else ys, ["red oxide", *pick(("tile white", "tile green"), ys[-1:])][-min(2, len(ys)):], TILE_HIGH, True)
    else:
        out["of"]["wet"] = coats(ys[:2], ["white", "red oxide"][:len(ys[:2])])
    rooms = [r for r in h["rooms"] if r["place"] not in ("hall", "wet")]
    kinds = []
    for r in rooms:
        if len(out["coats"]) < LISTS - 1 and (not kinds or dice.roll() < 0.6):
            ys = years(1.0)
            kinds.append(coats(ys, pick(("white", "cream", "pale blue", "green", "blue", "yellow", "sea green", "pink", "rose", "turquoise"), ys)))
            out["of"][r["id"]] = kinds[-1]
        else:
            out["of"][r["id"]] = kinds[int(dice.roll() * len(kinds))]
    for r in h["rooms"]:
        if r["place"] in ("hall", "wet"):
            out["of"][r["id"]] = out["of"][r["place"]]
    # a wall that a neighbour's roof hides was never plastered
    out["bare"] = [s for s in ("left", "right") if p["party"][s].get("shared") or inp["income"] <= 2]
    for s in ("left", "right"):
        if s not in out["bare"]:
            out["of"][s] = out["of"]["back"]
    _breaks(inp, p, h, out, dice)
    return out


def _breaks(inp, p, h, out, dice):
    """Broken places. at: along the wall, height. deep: 1 shows the brick, less stops at the plaster or an old coat."""
    add = lambda face, u, y, r, deep, why: out["broken"].append(dict(face=face, u=round(u, 3), y=round(y, 3), r=round(r, 3), deep=round(deep, 2), why=why))
    W, n = p["w"], 6 - inp["upkeep"]
    corner = 0.0 if not p["party"]["left"].get("shared") or dice.roll() < 0.5 else W
    add("front", corner, dice.between(0.35, 0.8), dice.between(0.6, 0.85), 1.0, "carts and shoulders")
    for k in range(n):
        add("front", dice.between(0.3, W - 0.3), dice.between(0.3, p["storeys"] * p["storey"] - 0.4), dice.between(0.25, 0.6), dice.between(0.45, 1.0), "rain")
        add("back", dice.between(0.3, W - 0.3), dice.between(0.3, p["storeys"] * p["storey"] - 0.4), dice.between(0.3, 0.8), dice.between(0.6, 1.0), "rain")
    for r in h["rooms"]:
        if dice.roll() < 0.25 + 0.15 * n:
            side = "x0 x1 d0 d1".split()[int(dice.roll() * 4)]
            lo, hi = (r["d0"], r["d1"]) if side[0] == "x" else (r["x0"], r["x1"])
            add(r["id"] + "/" + side, dice.between(lo + 0.2, hi - 0.2), r["floor"] * p["storey"] + dice.between(0.3, 2.2), dice.between(0.2, 0.5), dice.between(0.4, 1.0), "furniture and damp")


def depth(out, upkeep, face, u, y, floor_y):
    """How deep a place is broken, 0 to 1."""
    w = 0.01 + 0.02 * (5 - upkeep)
    low = y - floor_y
    if face in ("front", "back"):                        # rain splashes against the foot of a wall
        w += max(0.0, 0.32 - 0.4 * low) * (1.4 if face == "back" else 1.0)
    for b in out["broken"]:
        if b["face"] == face:
            q = sqrt((u - b["u"]) ** 2 + ((y - b["y"]) * 0.8) ** 2) / b["r"]
            if q < 1:
                w = max(w, b["deep"] * min(1.0, 1.5 * (1 - q)) + w * q)
    return min(1.0, w)


def seen(list_, value):
    """What shows at a value from 0 to 1: the names from outside to inside, in steps as the shader takes them."""
    names = [q["colour"] for q in reversed(list_["coats"])] + ["plaster", "brick"]
    return names[min(len(names) - 1, int(value * (len(names) - 1) + 0.5))]


def check_layers(inp, out):
    refuse(len(out["coats"]) <= LISTS, "%d different walls. The phone has room for %d", len(out["coats"]), LISTS)
    for c in out["coats"]:
        refuse(12 <= c["plaster"] <= 15, "plaster of %.0f mm. It's 12 to 15", c["plaster"])
        refuse(1 <= len(c["coats"]) <= MOST, "%d coats of paint. It's 1 to 5", len(c["coats"]))
        ys = [q["year"] for q in c["coats"]]
        for a, b in zip(ys, ys[1:]):
            refuse(a != b, "two colours in one year, %d", a)
            refuse(a < b, "the coat of %d lies on the one of %d", a, b)
        refuse(ys[0] >= inp["built"], "a coat of %d on a house of %d", ys[0], inp["built"])
        for q in c["coats"]:
            refuse(q["colour"] in COLOURS, "nobody knows the colour '%s'", q["colour"])
            refuse(COLOURS[q["colour"]][0] <= q["year"], "%s wasn't sold here in %d", q["colour"], q["year"])
    for b in out["broken"]:
        refuse(b["face"] in out["of"] or b["face"].rsplit("/", 1)[0] in out["of"], "a broken place on no wall: %s", b["face"])


def told(out):
    """For the phone: colours from the newest coat to the oldest. The newest has lost some of its colour to sun and rain,
    the older ones carry its dust and the milk of a hundred washes: they show, but they don't shout."""
    def faded(q, top):
        c = COLOURS[q["colour"]][1]
        grey = sum(c) / 3
        keep, dust = (0.82, 0.0) if q is top or COLOURS[q["colour"]][2] < 0.2 else (0.62, 0.2)
        return [(v + (grey - v) * (1 - keep)) * (1 - dust) + t * dust for v, t in zip(c, COLOURS[top["colour"]][1])]
    return [dict(coats=[[*[round(v / 255, 3) for v in faded(q, c["coats"][-1])], COLOURS[q["colour"]][2]] for q in reversed(c["coats"])], years=[q["year"] for q in reversed(c["coats"])],
                 names=[q["colour"] for q in reversed(c["coats"])], plaster=c["plaster"], reach=c["reach"], tiles=c["tiles"]) for c in out["coats"]]
