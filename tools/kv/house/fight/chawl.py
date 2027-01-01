"""The chawl, 32 × 14 m on three floors: thirty families' rooms round an open yard. Galleries run round it on each floor: who steps out
is seen from all the others. Walls between rooms were broken through long ago, so no room is a trap."""
from build import BRICK, CLOTH, GLASS, House, STEEL, STONE, WOOD

W, D, T, I = 32.0, 14.0, 0.40, 0.25
S = 3.6
L, R, F, B = T, W - T, T, D - T
WING = 7.0                                            # inner face of the left wing's rooms
BACK = 8.35                                           # the back wing's front wall
G = 2.0                                               # the galleries
Y0, Y1, YD = WING + I + G, W - WING - I - G, BACK - G       # the yard under the open sky
A, C = 13.65, 18.1                                    # the stair house stands between these walls
TOP = 3 * S
OUT = 1.9                                             # the balconies to the street
STAIR = BACK + I + 1.25                                # the stairs begin here: beside the door nobody is seen from outside
DOOR, HIGH = 1.3, 2.3


def make():
    h = House("chawl", W, D, 3, S)
    up = lambda f: dict(base=f * S)
    door = lambda f, a, w=DOOR: ("door", a, a + w, 0.0, HIGH, up(f))
    window = lambda f, a, w=1.3, sill=0.9: ("window", a, a + w, sill, 2.3, up(f))
    fl = range(3)
    # ------------------------------------------------ outer walls. The yard is open to the street but for a wall one can look over from upstairs
    for a, b in ((0.0, WING + I), (W - WING - I, W)):
        c = a + 1.2
        h.wall("x", 0.0, T, a, b, 0.0, TOP, [q for f in fl for q in ((door(f, c + 0.6, 1.8) if f == 0 else door(f, c + 2.2)), window(f, c + 3.2) if f == 0 else window(f, c))], outer=True)
    h.wall("x", 0.0, T, WING + I, W - WING - I, 0.0, 2.6, [("door", 12.6, 17.0, 0.0, 2.6, {}), ("door", 19.8, 21.3, 0.0, HIGH, {}), ("window", 9.4, 11.0, 0.9, 2.2, {})], outer=True)
    h.wall("d", 0.0, T, T, D - T, 0.0, TOP, [door(0, 2.6, 1.5), window(0, 10.2), window(1, 2.0), window(1, 5.2), door(1, 10.0, 1.4), window(2, 3.4), window(2, 10.2)], outer=True)
    h.wall("d", R, T, T, D - T, 0.0, TOP, [window(0, 3.2), door(0, 10.2, 1.5), window(1, 6.2), door(1, 1.9, 1.4), window(1, 10.4), door(2, 9.6, 1.4), window(2, 3.4)], outer=True)
    h.wall("x", B, T, 0.0, W, 0.0, TOP, [window(0, 2.6), door(0, 9.6, 1.6), window(0, 20.6), door(0, 27.2, 1.5), *[window(f, x) for f in (1, 2) for x in (2.8, 9.6, 21.0, 28.0)]], outer=True)
    # ------------------------------------------------ rooms to galleries, rooms to rooms
    for f in fl:
        y = f * S
        t = y + S - (0.3 if f < 2 else 0.0)
        h.wall("d", WING, I, F, BACK, y, t, [door(f, 2.0 if f != 1 else 5.6), window(f, 5.0 if f != 1 else 1.8), door(f, 7.0 if f != 1 else 7.05, 1.3) if False else window(f, 3.55, 1.1) if f == 2 else window(f, 3.7, 1.1)])
        h.wall("d", W - WING - I, I, F, BACK, y, t, [door(f, (5.4, 1.6, 2.0)[f]), window(f, (1.8, 5.0, 5.0)[f]), window(f, 3.55, 1.1)])
        h.wall("x", BACK, I, L, WING + I, y, t, [door(f, (1.2, 4.2, 2.4)[f], 1.4)])
        h.wall("x", BACK, I, W - WING - I, R, y, t, [door(f, (28.6, 26.2, 28.0)[f], 1.4)])
        h.wall("x", BACK, I, WING + I, W - WING - I, y, t, [door(f, 8.0), window(f, 11.0), door(f, 16.4, 1.6), window(f, 19.6), door(f, 22.4)])
        # between the rooms of each wing somebody broke the wall through: wide, ragged, and one fight for the whole row
        for x, d in ((WING, (11.0, 11.1, 10.9)[f]), (A, None), (C, None), (W - WING - I, 11.38)):
            h.wall("d", x, I, BACK + I, B, y, t, [("door", d, d + 2.2, 0.0, 2.45, dict(up(f), broken=1))] if d else [])
    for f in fl:                                          # beside the stair door a piece of wall: behind it one waits unseen
        h.box("wall", 16.15, 16.4, f * S, f * S + HIGH, BACK + I, BACK + I + 0.25, BRICK)
    # ------------------------------------------------ floors
    h.box("base", 0.0, W, -0.5, 0.0, 0.0, D, STONE)
    yard = (Y0, Y1, F, YD)
    for f in (1, 2):
        h.floor(f, L, R, F, B, [yard, (A + I, C, STAIR, B)])
    h.floor(3, 0.0, W, 0.0, D, [(Y0 - 0.5, Y1 + 0.5, 0.0, YD + 0.5)], name="roof")
    # ------------------------------------------------ stairs: one of stone in the middle, one of iron at the right end outside, one of wood in the yard
    for f in (0, 1):
        y, m, d = f * S, (A + I + C) / 2, STAIR
        h.flight("stone%d.1" % f, "d", d, 1, A + I, m - 0.04, y, y + S / 2, 9, 0.28)
        h.box("landing", A + I, C, y + S / 2 - 0.2, y + S / 2, d + 8 * 0.28, B, STONE)
        h.flight("stone%d.2" % f, "d", d + 8 * 0.28, -1, m + 0.04, C, y + S / 2, y + S, 9, 0.28)
        h.box("rail", m - 0.04, m + 0.04, y + 0.9, y + S + 0.9, d, d + 8 * 0.28, STEEL, holes=0.5)
    # two of iron outside: on the left up to the first floor, on the right from there to the second. No stair alone decides who gets up
    for id_, x0, x1, y, u, foot, end in (("left", -1.75, -0.05, 0.0, 4.75, None, 11.6), ("right", W + 0.05, W + 1.75, S, 3.5, 1.7, 11.2)):
        d = h.flight(id_, "d", u, 1, x0, x1, y, y + S, 20, 0.27, STEEL, 0.06)
        h.box("landing", x0, x1, y + S - 0.08, y + S, d, end, STEEL)
        edge = (x0, x0 + 0.06) if x0 < 0 else (x1 - 0.06, x1)
        h.box("rail", *edge, y + S, y + S + 1.0, d, end, STEEL, holes=0.7), h.box("rail", x0, x1, y + S, y + S + 1.0, end - 0.06, end, STEEL, holes=0.7)
        for k in range(4):
            a, b = u + k * (d - u) / 4, u + (k + 1) * (d - u) / 4
            h.box("rail", *edge, y + k * S / 4, y + (k + 1) * S / 4 + 1.0, a, b, STEEL, holes=0.7)
        if foot:
            h.box("landing", x0, x1, y - 0.08, y, foot, u, STEEL), h.box("rail", *edge, y, y + 1.0, foot, u, STEEL, holes=0.7), h.box("rail", x0, x1, y, y + 1.0, foot, foot + 0.06, STEEL, holes=0.7)
        for q in ([foot + 0.1] if foot else []) + [d + 0.1, end - 0.1]:
            h.box("post", edge[0] - 0.02, edge[1] + 0.02, 0.0, y + (0.0 if foot and q < u else S), q - 0.05, q + 0.05, STEEL)
    # ------------------------------------------------ galleries: rails with boards below, so one kneels behind them
    for f in (1, 2):
        y = f * S
        for a in ((Y0 - 0.08, Y0, F, YD), (Y1, Y1 + 0.08, F, YD), (Y0, Y1, YD, YD + 0.08), (WING + I, Y0, 0.0, 0.1), (Y1, W - WING - I, 0.0, 0.1)):
            h.box("rail", a[0], a[1], y, y + 1.05, a[2], a[3], WOOD)
    for x, d in ((Y0 - 0.12, 0.6), (Y0 - 0.12, YD + 0.12), (13.6, YD + 0.12), (18.2, YD + 0.12), (Y1 + 0.12, YD + 0.12), (Y1 + 0.12, 0.6)):
        h.box("post", x - 0.12, x + 0.12, 0.0, TOP, d - 0.12, d + 0.12, WOOD)
    # to the street each side has two wooden balconies one over the other: along them one gets from the rooms to the galleries unseen from the yard
    for x0, x1 in ((0.0, WING + I), (W - WING - I, W)):
        for f in (1, 2):
            y = f * S
            h.box("floor", x0, x1, y - 0.16, y, -OUT, 0.0, WOOD), h.box("rail", x0, x1, y, y + 1.0, -OUT, -OUT + 0.07, WOOD, holes=0.45)
            for a in ((x0, x0 + 0.07), (x1 - 0.07, x1)):
                h.box("rail", *a, y, y + 1.0, -OUT, 0.0, WOOD, holes=0.45)
        for k in range(4):
            x = x0 + 0.1 + k * (x1 - x0 - 0.2) / 3
            h.box("post", x - 0.07, x + 0.07, 0.0, TOP, -OUT, -OUT + 0.14, WOOD)
        h.box("canopy", x0 - 0.1, x1 + 0.1, TOP - 0.1, TOP, -OUT - 0.1, 0.0, WOOD)
    # ------------------------------------------------ the roof: tiles on three sides of the yard, over the stairs a tower with the water tank
    e, up_, m = 0.75, 2.1, WING + I + G
    for x0, x1 in ((-e, m + e), (W - m - e, W + e)):
        c = (x0 + x1) / 2
        h.slope(x0, c, -OUT - 0.3, D + e, TOP - 0.1, TOP + up_, stuff=STONE), h.slope(c, x1, -OUT - 0.3, D + e, TOP + up_, TOP - 0.1, stuff=STONE)
        h.gable(x0 + e, x1 - e, TOP + 0.12, up_ - 0.35, 0.0, T), h.gable(x0 + e, x1 - e, TOP + 0.12, up_ - 0.35, B, T)
    c = (YD - e + D + e) / 2
    h.slope(m / 2, W - m / 2, YD - e, c, TOP - 0.1, TOP + up_, "d", stuff=STONE), h.slope(m / 2, W - m / 2, c, D + e, TOP + up_, TOP - 0.1, "d", stuff=STONE)
    h.box("tower", A, C + I, TOP, TOP + 3.3, BACK, D, BRICK), h.box("tower", A - 0.2, C + I + 0.2, TOP + 3.3, TOP + 3.45, BACK - 0.2, D + 0.2, STONE)
    h.box("tank", A + 0.8, C - 0.6, TOP + 3.45, TOP + 5.0, BACK + 0.9, D - 1.2, STEEL)
    # ------------------------------------------------ rooms
    for f in fl:
        n = ("ground", "first", "second")[f]
        h.room(n + " left", f, L, WING, F, BACK, "home")
        h.room(n + " left back", f, L, WING, BACK + I, B, "home")
        h.room(n + " weaver", f, WING + I, A, BACK + I, B, "home")
        h.room(n + " stair", f, A + I, C, BACK + I, B, "stairs")
        h.room(n + " tailor", f, C + I, W - WING - I, BACK + I, B, "home")
        h.room(n + " right back", f, W - WING, R, BACK + I, B, "home")
        h.room(n + " right", f, W - WING, R, F, BACK, "home")
        h.room("yard" if f == 0 else n + " gallery", f, WING + I, W - WING - I, F, BACK, "yard" if f == 0 else "passage", open_=f == 0)
    things(h)
    return h


def things(h):
    p = h.put
    # yard: a well, washing stones, a water tank, a cart
    p("well", 0, 11.0, 12.6, 2.6, 4.2, 1.1, STONE), p("washing stone", 0, 17.2, 19.0, 2.2, 3.2, 1.1, STONE), p("water tank", 0, 20.6, 22.2, 4.0, 5.6, 1.9, STONE), p("hand cart", 0, 14.2, 16.4, 4.8, 6.0, 1.15, WOOD)
    p("crates", 0, 15.7, 16.8, 0.6, 1.5, 1.15, WOOD), p("barrels", 0, 23.8, 24.7, 6.6, 7.4, 1.1, WOOD), p("drums", 0, 7.6, 8.6, 3.9, 4.9, 1.1, STEEL), p("firewood", 0, 23.3, 24.6, 3.6, 4.6, 1.2, WOOD), p("crates", 0, 9.6, 10.8, 7.2, 8.2, 1.15, WOOD), p("crates", 0, 19.0, 20.2, 7.3, 8.2, 1.15, WOOD), p("crates", 0, 9.4, 10.4, 0.6, 1.5, 1.15, WOOD), p("crates", 0, 21.4, 22.6, 0.6, 1.5, 1.15, WOOD)
    for f in range(3):
        k = f % 2
        # the long rooms at the sides: a bed on edge, a cupboard, a table, trunks
        for x0, flip in ((L, False), (W - WING, True)):
            q = lambda name, a, b, d0, d1, high, stuff=WOOD, **m: p(name, f, *((x0 + a, x0 + b) if not flip else (x0 + 6.6 - b, x0 + 6.6 - a)), d0, d1, high, stuff, **m)
            q("table", 2.2 + k * 0.6, 4.0 + k * 0.6, 2.6, 3.6, 1.1, moves="tip"), q("cupboard", 3.0 - k, 4.6 - k, 5.2, 5.8, 2.0, moves="push"), q("trunk", 0.1, 1.0, 6.6, 7.6, 1.1), q("bed", 4.0 - k * 2.4, 5.8 - k * 2.4, 7.1, 8.1, 1.1), q("trunk", 5.75, 6.55, 8.65, 9.1, 1.1), q("trunk", 5.2, 6.2, 0.5, 1.3, 1.1)
            q("trunk", 0.1, 0.9, 1.5 - k * 0.6, 2.2 - k * 0.6, 1.1)
            q("trunk", 5.4, 6.4, 7.3, 8.1, 1.15) if k else q("jar", 6.0, 6.55, 7.6, 8.3, 1.1)
            if k:
                q("trunk", 4.9, 5.8, 12.85, 13.55, 1.1)
            q("sacks", 0.05, 1.5, 0.05 + F, 0.7 + F, 0.9)
            q("cupboard", 2.6 + k, 4.0 + k, 10.6, 11.2, 2.0, moves="push"), q("bed", 0.2, 1.2, 11.4, 13.0, 1.1), q("trunk", 4.4 - k * 2, 5.6 - k * 2, 12.6, 13.4, 1.1)
        p("loom", f, 9.4, 11.4, 10.4, 11.8, 1.3, WOOD), p("cloth pile", f, 11.4, 12.4, 12.5, 13.5, 1.1, CLOTH), p("cloth pile", f, 8.1, 9.1, 12.9, 13.55, 1.1, CLOTH), p("cupboard", f, 12.9, 13.5, 9.0, 10.4, 2.0, WOOD, moves="push")
        p("cloth pile", f, 9.7, 10.7, 8.7, 9.3, 1.1, CLOTH), p("trunk", f, 23.1, 24.1, 12.9, 13.5, 1.1, WOOD), p("cutting table", f, 20.4, 22.6, 10.6, 11.6, 1.1, WOOD, moves="tip"), p("cloth pile", f, 18.5, 19.5, 9.0, 10.0, 1.1, CLOTH), p("sewing table", f, 20.4, 21.6, 12.8, 13.5, 1.1, WOOD)
        if f:
            for x, d in ((7.3, 0.9), (8.5, 3.2), (7.3, 7.35), (24.0, 0.45 if k else 0.95), (22.8, 3.3), (24.0, 7.35)):
                p("water barrel", f, x, x + 0.7, d, d + 0.9, 1.3, WOOD)
            p("trunk", f, 9.5, 10.6, 7.7, 8.33, 1.3, WOOD), p("trunk", f, 21.2, 22.2, 7.7, 8.33, 1.3, WOOD), p("cupboard", f, 15.1, 16.1, 7.75, 8.33, 2.0, WOOD, moves="push"), p("cupboard", f, 18.3, 19.2, 7.75, 8.33, 2.0, WOOD, moves="push"), p("trunk", f, 12.4, 13.4, 6.45, 7.1, 1.1, WOOD)
