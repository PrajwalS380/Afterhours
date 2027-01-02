"""The school, 44 × 24 m in the shape of an L: a hall where all stood in the morning and did gymnastics, behind it the dining
room and over that the drawing class, three classrooms behind an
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
BACK = 16.6                                           # the hall's back wall; behind it one eats, over that one draws
WALK = HALL - 3.0                                     # the walk along the hall's right wall
END = HALL - 2.4                                      # where the stairs from the dining room arrive
SPRING = 2.25                                         # where the round arches begin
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
    for f, lo in ((0, 0.0), (1, S)):                       # the corners above the round arches stop bullets, too
        for a in arches:
            for u0, u1, y in ((0.0, 0.16, 2.72), (0.16, 0.42, 2.96), (0.42, 0.75, 3.1)):
                for x0, x1 in ((a + u0, a + u1), (a + 2.5 - u1, a + 2.5 - u0)):
                    h.box("spandrel", x0, x1, lo + y, lo + 3.2, ARCH, ARCH + T, BRICK)
    # ------------------------------------------------ inner walls
    h.wall("d", HALL, T, ARCH, D - T, 0.0, TOP, [door(ARCH + T + 0.55), door(18.6, 2.0), ("door", ARCH + T + 0.55, ARCH + T + 2.25, 0.0, HIGH, up), ("door", 18.6, 20.6, 0.0, HIGH, up)])      # the laboratory's is wide: the camera comes along
    h.wall("x", BACK, I, L, HALL, 0.0, S, [door(3.2, 2.0), ("window", 6.4, 8.6, 0.95, 2.4, {}), door(10.0, 2.0)])      # in the middle the hatch
    h.wall("x", BACK, I, L, HALL, S, TOP, [("window", 1.8, 3.6, 0.95, 2.6, up), ("window", 6.2, 8.0, 0.95, 2.6, up), ("door", WALK + 0.35, WALK + 2.05, 0.0, HIGH, up)])
    h.wall("x", ROOM, I, HALL + T, TOWER, 0.0, S, [door(15.0), window(18.4), door(24.0), window(27.6), window(32.6), door(36.8)])
    h.wall("x", ROOM, I, HALL + T, TOWER, S, TOP, [("door", 19.4, 21.1, 0.0, HIGH, up), window(15.4, **up), ("door", 25.6, 27.3, 0.0, HIGH, up), window(30.4, **up), ("door", 35.0, 36.7, 0.0, HIGH, up)])
    h.wall("d", P1, I, ROOM + I, B, 0.0, S, [("door", 20.0, 22.2, 0.0, HIGH, dict(broken=1))])
    h.wall("d", P2, I, ROOM + I, B, 0.0, S, [("door", 15.6, 17.8, 0.0, HIGH, dict(broken=1))])
    h.wall("d", P1, I, ROOM + I, B, S, TOP, [("door", 16.2, 18.2, 0.0, HIGH, up)])
    h.wall("d", TOWER, I, ARCH + T, D - T, 0.0, TOP, [door(ARCH + T + 0.55), ("door", ARCH + T + 0.55, ARCH + T + 2.25, 0.0, HIGH, up), ("door", 15.4, 17.1, 0.0, HIGH, up)])
    # ------------------------------------------------ floors
    h.box("base", 0.0, W, -0.5, 0.0, 0.0, D, STONE)
    h.floor(1, L, HALL, F, GAL, stuff=WOOD, thick=0.25)
    run = 21 * 0.27
    h.floor(1, WALK, HALL, GAL, BACK + I, stuff=WOOD, thick=0.25)
    h.floor(1, L, HALL, BACK + I, B, [(END - run, END, B - 1.8, B)], stuff=WOOD, thick=0.25)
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
    h.flight("hall", "x", END - run, 1, B - 1.8, B, 0.0, S, 22, 0.27, WOOD, 0.08)
    h.flight("outside", "d", 4.5 + run, -1, -1.75, -0.05, 0.0, S, 22, 0.27, STEEL, 0.06)
    h.box("landing", -1.75, -0.05, S - 0.08, S, 2.7, 4.5, STEEL), h.box("rail", -1.75, -1.69, S, S + 1.0, 2.7, 4.5, STEEL, holes=0.7), h.box("rail", -1.75, -0.05, S, S + 1.0, 2.7, 2.76, STEEL, holes=0.7)
    for k in range(4):
        a = 4.5 + k * run / 4
        h.box("rail", -1.75, -1.69, S * (3 - k) / 4, S * (4 - k) / 4 + 1.0, a, a + run / 4, STEEL, holes=0.7)
    for d in (2.8, 4.4):
        h.box("post", -1.77, -1.67, 0.0, S - 0.08, d - 0.05, d + 0.05, STEEL)
    # ------------------------------------------------ rails and posts
    h.box("rail", L, END, S, S + 1.0, GAL - 0.1, GAL, WOOD)                                       # closed: whoever crouches is hidden
    h.box("rail", WALK, WALK + 0.08, S, S + 1.0, GAL, BACK, WOOD, holes=0.5)
    h.box("rail", END - run, END, S, S + 1.0, B - 1.88, B - 1.8, WOOD, holes=0.5), h.box("rail", END - run - 0.08, END - run, S, S + 1.0, B - 1.88, B, WOOD, holes=0.5)
    for x in (3.6, 7.2, END + 0.02):
        h.box("post", x - 0.13, x + 0.13, 0.0, S - 0.25, GAL - 0.5, GAL - 0.24, WOOD)
    for x in (4.6, 9.0):
        h.box("post", x, x + 0.2, 0.0, S - 0.25, 19.6, 19.8, WOOD)
    for d in (10.6, 14.0):
        h.box("post", END, END + 0.2, 0.0, S - 0.25, d, d + 0.2, WOOD)
    for d in (16.9, 20.5):
        h.box("post", P2 - 0.1, P2 + 0.2, S, TOP, d, d + 0.3, WOOD)
    # ------------------------------------------------ roofs of tiles; over the stairs the tower with the bell
    e = 0.7
    c, top, low = (ARCH + D) / 2, TOP + RISE, TOP - 0.1                                            # both ridges meet over the walk
    meet = [7.0, top, c]
    h.face([[-e, low, -e], [7.0, top, -e], meet, [-e, low, D + e]], STONE), h.face([[7.0, top, -e], [14.0 + e, low, -e], [14.0 + e, low, ARCH - e], meet], STONE)
    h.face([[14.0 + e, low, ARCH - e], [TOWER, low, ARCH - e], [TOWER, top, c], meet], STONE), h.face([meet, [TOWER, top, c], [TOWER, low, D + e], [-e, low, D + e]], STONE)
    h.gable(0.0, 14.0, TOP, RISE - 0.2, 0.0, T), h.gable(ARCH, D, TOP, RISE - 0.2, TOWER - 0.02, I, "d")
    h.gable(0.0, 14.0, TOP, RISE - 0.35, BACK, I), h.gable(ARCH, D, TOP, RISE - 0.2, HALL, T, "d"), h.gable(ARCH, D, TOP, RISE - 0.2, P1, I, "d")   # inner walls go up to the tiles
    h.box("wall", HALL + T, TOWER, TOP, TOP + 0.93, ROOM, ROOM + I, BRICK)
    h.box("wall", 8.1, HALL, TOP, TOP + 1.75, BACK, BACK + I, BRICK)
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
    h.room("hall", 0, L, HALL, F, BACK, "hall"), h.room("dining room", 0, L, HALL, BACK + I, B, "room"), h.room("arcade", 0, a, b, ARCH + T, ROOM, "passage"), h.room("first class", 0, a, P1, ROOM + I, B, "room"), h.room("second class", 0, P1 + I, P2, ROOM + I, B, "room")
    h.room("workshop", 0, P2 + I, b, ROOM + I, B, "shop"), h.room("tower", 0, b + I, R, ARCH + T, B, "stairs")
    h.room("gallery", 1, L, HALL, F, GAL, "room"), h.room("walk", 1, WALK, HALL, GAL, BACK, "passage"), h.room("drawing class", 1, L, HALL, BACK + I, B, "room"), h.room("upper arcade", 1, a, b, ARCH + T, ROOM, "passage")
    h.room("laboratory", 1, a, P1, ROOM + I, B, "room"), h.room("library", 1, P1 + I, b, ROOM + I, B, "hall"), h.room("upper tower", 1, b + I, R, ARCH + T, B, "stairs")
    things(h)
    return h


THINGS = (                                            # floor, what, how high, of what, [(x, d, wide, long)]; placed by a search for the spots without cover
    (0, "vault", 1.15, WOOD, [(3.2, 8.6, 1.8, 0.7), (7.4, 11, 1.8, 0.7), (4, 14.2, 1.8, 0.7)]),
    (0, "mats", 1.05, CLOTH, [(1.6, 12.6, 1.3, 1.3), (9.4, 8, 1.3, 1.3), (5.6, 5, 1.3, 1.3), (1.2, 4.4, 1.3, 1.3), (10.77, 11.61, 1.3, 1.3), (8.8, 14.4, 1.3, 1.3)]),
    (0, "chairs", 1.1, WOOD, [(0.6, 1, 1.1, 0.9), (9.6, 1.4, 1.1, 0.9), (12.2, 1, 1.1, 0.9), (11.8, 5.2, 1.1, 0.9), (8.8, 4.2, 1.1, 0.9), (0.5, 9, 1.1, 0.9), (11.9, 9.4, 1.1, 0.9),
        (6.2, 8.2, 1.1, 0.9), (3.8, 11.6, 1.1, 0.9), (4.18, 0.5, 1.1, 0.9), (1.7, 20.83, 1.1, 0.9), (3.77, 20.83, 1.1, 0.9), (12.65, 14.9, 0.9, 0.8)]),
    (0, "crates", 1.1, WOOD, [(14.1, 14.4, 0.9, 0.8), (21.2, 14.4, 0.9, 0.8), (17, 22.6, 1.1, 0.9), (17.9, 14.4, 1.1, 0.7), (22.8, 14.4, 0.9, 0.8), (29.9, 14.4, 0.9, 0.8), (29.6, 22.5, 1.1, 0.9),
        (25.7, 22.6, 1.1, 0.9), (26.6, 14.4, 1.1, 0.7), (32.4, 15.4, 1, 1), (31.5, 14.4, 1, 0.8), (38.3, 15.8, 1.1, 1), (38.3, 21, 1.1, 1), (34.6, 22.5, 1.2, 0.9),
        (35, 14.4, 1.1, 0.8), (42.5, 17, 0.9, 1), (31.48, 11.7, 0.85, 1), (37.47, 17.89, 1, 1), (18, 18.95, 1.2, 0.6), (41.53, 12.7, 1, 1), (24.02, 17.24, 1.2, 0.6),
        (28.49, 15.57, 0.6, 1.2), (23.99, 21.31, 0.6, 1.1), (30.1, 21.4, 0.85, 1), (29.95, 19.73, 1, 0.85), (20.75, 22.4, 0.9, 1.1), (0.5, 22.5, 1.1, 0.9), (12.55, 17.7, 0.95, 0.55),
        (0.5, 16.95, 1.1, 0.45), (6.16, 16.95, 1.2, 0.6), (1.68, 16.95, 1, 0.85), (12.55, 21.03, 0.95, 1.1), (9.2, 20.95, 1.2, 0.8), (9, 22.6, 0.9, 0.9)]),
    (0, "cupboard", 1.15, WOOD, [(14.95, 11.65, 0.8, 0.65), (18.55, 11.65, 1.1, 0.65), (22.45, 11.65, 1.1, 0.65), (30.25, 11.65, 1.1, 0.65), (37.95, 11.65, 0.8, 0.65), (33.54, 12.8, 0.65, 1.1), (26.25, 11.7, 1.1, 0.65)]),
    (0, "bench", 1.1, WOOD, [(19.9, 13.45, 1.3, 0.5), (22.8, 13.45, 1, 0.5), (25.9, 13.45, 0.9, 0.5), (32.2, 13.45, 1.3, 0.5), (38.65, 13.45, 0.9, 0.5), (35.9, 12.61, 0.9, 0.5), (28.6, 12.6, 0.5, 1.3),
        (16.74, 12.67, 0.8, 0.5)]),
    (1, "cupboard", 1.15, WOOD, [(18.55, 11.65, 1.1, 0.65), (22.45, 11.65, 1.1, 0.65), (26.35, 11.65, 1.1, 0.65), (30.25, 11.65, 1.1, 0.65), (34.15, 11.65, 1.1, 0.65), (37.95, 11.65, 0.8, 0.65), (14.9, 11.65, 0.8, 0.65)]),
    (1, "bench", 1.1, WOOD, [(21.3, 13.45, 1, 0.5), (24.2, 13.45, 1.2, 0.5), (28.5, 13.45, 1.3, 0.5), (32.4, 13.45, 1.3, 0.5), (37, 13.45, 1.3, 0.5), (16.68, 13.4, 1.1, 0.5), (15.79, 11.7, 1.1, 0.85)]),
    (0, "school desk", 1.0, WOOD, [(15.4, 16.4, 1.5, 0.8), (18.2, 16, 1.5, 0.8), (20.3, 17.4, 1.5, 0.8), (15, 18.8, 1.5, 0.8), (15.6, 21, 1.5, 0.8), (18.4, 21.2, 1.5, 0.8), (20.4, 19.6, 1.5, 0.8),
        (24.1, 16.4, 1.5, 0.8), (23.5, 18.7, 1.5, 0.8), (26.2, 18.9, 1.5, 0.8), (27.3, 21.2, 1.5, 0.8), (29.45, 17.94, 1.5, 0.8), (17.61, 18.06, 1.5, 0.8), (24.65, 19.51, 1.5, 0.8),
        (29.45, 18.83, 1.5, 0.8), (26.5, 16.05, 0.8, 1.5)]),
    (0, "work bench", 1.05, WOOD, [(32.6, 19.2, 2, 0.9), (36.4, 19, 2, 0.9), (34.4, 16.6, 2, 0.9), (32, 21.8, 2, 0.9)]),
    (0, "locker", 1.5, STEEL, [(41.8, 19.4, 1.75, 2.1)]),
    (0, "locker", 1.9, STEEL, [(39.9, 21.5, 3.65, 2.05)]),
    (1, "crates", 1.1, WOOD, [(40, 14, 1, 1), (41.9, 14.2, 1, 1), (42.4, 11.8, 1, 0.9), (12.5, 6.3, 0.8, 0.9), (11.3, 14.6, 0.8, 0.9), (15.3, 14.4, 1, 0.8), (16.22, 17.34, 1, 0.85), (21.3, 14.5, 1, 0.9),
        (14.2, 21.9, 1, 1), (17.4, 22.4, 1.2, 1), (21.2, 21.6, 1.1, 1), (21.3, 18.6, 1, 1), (22.8, 14.4, 1.1, 0.9), (22.9, 22.3, 1.1, 0.9), (28.4, 14.4, 1.1, 0.9),
        (30, 22.4, 1.1, 0.9), (32.8, 14.4, 1.1, 0.9), (35.6, 22.4, 1.1, 0.9), (38.3, 21.6, 1.1, 0.9), (38.2, 18.6, 1.1, 0.9), (31.8, 17.2, 1.1, 0.9), (27, 15.8, 1.1, 0.9),
        (38.4, 14.3, 1.1, 0.9), (12, 11.11, 0.8, 0.9), (19.13, 15.54, 1, 0.8), (12.6, 7.82, 0.9, 0.8), (32.19, 15.04, 0.6, 1.1), (23.65, 20.2, 0.9, 1.1), (1.5, 2.8, 0.6, 1.1),
        (1.33, 0.5, 1, 0.85), (40.97, 15.95, 0.6, 1.1), (0.5, 16.95, 1.1, 0.8), (0.5, 22.5, 1.1, 0.9), (4.2, 22.4, 1.1, 0.9), (4.4, 16.95, 1.2, 0.6), (9.2, 16.95, 1.1, 0.8),
        (0.5, 20.2, 0.9, 1.1), (9.4, 20.3, 1.2, 0.8), (11.42, 18.7, 0.6, 1.1), (1.61, 16.95, 1.2, 0.6), (12.5, 20.95, 1.05, 0.75)]),
    (1, "chairs", 1.05, WOOD, [(4.6, 1, 1.3, 0.9), (8.2, 0.9, 1.3, 0.9), (11.8, 1, 1.3, 0.9), (0.6, 5.3, 1.3, 0.9), (4.6, 5.3, 1.3, 0.9), (12.5, 3.58, 1.05, 0.9), (8.92, 2.67, 1.3, 0.9),
        (4.78, 2.68, 1.3, 0.9), (8.47, 4.61, 1.3, 0.9), (10.69, 4.2, 0.9, 1.3), (2.41, 0.5, 0.9, 1.3), (3.67, 3.65, 1.3, 0.9)]),
    (1, "lab table", 1.05, WOOD, [(14.05, 15.3, 2.3, 1), (18.3, 16.4, 2.3, 1), (14.9, 19.2, 2.3, 1), (20.19, 18.55, 1, 2.3)]),
    (1, "book shelf", 2.2, WOOD, [(24.6, 17, 0.6, 3.6), (28, 18.4, 0.6, 3.6), (33.6, 16.8, 0.6, 3.6), (36.8, 18.2, 0.6, 3.4)]),
    (1, "table", 1.05, WOOD, [(25.8, 18.6, 1.6, 0.9), (29.6, 15.8, 1.6, 0.9), (30.4, 19.4, 1.6, 0.9), (34.8, 18, 1.6, 0.9), (25.8, 21.6, 1.6, 0.9), (33, 21.4, 1.6, 0.9), (36.2, 15.4, 1.6, 0.9),
        (1.9, 18.3, 1.6, 0.9), (5, 18.3, 1.6, 0.9), (8.2, 18.4, 1.6, 0.9), (2.4, 20.5, 1.6, 0.9), (6, 20.3, 1.6, 0.9)]),
    (1, "cupboard", 1.5, WOOD, [(14.9, 13.4, 1, 0.55)]),
    (0, "long table", 1.05, WOOD, [(4.88, 19.1, 2.2, 0.9), (9.6, 18.5, 2, 0.9), (5.9, 20, 2.2, 0.9), (2.87, 19.04, 0.9, 2)]),
)


YARD = (                                              # the flooded playground: cover every 8 to 10 m from the street to the arches (what, high, of what, x, d, wide, long)
    ("fallen tree", 1.1, WOOD, 19.0, 2.85, 3.5, 1.1), ("fallen tree", 1.1, WOOD, 22.5, 2.85, 3.5, 1.1), ("crown", 1.3, WOOD, 26.0, 2.3, 1.6, 2.2),
    ("trough", 1.1, STONE, 33.0, 6.6, 2.2, 0.9), ("benches", 1.15, WOOD, 17.2, 7.2, 1.8, 0.9), ("benches", 1.15, WOOD, 25.4, 7.4, 1.8, 0.9), ("slide", 1.9, STEEL, 38.6, 3.2, 0.9, 2.6), ("benches", 1.15, WOOD, 31.6, 1.4, 1.8, 0.9), ("trough", 1.1, STONE, 41.2, 7.4, 1.6, 0.9))


def things(h):
    for name, high, stuff, x, d, w, long in YARD:
        h.put(name, 0, x, x + w, d, d + long, high, stuff)
    for f, name, high, stuff, l in THINGS:
        for x, d, w, long in l:
            h.put(name, f, x, x + w, d, d + long, high, stuff)
