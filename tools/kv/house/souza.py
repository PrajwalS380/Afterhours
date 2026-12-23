"""N3, D'Souza Building (chapter 47), built by hand: a narrow front part with stair hall and flats, a wing behind it, galleries, an iron
stair, a ledge. Clues, doors and ways of the first case lie in here, so every size is the one of KvLanePlan; the lane keeps its own
blocks and marks for this house and takes only the looks from here.
Own metres: x from the alley (14.2 m in the lane), d from the front into the depth, y from the ground floor."""
from common import solid
from frame import _floor
from plan import BRICK, street_at

W, DEEP, BACK, H, TOP = 12.8, 9.0, 3.86, 3.0, 9.0
T = BRICK
INNER = 3.63                                             # where the rooms of the front part end
WING = 8.1                                               # the wing begins here
HALL, A, B, B3, HIDDEN = (0.23, 3.47), (3.7, 7.9), (8.02, 12.57), (8.02, 11.12), (11.35, 12.45)
YARD = -0.365                                            # the court lies lower than the ground floor
LEAN = 0.75 / 3.4                                        # the tin falls towards the lane
under = lambda d: TOP + 2.85 + LEAN * (d - INNER)
line = lambda d: under(d) + 0.10
wing_top = lambda x: TOP - (W - x) / 12.0
STEPS, GOING, FLIGHT = 17, 0.25, 0.95


def inside(x, y, d):
    """Nobody outside sees a thing that lies here."""
    e = 0.004
    if T - e < x < W - T + e and T - e < d < INNER + e:
        return y < under(d) - 0.01
    return WING + T - e < x < W - T + e and BACK - e < d < DEEP - T + e and y < wing_top(x) - 0.2


def plan(inp, p):
    u = dict(i=0, x0=T, x1=W - T, left=True, kind="own", going=GOING, core=INNER - T, c0=T, c1=INNER, d1=INNER, back=0.0, front=INNER - T, entry=0.6, hall=(T, T + 1.9), side=(3.7, W - T), inner=T,
             sides=[("x", T, *HALL, 1), ("d", HALL[0], T, T + 0.6, 1), ("d", HALL[1], T, INNER, -1), ("x", INNER, 2.3, HALL[1], -1)])
    h = dict(units=[u], rooms=[], doors=[], windows=[], balcony=0.0, behind=0.0, left_over=[], faces=("side", "rear"))
    uses = {q["at"]: q for q in inp["rooms"]}

    def room(id_, fl, x, d0, d1, place, **more):
        q = uses.get("%d.%s" % (fl, id_), {})
        h["rooms"].append(dict(dict(id="0.%d.%s" % (fl, id_), unit=0, floor=fl, x0=x[0], x1=x[1], d0=d0, d1=d1, place=place, service=place in ("hall", "wet"), use=q.get("use", "let room"), why=q.get("why", "the rent pays for repairs")), **more))

    def door(fl, a, b, axis, at, lo, hi, high, way=None):
        h["doors"].append(dict(id="0.%d.door%d" % (fl, 1 + sum(q["floor"] == fl for q in h["doors"])), unit=0, floor=fl, a="0.%d.%s" % (fl, a), b=b if b in ("street", "back", "yard", "roof", "gallery") else "0.%d.%s" % (fl, b), axis=axis, at=at, mid=(lo + hi) / 2, w=hi - lo, h=high, way=way))

    def window(fl, id_, wall, lo, hi, sill, high):
        h["windows"].append(("0.%d.%s" % (fl, id_), "%s/%d" % (wall, fl), (lo + hi) / 2, hi - lo, sill, high))
    front, back = T / 2, INNER + T / 2
    for fl in range(4):
        top = fl == 3
        room("hall", fl, HALL, T, INNER, "hall")
        room("a", fl, A, T, INNER, "up" if fl else "street", bare=top)
        room("b", fl, B3 if top else B, T, INNER, "up" if fl else "inside", bare=top, dark=top)
        if top:
            room("hidden", fl, HIDDEN, T, INNER, "up", bare=True, dark=True)
        else:
            room("wing", fl, (WING + T, W - T), BACK, DEEP - T, "up" if fl else "wet", bare=not fl)
        if not fl:
            door(0, "hall", "street", "x", front, 2.3, 3.3, 2.1, "front")
            door(0, "a", "street", "x", front, 4.1, 7.3, 2.3, "shutter")
            door(0, "a", "b", "d", 7.96, 1.2, 2.1, 2.0)
        else:
            door(fl, "hall", "a", "d", 3.585, 1.2, 2.1, 2.0)
        if top:
            window(3, "hall", "back", 2.48, 3.28, 0.9, 1.2)
            window(3, "a", "back", 4.3, 5.2, 0.9, 1.2)
            h["way_out"] = "0.3.a.wb"                    # no bars: you climb out of it (chapter 44, 3:20)
            door(3, "b", "roof", "x", back, 8.7, 9.6, 2.05, "back")
        else:
            door(fl, "hall", "gallery" if fl else "back", "x", back, 2.48, 3.38, 2.05, "back")
            window(fl, "a", "back", 5.2, 6.2, 0.9, 1.2)
            door(fl, "b", "wing", "x", back, 8.7, 9.6, 2.05)
            door(fl, "wing", "gallery" if fl else "yard", "d", WING + T / 2, *((4.1, 5.0) if fl else (7.2, 8.1)), 2.05, "yard")
            window(fl, "wing", "rear", 9.8, 10.8, 0.9, 1.2)
        for o in inp["given"]:                           # the front as the lane's plan has it
            if o[0] == fl and o[3]:
                window(fl, "hall" if o[1] < 3.4 else "a" if o[1] < 7.9 else "b", "front", o[1], o[1] + o[2], o[3], o[4])
    # where a wire goes through a wall that has no door: the tea stall hangs on the hall, the flats B on the flats A
    h["drilled"] = [dict(unit=0, a="0.0.hall", b="0.0.a", axis="d", at=3.585, mid=2.6)] + [dict(unit=0, a="0.%d.a" % k, b="0.%d.b" % k, axis="d", at=7.96, mid=2.6) for k in (1, 2)]
    p["lines"] = {3: TOP + 2.055}                         # up here a wire has to pass below the low end of the roof
    p["back_at"] = BACK
    return h


def frame(inp, p, h):
    f = dict(solids=[], floors=[])
    ground = min(street_at(p, 0), YARD) - 0.6
    add = f["solids"].append

    def wall(id_, fl, axis, a0, a1, lo, hi, role, out=0, y1=None, **more):
        name = "%s/%s" % (id_, fl)
        fl = int(str(fl)[0])
        y0 = ground if fl == 0 else fl * H
        y1 = y1 or (fl + 1) * H
        add(solid("wall", name, "brick", *((a0, a1, y0, y1, lo, hi) if axis == "x" else (lo, hi, y0, y1, a0, a1)), axis=axis, at=(lo + hi) / 2, thick=round(hi - lo, 4), role=role, out=out, floor=fl, **more))
    low = TOP + 2.10                                     # walls that run into the depth: up to here, a triangle comes on top
    for fl in range(4):
        top = fl == 3
        d_top = low if top else None
        wall("front", fl, "x", 0, W, 0, T, "outer", -1, TOP + 2.04 if top else None)
        wall("back", fl, "x", 0, W if top else WING, INNER, BACK, "outer", 1, TOP + 2.84 if top else None)
        wall("left", fl, "d", T, INNER, 0, T, "outer", -1, d_top, long=(0, BACK))
        wall("right", fl, "d", T, INNER if top else BACK if fl == 2 else DEEP - T, W - T, W, "outer", 1, d_top, long=(0, DEEP if fl < 2 else BACK))
        wall("hall", fl, "d", T, INNER, 3.47, 3.7, "bearing", 0, d_top)
        wall("cut", fl, "d", T, INNER, 7.9, 8.02, "bearing", 0, d_top)
        if top:
            wall("newer", fl, "d", T, INNER, 11.12, 11.35, "partition", 0, d_top)
            wall("filler", fl, "d", T, INNER, 12.45, 12.57, "partition", 0, d_top)
        else:
            wall("mid", fl, "x", WING, W, INNER, BACK, "bearing")
            wall("side", fl, "d", BACK, DEEP - T, WING, WING + T, "outer", -1, wing_top(WING) - 0.2 if fl == 2 else None, long=(BACK, DEEP))
            if fl == 2:                                  # below the wing's roof
                wall("right", "2b", "d", BACK, DEEP - T, W - T, W, "outer", 1, wing_top(W) - 0.2, long=(BACK, DEEP))
            wall("rear", fl, "x", WING, W, DEEP - T, DEEP, "outer", 1, wing_top(WING) - 0.2 if fl == 2 else None)
    u = h["units"][0]
    for fl in range(1, 4):
        _floor(p, f, u, fl, "entry", T, HALL[1], T, T + 0.6, "x")
        _floor(p, f, u, fl, "beside", 2.23, HALL[1], T + 0.6, INNER, "x")
        _floor(p, f, u, fl, "lip", T, T + FLIGHT, T + 0.6, T + 0.6 + GOING, "x")
        _floor(p, f, u, fl, "a", *A, T, INNER, "d")
        _floor(p, f, u, fl, "b", *B, T, INNER, "d")
        if fl < 3:
            _floor(p, f, u, fl, "wing", WING + T, W - T, BACK, DEEP - T, "x")
    _your_floor(f)
    return f


HOLE = dict(x0=5.7, x1=6.5, d0=0.73, d1=0.97)            # below the third board from the lane window: the same as in tools/kv/room/make.py


def _your_floor(f):
    """3-A: the 14 boards you walk on are made by kv_room.gd, because one of them moves. Here lies the rough floor under them, with a hole
    9 cm deep. Two joists were cut for it long ago and hang in beams between their neighbours."""
    old = next(s for s in f["solids"] if s["kind"] == "boards" and s["id"].endswith("/3/a"))
    joists = [s for s in f["solids"] if s["kind"] == "joist" and s["id"].startswith(old["id"] + "/")]
    f["solids"].remove(old)
    a, z = HOLE["d0"] - 0.02, HOLE["d1"] + 0.02
    low, top = TOP - 0.04, TOP - 0.023
    for k, q in enumerate((dict(old, d1=HOLE["d0"]), dict(old, d0=HOLE["d1"]), dict(old, d0=HOLE["d0"], d1=HOLE["d1"], x1=HOLE["x0"]), dict(old, d0=HOLE["d0"], d1=HOLE["d1"], x0=HOLE["x1"]))):
        f["solids"].append(dict(q, id=old["id"] if not k else "%s/%d" % (old["id"], k), y0=low, y1=top))
    f["solids"].append(dict(old, id=old["id"] + "/under", x0=HOLE["x0"] - 0.03, x1=HOLE["x1"] + 0.03, d0=a, d1=z, y0=TOP - 0.125, y1=TOP - 0.112))
    left = max((s for s in joists if s["x1"] < HOLE["x0"]), key=lambda s: s["x0"])
    right = min((s for s in joists if s["x0"] > HOLE["x1"]), key=lambda s: s["x0"])
    for k, (s, by) in enumerate(((left, 0.05), (right, -0.05))):          # those two carry more now: each got a second one
        f["solids"].append(dict(s, kind="beam", id="%s/double%d" % (old["id"], k), x0=s["x0"] + by, x1=s["x1"] + by))
    for s in joists:
        if left["x0"] < s["x0"] < right["x0"]:
            f["solids"].remove(s)
            f["solids"] += [dict(s, id=s["id"] + "f", d1=a - 0.02, span=a - T), dict(s, id=s["id"] + "b", d0=z + 0.02, span=INNER - z)]
    for k, (d0, d1) in enumerate(((a - 0.05, a), (z, z + 0.05))):
        f["solids"].append(solid("beam", "%s/cut%d" % (old["id"], k), "timber", left["x1"] + 0.01, right["x0"] - 0.01, left["y0"], left["y1"], d0, d1, along="x", span=right["x0"] - left["x1"], floor=3))


def layers(l):
    """3-A was painted over the year after that night, and the wall where a door had been with it. Where the paint is off, the old room looks out."""
    l["coats"].append(dict(plaster=13.0, coats=[dict(year=1958, colour="white"), dict(year=1986, colour="pale blue"), dict(year=2004, colour="yellow"), dict(year=2016, colour="sea green")], reach=99.0, tiles=False))
    l["of"]["0.3.a"] = len(l["coats"]) - 1


def stairs(p, h):
    out, r, d0 = [], H / STEPS, T + 0.6
    far = d0 + 8 * GOING
    first, second = (T + FLIGHT + 0.1, T + 2 * FLIGHT + 0.1), (T, T + FLIGHT)
    for fl in range(3):
        y = fl * H
        s = dict(unit=0, floor=fl, kind="own", old=False, width=FLIGHT, rise=r, going=GOING, mid_x=T + 1.0, gap=GOING)
        s["steps"] = [dict(x0=first[0], x1=first[1], d0=d0 + k * GOING, d1=d0 + (k + 1) * GOING, y=y + (k + 1) * r, dir=1) for k in range(8)]
        s["steps"] += [dict(x0=second[0], x1=second[1], d0=far - (k + 1) * GOING, d1=far - k * GOING, y=y + (10 + k) * r, dir=-1) for k in range(7)]
        s["landing"] = dict(x0=T, x1=T + 2.0, d0=far, d1=INNER, y=y + 9 * r)
        s["runs"] = [dict(x=first, d0=d0, d1=far, y0=y, y1=y + 9 * r, dir=1), dict(x=second, d0=far - 7 * GOING, d1=far, y0=y + 9 * r, y1=y + H, dir=-1)]
        out.append(s)
    return out


def roof(inp, p, h):
    ridge = 4.1
    return dict(kind="tin", y=TOP, pitch=LEAN, fall=LEAN, ridge=ridge, top=line(ridge), one=False, over=0.35, behind=0.24, lap=0.15, side_lap=1.5, spouts=[], bars=[], hatches=[], rests={},
                planes=[dict(d0=ridge, d1=-0.35, y0=line(ridge), y1=line(-0.35), ends="eaves")])


def walk(b):
    p = b["plot"]
    return [[2.8, round(street_at(p, 2.8), 3), 1.8], [2.8, 0.0, -0.7], [2.8, 0.0, -3.2]]


def wear(list_):
    """Behind the wing the back wall isn't outside."""
    out = []
    for w in list_:
        if w["face"] == "back":
            if w["u"][0] > WING - 0.3 or "drum" in w["why"]:
                continue
            w = dict(w, u=(w["u"][0], min(w["u"][1], WING - 0.02)))
        out.append(w)
    return out


def draw(m, b):
    from draw import X, Y, Z, guard, mul, tin_plane
    p, l = b["plot"], b["layers"]
    # floors and bases of stone
    m.box("slab", T * 0.5, W - T * 0.5, -0.12, 0.0, T * 0.5, BACK)
    m.box("slab", WING + 0.1, W - T * 0.5, -0.12, 0.0, BACK, DEEP - T * 0.5)
    low, o = min(street_at(p, 0), YARD) - 0.5, 0.035
    for x0, x1, d0, d1 in ((-o, W + o, -o, 0.02), (-o, 0.02, 0.02, BACK), (-o, WING, BACK - 0.02, BACK + o), (WING - o, WING + 0.02, BACK, DEEP), (WING - o, W + o, DEEP - 0.02, DEEP + o), (W - 0.02, W + o, 0.02, DEEP)):
        m.box("slab", x0, x1, low, -0.03, d0, d1, shelter=0.0)
    # steps, as the lane has them
    for a, z in ((2.3, 3.3), (4.1, 7.3)):
        y = street_at(p, a)
        n = -int(y / 0.19 - 0.999)
        g = min(0.25, 1.1 / max(1, n - 1))
        for k in range(n - 1):
            at = (n - 1 - k) * g
            m.box("grindstone", a - 0.1, z + 0.1, y - 0.3 if k == 0 else y - y * k / n - 0.02, y - y * (k + 1) / n, -at, -at + g + 0.01, shelter=0.0)
    m.box("grindstone", 2.38, 3.48, YARD - 0.3, YARD / 2, BACK, BACK + 0.25, shelter=0.0)
    m.box("grindstone", WING - 0.25, WING, YARD - 0.3, YARD / 2, 7.1, 8.2, shelter=0.0)
    # brick lines at each floor
    for k in range(1, 4):
        y = k * H
        m.box("brick", 0, W, y - 0.17, y - 0.085, -0.022, 0.01, shelter=0.0)
        m.box("brick", 0, W, y - 0.085, y, -0.045, 0.01, shelter=0.0)
    # the walls of the top floor follow the roof
    of = {r["id"]: l["of"][r["id"]] for r in b["plan"]["rooms"]}
    y0 = TOP + 2.10
    for x, look, room in ((0.0, -1, None), (T, 1, "hall"), (3.47, -1, "hall"), (3.7, 1, "a"), (7.9, -1, "a"), (8.02, 1, "b"), (11.12, -1, "b"), (11.35, 1, "hidden"), (12.45, -1, "hidden"), (W, 1, None)):
        a, z = (0.0, BACK) if room is None else (T, INNER)
        pts = [(x, y0, -a), (x, y0, -z), (x, under(z), -z), (x, under(a) if a else y0 - 0.05, -a)]
        if room is None:
            m.poly("brick", pts if look > 0 else pts[::-1], mul(Z, -look), Y, 0.0)
        elif m.detail < 2:
            m.poly("coats", pts if look > 0 else pts[::-1], mul(Z, -look), Y, 1.0, alpha=[of["0.3." + room] * 32 + 2] * 4)
    # tin on rafters, falling to the lane
    if m.detail < 2:
        for k in range(15):
            x = 0.3 + (W - 0.6) * k / 14
            m.bar("beam_adze", (x, line(-0.3) - 0.1, -0.3), (x, line(4.05) - 0.1, 4.05), 0.06, 0.12, 0.8)
    for d in (-0.28, 0.9, 2.0, 3.1, 4.0):
        m.box("beam_adze", 0.02, W - 0.02, line(d) - 0.05, line(d) - 0.012, d - 0.03, d + 0.03, grain="x")
    for a, z in ((4.1, 1.8), (1.95, -0.35)):
        tin_plane(m, (-0.08, W + 0.08), (a, line(a)), (z, line(z)), True, -1, lift=0.008, flat=a > 3.0)
    # the wing's roof: rusty sheets on boards, a low edge round it where nobody jumps
    y1, y2, x2 = wing_top(W), wing_top(WING), WING - 0.12
    tin_plane(m, (BACK, DEEP + 0.12), (W, y1), (x2, wing_top(x2)), False, -1, mat="rusted_tin")
    m.poly("boards", [(WING, y2 - 0.2, -BACK), (WING, y2 - 0.2, -DEEP), (W, y1 - 0.2, -DEEP), (W, y1 - 0.2, -BACK)], X, Z, 1.0)
    for d, look in ((DEEP, -1), (DEEP - T, 1)):           # the triangle of its back wall
        pts = [(WING, y2 - 0.2, -d), (W, y2 - 0.2, -d), (W, y1 - 0.02, -d), (WING, y2 - 0.02, -d)]
        if look < 0:
            m.poly("brick", pts[::-1], mul(X, -1), Y, 0.3)
        else:
            m.poly("coats", pts, X, Y, 1.0, alpha=[of["0.2.wing"] * 32 + 2] * 4)
    m.bar("beam_adze", (x2 + 0.02, y2 - 0.11, BACK), (x2 + 0.02, y2 - 0.11, DEEP + 0.1), 0.04, 0.17, 0.2)
    m.box("brick", W - T, W, y1 - 0.2, y1 - 0.03, BACK, DEEP, shelter=0.3)
    m.box("patched_concrete", 5.6, WING, TOP - 0.2, TOP, BACK, BACK + 0.4, shelter=0.0)      # the ledge below your window
    for x in (5.8, 6.9, 7.95):
        m.bar("cast_iron", (x, TOP - 0.62, BACK), (x, TOP - 0.2, BACK + 0.34), 0.05, 0.05, 0.4)
    # galleries towards the yard
    for k in (1, 2):
        y = k * H
        for j in range(9):
            x = 2.35 + (WING - 2.4) * j / 8
            m.box("beam_adze", x - 0.04, x + 0.04, y - 0.16, y - 0.025, BACK, 4.96, grain="d", shelter=0.7)
            if j % 2 == 0:
                m.bar("beam_adze", (x, y - 0.8, BACK), (x, y - 0.15, 4.75), 0.06, 0.07, 0.7)
        m.box("boards", 2.3, WING, y - 0.025, y, BACK, 4.96, grain="x", shelter=0.3)
        m.box("beam_adze", 2.3, WING, y - 0.16, y - 0.02, 4.93, 4.97, grain="x", shelter=0.0)
        for a, z in ((2.33, WING - 0.03),) if k == 1 else ((2.33, 2.75), (3.65, WING - 0.03)):
            guard(m, a, 4.93, z, 4.93, y, s=0.2)
        guard(m, 2.33, BACK + 0.03, 2.33, 4.93, y, s=0.2, ends=False)
    # the iron stair up to 3-B
    a, z, y, r = 4.96, 5.66, 2 * H, H / STEPS
    iron = lambda *q: m.box("cast_iron", *q, shelter=0.0)
    iron(2.7, 3.7, y - 0.05, y, a, z)
    for k in range(STEPS - 1):
        iron(3.7 + k * GOING, 3.7 + (k + 1) * GOING + 0.02, y + r * (k + 1) - 0.03, y + r * (k + 1), a, z)
    end = 3.7 + (STEPS - 1) * GOING
    iron(end, WING, TOP - 0.05, TOP, a, z)
    for d in (a + 0.02, z - 0.02):
        m.bar("cast_iron", (3.6, y - 0.05, d), (end, TOP - 0.05 - r * 0.6, d), 0.035, 0.2, 0.0)
    e = z + 0.0
    m.bar("cast_iron", (2.7, y + 0.95, e), (3.7, y + 0.95, e), 0.04, 0.04, 0.0)
    m.bar("cast_iron", (3.7, y + 0.95 + r, e), (end, TOP + 0.95, e), 0.04, 0.04, 0.0)
    m.bar("cast_iron", (end, TOP + 0.95, e), (WING, TOP + 0.95, e), 0.04, 0.04, 0.0)
    m.bar("cast_iron", (2.7, y + 0.95, a), (2.7, y + 0.95, e), 0.04, 0.04, 0.0)
    for k in range(0, STEPS + 5, 1 if m.detail < 2 else 2):
        x = 2.72 + 0.25 * k
        foot = y if x < 3.7 else min(TOP, y + r * (int((x - 3.7) / GOING) + 1))
        if x < WING:
            m.pole("cast_iron", x - 0.009, x + 0.009, foot, foot + 0.95, e - 0.009, e + 0.009, 0.0)
    for x in (2.8, 5.4, 7.9):                            # it hangs on the gallery and stands on three pipes
        f = y if x < 3.7 else min(TOP, y + r * (x - 3.7) / GOING)
        m.pole("cast_iron", x - 0.03, x + 0.03, YARD - 0.1, f - 0.05, z - 0.08, z - 0.02, 0.0)
    iron(WING - 0.06, WING, TOP, TOP + 1.1, a - 0.06, a)         # gate post, and the gate that stands open
    for yy in (0.0, 1.02):
        m.bar("cast_iron", (WING, TOP - 0.05 + yy, a - 0.04), (WING + 0.66, TOP - 0.05 + yy, a - 0.04), 0.035, 0.035, 0.0)
    for k in range(7):
        x = WING + 0.05 + 0.1 * k
        m.pole("cast_iron", x - 0.008, x + 0.008, TOP - 0.05, TOP + 0.97, a - 0.048, a - 0.032, 0.0)
    # rails beside the stairs, floor by floor
    for k in range(1, 4):
        guard(m, 2.26, T + 0.6, 2.26, INNER, k * H, s=1.0)
    guard(m, T + FLIGHT + 0.13, T + 0.62, 2.2, T + 0.62, TOP)


HIDE = (0.4, 12.4, 1.2, 2.6)                             # the hiding block: only the front part has a full middle
