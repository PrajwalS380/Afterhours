"""The cinema, 30 × 44 m: a foyer with a stair on each side, the big hall under its balcony, and behind the screen a stage with a
bridge over it. Above, one can go all the way round: balcony, a narrow walk along each wall, the rooms behind the stage."""
from build import BRICK, CLOTH, House, STEEL, STONE, WOOD

W, D, T, I = 30.0, 44.0, 0.50, 0.40
S = 4.6
L, R, F, B = T, W - T, T, D - T
G = 10.0                                              # the wall between foyer and hall
H = 34.0                                              # the wall the screen hangs in
TOP = 9.4
HIGH = 2.6
BALCONY = 17.4                                        # where the balcony ends
WALK = 2.3                                            # how wide the walks along the walls are
A1, A2 = 9.4, 20.2                                    # the walls of the projection room
C1, C2 = 7.0, 22.6                                    # the walls beside the stage
V1, V2 = 7.2, 22.4                                    # the walls between foyer and stair lobbies
RISE = 2.6
RUN = 21 * 0.27


def make():
    h = House("cinema", W, D, 2, S, 0.25)
    door = lambda a, w=1.8, **m: ("door", a, a + w, 0.0, HIGH, m)
    window = lambda a, w=1.8, sill=0.9, **m: ("window", a, a + w, sill, 2.7, m)
    up = dict(base=S)
    h.wall("x", 0.0, T, 0.0, W, 0.0, TOP, [door(5.0), window(7.6, 1.6), door(11.4, 2.4), door(16.2, 2.4), window(20.8, 1.6), door(23.2),
           *[window(x, 2.2, **up) for x in (3.4, 7.0, 10.6, 13.9, 17.2, 20.8, 24.4)]], outer=True)
    h.wall("x", B, T, 0.0, W, 0.0, TOP, [door(4.6), ("shutter", 12.6, 16.6, 0.0, 3.6, dict(down=0.8)), window(19.2), door(23.6),
           *[window(x, **up) for x in (3.6, 10.0, 18.2, 24.6)]], outer=True)
    sides = [window(1.2, 1.2), door(13.2), door(21.2), window(25.4), door(30.6), door(42.0, 1.4), *[window(x, **up) for x in (8.3, 12.4, 15.8, 20.4, 25.0, 29.6, 34.7)]]
    for x, side in ((0.0, "l"), (R, "r")):
        h.wall("d", x, T, T, D - T, 0.0, TOP, sides, outer=True)
    h.wall("x", G, I, L, R, 0.0, TOP, [door(3.4, 2.2), door(13.6, 2.8), door(24.4, 2.2), *[("door", x, x + 1.8, 0.0, HIGH, up) for x in (4.6, 23.6)],
           ("door", 10.0, 11.6, 0.0, HIGH, up), ("window", 13.4, 14.4, 1.1, 2.2, up), ("window", 15.8, 16.8, 1.1, 2.2, up)])
    h.wall("x", H, I, L, R, 0.0, TOP, [door(3.2), *[("door", x, x + 4.0, 0.0, 7.0, {}) for x in (9.0, 13.0, 17.0)], door(25.0), ("door", L + 0.3, L + 1.95, 0.0, HIGH, up), ("door", R - 1.95, R - 0.3, 0.0, HIGH, up)])
    for x in (V1, V2):                                    # a lobby for each stair: in one open foyer every third takedown of a fight fell
        h.wall("d", x, I, F, G, 0.0, S, [door(1.0, 2.2), ("window", 4.6, 6.2, 0.9, 2.2, {}), door(7.0, 2.2)])
    for x in (A1, A2):
        h.wall("d", x, I, F, G, S, TOP, [("door", 7.4, 9.2, 0.0, HIGH, up), ("window", 2.4, 4.0, 0.9, 2.2, up)])
    for x in (C1, C2):
        h.wall("d", x, I, H + I, B, 0.0, TOP, [door(35.0), door(41.2), ("door", 40.0, 41.8, 0.0, HIGH, up), ("window", 36.2, 37.8, 0.9, 2.2, up)])
    # ------------------------------------------------ floors
    h.box("base", 0.0, W, -0.5, 0.0, 0.0, D, STONE)
    for x0, x1, v in ((L, A1, (L, L + 1.95, 2.3, 2.3 + RUN)), (A1, A2 + I, None), (A2 + I, R, (R - 1.95, R, 2.3, 2.3 + RUN))):
        h.floor(1, x0, x1, F, G, [v] if v else [])
    h.floor(1, L, R, G + I, BALCONY)
    for x0 in (L, R - WALK):
        h.floor(1, x0, x0 + WALK, BALCONY, H, stuff=WOOD, thick=0.2)
    for x0, x1, v in ((L, C1, (L, L + 1.95, 36.2, 36.2 + RUN)), (C2 + I, R, (R - 1.95, R, 36.2, 36.2 + RUN))):
        h.floor(1, x0, x1, H + I, B, [v], stuff=WOOD, thick=0.2)
    h.box("floor", C1 + I, C2, S - 0.14, S, 39.9, 41.9, STEEL)                                    # the bridge: where the scenery was pulled up
    h.floor(2, 0.0, W, 0.0, D, name="roof", y=TOP + RISE + 0.1, thick=0.1, stuff=STEEL)
    for a, b, ya, yb in ((-0.4, W / 2, TOP, TOP + RISE), (W / 2, W + 0.4, TOP + RISE, TOP)):
        h.slope(a, b, 0.3, D + 0.4, ya, yb)
    for d in (4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 28.0, 32.0, 36.0, 40.0):
        h.beam((0.3, TOP, d), (W - 0.3, TOP, d), 0.2, STEEL), h.beam((0.3, TOP, d), (W / 2, TOP + RISE - 0.1, d), 0.14, STEEL), h.beam((W - 0.3, TOP, d), (W / 2, TOP + RISE - 0.1, d), 0.14, STEEL)
    h.gable(0.0, W, TOP, RISE, B, T)
    for x0, x1, y in ((0.0, W, 10.6), (6.0, 24.0, 11.8), (11.0, 19.0, 13.2)):                      # the front stands higher than the roof, in steps
        h.box("parapet", x0, x1, TOP if y < 11 else y - 1.3, y, 0.0, T, BRICK)
    # ------------------------------------------------ outside: the big roof over the doors, a tin one along each side. From the windows one drops onto them, and then down
    h.box("canopy", 9.0, 21.0, 3.6, 3.85, -3.0, 0.0, STEEL)
    for x in (9.4, 20.6):
        h.box("post", x - 0.1, x + 0.1, 0.0, 3.6, -2.8, -2.6, STEEL)
    for x0, x1, p in ((-2.2, 0.0, -2.0), (W, W + 2.2, W + 1.9)):
        h.box("canopy", x0, x1, 3.4, 3.5, 12.4, 27.4, STEEL)
        for d in (12.6, 17.6, 22.4, 27.1):
            h.box("post", p, p + 0.1, 0.0, 3.4, d, d + 0.1, STEEL)
    # ------------------------------------------------ stairs
    for id_, c0, u in (("foyer left", L, 2.3), ("foyer right", R - 1.9, 2.3), ("stage left", L, 36.2), ("stage right", R - 1.9, 36.2)):
        front = u < 10
        h.flight(id_, "d", u, 1, c0, c0 + 1.9, 0.0, S, 22, 0.27, STONE if front else WOOD, 0.2 if front else 0.08)
        edge = L + 1.95 if c0 < 5 else R - 2.03
        h.box("rail", edge, edge + 0.08, S, S + 1.0, u, u + RUN - 0.1, WOOD, holes=0.4), h.box("rail", *sorted((edge, L if c0 < 5 else R)), S, S + 1.0, u - 0.08, u, WOOD, holes=0.4)
        h.box("rail", edge, edge + 0.08, 1.4, S - 0.2, u + 1.6, u + RUN - 0.1, WOOD, holes=0.6)
    # ------------------------------------------------ rails and posts
    h.box("rail", L + WALK, R - WALK, S, S + 1.0, BALCONY - 0.12, BALCONY, WOOD)                     # closed, of wood: whoever crouches is hidden
    for x in (L + WALK - 0.08, R - WALK):
        h.box("rail", x, x + 0.08, S, S + 1.0, BALCONY, H, WOOD, holes=0.5)
    for d in (39.9, 41.82):
        h.box("rail", C1 + I, C2, S, S + 1.0, d, d + 0.08, STEEL, holes=0.5)
    for x in (6.0, 12.0, 18.0, 24.0):
        h.box("post", x - 0.16, x + 0.16, 0.0, S - 0.25, BALCONY - 0.7, BALCONY - 0.38, STEEL)
    for x in (L + WALK - 0.2, R - WALK + 0.04):
        for d in (21.6, 25.8, 30.0):
            h.box("post", x, x + 0.16, 0.0, S - 0.2, d, d + 0.16, STEEL)
    h.box("screen", 9.6, 20.4, 2.3, 6.9, H + 0.18, H + 0.2, CLOTH)                                   # one walks under it, and is seen as a shadow on it
    h.box("apron", 8.2, 21.8, 0.0, 0.4, 31.8, H, WOOD)
    # ------------------------------------------------ rooms
    h.room("left lobby", 0, L, V1, F, G, "shop"), h.room("foyer", 0, V1 + I, V2, F, G, "hall"), h.room("right lobby", 0, V2 + I, R, F, G, "shop"), h.room("hall", 0, L, R, G + I, H, "hall"), h.room("stage", 0, C1 + I, C2, H + I, B, "hall")
    h.room("balcony", 1, L, R, G + I, BALCONY, "room")
    h.room("left walk", 1, L, L + WALK, BALCONY, H, "passage"), h.room("right walk", 1, R - WALK, R, BALCONY, H, "passage"), h.room("bridge", 1, C1 + I, C2, 39.9, 41.9, "passage")
    h.room("tea room", 1, L, A1, F, G, "room"), h.room("projection", 1, A1 + I, A2, F, G, "room"), h.room("office", 1, A2 + I, R, F, G, "room")
    for (lower, upper), a, b in ((("dressing room", "wardrobe"), L, C1), (("paint store", "poster room"), C2 + I, R)):
        h.room(lower, 0, a, b, H + I, B, "shop"), h.room(upper, 1, a, b, H + I, B, "room")
    things(h)
    return h


def things(h):
    p = h.put
    crate = lambda f, x, d, w=1.3, l=1.0, high=1.1: p("crates", f, x, x + w, d, d + l, high, WOOD)
    seats = lambda f, x0, x1, d, up=0.0: p("seats", f, x0, x1, d, d + 0.65, 1.0, WOOD, up=up)
    # foyer: two ticket counters, benches, the sweets, pillars
    p("counter", 0, 8.4, 10.4, 2.3, 3.1, 1.1, WOOD), p("counter", 0, 19.6, 21.6, 2.3, 3.1, 1.1, WOOD), p("counter", 0, 13.0, 17.0, 5.4, 6.3, 1.1, WOOD)
    for x in (11.2, 18.8):
        h.box("pillar", x - 0.25, x + 0.25, 0.0, S - 0.25, 6.6, 7.1, BRICK)
    p("bench", 0, 9.0, 11.2, 9.2, 9.9, 1.0, WOOD), p("bench", 0, 18.8, 21.0, 9.2, 9.9, 1.0, WOOD), crate(0, 3.2, 1.0), crate(0, 25.6, 1.0), crate(0, 3.2, 6.0, 1.0), crate(0, 25.8, 6.0, 1.0), crate(0, 14.2, 1.6, 1.4), crate(0, 11.9, 8.0, 1.2), crate(0, 16.9, 8.0, 1.2), crate(0, 3.8, 7.4, 1.0), crate(0, 25.2, 7.4, 1.0), crate(0, 5.1, 3.3, 1.0, 0.9), crate(0, 23.9, 3.3, 1.0, 0.9), crate(0, 8.8, 7.7, 1.0, 0.9), crate(0, 20.2, 7.7, 1.0, 0.9), crate(0, 5.9, 5.2, 1.0, 0.9), crate(0, 23.1, 5.2, 1.0, 0.9), crate(0, 0.6, 0.6, 1.1, 0.8), crate(0, 28.3, 0.6, 1.1, 0.8)
    for a in (L, R - 1.9):                                       # under the stairs
        p("locker", 0, a, a + 1.9, 4.9, 7.97, 1.85, WOOD)
        p("locker", 0, a, a + 1.9, 38.8, 41.87, 1.9, WOOD)
    for a, sg in ((0.6, 1), (29.4, -1)):
        crate(0, a + 0.9 if sg > 0 else a - 1.9, 9.1, 1.0, 0.8)
    # hall: rows with two ways between and one along each wall; some were pulled out
    for d, kinds in ((13.7, "=-="), (15.4, "-=-"), (18.6, "=-="), (20.4, "-=-"), (22.2, "o-o"), (24.0, "-=-"), (25.8, "=o="), (27.6, "-=-"), (29.4, "=-=")):
        for (a, b), kind in zip(((4.4, 10.4), (11.9, 18.1), (19.6, 25.6)), kinds):
            if kind == "=":                                       # whole
                seats(0, a, b, d)
            elif kind == "-":                                     # its middle is gone
                seats(0, a, a + 2.1, d), seats(0, b - 2.1, b, d)
            else:
                crate(0, (a + b) / 2 - 0.7, d, 1.4, 1.0, 2.0)
    for d in (11.0, 16.0, 19.4, 24.2, 28.6, 32.4):
        crate(0, 0.6 if d not in (19.4,) else 1.7, d, 1.1, 1.0, 1.9 if d in (19.4, 28.6) else 1.1), crate(0, 28.3 if d not in (19.4,) else 27.2, d, 1.1, 1.0, 1.9 if d in (19.4, 28.6) else 1.1)
    for x in (12.2, 16.8, 7.0, 21.8):
        crate(0, x, 11.5, 1.1, 1.0, 2.0 if x in (12.2, 16.8) else 1.1)
    crate(0, 2.9, 12.0, 1.1, 1.0, 2.0), crate(0, 26.0, 12.0, 1.1, 1.0, 2.0), crate(0, 13.4, 30.7, 1.2, 1.0, 2.0), crate(0, 11.3, 22.9, 0.6, 0.9, 1.9), crate(0, 18.1, 22.9, 0.6, 0.9, 1.9), crate(0, 15.6, 30.2, 1.2, 1.0, 2.0), crate(0, 11.6, 31.0, 1.0, 0.8), crate(0, 3.0, 26.8, 1.0), crate(0, 26.0, 26.8, 1.0), crate(0, 2.9, 23.4, 1.0, 1.0, 2.0), crate(0, 26.1, 23.4, 1.0, 1.0, 2.0), crate(0, 15.8, 32.7, 1.2, 0.9, 1.5), crate(0, 6.6, 32.3, 1.2, 1.0, 2.0), crate(0, 22.3, 32.3, 1.2, 1.0, 2.0), p("speaker", 0, 9.4, 10.6, 32.2, 33.2, 1.5, WOOD, up=0.0), p("speaker", 0, 19.4, 20.6, 32.2, 33.2, 1.5, WOOD)
    # balcony: two rows, steps between
    for d, banks in ((12.0, ((3.6, 8.0), (9.6, 14.2), (15.8, 20.4), (22.0, 26.4))), (14.2, ((4.0, 5.6), (7.2, 10.4), (11.6, 14.2), (15.8, 18.4), (19.6, 22.8), (24.4, 26.0)))):
        for a, b in banks:
            seats(1, a, b, d)
    crate(1, 0.6, 14.9, 1.1), crate(1, 28.3, 14.9, 1.1), crate(1, 2.4, 15.9, 0.9), crate(1, 26.7, 15.9, 0.9), crate(1, 8.3, 10.6, 1.1, 0.8), crate(1, 20.6, 10.6, 1.1, 0.8), crate(1, 14.4, 12.2, 1.2), crate(1, 14.4, 10.55, 1.2, 0.6), crate(1, 1.7, 11.0, 1.0), crate(1, 27.3, 11.0, 1.0)
    for x in (4.5, 6.4, 8.2, 10.0, 12.2, 14.6, 16.8, 19.0, 20.8, 22.6, 24.5):
        crate(1, x, 16.3, 1.0, 0.8)
    crate(1, 0.5, 18.2, 0.7, 0.8), crate(1, 28.8, 18.2, 0.7, 0.8), crate(1, 0.5, 31.0, 0.7, 0.8), crate(1, 28.8, 31.0, 0.7, 0.8), crate(1, 5.0, 13.2, 1.0, 0.8), crate(1, 24.0, 13.2, 1.0, 0.8), crate(1, 8.7, 13.4, 0.8, 0.8), crate(1, 20.5, 13.4, 0.8, 0.8)
    for d in (17.2, 20.2, 22.8, 25.4, 28.2):
        crate(1, 0.5 if d in (20.2, 25.4) else 1.95, d, 0.8, 0.8), crate(1, 28.7 if d in (20.2, 25.4) else 27.25, d, 0.8, 0.8)
    # upstairs in front
    crate(1, 0.6, 0.8, 1.1), crate(1, 4.0, 1.0, 1.1), crate(1, 8.2, 9.3, 1.1, 0.65), crate(1, 2.9, 8.8, 1.1), crate(1, 0.5, 9.1, 0.8, 0.9), crate(1, 10.0, 1.4), crate(1, 13.0, 0.7), crate(1, 17.8, 0.7, 1.2), crate(1, 28.3, 0.8, 1.1), crate(1, 25.6, 1.2, 1.1), crate(1, 26.0, 8.8, 1.1), crate(1, 28.7, 9.1, 0.8, 0.9)
    p("table", 1, 4.2, 5.8, 3.0, 4.2, 1.1, WOOD), p("table", 1, 6.8, 8.2, 5.4, 6.6, 1.1, WOOD), p("counter", 1, 3.6, 6.4, 7.4, 8.1, 1.1, WOOD), crate(1, 7.8, 0.9)
    p("projector", 1, 13.2, 14.5, 7.8, 9.4, 1.5, STEEL), p("projector", 1, 15.7, 17.0, 7.8, 9.4, 1.5, STEEL), p("work bench", 1, 11.2, 13.4, 3.4, 4.3, 1.0, WOOD), p("shelf", 1, 16.2, 18.4, 2.6, 3.2, 2.2, STEEL), crate(1, 18.2, 6.4), crate(1, 11.0, 7.6, 1.0, 0.8), crate(1, 10.4, 5.8, 1.1), crate(1, 14.6, 5.0, 1.2)
    p("desk", 1, 22.4, 24.2, 3.0, 3.9, 1.1, WOOD), p("desk", 1, 24.4, 26.0, 5.6, 6.5, 1.1, WOOD), p("locker", 1, 21.0, 21.7, 5.2, 7.0, 2.0, STEEL), crate(1, 22.0, 8.0, 1.2), crate(1, 20.8, 0.8, 1.2)
    # behind the screen
    p("flats", 0, 9.0, 11.6, 36.8, 37.5, 2.0, WOOD), p("flats", 0, 17.6, 20.2, 37.4, 38.1, 2.0, WOOD), crate(0, 13.2, 36.2, 1.5), crate(0, 14.4, 42.3, 1.2), crate(0, 14.6, 39.6, 1.6, 1.2), crate(0, 10.0, 40.8, 1.4), crate(0, 19.0, 41.0, 1.4), crate(0, 7.6, 37.6, 1.0), crate(0, 21.4, 37.6, 1.0), crate(0, 15.0, 34.9, 1.2), crate(0, 11.2, 34.9, 1.2), crate(0, 18.4, 35.0, 1.1), crate(0, 8.4, 35.2, 1.0), crate(0, 20.9, 35.4, 1.0), crate(0, 7.5, 39.6, 0.9), crate(0, 21.6, 39.6, 0.9), p("drums", 0, 17.4, 18.4, 42.2, 43.2, 1.1, STEEL), p("drums", 0, 11.0, 12.0, 42.4, 43.4, 1.1, STEEL)
    for a, sg in ((2.9, 1), (27.1, -1)):
        x = lambda u, w: a + u if sg > 0 else a - u - w
        p("table", 0, x(0.6, 1.4), x(0.6, 1.4) + 1.4, 38.0, 39.0, 1.1, WOOD), crate(0, x(2.4, 1.2), 36.9, 1.2), crate(0, x(2.6, 1.2), 40.0, 1.2, 0.9), crate(0, x(0.2, 1.1), 42.2, 1.1), crate(0, x(0.1, 1.0), 35.75, 1.0, 0.7), crate(0, x(-1.7, 0.9), 34.5, 0.9, 0.7), crate(0, x(-0.3, 0.8), 37.2, 0.8, 0.9), crate(1, x(-2.0, 1.0), 35.1, 1.0, 0.8), crate(1, x(2.0, 1.0), 42.4, 1.0)
        p("costumes", 1, x(0.8, 1.8), x(0.8, 1.8) + 1.8, 37.4, 38.0, 1.5, CLOTH), crate(1, x(2.3, 1.2), 38.85, 1.2, 0.9), crate(1, x(0.2, 1.1), 42.4, 1.1), crate(1, x(2.6, 1.2), 35.0, 1.2), crate(1, x(0.0, 0.8), 36.3, 0.8, 0.9), crate(1, x(0.3, 1.1), 40.0, 1.1, 0.9)
    crate(1, 8.7, 40.05, 0.9, 0.75), crate(1, 11.6, 41.0, 1.0, 0.75), crate(1, 15.4, 40.05, 1.0, 0.75), crate(1, 18.6, 41.0, 1.0, 0.75), crate(1, 20.4, 40.05, 0.9, 0.75)
