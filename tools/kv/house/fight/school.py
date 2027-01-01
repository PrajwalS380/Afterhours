"""The school, 44 × 24 m in the shape of an L: a hall where all stood in the morning and did gymnastics, three classrooms behind an
arcade that looks over the playground, and at the far end the tower with the stairs and the bell. Upstairs a laboratory and the
library. In the angle of the L lies the playground, open to the street: whoever crosses it is seen from every arch."""
from build import BRICK, CLOTH, House, STEEL, STONE, WOOD

W, D, T, I = 44.0, 24.0, 0.45, 0.30
S = 4.4
L, R, F, B = T, W - T, T, D - T
HALL = 13.55                                          # the hall's wall to the playground and to the classrooms
ARCH = 11.2                                           # the wall with the arches
ROOM = 13.95                                          # the wall between arcade and rooms
P1, P2 = 22.4, 31.0                                   # walls between the rooms
TOWER = 39.6
GAL = 6.6                                             # where the gallery over the hall's doors ends
WALK = HALL - 2.4                                     # the walk along the hall's right wall
TOP = 2 * S
HIGH = 2.5
RISE = 2.3


def make():
    h = House("school", W, D, 2, S)
    up = dict(base=S)
    door = lambda a, w=1.7, **m: ("door", a, a + w, 0.0, HIGH, m)
    window = lambda a, w=1.5, sill=0.95, **m: ("window", a, a + w, sill, 2.7, m)
    # ------------------------------------------------ outer walls
    h.wall("x", 0.0, T, 0.0, HALL + T, 0.0, TOP, [window(1.6), door(5.5, 3.0), window(10.8), window(1.6, **up), window(4.6, **up), window(7.8, **up), window(10.8, **up)], outer=True)
    h.wall("d", HALL, T, T, ARCH, 0.0, TOP, [window(1.6), door(4.4, 2.0), window(8.0), window(1.6, **up), window(4.6, **up), window(8.0, **up)], outer=True)
    h.wall("d", 0.0, T, T, D - T, 0.0, TOP, [window(1.8), door(10.8), window(14.2), door(17.4), window(20.6), door(2.9, 1.5, **up), window(8.6, **up), window(12.8, **up), window(17.0, **up)], outer=True)
    arches = [15.9 + 3.9 * k for k in range(6)]
    h.wall("x", ARCH, T, HALL + T, TOWER, 0.0, TOP, [("door", a, a + 2.5, 0.0, 3.2, {}) if k in (0, 2, 3, 5) else ("window", a, a + 2.5, 0.9, 3.2, {}) for k, a in enumerate(arches)]
           + [("window", a, a + 2.5, 1.0, 3.2, up) for a in arches], outer=True)
    h.wall("x", ARCH, T, TOWER, W, 0.0, TOP, [door(40.8), window(41.0, 1.3, **up)], outer=True)
    h.wall("d", R, T, ARCH + T, D - T, 0.0, TOP, [door(14.4), window(18.8, 1.3), window(13.0, **up), window(16.0, **up)], outer=True)
    h.wall("x", B, T, 0.0, W, 0.0, TOP, [door(1.8), window(6.4), window(10.2), door(15.2), window(19.2), window(24.2), window(27.8), window(32.4), door(36.6), ("window", 41.0, 42.4, 3.2, 4.9, {}),
           window(2.4, **up), window(6.4, **up), window(15.2, **up), window(19.2, **up), window(24.2, **up), window(28.0, **up), window(32.4, **up), window(36.4, **up)], outer=True)
    # ------------------------------------------------ inner walls
    h.wall("d", HALL, T, ARCH, D - T, 0.0, TOP, [door(ARCH + T + 0.55), door(18.6, 2.0), ("door", ARCH + T + 0.55, ARCH + T + 2.25, 0.0, HIGH, up), ("door", 18.9, 20.6, 0.0, HIGH, up)])
    h.wall("x", ROOM, I, HALL + T, TOWER, 0.0, S, [door(15.0), window(18.4), door(24.0), window(27.6), window(32.6), door(36.8)])
    h.wall("x", ROOM, I, HALL + T, TOWER, S, TOP, [("door", 19.4, 21.1, 0.0, HIGH, up), window(15.4, **up), ("door", 25.6, 27.3, 0.0, HIGH, up), window(30.4, **up), ("door", 35.0, 36.7, 0.0, HIGH, up)])
    h.wall("d", P1, I, ROOM + I, B, 0.0, S, [("door", 20.0, 22.2, 0.0, HIGH, dict(broken=1))])
    h.wall("d", P2, I, ROOM + I, B, 0.0, S, [("door", 15.6, 17.8, 0.0, HIGH, dict(broken=1))])
    h.wall("d", P1, I, ROOM + I, B, S, TOP, [("door", 16.2, 18.2, 0.0, HIGH, up)])
    h.wall("d", TOWER, I, ARCH + T, D - T, 0.0, TOP, [door(ARCH + T + 0.55), ("door", ARCH + T + 0.55, ARCH + T + 2.25, 0.0, HIGH, up), ("door", 15.4, 17.1, 0.0, HIGH, up)])
    # ------------------------------------------------ floors
    h.box("base", 0.0, W, -0.5, 0.0, 0.0, D, STONE)
    h.floor(1, L, HALL, F, GAL, stuff=WOOD, thick=0.25)
    h.floor(1, WALK, HALL, GAL, B, stuff=WOOD, thick=0.25)
    h.floor(1, HALL + T, TOWER, ARCH + T, B)
    V0 = 18.5
    h.floor(1, TOWER + I, R, ARCH + T, B, [(TOWER + I, R, V0, B)])
    h.floor(2, 0.0, W, 0.0, D, [(HALL + T, W, 0.0, ARCH)], name="roof", y=TOP + RISE + 0.1, thick=0.1, stuff=STEEL)
    # ------------------------------------------------ stairs: the tower's, one of wood in the hall, one of iron outside on the left
    m = (TOWER + I + R) / 2
    h.flight("tower.1", "d", V0, 1, TOWER + I, m - 0.04, 0.0, S / 2, 12, 0.27)
    u = V0 + 11 * 0.27
    h.box("landing", TOWER + I, R, S / 2 - 0.2, S / 2, u, B, STONE)
    h.flight("tower.2", "d", u, -1, m + 0.04, R, S / 2, S, 12, 0.27)
    h.box("rail", m - 0.04, m + 0.04, 1.0, S + 1.0, V0, u, STEEL, holes=0.5), h.box("rail", TOWER + I, m, S, S + 1.0, V0 - 0.08, V0, STEEL, holes=0.5)
    run = 21 * 0.27
    h.flight("hall", "x", WALK - run, 1, B - 1.8, B, 0.0, S, 22, 0.27, WOOD, 0.08)
    h.flight("outside", "d", 4.5 + run, -1, -1.75, -0.05, 0.0, S, 22, 0.27, STEEL, 0.06)
    h.box("landing", -1.75, -0.05, S - 0.08, S, 2.7, 4.5, STEEL), h.box("rail", -1.75, -1.69, S, S + 1.0, 2.7, 4.5, STEEL, holes=0.7), h.box("rail", -1.75, -0.05, S, S + 1.0, 2.7, 2.76, STEEL, holes=0.7)
    for k in range(4):
        a = 4.5 + k * run / 4
        h.box("rail", -1.75, -1.69, S * (3 - k) / 4, S * (4 - k) / 4 + 1.0, a, a + run / 4, STEEL, holes=0.7)
    for d in (2.8, 4.4):
        h.box("post", -1.77, -1.67, 0.0, S - 0.08, d - 0.05, d + 0.05, STEEL)
    # ------------------------------------------------ rails and posts
    h.box("rail", L, WALK, S, S + 1.0, GAL - 0.1, GAL, WOOD)                                       # closed: whoever crouches is hidden
    h.box("rail", WALK, WALK + 0.08, S, S + 1.0, GAL, B - 1.85, WOOD, holes=0.5)
    for x in (3.6, 7.2, WALK + 0.02):
        h.box("post", x - 0.13, x + 0.13, 0.0, S - 0.25, GAL - 0.5, GAL - 0.24, WOOD)
    for d in (10.6, 14.6, 18.6):
        h.box("post", WALK, WALK + 0.2, 0.0, S - 0.25, d, d + 0.2, WOOD)
    for d in (16.9, 20.5):
        h.box("post", P2 - 0.1, P2 + 0.2, S, TOP, d, d + 0.3, WOOD)
    # ------------------------------------------------ roofs of tiles; over the stairs the tower with the bell
    e = 0.7
    h.slope(-e, 7.0, -e, D + e, TOP - 0.1, TOP + RISE, stuff=STONE), h.slope(7.0, 14.0 + e, -e, D + e, TOP + RISE, TOP - 0.1, without=[(7.0, 99, ARCH - e, 99)], stuff=STONE)
    c = (ARCH + D) / 2
    h.slope(7.0, TOWER, ARCH - e, c, TOP - 0.1, TOP + RISE, "d", stuff=STONE), h.slope(7.0, TOWER, c, D + e, TOP + RISE, TOP - 0.1, "d", stuff=STONE)
    h.gable(0.0, 14.0, TOP, RISE - 0.2, 0.0, T), h.gable(0.0, 14.0, TOP, RISE - 0.2, B, T)
    h.box("tower", TOWER, W, TOP, TOP + 0.3, ARCH, D, STONE)
    for x in (TOWER, W - 0.6):
        for d in (ARCH, ARCH + 3.8):
            h.box("pillar", x, x + 0.6, TOP + 0.3, TOP + 3.3, d, d + 0.6, BRICK)
    h.box("tower", TOWER - 0.15, W + 0.15, TOP + 3.3, TOP + 3.5, ARCH - 0.15, ARCH + 4.55, STONE)
    h.box("canopy", 26.0, 36.0, 3.3, 3.42, D, D + 2.2, STEEL)                                      # behind, over the bicycles: from the library's windows one drops onto it
    for x in (26.2, 31.0, 35.7):
        h.box("post", x, x + 0.1, 0.0, 3.3, D + 2.0, D + 2.1, STEEL)
    # ------------------------------------------------ rooms
    a, b = HALL + T, TOWER
    h.room("hall", 0, L, HALL, F, B, "hall"), h.room("arcade", 0, a, b, ARCH + T, ROOM, "passage"), h.room("first class", 0, a, P1, ROOM + I, B, "room"), h.room("second class", 0, P1 + I, P2, ROOM + I, B, "room")
    h.room("workshop", 0, P2 + I, b, ROOM + I, B, "shop"), h.room("tower", 0, b + I, R, ARCH + T, B, "stairs")
    h.room("gallery", 1, L, HALL, F, GAL, "room"), h.room("walk", 1, WALK, HALL, GAL, B, "passage"), h.room("upper arcade", 1, a, b, ARCH + T, ROOM, "passage")
    h.room("laboratory", 1, a, P1, ROOM + I, B, "room"), h.room("library", 1, P1 + I, b, ROOM + I, B, "hall"), h.room("upper tower", 1, b + I, R, ARCH + T, B, "stairs")
    things(h)
    return h


def things(h):
    p = h.put
    box = lambda f, x, d, w=1.2, l=1.0, high=1.1, name="crates": p(name, f, x, x + w, d, d + l, high, WOOD)
    desk = lambda f, x, d, w=1.5: p("school desk", f, x, x + w, d, d + 0.8, 1.0, WOOD)
    # the hall: what one jumps over and lands on
    for x, d in ((3.2, 8.6), (7.4, 11.0), (4.0, 14.2), (7.8, 17.0)):
        box(0, x, d, 1.8, 0.7, 1.15, "vault")
    for x, d in ((1.6, 12.6), (9.4, 8.0), (5.6, 5.0), (1.2, 4.4), (11.6, 12.6), (8.8, 14.4), (1.2, 17.2), (4.4, 18.6), (11.8, 15.8), (12.0, 21.0)):
        p("mats", 0, x, x + 1.3, d, d + 1.3, 1.05, CLOTH)
    for x, d in ((0.6, 1.0), (3.9, 1.2), (9.6, 1.4), (12.2, 1.0), (11.8, 5.2), (8.8, 4.2), (0.5, 9.0), (11.9, 9.4), (0.5, 20.4), (6.2, 8.2), (3.8, 11.6), (9.9, 19.4), (3.9, 21.6), (11.9, 18.0), (6.6, 20.0)):
        box(0, x, d, 1.1, 0.9, 1.1, "chairs")
    box(0, 0.6, 14.9), box(0, 9.6, 17.4, 1.1, 0.9), box(0, 8.6, 20.3, 1.1, 0.9)
    # arcade: benches against the wall, a cupboard for the bats, water jars
    for f in (0, 1):
        for x in (14.95, 18.55, 22.45, 26.35, 30.25, 34.15, 37.95):                # against the piers
            box(f, x, ARCH + T, 0.8 if x in (14.95, 37.95) else 1.1, 0.65, 1.15, "cupboard")
        for x, w in (((16.8, 0.8), (19.9, 1.3), (22.8, 1.0), (25.9, 0.9), (28.4, 1.3), (32.2, 1.3), (35.7, 0.9), (38.65, 0.9)) if f == 0 else ((14.1, 0.8), (16.2, 1.1), (18.0, 1.1), (21.3, 1.0), (24.2, 1.2), (28.5, 1.3), (32.4, 1.3), (37.0, 1.3))):
            box(f, x, 13.45, w, 0.5, 1.1, "bench")
    # classes: desks in rows that somebody pushed about
    for x0, flip in ((14.0, False), (P1 + I, True)):
        if flip:
            for x, d in ((24.1, 16.4), (26.9, 15.9), (28.6, 17.3), (23.5, 18.7), (26.2, 18.9), (24.4, 21.1), (27.3, 21.2), (29.1, 19.5)):
                desk(0, x, d)
        for i, (u, d) in enumerate(((1.4, 16.4), (4.2, 16.0), (6.3, 17.4), (1.0, 18.8), (3.6, 18.9), (1.6, 21.0), (4.4, 21.2), (6.4, 19.6))):
            if not flip:
                desk(0, x0 + u, d)
        box(0, x0 + 0.1, 14.4, 0.9, 0.8), box(0, x0 + 7.2, 14.4, 0.9, 0.8), box(0, x0 + 6.9, 22.5, 1.1, 0.9), box(0, x0 + 3.0, 22.6, 1.1, 0.9), box(0, x0 + 3.9, 14.4, 1.1, 0.7)
    box(0, 32.4, 15.4, 1.0)
    # workshop: benches with vices, planks
    for x, d in ((32.6, 19.2), (36.4, 19.0), (34.4, 16.6), (32.0, 21.8)):
        p("work bench", 0, x, x + 2.0, d, d + 0.9, 1.05, WOOD)
    box(0, 31.5, 14.4, 1.0, 0.8), box(0, 38.3, 15.8, 1.1), box(0, 38.3, 21.0, 1.1), box(0, 34.6, 22.5, 1.2, 0.9), box(0, 35.0, 14.4, 1.1, 0.8), box(0, 37.0, 17.0, 1.0)
    # tower
    box(0, 40.1, 15.0, 1.1, 1.0), box(0, 42.4, 12.2, 1.0, 1.0), box(0, 42.5, 17.0, 0.9, 1.0), p("locker", 0, 41.8, R, 19.4, 21.5, 1.5, STEEL), p("locker", 0, TOWER + I, R, 21.5, B, 1.9, STEEL)
    box(1, 40.0, 14.0, 1.0, 1.0), box(1, 41.0, 16.6, 1.0, 0.9), box(1, 41.9, 14.2, 1.0, 1.0), box(1, 42.4, 11.8, 1.0, 0.9)
    # gallery and walk
    for x, d in ((1.2, 0.9), (4.6, 1.0), (8.2, 0.9), (11.8, 1.0), (2.8, 3.2), (6.2, 3.0), (9.6, 3.2), (0.6, 5.3), (4.6, 5.3), (8.0, 5.4), (10.6, 4.9), (12.5, 3.4)):
        box(1, x, d, 1.3, 0.9, 1.05, "chairs")
    for i, d in enumerate((6.9, 8.9, 10.9, 14.6, 16.8, 19.6, 21.6)):
        box(1, WALK + 0.15 if i % 2 else HALL - 0.85, d, 0.8, 0.9)
    # laboratory: long tables with sinks; a cupboard of glass things
    for x, d in ((15.2, 16.4), (18.6, 16.4), (15.2, 19.2), (18.6, 19.2)):
        p("lab table", 1, x, x + 2.3, d, d + 1.0, 1.05, WOOD)
    box(1, 14.1, 14.4, 1.0, 0.8), box(1, 21.3, 14.5, 1.0, 0.9), box(1, 14.2, 21.9, 1.0), box(1, 17.4, 22.4, 1.2), box(1, 21.2, 21.6, 1.1), box(1, 21.3, 18.6, 1.0), box(1, 18.0, 14.3, 1.0, 0.8)
    # library: shelves one can't see over, and tables one can
    for x, d, l in ((24.6, 17.0, 3.6), (28.0, 18.4, 3.6), (33.6, 16.8, 3.6), (36.8, 18.2, 3.4)):
        p("book shelf", 1, x, x + 0.6, d, d + l, 2.2, WOOD)
    for x, d in ((25.8, 18.6), (29.6, 15.8), (30.4, 19.4), (34.8, 18.0), (25.8, 21.6), (33.0, 21.4), (36.2, 15.4)):
        p("table", 1, x, x + 1.6, d, d + 0.9, 1.05, WOOD)
    for x, d in ((22.8, 14.4), (23.0, 19.4), (22.9, 22.3), (28.4, 14.4), (30.0, 22.4), (32.8, 14.4), (35.6, 22.4), (38.3, 21.6), (38.2, 18.6), (31.8, 17.2), (27.0, 15.8), (38.4, 14.3)):
        box(1, x, d, 1.1, 0.9)
