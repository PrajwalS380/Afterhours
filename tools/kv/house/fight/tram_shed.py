"""The tram shed, 40 × 24 m: two tracks come in through the west wall, old trams stand on them that one walks through, and behind
a fire wall one hangs on jacks. Workshops in the back over two floors, a walk along the front, a crane bridge across, and a roof
of glass teeth."""
from build import BRICK, CLOTH, House, STEEL, STONE, WOOD

W, D, T, I = 40.0, 24.0, 0.50, 0.40
S = 4.4
L, R, F, B = T, W - T, T, D - T
P = 26.0                                              # the fire wall
Q = 17.0                                              # the wall to the workshops
Q1, Q2 = 13.5, P                                      # the walls between them
TOP = 8.2
HIGH = 2.6
TRACKS = (6.2, 11.5)                                  # the middle of each
LONG, WIDE, UP, ROOF = 9.8, 2.5, 0.28, 2.95           # a tram
FRONT, BACK = 2.7, 14.0                               # where the walk ends and the gallery begins
TEETH = [(L - 0.5 + 5.0 * k, L - 0.5 + 5.0 * (k + 1)) for k in range(8)]
RISE = 2.1


def make():
    h = House("tram_shed", W, D, 2, S, 0.25)
    door = lambda a, w=1.6, **m: ("door", a, a + w, 0.0, HIGH, m)
    window = lambda a, w=1.8, sill=0.9, **m: ("window", a, a + w, sill, 2.7, m)
    gate = lambda a, w, high=3.6, down=0.0: ("shutter", a, a + w, 0.0, high, dict(down=down))
    up = dict(base=S)
    h.wall("x", 0.0, T, 0.0, W, 0.0, TOP, [window(2.0), door(11.4, 1.8), window(15.4), window(17.7), door(22.6, 1.8), window(27.8), gate(31.6, 3.0, 3.2, 0.7), window(36.4),
           *[window(x, **up) for x in (2.0, 6.4, 12.9, 16.6, 20.4, 27.8, 32.4, 36.4)]], outer=True)
    h.wall("x", B, T, 0.0, W, 0.0, TOP, [door(3.0, 2.0), window(7.0), window(10.2), door(15.4, 1.8), window(18.8), window(28.2), door(33.6, 2.0), window(36.8),
           *[window(x, **up) for x in (2.4, 6.4, 10.4, 15.2, 19.2, 23.0, 28.2, 32.4, 36.4)]], outer=True)
    h.wall("d", 0.0, T, T, D - T, 0.0, TOP, [gate(TRACKS[0] - 1.75, 3.5), gate(TRACKS[1] - 1.75, 3.5), door(19.4, 1.8), window(4.9, 2.6, **up), window(10.2, 2.6, **up), window(19.6, **up)], outer=True)
    h.wall("d", R, T, T, D - T, 0.0, TOP, [window(3.0), door(10.4, 2.0), window(19.4), ("door", 6.2, 7.8, 0.0, HIGH, up), window(11.0, **up), window(19.4, **up)], outer=True)
    # the fire wall: two tracks go through, the walk and the gallery too
    h.wall("d", P, I, F, Q, 0.0, TOP, [("door", TRACKS[0] - 1.7, TRACKS[0] + 1.7, 0.0, 3.6, {}), ("door", TRACKS[1] - 1.7, TRACKS[1] + 1.7, 0.0, 3.6, {}), ("window", 14.6, 16.2, 0.9, 2.2, {}),
           ("door", 0.75, 2.45, 0.0, HIGH, up), ("door", 14.5, 16.4, 0.0, HIGH, up)])
    h.wall("x", Q, I, L, R, 0.0, TOP, [door(2.4, 2.0), window(6.0), door(10.0, 1.8), door(15.6, 1.8), window(19.4), door(23.0, 1.8), door(28.2, 2.4), window(32.4), door(36.4, 1.8),
           *[("door", x, x + 1.8, 0.0, HIGH, up) for x in (3.0, 10.4, 16.4, 23.0, 28.6, 36.2)], *[window(x, **up) for x in (6.4, 19.6, 32.2)]])
    for x in (Q1, Q2):
        h.wall("d", x, I, Q + I, B, 0.0, TOP, [door(18.2), ("door", 20.8, 22.4, 0.0, HIGH, up)])
    # ------------------------------------------------ floors
    h.box("base", 0.0, W, -0.5, 0.0, 0.0, D, STONE)
    west, east = (L, P, FRONT, BACK), (P + I, R - 2.6, FRONT, BACK)
    h.floor(1, L, P, F, Q, [west, (L, 9.9, F, FRONT)], stuff=WOOD, thick=0.2)
    h.floor(1, P + I, R, F, Q, [east], stuff=WOOD, thick=0.2)
    h.floor(1, L, Q1, Q + I, B, [(5.7, 11.4, B - 2.0, B)], stuff=WOOD, thick=0.2)
    h.floor(1, Q1 + I, Q2, Q + I, B, stuff=WOOD, thick=0.2)
    h.floor(1, Q2 + I, R, Q + I, B, [(27.8, 33.5, B - 2.0, B)], stuff=WOOD, thick=0.2)
    h.floor(2, 0.0, W, 0.0, D, name="roof", y=TOP + RISE + 0.1, thick=0.1, stuff=STEEL)            # where bullets end: what one sees is below
    for a, b in TEETH:
        h.slope(a, b, -0.3, D + 0.3, TOP, TOP + RISE)
        for d in (4.2, 8.4, 12.6, Q + 0.2, 21.0):
            h.beam((a, TOP, d), (b, TOP, d), 0.16, STEEL), h.beam((a, TOP, d), (b, TOP + RISE - 0.1, d), 0.12, STEEL), h.beam((b, TOP, d), (b, TOP + RISE, d), 0.12, STEEL)
        for at, thick in ((0.0, T), (B, T)):
            h.gable(a, b, TOP, RISE - 0.06, at, thick, apex=b - 0.06)
    # ------------------------------------------------ outside: piers, a roof to wait under, a low one behind. From the windows one drops onto them, and then down
    for x in (0.25, 5.0, 10.0, 15.1, 20.0, 25.0, 30.0, 35.0, 39.75):
        h.box("pier", x - 0.25, x + 0.25, 0.0, TOP, -0.2, 0.0)
    for x in (0.25, 5.3, 9.5, 13.6, 18.0, 22.0, 26.5, 31.2, 36.0, 39.75):
        h.box("pier", x - 0.25, x + 0.25, 0.0, TOP, D, D + 0.2)
    for d in (0.25, 3.6, 8.85, 14.2, 17.6, D - 0.25):
        h.box("pier", -0.2, 0.0, 0.0, TOP, d - 0.25, d + 0.25)
    for d in (0.25, 5.6, 15.2, 18.2, D - 0.25):
        h.box("pier", W, W + 0.2, 0.0, TOP, d - 0.25, d + 0.25)
    h.box("canopy", 5.3, 26.2, 3.5, 3.6, -2.7, 0.0, STEEL)
    for x in (5.6, 10.0, 15.1, 20.0, 25.9):
        h.box("post", x - 0.07, x + 0.07, 0.0, 3.5, -2.55, -2.41, STEEL)
    for x in (7.0, 16.4):
        h.box("bench", x, x + 2.2, 0.0, 0.46, -0.75, -0.3, WOOD)
    h.box("canopy", 5.6, 13.3, 3.3, 3.4, D, D + 2.0, STEEL)
    for x in (5.75, 13.15):
        h.box("post", x - 0.07, x + 0.07, 0.0, 3.3, D + 1.75, D + 1.89, STEEL)
    # ------------------------------------------------ the crane bridge: the short way across, and seen by everybody
    h.box("floor", 17.6, 19.6, S - 0.14, S, FRONT, BACK, STEEL)
    for x in (17.6, 19.52):
        h.box("rail", x, x + 0.08, S, S + 1.0, FRONT, BACK, STEEL, holes=0.5)
    # ------------------------------------------------ stairs
    h.flight("front", "x", 4.2, 1, F, F + 1.9, 0.0, S, 22, 0.27, STEEL, 0.05)
    h.box("rail", 5.6, 9.9, 1.4, S + 0.95, F + 1.95, F + 2.03, STEEL, holes=0.7)
    h.flight("loft", "x", 27.8, 1, B - 1.9, B, 0.0, S, 22, 0.27, WOOD, 0.08)
    h.box("rail", 27.8, 33.5, S, S + 1.0, B - 2.08, B - 2.0, WOOD, holes=0.6)
    h.box("rail", 27.72, 27.8, S, S + 1.0, B - 2.0, B, WOOD, holes=0.6)
    # a second one at the back: with the loft's alone every third takedown of a fight fell in the paint shop
    h.flight("mess", "x", 11.4, -1, B - 1.9, B, 0.0, S, 22, 0.27, WOOD, 0.08)
    h.box("rail", 5.7, 11.4, S, S + 1.0, B - 2.08, B - 2.0, WOOD, holes=0.6)
    h.box("rail", 11.4, 11.48, S, S + 1.0, B - 2.0, B, WOOD, holes=0.6)
    h.flight("outside", "d", 14.0, -1, W + 0.05, W + 1.75, 0.0, S, 22, 0.27, STEEL, 0.05)
    h.box("landing", W, W + 1.75, S - 0.1, S, 6.0, 8.33, STEEL)
    h.box("rail", W + 1.69, W + 1.75, 1.4, S + 0.95, 8.33, 12.6, STEEL, holes=0.7), h.box("rail", W + 1.69, W + 1.75, S, S + 0.95, 6.0, 8.33, STEEL, holes=0.7), h.box("rail", W, W + 1.75, S, S + 0.95, 6.0, 6.06, STEEL, holes=0.7)
    # ------------------------------------------------ rails and posts
    for x0, x1, d in ((9.9, 17.6, FRONT), (19.6, P, FRONT), (P + I, R - 2.6, FRONT), (L, 17.6, BACK - 0.08), (19.6, P, BACK - 0.08), (P + I, R - 2.6, BACK - 0.08)):
        h.box("rail", x0, x1, S, S + 1.0, d, d + 0.08, STEEL, holes=0.5)
    h.box("rail", R - 2.68, R - 2.6, S, S + 1.0, FRONT, BACK, STEEL, holes=0.5)
    for x in (4.6, 10.0, 15.4, 20.8, 30.6, 36.8):
        h.box("post", x - 0.13, x + 0.13, 0.0, TOP, BACK - 0.16, BACK + 0.1, STEEL)
    for x in (10.0, 15.4, 20.8, 30.6, 36.8):
        h.box("post", x - 0.13, x + 0.13, 0.0, TOP, FRONT - 0.1, FRONT + 0.16, STEEL)
    # ------------------------------------------------ rooms
    for id_, a, b in (("west", L, P), ("east", P + I, R)):
        h.room(id_ + " hall", 0, a, b, F, Q, "hall")
        h.room(id_ + " gallery", 1, a, b, F, Q, "passage")
    for (lower, upper), a, b in ((("wheel shop", "mess"), L, Q1), (("stores", "office"), Q1 + I, Q2), (("paint shop", "loft"), Q2 + I, R)):
        h.room(lower, 0, a, b, Q + I, B, "shop"), h.room(upper, 1, a, b, Q + I, B, "room")
    for x, k in ((3.6, 0), (14.8, 1)):
        tram(h, x, TRACKS[k])
    things(h)
    return h


def tram(h, x, d):
    """One walks in at both ends, from both sides. Its sides hide who crouches; its windows are open."""
    a, b = d - WIDE / 2, d + WIDE / 2
    end = 1.5                                         # the open stand of the driver, at each end
    h.box("floor", x, x + LONG, 0.0, UP, a, b, WOOD, tram=True)
    for s in (x + 0.1, x + LONG - end + 0.1):
        h.box("tread step", s, s + end - 0.2, 0.0, UP / 2, a - 0.3, a, WOOD), h.box("tread step", s, s + end - 0.2, 0.0, UP / 2, b, b + 0.3, WOOD)
    for s in (x, x + LONG - 0.1):
        h.box("tram front", s, s + 0.1, UP, UP + 1.1, a, b, STEEL)
    for s in (a, b - 0.08):
        h.box("tram side", x + end, x + LONG - end, UP, UP + 0.95, s, s + 0.08, WOOD)
        for p in (x + 0.0, x + end, x + LONG / 2 - 0.05, x + LONG - end - 0.1, x + LONG - 0.1):
            h.box("tram post", p, p + 0.1, UP, ROOF - 0.15, s, s + 0.08, WOOD)
    h.box("tram roof", x - 0.1, x + LONG + 0.1, ROOF - 0.15, ROOF, a - 0.08, b + 0.08, WOOD)
    h.put("bench", 0, x + end + 0.3, x + LONG - end - 0.3, b - 0.5, b - 0.08, 0.48, WOOD, up=UP)


def things(h):
    p = h.put
    crate = lambda f, x, d, w=1.3, l=1.2, high=1.15: p("crates", f, x, x + w, d, d + l, high, WOOD)
    wheels = lambda f, x, d, w=1.6, l=1.0: p("wheel sets", f, x, x + w, d, d + l, 1.1, STEEL)
    bench = lambda f, x, d, w=2.4, l=0.9: p("work bench", f, x, x + w, d, d + l, 1.0, WOOD)
    shelf = lambda f, x, d, w, l: p("shelf", f, x, x + w, d, d + l, 2.3, STEEL)
    # west hall
    crate(0, 0.9, 1.0), wheels(0, 1.0, 8.3), crate(0, 0.9, 14.6), p("bogie", 0, 5.2, 8.0, 10.6, 12.4, 1.1, STEEL), crate(0, 9.6, 3.2, 1.2, 1.0), wheels(0, 9.6, 9.0), crate(0, 11.0, 12.6, 1.6, 1.2)
    bench(0, 14.0, 1.0), crate(0, 15.2, 4.8), p("bogie", 0, 17.4, 20.0, 5.3, 7.1, 1.1, STEEL), wheels(0, 13.9, 7.6), crate(0, 20.0, 1.2), wheels(0, 22.4, 7.8), crate(0, 23.8, 4.0, 1.2, 1.4), crate(0, 23.9, 14.2, 1.3, 1.1)
    bench(0, 7.0, 15.6), bench(0, 19.0, 15.2), crate(0, 13.0, 14.6)
    # east hall: a tram on jacks, its bogies beside it
    a, b = TRACKS[0] - WIDE / 2, TRACKS[0] + WIDE / 2
    h.box("tram body", 29.0, 36.4, 0.95, 3.1, a, b, WOOD)
    for x in (29.6, 35.4):
        p("jack", 0, x, x + 0.5, a + 0.1, a + 0.6, 0.95, STEEL), p("jack", 0, x, x + 0.5, b - 0.6, b - 0.1, 0.95, STEEL)
    p("bogie", 0, 30.4, 33.0, 10.6, 12.4, 1.1, STEEL), wheels(0, 27.0, 8.6), crate(0, 27.0, 2.6), crate(0, 37.6, 4.0), wheels(0, 35.6, 8.9), crate(0, 35.4, 13.2, 1.6, 1.2), bench(0, 26.4, 14.9), crate(0, 30.2, 15.0), crate(0, 30.6, 1.2)
    # workshops below
    p("forge", 0, 8.2, 9.8, 18.9, 20.3, 1.1, BRICK), bench(0, 4.8, 18.0), wheels(0, 1.0, 21.8), wheels(0, 5.6, 20.2), crate(0, 11.5, 19.3)
    shelf(0, 15.2, 19.8, 1.6, 0.6), shelf(0, 18.6, 19.4, 2.0, 0.6), crate(0, 23.6, 21.6), crate(0, 20.4, 17.7), crate(0, 14.2, 22.0, 1.0, 1.0)
    p("drums", 0, 30.6, 31.8, 19.6, 20.8, 1.1, STEEL), bench(0, 17.0, 22.5), crate(0, 35.0, 19.4), crate(0, 37.8, 22.0), p("drums", 0, 20.2, 21.2, 22.0, 23.2, 1.1, STEEL)
    crate(0, 1.0, 17.9, 1.2, 1.0), crate(0, 2.8, 19.9), crate(0, 22.9, 19.6), crate(0, 27.9, 19.7), crate(0, 38.2, 18.9, 1.1), p("drums", 0, 6.9, 7.8, 4.0, 4.9, 1.1, STEEL), crate(0, 24.7, 0.9, 1.0), crate(0, 26.4, 15.8, 1.5, 1.2), crate(0, 32.5, 2.5, 1.3, 1.0), crate(0, 38.0, 15.4)
    for x, d in ((0.55, 13.4), (1.9, 12.95), (1.2, 3.2), (24.6, 8.5), (23.2, 13.3), (28.0, 12.2), (37.8, 12.7), (10.4, 1.5), (27.6, 17.6), (22.2, 17.45)):
        p("drums", 0, x, x + 0.9, d, d + 0.9, 1.1, STEEL)
    p("locker", 0, 7.3, 9.8, F, F + 1.9, 2.1, WOOD)                  # the stairs' cupboards
    p("locker", 0, 31.4, 33.4, B - 1.9, B, 1.9, WOOD)
    p("locker", 0, 5.8, 7.8, B - 1.9, B, 1.9, WOOD)
    # gallery
    for x, d in ((6.6, 16.0), (13.0, 14.15), (9.0, 16.05), (20.2, 14.15), (14.6, 16.05), (18.5, 16.05), (21.9, 16.0), (23.8, 14.15), (27.0, 14.15), (29.9, 15.95), (31.6, 14.15), (34.4, 16.0), (37.8, 14.2), (37.9, 16.05), (10.8, 0.6), (13.0, 1.8), (15.0, 0.6), (17.6, 0.6), (20.6, 0.6), (23.9, 1.8), (27.0, 1.8), (30.4, 0.6), (34.2, 0.6), (37.6, 0.6), (1.0, 14.6), (0.5, 16.1), (38.4, 9.2), (38.4, 12.0), (37.0, 3.4), (37.0, 7.9)):
        crate(1, x, d, 0.9 if x == 37.0 else 1.3, 0.85, 1.1)
    for d in (4.6, 8.2, 11.6):
        crate(1, 17.7 if d != 8.2 else 18.5, d, 1.0, 1.0, 1.1)
    # above: where the drivers eat, the office, sails and seats
    p("counter", 1, 5.4, 8.0, 17.9, 18.7, 1.1, WOOD), p("stove", 1, 0.8, 2.0, 18.0, 19.2, 1.1, BRICK), p("table", 1, 2.8, 5.2, 20.0, 21.2, 1.1, WOOD), p("table", 1, 8.2, 10.6, 19.7, 20.9, 1.1, WOOD), crate(1, 11.5, 18.5, 1.2, 1.1), crate(1, 0.8, 22.2, 1.3, 1.2), crate(1, 11.8, 22.6, 1.2, 0.9), crate(1, 3.2, 22.4, 1.3, 1.1)
    p("desk", 1, 14.9, 16.7, 19.6, 20.5, 1.1, WOOD), p("desk", 1, 20.4, 22.2, 18.9, 19.8, 1.1, WOOD), p("desk", 1, 18.2, 19.6, 20.2, 21.0, 1.1, WOOD), shelf(1, 23.6, 21.4, 0.6, 1.8), crate(1, 14.3, 22.5, 1.2, 1.0), crate(1, 24.85, 17.75, 1.15, 1.1), crate(1, 13.9, 17.6, 1.3, 1.2)
    p("seats", 1, 29.0, 31.0, 20.0, 21.2, 1.1, WOOD), p("seats", 1, 34.0, 36.0, 19.6, 20.8, 1.1, WOOD), p("sails", 1, 17.6, 19.2, 22.0, 23.2, 1.1, CLOTH), crate(1, 38.25, 17.6, 1.2, 1.2), crate(1, 37.6, 22.0, 1.3, 1.2), p("sails", 1, 27.4, 28.6, 18.4, 19.6, 1.1, CLOTH), crate(1, 20.6, 22.2, 1.2, 1.1), crate(1, 26.5, 22.9, 1.0, 0.6)
