"""Pass 7, services (chapter 46): meter, wires, lamps, switches, tank, taps, drains. Wires find their own way along walls and
ceilings, as an electrician lays them; then every lamp is followed back to its meter, and every tap up to its tank."""
import heapq
from math import pi, sqrt

from common import Dice, refuse
from plan import street_at

SKIN, OUTSIDE = 0.012, 0.055                     # how far a wire lies off a wall, inside and outside (on cleats)
SWITCH, METER = 1.3, 1.5
KINDS = {"bulb": (450, 2700), "bright bulb": (700, 2700), "tube": (2300, 5500)}      # lumen, kelvin
near = lambda a, b, e=0.02: all(abs(p - q) <= e for p, q in zip(a, b))


class Net:
    """Places a wire can go, and the ways between them."""

    def __init__(self):
        self.ways = {}

    def join(self, a, b, kind="wall", extra=0.0):
        a, b = tuple(round(v, 4) for v in a), tuple(round(v, 4) for v in b)
        if a != b:
            n = sqrt(sum((p - q) ** 2 for p, q in zip(a, b))) + extra
            self.ways.setdefault(a, {})[b] = (n, kind)
            self.ways.setdefault(b, {})[a] = (n, kind)
        return a, b

    def way(self, a, b):
        a, b = tuple(round(v, 4) for v in a), tuple(round(v, 4) for v in b)
        todo, came, cost = [(0.0, a)], {a: None}, {a: 0.0}
        while todo:
            c, at = heapq.heappop(todo)
            if at == b:
                out = []
                while came[at]:
                    out.append((came[at], at, self.ways[at][came[at]][1]))
                    at = came[at]
                return out[::-1]
            if c > cost[at]:
                continue
            for q, (n, _) in sorted(self.ways.get(at, {}).items()):
                if c + n < cost.get(q, 1e9) - 1e-9:
                    cost[q], came[q] = c + n, at
                    heapq.heappush(todo, (c + n, q))
        return None


class Walls:
    """Asks whether a piece of wall is free of doors and windows."""

    def __init__(self, f, openings):
        self.walls = [s for s in f["solids"] if s["kind"] == "wall"]
        self.holes, self.by = {}, {}
        for w in self.walls:
            self.by.setdefault((w["floor"], w["axis"]), []).append(w)
        for o in openings:
            self.holes.setdefault(o["wall"], []).append(o)

    def beside(self, axis, at, floor):
        """Walls of a floor with a face at this place."""
        return [w for w in self.by.get((floor, axis), ()) if abs(abs(w["at"] - at) - w["thick"] / 2) < 0.03]

    def free(self, axis, at, floor, u0, u1, y0, y1, but=()):
        for w in self.beside(axis, at, floor):
            for o in self.holes.get(w["id"], ()):
                if o["id"] not in but and o["u0"] < u1 and o["u1"] > u0 and o["y0"] < y1 and o["y1"] > y0:
                    return False
        return True


def sides(p, u, r):
    """The walls of a room a wire may follow: axis, face, from, to, way into the room. Beside stairs only what a hand can reach."""
    x0, x1, d0, d1 = r["x0"], r["x1"], r["d0"], r["d1"]
    if r["place"] == "hall" and u.get("sides"):
        return u["sides"]
    if r["place"] != "hall":
        return [("x", d0, x0, x1, 1), ("x", d1, x0, x1, -1), ("d", x0, d0, d1, 1), ("d", x1, d0, d1, -1)]
    e = d0 + u["entry"]
    if u["kind"] == "turning":
        return [("x", d0, x0, x1, 1), ("d", x0, d0, e, 1), ("d", x1, d0, e, -1)]
    a, b = (("d", x0, d0, e, 1), ("d", x1, d0, d1, -1)) if u["left"] else (("d", x0, d0, d1, 1), ("d", x1, d0, e, -1))
    return [("x", d0, x0, x1, 1), a, b, ("x", d1, *((x0 + 0.95, x1) if u["left"] else (x0, x1 - 0.95)), -1)]


def spot(s, a, y, off=SKIN):
    axis, face, _, _, into = s
    return (a, y, face + into * off) if axis == "x" else (face + into * off, y, a)


def services(inp, p, h, f, openings, r):
    walls = Walls(f, openings)
    s = dict(meters=[], wires=[], lamps=[], switches=[], taps=[], tanks=[], pipes=[], ports=[])
    tin = r["kind"] == "tin"
    rooms = {q["id"]: q for q in h["rooms"]}
    H = p["storey"]
    lines = {}
    for fl in range(p["storeys"]):                       # below the lowest beam, above every door
        under = [b["y0"] for b in f["solids"] if b["kind"] in ("beam", "joist", "slab") and b["floor"] == fl + 1]
        lines[fl] = p.get("lines", {}).get(fl) or min(fl * H + H - 0.32, max(fl * H + 2.2, min(under, default=99) - 0.05))
    for u in h["units"]:
        _wires(inp, p, h, f, s, walls, u, [q for q in h["rooms"] if q["unit"] == u["i"]], rooms, lines, tin)
        _water(inp, p, h, f, s, walls, u, r, tin)
    return s


# --- light ---------------------------------------------------------------------------------------------------------------

def _wires(inp, p, h, f, s, walls, u, mine, rooms, lines, tin):
    H, t, i = p["storey"], p["t"], u["i"]
    who = "house/" + inp["id"] + ("" if len(h["units"]) == 1 else "/%d" % (i + 1))
    net, attach = Net(), {}
    names = {}
    for q in mine:
        for k, side in enumerate(sides(p, u, q)):
            attach[(q["id"], k)] = {side[2] + SKIN, side[3] - SKIN}

    def on(room, axis, face, a):
        """A point on the wire line of this wall of the room."""
        for k, side in enumerate(sides(p, u, room)):
            if side[0] == axis and abs(side[1] - face) < 0.13 and side[2] <= a <= side[3]:
                a = round(a, 4)
                attach[(room["id"], k)].add(a)
                return spot(side, a, lines[room["floor"]])
        return None

    # through the walls above doors
    for d in h["doors"] + h.get("drilled", []):
        if d["unit"] == i and d["a"] in rooms and d["b"] in rooms:
            a, b = (on(rooms[z], d["axis"], d["at"], d["mid"]) for z in (d["a"], d["b"]))
            if a and b:
                net.join(a, b, "through", 0.3)
    # up beside the stairs, where the floor of the hall is drilled
    halls = sorted((q for q in mine if q["place"] == "hall"), key=lambda q: q["floor"])
    x = u["hall"][0] if u["left"] else u["hall"][1]
    up = u["c0"] + 0.2
    if not halls:                                        # the stair is outside: then up in the corner of the front rooms
        halls, x, up = sorted((q for q in mine if q["d0"] < t + 0.01), key=lambda q: q["floor"]), u["x0"], t + 0.2
    for a, b in zip(halls, halls[1:]):
        net.join(on(a, "d", x, up), on(b, "d", x, up), "wall")
    # the meter hangs outside beside the street door, the fuses behind it
    front = next(q for q in mine if q["floor"] == 0 and q["d0"] < t + 0.01)
    door = next(d for d in h["doors"] if d["unit"] == i and d["b"] == "street")
    for half in (0.2, 0.13):
        places = [u["x0"] + half + 0.02 + 0.05 * k for k in range(int((u["x1"] - u["x0"] - 2 * half) / 0.05))]
        places = [a for a in places if walls.free("x", 0.0, 0, a - half, a + half, 0.9, lines[0] + 0.05)]
        if places:
            break
    refuse(places, "there's no wall for a meter beside the street door")
    at = min(places, key=lambda a: (abs(a - inp["meter_at"]) if "meter_at" in inp else abs(abs(a - door["mid"]) - door["w"] / 2 - 0.35), a))
    s["meters"].append(dict(id=who, unit=i, at=(at, METER, 0.0), fuses=(at, METER + 0.1, t)))
    board = on(front, "x", t, at)
    fuses = tuple(round(v, 4) for v in (at, METER + 0.1, t + SKIN))
    net.join(board, fuses, "wall")
    # the city's wire: an iron arm at the corner of the front, where no window is
    end = u["x0"] - t / 2
    high = min(p["storeys"] * H - 0.3, H + 1.7)
    arm = (round(end, 4), high, -0.4)
    pts = [(at, METER, -OUTSIDE), (at, lines[0], -OUTSIDE), (end, lines[0], -OUTSIDE), (end, high, -OUTSIDE), arm]
    if min(q["y0"] for q in f["solids"] if q["kind"] == "wall") <= lines[0]:
        s["wires"].append(dict(id=who + "/feed", kind="feed", meter="line/city", ends=("line/city", who), parts=[(a, b, "arm" if b == arm else "outside") for a, b in zip(pts, pts[1:])]))
    s["ports"].append(dict(id="line/city", at=arm, unit=i))

    # lamps and switches
    tubes, stolen = inp.get("tubes", []), inp.get("stolen")
    used = {}
    plan_ = []
    for q in mine:
        if q.get("dark"):
            continue
        fl, y = q["floor"], lines[q["floor"]]
        kind = "tube" if q["use"] in tubes else "bulb" if q["service"] else "bright bulb"
        open_above = tin and fl == p["storeys"] - 1
        small = q["service"] or kind == "tube" or open_above
        lamp = None
        if not small:
            lamp = _pendant(p, f, walls, net, on, q, y)
        if lamp is None:
            lamp = _on_wall(p, u, net, on, walls, q, y, 0.65 if kind == "tube" else 0.12, used)
        refuse(lamp, "room %s has no free place for a lamp", q["id"])
        n = names[q["id"]] = "%s/lamp/%d" % (who, len(names) + 1)
        lamp.update(id=n, room=q["id"], what=kind, lumen=KINDS[kind][0], kelvin=KINDS[kind][1], meter=who, reason=q["why"])
        s["lamps"].append(lamp)
        sw = _switch(p, h, u, net, on, walls, q, y, used)
        refuse(sw, "room %s has no free place for a switch", q["id"])
        s["switches"].append(dict(sw, id=n.replace("/lamp/", "/switch/"), lamp=n, room=q["id"]))
        plan_.append((q, lamp, s["switches"][-1]))
    # the light of one room hangs on the neighbour's meter
    thief = None
    if stolen and i == 0:
        q = next((q for q in mine if q["use"] == stolen["room"]), None)
        refuse(q and q["d0"] < t + 0.01, "the stolen wire has no room at the front to go to")
        y = lines[q["floor"]]
        a = next(a for a in [q["x0"] + 0.1 + 0.05 * k for k in range(99)] if walls.free("x", 0.0, q["floor"], a - 0.03, a + 0.03, y - 0.05, y + 0.05))
        x = 0.0 if stolen["from"] == "left" else p["w"]
        thief = dict(q=q, port=(x, round(y, 4), -SKIN), out=(round(a, 4), round(y, 4), -SKIN), inside=tuple(round(v, 4) for v in on(q, "x", t, a)), meter=stolen["meter"])
    # now that every place on every wall is known, join them along the walls
    for q in mine:
        for k, side in enumerate(sides(p, u, q)):
            y = lines[q["floor"]]
            line = sorted(attach[(q["id"], k)])
            for a, b in zip(line, line[1:]):
                if walls.free(side[0], side[1], q["floor"], a, b, y - 0.03, y + 0.03):
                    net.join(spot(side, a, y), spot(side, b, y), "wall")
    # circuits: one for each room that people live in, one for all stairs, and a wash place goes with its neighbour
    circuits = {}
    for q, lamp, sw in plan_:
        key = q["id"]
        if q["place"] == "hall":
            key = "stairs"
        elif q["service"]:
            key = next((d["a"] for d in h["doors"] if d["b"] == q["id"] and rooms.get(d["a"], {}).get("place") != "hall"), q["id"])
        circuits.setdefault(key, []).append((q, lamp, sw))
    for n, (key, list_) in enumerate(circuits.items()):
        start, meter = fuses, who
        parts = {}
        if thief and key == thief["q"]["id"]:
            start, meter = thief["inside"], thief["meter"]
            for a, b, k in ((thief["port"], thief["out"], "outside"), (thief["out"], thief["inside"], "through")):
                parts[(a, b)] = k
            s["ports"].append(dict(id=meter, at=thief["port"], unit=i))
            for q, lamp, _ in list_:
                lamp["meter"] = meter
        for q, lamp, sw in list_:
            for a, b in ((start, sw["at"]), (sw["at"], lamp["wire"])):
                way = net.way(a, b)
                refuse(way is not None, "no way for a wire to the lamp in %s", q["id"])
                for x, z, k in way:
                    if (z, x) not in parts:
                        parts[(x, z)] = k
        s["wires"].append(dict(id="%s/wire/%d" % (who, n + 1), kind="house", meter=meter, ends=[meter] + [z for _, l, w in list_ for z in (l["id"], w["id"])], parts=[(a, b, k) for (a, b), k in parts.items()]))


def _below(f, fl, x, d):
    """The lowest thing of the ceiling at a place, and which way its joists lie."""
    got = [b for b in f["solids"] if b["floor"] == fl + 1 and b["kind"] in ("joist", "slab", "beam", "boards") and b["x0"] - 0.21 < x < b["x1"] + 0.21 and b["d0"] - 0.21 < d < b["d1"] + 0.21]
    joists = [b for b in got if b["kind"] == "joist"]
    beam = any(b["kind"] == "beam" for b in got)
    return (min(b["y0"] for b in joists or got) if got else None), (joists[0]["along"] if joists else ""), beam


def _pendant(p, f, walls, net, on, q, y):
    """A bulb on its cord in the middle of the room. Its wire crosses the joists, so each of them holds it."""
    for dx, dd in ((0, 0), (0.45, 0.45), (-0.45, -0.45), (0.7, 0), (0, 0.7)):
        x, d = (q["x0"] + q["x1"]) / 2 + dx, (q["d0"] + q["d1"]) / 2 + dd
        top, along, beam = _below(f, q["floor"], x, d)
        if top is None or beam:
            continue
        top -= SKIN
        if along == "x" or (along == "" and q["d1"] - q["d0"] < q["x1"] - q["x0"]):
            axis, faces, m = "x", (q["d0"], q["d1"]), x
        else:
            axis, faces, m = "d", (q["x0"], q["x1"]), d
        face = next((z for z in faces if walls.free(axis, z, q["floor"], m - 0.03, m + 0.03, y - 0.03, top)), None)
        a = on(q, axis, face, m) if face is not None else None
        if a is None:
            continue
        up = (a[0], round(top, 4), a[2])
        rose = (round(x, 4), round(top, 4), round(d, 4))
        net.join(a, up, "wall")
        net.join(up, rose, "ceiling")
        cord = 0.45
        return dict(at=(rose[0], max(q["floor"] * p["storey"] + 2.05, top - cord), rose[2]), wire=rose, hangs="cord", way=(0, -1, 0))
    return None


def _on_wall(p, u, net, on, walls, q, y, half, used):
    """Under the wire line, away from doors, as near to the middle of a wall as it gets."""
    best = None
    ly = y - 0.14
    for k, side in enumerate(sides(p, u, q)):
        a = side[2] + half + 0.05
        while a <= side[3] - half - 0.05:
            if walls.free(side[0], side[1], q["floor"], a - half, a + half, ly - 0.08, y + 0.03) and all(abs(a - z) > half + 0.12 for z in used.get((q["id"], k), ())):
                score = abs(a - (side[2] + side[3]) / 2) / (side[3] - side[2]) + (0.2 if side[3] - side[2] < 1.6 else 0)
                if best is None or score < best[0] - 1e-9:
                    best = (score, k, side, a)
            a += 0.05
    if not best:
        return None
    _, k, side, a = best
    used.setdefault((q["id"], k), []).append(a)
    top = on(q, side[0], side[1], a)
    low = spot(side, round(a, 4), ly)
    low = tuple(round(v, 4) for v in low)
    net.join(top, low, "wall")
    way = (0, 0, side[4]) if side[0] == "x" else (side[4], 0, 0)
    return dict(at=tuple(c + w * 0.08 for c, w in zip(low, way)), wire=low, hangs="wall", way=way)


def _switch(p, h, u, net, on, walls, q, y, used):
    """Beside the door, 1.3 m up. If there's no wall beside it, as near as it gets."""
    base = q["floor"] * p["storey"]
    doors = [d for d in h["doors"] if q["id"] in (d["a"], d["b"])]
    d = next((d for d in doors if d["b"] == "street"), doors[0])
    dx, dz = (d["mid"], d["at"]) if d["axis"] == "x" else (d["at"], d["mid"])
    could = []
    for k, side in enumerate(sides(p, u, q)):
        a = side[2] + 0.1
        while a <= side[3] - 0.1:
            x, _, z = spot(side, a, 0)
            could.append((sqrt((x - dx) ** 2 + (z - dz) ** 2), k, side, a))
            a += 0.05
    could.sort(key=lambda c: c[0])
    best = next((c for c in could if walls.free(c[2][0], c[2][1], q["floor"], c[3] - 0.08, c[3] + 0.08, base + SWITCH - 0.12, y + 0.03)
                 and all(abs(c[3] - z) > 0.2 for z in used.get((q["id"], c[1]), ()))), None)
    if not best:
        return None
    _, k, side, a = best
    used.setdefault((q["id"], k), []).append(a)
    at = tuple(round(v, 4) for v in spot(side, a, base + SWITCH))
    net.join(on(q, side[0], side[1], a), at, "wall")
    return dict(at=at, way=(0, 0, side[4]) if side[0] == "x" else (side[4], 0, 0))


# --- water ---------------------------------------------------------------------------------------------------------------

def _water(inp, p, h, f, s, walls, u, r, tin):
    """A tank up high, taps below it, and every drain down to the yard. All pipes go down the back."""
    H, t, D, i = p["storey"], p["t"], p["d"], u["i"]
    mine = [q for q in h["rooms"] if q["unit"] == i and q["d1"] > D - t - 0.01]
    want = [q for q in mine if q["place"] == "wet" or (q["use"] == "kitchen" and inp["income"] >= 3)]
    who = "%s/%d" % (inp["id"], i + 1)
    taps = []
    for q in want:
        base = q["floor"] * H
        ends = ((q["x0"], 1), (q["x1"], -1)) if u["left"] else ((q["x1"], -1), (q["x0"], 1))
        for c, s_, half in [(c, s_, 0.15) for c, s_ in ends] + [(c, s_, 0.05) for c, s_ in ends]:
            x = c + s_ * (half + 0.01)
            if walls.free("x", D - t, q["floor"], x - half, x + half, base, base + 2.55) and all(walls.free("x", D, fl, x - 0.08, x + 0.08, fl * H - 0.1, fl * H + H) for fl in range(q["floor"])):
                taps.append(dict(id="%s/tap/%d" % (who, len(taps) + 1), room=q["id"], at=(x, base + 1.0, D - t - 0.03), floor=q["floor"], litres_a_minute=6))
                break
        else:
            refuse(q["place"] != "wet", "the wash place %s has no wall for a tap", q["id"])
    if not taps:
        return
    P = lambda id_, what, ends_, pts, r_: s["pipes"].append(dict(id=id_, what=what, ends=ends_, points=[tuple(round(v, 4) for v in q) for q in pts], r=r_))
    s["taps"] += taps
    if not tin:
        tank, side, top = _roof_place(p, r, u)
        x = u["x0"] - 0.06 if side < 0 else u["x1"] + 0.06
        tank.update(id=who + "/tank", unit=i, litres=750, filled="from the city, twice a day")
        s["tanks"].append(tank)
        tx, ty, td = tank["at"]
        out = D + 0.03
        if tank["on"] == "roof":
            y = top(D - 0.2) + 0.05
            down = [(tx, ty + 0.06, td), (tx, top(td) + 0.05, td), (tx, y, D - 0.2), (x, y, D - 0.2), (x, y, out)]
        else:                                            # from the stair cabin over its edge, then along the parapet
            y, z = tank["foot"] + 0.05, top(D) + 0.6
            down = [(tx, ty + 0.06, td), (tx, y, td), (tx, y, D + 0.28), (tx, z, D + 0.28), (tx, z, out), (x, z, out)]
        low = min(q["floor"] * H + 2.5 for q in taps)
        P(who + "/down", "supply", (tank["id"], who + "/down"), down + [(x, low, out)], 0.017)
        for q in taps:
            y = q["floor"] * H + 2.5
            tapx = q["at"][0]
            P(q["id"] + "/pipe", "supply", (who + "/down", q["id"]), [(x, y, out), (tapx, y, out), (tapx, y, q["at"][2]), q["at"]], 0.012)
        # the city's pipe goes up beside it
        k = 0.05 if x > tx else -0.05
        fill = [(a_ + k, b_ + (0.05 if n > 1 else 0.0), c_ + (0.0 if n < len(down) - 1 else 0.02)) for n, (a_, b_, c_) in enumerate(down)][2:]
        P(who + "/city", "city", ("line/water", tank["id"]), [(x + k, street_at(p, x) - 0.1, out + 0.02), *fill[::-1], (fill[0][0], fill[0][1], td + tank["r"] + 0.04), (fill[0][0], ty + tank["h"] - 0.1, td + tank["r"] + 0.04), (fill[0][0], ty + tank["h"] - 0.1, td)], 0.013)
    else:
        q = taps[0]
        x, y, d = q["at"]
        above = next((z for z in h["rooms"] if z["unit"] == i and z["floor"] == q["floor"] + 1 and z["x0"] - 0.01 <= x <= z["x1"] + 0.01 and z["d1"] > D - t - 0.01), None)
        if above:                                        # a drum in the room above, filled with buckets
            side = 1 if x < (above["x0"] + above["x1"]) / 2 else -1
            best = [a for a in [above["x0"] + 0.36 + 0.05 * k for k in range(int((above["x1"] - above["x0"] - 0.7) / 0.05))]
                    if walls.free("x", D - t, above["floor"], a - 0.4, a + 0.4, above["floor"] * H, above["floor"] * H + 0.85)]
            refuse(best, "the room above the wash place has no wall for a drum")
            tx = min(best, key=lambda a: abs(a - x))
            tank = dict(id=who + "/tank", unit=i, at=(tx, above["floor"] * H + 0.14, D - t - 0.36), r=0.29, h=0.88, litres=200, kind="drum", stand="bricks", foot=above["floor"] * H, filled="with buckets, twice a day")
            y1 = above["floor"] * H + 0.18
            P(q["id"] + "/pipe", "supply", (tank["id"], q["id"]), [(tx, y1, tank["at"][2]), (tx, y1, d), (x, y1, d), (x, y, d)], 0.012)
        else:                                            # one floor only: a drum on a pillar in the yard
            ground = street_at(p, x)
            tank = dict(id=who + "/tank", unit=i, at=(x, 1.75, D + 0.42), r=0.29, h=0.88, litres=200, kind="drum", stand="pillar", foot=ground, filled="with buckets, twice a day")
            P(q["id"] + "/pipe", "supply", (tank["id"], q["id"]), [(x, 1.79, D + 0.42), (x, 1.79, d), (x, y, d)], 0.012)
        s["tanks"].append(tank)
        room = next(z for z in h["rooms"] if z["id"] == q["room"])
        s["tanks"].append(dict(id=who + "/drum", unit=i, at=(x + (0.2 if x < (room["x0"] + room["x1"]) / 2 else -0.2), q["floor"] * H, d - 0.33), r=0.29, h=0.88, litres=200, kind="drum", stand="", foot=q["floor"] * H, filled="from the tap"))
        for q in taps[1:]:
            s["taps"].remove(q)                          # carried in buckets
        taps = taps[:1]
    for q in taps:                                       # a drain through the wall, then down
        x, _, d = q["at"]
        base = q["floor"] * H
        ground = street_at(p, x) - 0.03
        P(q["id"] + "/drain", "drain", (q["id"], "yard"), [(x + 0.0, base + 0.03, d - 0.1), (x, base + 0.01, D + 0.07), (x, ground, D + 0.07)], 0.05)


def _roof_place(p, r, u):
    """The nearest free place to the back corner of a flat roof, and a way for the pipe that crosses no cabin."""
    q = r["planes"][0]
    top = lambda d: q["y1"] + r["fall"] * (q["d1"] - d)
    hit = lambda x0, x1, d0, d1: any(c["x0"] - 0.05 < x1 and c["x1"] + 0.05 > x0 and c["d0"] - 0.05 < d1 and c["d1"] + 0.05 > d0 for c in r["cabins"])
    best = None
    for side in (-1, 1):
        px = u["x0"] - 0.06 if side < 0 else u["x1"] + 0.06
        for a in range(8, 40, 2):
            for b in range(9, 60, 3):
                x, d = (u["x0"] + a / 10 if side < 0 else u["x1"] - a / 10), p["d"] - b / 10
                if not u["x0"] + 0.6 < x < u["x1"] - 0.6 or d < 0.9 or hit(x - 0.62, x + 0.62, d - 0.62, d + 0.62):
                    continue
                if hit(x - 0.02, x + 0.02, d, p["d"]) or hit(min(px, x), max(px, x), p["d"] - 0.22, p["d"]):
                    continue
                score = a + b + (0 if (side < 0) == u["left"] else 3)
                if best is None or score < best[0]:
                    best = (score, x, d, side)
    if not best:                                         # a small roof: on top of the stair cabin
        c = next(c for c in r["cabins"] if c["unit"] == u["i"])
        x, d = (c["x0"] + c["x1"]) / 2, c["d1"] - 0.65
        refuse(p["d"] - c["d1"] < 0.05, "the roof has no place for a water tank")
        return dict(at=(x, c["y1"] + 0.5, d), r=0.5, h=1.0, kind="tank", stand="bricks", foot=c["y1"] + 0.1, on="cabin"), -1 if u["left"] else 1, top
    _, x, d, side = best
    return dict(at=(x, top(d) + 0.4, d), r=0.5, h=1.0, kind="tank", stand="bricks", foot=top(d), on="roof"), side, top


# --- rules ---------------------------------------------------------------------------------------------------------------

def check_services(p, f, openings, s):
    walls = Walls(f, openings)
    meters = {m["id"]: m for m in s["meters"]}
    ports = {q["id"] for q in s["ports"]}
    things = {}
    for m in s["meters"]:
        things[m["id"]] = [(m["at"][0], m["at"][1], -OUTSIDE), (m["fuses"][0], m["fuses"][1], m["fuses"][2] + SKIN)]
    for q in s["ports"]:
        things.setdefault(q["id"], []).append(q["at"])
    for l in s["lamps"]:
        things[l["id"]] = [l["wire"]]
    for w in s["switches"]:
        things[w["id"]] = [w["at"]]
    everything = [a for v in things.values() for a in v]
    touching = f["solids"]
    asked = set()                                        # many wires share a piece of wall
    for w in s["wires"]:
        count = {}
        for a, b, _ in w["parts"]:
            for q in (a, b):
                count[q] = count.get(q, 0) + 1
        for q, n in count.items():
            refuse(n > 1 or any(near(q, z) for z in everything), "%s ends in the air at %.2f, %.2f, %.2f", w["id"], *q)
        for a, b, kind in w["parts"]:
            if kind in ("arm", "through") or (a, b) in asked:
                continue
            asked.add((a, b))
            n = max(1, round(sqrt(sum((x - y) ** 2 for x, y in zip(a, b))) / 0.1))
            box = [(min(a[j], b[j]) - 0.08, max(a[j], b[j]) + 0.08) for j in range(3)]
            close = [z for z in touching if z["x0"] < box[0][1] and z["x1"] > box[0][0] and z["y0"] < box[1][1] and z["y1"] > box[1][0] and z["d0"] < box[2][1] and z["d1"] > box[2][0]]
            loose, e = 0, OUTSIDE + 0.01 if kind == "outside" else 0.03
            for k in range(n + 1):
                x, y, d = (a[j] + (b[j] - a[j]) * k / n for j in range(3))
                held = any(z["x0"] - e <= x <= z["x1"] + e and z["y0"] - e <= y <= z["y1"] + e and z["d0"] - e <= d <= z["d1"] + e for z in close)
                loose = 0 if held else loose + 1
                refuse(loose <= 5, "%s hangs free at %.2f, %.2f, %.2f", w["id"], x, y, d)
            axis = "x" if abs(b[0] - a[0]) > 0.001 else "d" if abs(b[2] - a[2]) > 0.001 else ""
            if kind == "wall" and axis:
                for wall in close:
                    t = a[2] if axis == "x" else a[0]
                    if wall["kind"] == "wall" and wall["axis"] == axis and abs(abs(wall["at"] - t) - wall["thick"] / 2) < 0.03:
                        u0, u1 = sorted((a[0], b[0]) if axis == "x" else (a[2], b[2]))
                        for o in walls.holes.get(wall["id"], ()):
                            refuse(not (o["u0"] < u1 - 0.01 and o["u1"] > u0 + 0.01 and o["y0"] < a[1] < o["y1"]), "%s hangs across %s", w["id"], o["id"])
    for l in s["lamps"]:                                 # followed back, part by part
        refuse(l["meter"] in meters or l["meter"] in ports, "%s has no meter", l["id"])
        goals = things[l["meter"]]
        ok = False
        for w in s["wires"]:
            if l["id"] not in w["ends"]:
                continue
            net = {}
            for a, b, _ in w["parts"]:
                net.setdefault(a, []).append(b)
                net.setdefault(b, []).append(a)
            seen = {q for q in net if near(q, l["wire"])}
            todo = list(seen)
            while todo:
                at = todo.pop()
                ok = ok or any(near(at, g) for g in goals)
                for q in net[at]:
                    if q not in seen:
                        seen.add(q)
                        todo.append(q)
        refuse(ok, "%s has no wire to its meter", l["id"])
    fed = {w["ends"][1] for w in s["wires"] if w["kind"] == "feed" and w["ends"][0] in ports}
    for m in meters:
        refuse(m in fed, "the meter %s gets no current", m)
    tanks = {q["id"]: q for q in s["tanks"]}
    supply = {}
    for q in s["pipes"]:
        if q["what"] == "supply":
            supply[q["ends"][1]] = q["ends"][0]
    for q in s["taps"]:
        at, n = q["id"], 0
        while at in supply and n < 9:
            at, n = supply[at], n + 1
        refuse(at in tanks, "%s hangs on no tank", q["id"])
        refuse(tanks[at]["at"][1] >= q["at"][1] + 0.3, "%s is at %.2f m, its tank only at %.2f. Water doesn't climb", q["id"], q["at"][1], tanks[at]["at"][1])
        refuse(any(z["what"] == "drain" and z["ends"][0] == q["id"] for z in s["pipes"]), "%s has no drain", q["id"])
    for q in s["pipes"]:
        if q["what"] == "drain":
            ys = [z[1] for z in q["points"]]
            refuse(all(b < a for a, b in zip(ys, ys[1:])), "%s doesn't fall all the way", q["id"])
            x = q["points"][-1][0]
            refuse(ys[-1] <= street_at(p, x) + 0.01, "%s ends %.2f m above the ground", q["id"], ys[-1] - street_at(p, x))


def _glow(b, l):
    """Where the light of a lamp on a wall comes from: a hand from the wall, or it burns a white hole into the plaster."""
    x, y, d = l["at"]
    if l["hangs"] == "cord":
        return x, y, d
    near = lambda r: max(r["x0"] - x, x - r["x1"], r["d0"] - d, d - r["d1"], 0.0) + (0.0 if r["floor"] == int(y / b["plot"]["storey"]) else 9.0)
    r = min((q for q in b["plan"]["rooms"] if "x0" in q), key=near)
    far = lambda v, lo, hi: min(max(v, lo + 0.4), hi - 0.4) if hi - lo > 0.8 else (lo + hi) / 2
    return far(x, r["x0"], r["x1"]), y - 0.1, far(d, r["d0"], r["d1"])


def lamps(b):
    """The lamps for contract 4 and for the light calculator."""
    out = []
    for l in b["services"]["lamps"]:
        out.append(dict(id=l["id"], group="house", kelvin=l["kelvin"], lumen=l["lumen"], reach=round(min(30.0, sqrt(l["lumen"] / (4 * pi) / 0.03)), 1), shadow=l["hangs"] == "cord",
                        reason=l["reason"], meter=l["meter"], what=l["what"], at=[round(l["at"][0], 3), round(l["at"][1], 3), round(-l["at"][2], 3)], glow=[round(v * s, 3) for v, s in zip(_glow(b, l), (1, 1, -1))]))
    return out
