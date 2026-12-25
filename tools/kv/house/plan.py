"""Pass 1, the plot, and pass 2, the plan (chapter 46)."""
from collections import deque
from math import ceil

from common import Dice, refuse

BRICK, HALF = 0.23, 0.115
STAIR = 0.85                      # width of a flight
WELL = 0.08                       # gap between two flights
ENTRY = 0.95                      # free floor before the first step
ROOM_M2, ROOM_WIDE = 6.0, 2.4
OUT = ("street", "back", "yard", "roof", "balcony", "gallery")


# --- pass 1 --------------------------------------------------------------------------------------------------------------

def plot(inp):
    for f in ("id", "wide", "deep", "storeys", "built", "number", "income", "upkeep", "rooms"):
        refuse(f in inp, "the input has no '%s'", f)
    p = dict(w=float(inp["wide"]), d=float(inp["deep"]), storeys=int(inp["storeys"]), storey=float(inp.get("storey", 2.99)),
             up=float(inp.get("floor_above_street", 0.45)), harbour=bool(inp.get("harbour")), slope=float(inp.get("slope", 0.0)),
             street=float(inp.get("street", 3.0)), flood=float(inp.get("flood", 0.0)), t=BRICK)
    p["concrete"] = bool(inp.get("concrete", inp["built"] >= 1955 or p["storeys"] >= 4))
    p["shut"] = bool(inp.get("shut"))                    # only a front: rooms at the lane, the rest is closed and nobody draws it
    p["over_street"] = p["up"] + (p["slope"] * p["w"] / 2 if inp.get("given") else 0.0)       # a given plot tells the height at its middle
    p["posts"] = [float(x) for x in inp.get("posts", ())]
    p["slip"], p["slip_lean"], p["roof"] = (float(v) for v in inp.get("slipway", (0.0, 0.0, 0.0)))
    p["sealed"] = bool(inp.get("sealed"))                # a flat roof without a stair cabin: only ladders lead there
    p["floods"] = bool(inp.get("floods"))                # a slipway is meant to stand under water
    p["low"] = bool(inp.get("low"))                      # a workshop: carts roll in, so its floor lies hardly above the street
    p["narrow"] = float(inp.get("narrow", 9.0))          # so far things may stick out where people walk: a street that is tested against plain blocks
    p["party"] = {s: dict(inp.get("neighbours", {}).get(s) or dict(height=0.0)) for s in ("left", "right")}
    return p


def check_plot(p):
    refuse(3 <= p["w"] <= 40, "the plot is %.1f m wide. Allowed is 3 to 40", p["w"])
    refuse(1 <= p["storeys"] <= 9, "%d storeys. Allowed is 1 to 9", p["storeys"])
    low, high = (0.6, 0.9) if p["harbour"] else (0.45, 0.9)
    refuse(p["floods"] or p["low"] or low - 1e-6 <= p["over_street"] <= high + 1e-6, "the ground floor is %.2f m above the street. Here it must be %.2f to %.2f", p["over_street"], low, high)
    refuse(p["floods"] or p["low"] or p["street"] + p["up"] > p["flood"], "the living floor at %.2f m lies under the flood line at %.2f m", p["street"] + p["up"], p["flood"])


def closed_from(p, h):
    """Behind this depth a front is shut: nobody sees it, so nothing of it is drawn."""
    return h["units"][0]["d1"] + BRICK if p["shut"] else None


def street_at(p, x):
    """Height of the street at the wall, seen from the ground floor. The number of the input is for the highest point."""
    return -p["up"] - p["slope"] * x


# --- pass 2 --------------------------------------------------------------------------------------------------------------

def steps_of(storey):
    n = max(2, round(storey / 0.175))
    return n, storey / n


def stair_length(kind, storey, going):
    n, _ = steps_of(storey)
    if kind == "straight":
        return ENTRY + (n - 1) * going + 0.9
    return ENTRY + (ceil(n / 2) - 1) * going + STAIR + 0.05


def plan(inp, p):
    """Splits the plot: front row, a middle with the stairs, a back row if there's depth. Wide plots get several units,
    each with its own door and stairs, as such houses were let."""
    dice = Dice(inp["number"])
    t = p["t"]
    n = inp.get("units") or (1 if p["w"] <= 10 else max(2, round(p["w"] / 7.5)))
    pitch = (p["w"] - t) / n
    units = []
    for i in range(n):
        x0, x1 = i * pitch + t, (i + 1) * pitch
        units.append(_unit(inp, p, dice, i, x0, x1))
    h = dict(units=units, rooms=[], doors=[], balcony=float(inp.get("balcony", 0.0)), behind=0.9 if units[0]["back"] or inp.get("outside_stair") else 0.0)
    wishes = [dict(r) for r in inp["rooms"]]
    for u in units:
        for f in range(p["storeys"]):
            _rooms(inp, p, h, u, f)
    _reasons(inp, h, wishes)
    return h


def _unit(inp, p, dice, i, x0, x1):
    t = p["t"]
    wide, deep = x1 - x0, p["d"] - 2 * t
    u = dict(i=i, x0=x0, x1=x1, left=dice.roll() < 0.5 if "stairs_left" not in inp else bool(inp["stairs_left"]))
    front = float(inp.get("front_deep", 0)) or min(4.4, max(2.6, deep * dice.between(0.38, 0.45)))
    if p["storeys"] == 1 or inp.get("outside_stair"):
        u.update(kind=None, going=0.0, core=max(0.0, deep - front - BRICK))
        if u["core"] < 1.2:                              # too small for a second row: one room is a shed, and that's a house too
            front, u["core"] = deep, 0.0
        u["back"] = 0.0
    else:
        need_u = 2 * STAIR + WELL + BRICK + ROOM_WIDE
        kinds = ["turning", "straight"] if wide >= need_u else ["straight"]
        found = None
        for least in (3.0, 2.6, ROOM_WIDE):              # first steeper stairs, then a smaller front room, never a cheat
            for kind in kinds:
                for going in (0.27, 0.25, 0.23):
                    need = stair_length(kind, p["storey"], going)
                    if not found and deep - least - BRICK >= need - 1e-9:
                        found = (kind, going, min(max(front, least), deep - BRICK - need), need)
        refuse(found, "no stairs fit: %.1f m deep and %.1f m wide inside. Make it a shed of one floor", deep, wide)
        u["kind"], u["going"], front, need = found
        rest = deep - front - BRICK - need
        u["back"] = min(4.4, rest - BRICK) if rest - BRICK >= ROOM_WIDE else 0.0
        if not u["back"] and u["kind"] == "straight" and not inp.get("front_deep"):
            front = min(4.4, front + rest)               # depth that no room needs goes to the front, not to the stairs
        u["core"] = deep - front - BRICK - (u["back"] + BRICK if u["back"] else 0.0)
    u["front"] = front
    u["d1"] = t + front                                  # front row ends
    u["c0"] = u["d1"] + (BRICK if u["core"] else 0.0)
    u["c1"] = u["c0"] + u["core"]
    u["b0"] = u["c1"] + BRICK if u["back"] else None
    u["b1"] = p["d"] - t
    hall = (2 * STAIR + WELL) if u["kind"] == "turning" else wide if u["kind"] else 0.0
    u["inner"] = HALF if p["storeys"] <= 2 and not p["concrete"] else BRICK
    if u["left"]:
        u["hall"] = (x0, x0 + hall)
        u["side"] = (x0 + hall + (u["inner"] if hall else 0), x1)
    else:
        u["hall"] = (x1 - hall, x1)
        u["side"] = (x0, x1 - hall - (u["inner"] if hall else 0))
    u["entry"] = ENTRY + (u["core"] - stair_length(u["kind"], p["storey"], u["going"]) if u["kind"] == "turning" else 0.0)
    return u


def _rooms(inp, p, h, u, f):
    i, up = u["i"], f > 0
    name = lambda what: "%d.%d.%s" % (i, f, what)

    def room(what, x0, x1, d0, d1, place, service=False):
        h["rooms"].append(dict(id=name(what), unit=i, floor=f, x0=x0, x1=x1, d0=d0, d1=d1, place=place, service=service, use="", why=""))
        return name(what)

    def door(a, b, axis, at, lo, hi, want, **more):
        """axis: the wall runs along x or d, at: its middle line. lo..hi: where the door may be. want: where it's wished."""
        w = more.pop("w", 0.8)
        c = min(max(want, lo + w / 2 + 0.06), hi - w / 2 - 0.06)
        h["doors"].append(dict(id="%d.%d.door%d" % (i, f, sum(d["unit"] == i and d["floor"] == f for d in h["doors"]) + 1), unit=i, floor=f,
                               a=a, b=b, axis=axis, at=at, mid=c, w=w, h=more.pop("h", 2.05), **more))

    t = p["t"]
    x0, x1 = u["x0"], u["x1"]
    # the front row
    halves = 1
    given = [o for o in inp.get("given", ()) if o[0] == f]
    if up and h["balcony"] and not given and x1 - x0 >= 2 * ROOM_WIDE + HALF + 0.2:
        halves = 2
    fronts = []
    if halves == 1:
        fronts.append(room("front", x0, x1, t, u["d1"], "up" if up else "street"))
    else:
        cut = x0 + (x1 - x0 - HALF) * (0.56 if u["left"] else 0.44)
        cut = min(max(cut, x0 + ROOM_WIDE), x1 - ROOM_WIDE - HALF)
        a = room("front", x0, cut, t, u["d1"], "up") if u["left"] else room("front", cut + HALF, x1, t, u["d1"], "up")
        b = room("front2", cut + HALF, x1, t, u["d1"], "up") if u["left"] else room("front2", x0, cut, t, u["d1"], "up")
        fronts += [a, b]
        door(a, b, "d", cut + HALF / 2, t, u["d1"], u["d1"] - 0.7)
        u.setdefault("cuts", {})[f] = cut
    line = u["d1"] + BRICK / 2
    for _, a, w, sill, high in given:                    # doors that the lane's plan has fixed
        if not sill:
            door(fronts[0], "balcony" if up else "street", "x", t / 2, x0, x1, a + w / 2, w=w, h=high, way="shutter" if w > 1.05 else "balcony" if up else "front")
    if not up and not given:
        wide = min(3.1, x1 - x0 - 0.7) if inp.get("shop") else 1.0
        want = (x0 + x1) / 2 if inp.get("shop") else (x0 + 0.9 if u["left"] else x1 - 0.9)
        door(fronts[0], "street", "x", t / 2, x0, x1, want, w=wide, h=2.4 if inp.get("shop") else 2.1, way="shutter" if inp.get("shop") else "front")
    if up and h["balcony"] and not given:
        for r in fronts:
            q = next(z for z in h["rooms"] if z["id"] == r)
            door(r, "balcony", "x", t / 2, q["x0"], q["x1"], (q["x0"] + q["x1"]) / 2, w=0.9, h=2.1, way="balcony")
    if not u["core"]:
        door(fronts[0], "back", "x", p["d"] - t / 2, x0, x1, x1 - 0.8 if u["left"] else x0 + 0.8, w=0.85, h=2.0, way="back")
        return
    if u["kind"]:
        h0, h1 = u["hall"]
        hall = room("hall", h0, h1, u["c0"], u["c1"], "hall", True)
        r = next(z for z in h["rooms"] if z["id"] == fronts[0])
        lo, hi = max(h0, r["x0"]), min(h1, r["x1"])
        want = (h0 + h1) / 2 if u["kind"] == "turning" else (h1 - 0.7 if u["left"] else h0 + 0.7)
        door(fronts[0], hall, "x", line, lo, hi, want)
    side = None
    s0, s1 = u["side"]
    if s1 - s0 >= ROOM_WIDE - 1e-6:
        length, wet = u["core"], 0.0
        if not up and not u["back"] and length >= ROOM_WIDE + HALF + 1.2 and not inp.get("no_wash"):
            wet = min(2.2, max(1.2, length - HALF - 2.6))
        end = u["c1"] - (wet + HALF if wet else 0.0)
        side = room("side", s0, s1, u["c0"], end, "up" if up else "inside", (s1 - s0) * (end - u["c0"]) < ROOM_M2)
        if u["kind"]:
            edge = (s0 if u["left"] else s1) + (-1 if u["left"] else 1) * u["inner"] / 2
            door(hall, side, "d", edge, u["c0"], u["c0"] + u["entry"], u["c0"] + u["entry"] / 2)
        else:
            door(fronts[0], side, "x", line, s0, s1, s1 - 0.8)
        if wet:
            wash = room("wash", s0, s1, end + HALF, u["c1"], "wet", True)
            door(side, wash, "x", end + HALF / 2, s0, s1, s1 - 0.7 if u["left"] else s0 + 0.7, w=0.75)
            door(wash, "back", "x", p["d"] - t / 2, s0, s1, s0 + 0.8 if u["left"] else s1 - 0.8, w=0.85, h=2.0, way="back")
            u.setdefault("wets", {})[f] = end
    if u["back"]:
        back_line = u["c1"] + BRICK / 2
        b0, b1 = x0, x1
        wet = 0.0
        if not up and x1 - x0 >= ROOM_WIDE + HALF + 1.2:
            wet = min(1.9, x1 - x0 - HALF - ROOM_WIDE)
            b0, b1 = (x0 + wet + HALF, x1) if u["left"] else (x0, x1 - wet - HALF)
            w0, w1 = (x0, x0 + wet) if u["left"] else (x1 - wet, x1)
        back = room("back", b0, b1, u["b0"], u["b1"], "up" if up else "inside")
        if side:
            door(side, back, "x", back_line, max(s0, b0), min(s1, b1), (s0 + s1) / 2)
        else:
            door(hall, back, "x", back_line, max(h0, b0), min(h1, b1), h1 - 0.7 if u["left"] else h0 + 0.7)
        if wet:
            wash = room("wash", w0, w1, u["b0"], u["b1"], "wet", True)
            edge = (x0 + wet + HALF / 2) if u["left"] else (x1 - wet - HALF / 2)
            door(back, wash, "d", edge, u["b0"], u["b1"], u["b0"] + 0.7, w=0.75)
            u.setdefault("wetx", {})[f] = edge
            door(wash, "yard", "x", p["d"] - t / 2, w0, w1, (w0 + w1) / 2, w=0.75, h=2.0, way="yard")
        way = "gallery" if up else "back"
        door(back, way, "x", p["d"] - t / 2, b0, b1, (b0 + b1) / 2, w=0.85, h=2.05, way=way)
    elif side and not up and not wet:
        door(side, "back", "x", p["d"] - t / 2, s0, s1, s1 - 0.8 if u["left"] else s0 + 0.8, w=0.85, h=2.0, way="back")
    elif side and up and inp.get("outside_stair"):
        door(side, "gallery", "x", p["d"] - t / 2, s0, s1, s1 - 0.8 if u["left"] else s0 + 0.8, w=0.85, h=2.05, way="gallery")
    elif not side and not up:
        door(hall if u["kind"] else fronts[0], "back", "x", p["d"] - t / 2, x0, x1, (h1 - 0.7 if u["left"] else h0 + 0.7), w=0.85, h=2.0, way="back")


def _reasons(inp, h, wishes):
    """Every room is there because somebody needs it."""
    fixed = {"hall": ("stairs", "the way up"), "wet": ("wash place", "water, washing, the drain")}
    family = [("kitchen", "the family cooks and eats here"), ("bedroom", "the parents sleep here"), ("children's room", "two beds and a school desk"),
              ("grandmother's room", "she can't sleep with noise"), ("study", "papers, a lamp, a door that shuts"), ("room for guests", "relatives come at festivals")]
    for r in h["rooms"]:
        if r["place"] in fixed:
            r["use"], r["why"] = fixed[r["place"]]
            continue
        w = next((w for w in wishes if w["place"] == r["place"]), None)
        if w:
            wishes.remove(w)
            r["use"], r["why"] = w["use"], w["why"]
        elif inp["income"] <= 3 and inp.get("lets", True):
            r["use"], r["why"] = "let room", "the rent pays for repairs"
        elif r["place"] == "up" and family:
            r["use"], r["why"] = family.pop(0)
        elif r["place"] == "up":
            r["use"], r["why"] = "let room", "a clerk pays well for it"
        else:
            r["use"], r["why"] = "sitting room", "visitors are received here"
    h["left_over"] = [w["use"] for w in wishes]


def ways_out(h, start, net=None):
    """{way: doors} from one room. Stairs cost no door."""
    best, seen, todo = {}, {start: 0}, deque([start])
    net = net or network(h)
    while todo:
        at = todo.popleft()
        for y, cost in net.get(at, ()):
            n = seen[at] + cost
            if y in OUT:
                best[y] = min(best.get(y, 99), n)
            elif n < seen.get(y, 99):
                seen[y] = n
                todo.appendleft(y) if cost == 0 else todo.append(y)
    return best


def network(h):
    edges = [(d["a"], d["b"], 1) for d in h["doors"]]
    halls = sorted((r["unit"], r["floor"], r["id"]) for r in h["rooms"] if r["place"] == "hall")
    for a, b in zip(halls, halls[1:]):
        if a[0] == b[0]:
            edges.append((a[2], b[2], 0))
    net = {}
    for a, b, cost in edges:
        net.setdefault(a, []).append((b, cost))
        if b not in OUT:
            net.setdefault(b, []).append((a, cost))
    return net


def check_plan(h, ways=2):
    net = network(h)
    for r in h["rooms"]:
        w, d = r["x1"] - r["x0"], r["d1"] - r["d0"]
        if r.get("dark"):                                # bolted or walled up. The story knows why
            continue
        if not r["service"]:
            refuse(w * d >= ROOM_M2 - 0.01, "room %s has %.1f m². It needs 6", r["id"], w * d)
            refuse(min(w, d) >= ROOM_WIDE - 0.01, "room %s is %.2f m wide. It needs 2.4", r["id"], min(w, d))
        refuse(any(r["id"] in (d["a"], d["b"]) for d in h["doors"]), "room %s has no door", r["id"])
        refuse(r["use"] and r["why"], "room %s has no reason", r["id"])
        near = [k for k, n in ways_out(h, r["id"], net).items() if n <= 3]
        refuse(len(near) >= ways, "from room %s only %d way out is reached by 3 doors", r["id"], len(near))
    for a in h["rooms"]:
        for b in h["rooms"]:
            if a["id"] < b["id"] and a["floor"] == b["floor"]:
                over = min(a["x1"], b["x1"]) - max(a["x0"], b["x0"]) > 0.01 and min(a["d1"], b["d1"]) - max(a["d0"], b["d0"]) > 0.01
                refuse(not over, "rooms %s and %s lie in each other", a["id"], b["id"])
