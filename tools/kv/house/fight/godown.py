"""The godown, 40 × 22 m: three halls behind each other under one roof with holes in it, bales and boxes stacked to a maze, a wooden
gallery all round, planks over the middle, hatches with a hoist to the street."""
from build import BRICK, CLOTH, House, STEEL, STONE, WOOD

W, D, T, I = 40.0, 22.0, 0.50, 0.40
S = 4.4
L, R, F, B = T, W - T, T, D - T
P1, P2 = 13.0, 26.6                                  # the two fire walls
TOP = 8.0                                             # the walls; each hall has a roof of its own with its gable to the street
RIDGE = 3.0
G = 2.6                                               # how wide the gallery is
HIGH = 2.6
VOIDS = [(3.1, 10.4, 3.1, B - G), (P1 + I + G, P2 - G, 3.1, B - G), (29.6, R - G, 3.1, B - G)]


def make():
    h = House("godown", W, D, 2, S, 0.25)
    door = lambda a, w=1.6, **m: ("door", a, a + w, 0.0, HIGH, m)
    window = lambda a, w=1.6, sill=0.9, **m: ("window", a, a + w, sill, 2.5, m)
    gate = lambda a, w, down: ("shutter", a, a + w, 0.0, 3.2, dict(down=down))
    h.wall("x", 0.0, T, 0.0, W, 0.0, TOP, [gate(4.6, 3.4, 0.6), gate(18.2, 3.6, 0.0), gate(31.6, 3.4, 0.0), window(9.8), window(14.6), window(23.6), window(36.6),
           ("door", 5.4, 7.2, 0.0, HIGH, dict(base=S)), ("door", 19.1, 20.9, 0.0, HIGH, dict(base=S)), ("door", 32.4, 34.2, 0.0, HIGH, dict(base=S)), window(1.4, base=S), window(10.0, base=S), window(15.0, base=S), window(23.4, base=S), window(28.0, base=S), window(36.8, base=S)], outer=True)
    h.wall("x", B, T, 0.0, W, 0.0, TOP, [door(3.6, 2.0), door(21.6, 2.0), door(34.0, 2.0), window(8.6), window(15.6), window(29.0),
           window(4.4, base=S), window(10.2, base=S), ("door", 19.0, 20.6, 0.0, HIGH, dict(base=S)), window(24.0, base=S), window(30.0, base=S), window(35.6, base=S)], outer=True)
    h.wall("d", 0.0, T, T, D - T, 0.0, TOP, [door(17.6, 2.0), window(4.6), window(15.0), window(5.4, base=S), window(14.6, base=S)], outer=True)
    h.wall("d", R, T, T, D - T, 0.0, TOP, [door(12.2, 2.0), window(6.2), window(17.0), ("door", 9.6, 11.2, 0.0, HIGH, dict(base=S)), window(16.0, base=S)], outer=True)
    for x, a, b in ((P1, 4.4, 14.6), (P2, 6.6, 15.4)):
        h.wall("d", x, I, F, B, 0.0, TOP, [("door", a, a + 2.8, 0.0, 3.0, {}), ("door", b, b + 2.4, 0.0, 3.0, {}), ("window", 10.4, 12.2, 0.9, 2.2, {}),
               ("door", 1.0, 2.6, 0.0, HIGH, dict(base=S)), ("door", B - 2.1, B - 0.5, 0.0, HIGH, dict(base=S))])
    # ------------------------------------------------ floors
    h.box("base", 0.0, W, -0.5, 0.0, 0.0, D, STONE)
    west, mid, east = VOIDS
    h.floor(1, L, P1, F, B, [west, (L, 3.1, 7.6, 13.9)], stuff=WOOD, thick=0.2)
    h.floor(1, P1 + I, P2, F, B, [mid], stuff=WOOD, thick=0.2)
    h.floor(1, P2 + I, R, F, B, [east, (R - G, R, 3.6, 9.4)], stuff=WOOD, thick=0.2)
    h.floor(2, 0.0, W, 0.0, D, name="roof", y=TOP + RIDGE + 0.1, thick=0.1, stuff=STEEL)          # where bullets end: what one sees is below
    holes = [(3.4, 5.6, 8.2, 11.0), (8.6, 10.2, 15.6, 17.4), (15.0, 17.0, 12.0, 15.0), (22.2, 23.8, 5.0, 7.4), (30.4, 32.4, 9.0, 12.4), (35.0, 37.0, 15.4, 17.0)]
    for a, b in ((0.0, P1 + I / 2), (P1 + I / 2, P2 + I / 2), (P2 + I / 2, W)):
        m, o = (a + b) / 2, 0.45
        h.slope(a - (o if a == 0.0 else 0.0), m, -o, D + o, TOP - (o * RIDGE / (m - a) if a == 0.0 else 0.0), TOP + RIDGE, without=holes)
        h.slope(m, b + (o if b == W else 0.0), -o, D + o, TOP + RIDGE, TOP - (o * RIDGE / (m - a) if b == W else 0.0), without=holes)
        h.gable(a, b, TOP, RIDGE - 0.12, 0.0, T), h.gable(a, b, TOP, RIDGE - 0.12, B, T)
        for k in range(5):                                  # trusses of teak: a tie, two rafters, a post, two struts
            d = 2.9 + k * 4.05
            h.beam((a, TOP - 0.1, d), (b, TOP - 0.1, d), 0.22), h.beam((m, TOP - 0.1, d), (m, TOP + RIDGE - 0.15, d), 0.18)
            for x in (a, b):
                h.beam((x, TOP - 0.1, d), (m, TOP + RIDGE - 0.22, d), 0.18), h.beam((m, TOP + 0.2, d), ((x + m) / 2, TOP + RIDGE / 2 - 0.2, d), 0.12)
        # to the street: a hoist over the loading door, piers, a round window in the gable
        h.beam((m, TOP + 0.9, 1.4), (m, TOP + 0.9, -1.9), 0.26), h.beam((m, TOP - 0.2, 0.0), (m, TOP + 0.8, -1.4), 0.14)
        h.beam((m, TOP + 0.75, -1.65), (m, 5.6, -1.65), 0.035, STEEL)
        h.box("canopy", m - 3.4, m + 3.4, 3.62, 3.72, -1.9, 0.0, STEEL)
        for x in (m - 3.2, m + 3.2):
            h.beam((x, 2.6, 0.0), (x, 3.6, -1.7), 0.1, STEEL)
    for x in (0.0, P1 - 0.1, P2 - 0.1, W - 0.6):
        h.box("wall", x, x + 0.6, 0.0, TOP, -0.22, 0.0, BRICK), h.box("wall", x, x + 0.6, 0.0, TOP, D, D + 0.22, BRICK)
    # planks over the middle of each hall: the short way, and seen by everybody
    x0, x1, d0, d1 = mid
    h.box("floor", 19.2, 21.2, S - 0.14, S, d0, d1, WOOD)
    for x in (19.2, 21.12):
        h.box("rail", x, x + 0.08, S, S + 1.0, d0, d1, WOOD, holes=0.6)
    x0, x1, d0, d1 = east
    h.box("floor", x0, x1, S - 0.14, S, 13.0, 15.0, WOOD)
    for d in (13.0, 14.92):
        h.box("rail", x0, x1, S, S + 1.0, d, d + 0.08, WOOD, holes=0.6)
    # ------------------------------------------------ stairs: a wooden one in the west, an iron one in the east, an iron one outside
    h.flight("west", "d", 13.9, -1, L, L + 1.9, 0.0, S, 24, 0.27, WOOD, 0.08)
    h.box("rail", L + 1.95, L + 2.03, 1.6, S + 0.95, 7.69, 12.4, WOOD, holes=0.6)
    h.box("rail", L + 1.95, 3.1, S, S + 1.0, 13.82, 13.9, WOOD, holes=0.6)
    h.flight("east", "d", 3.6, 1, R - 1.9, R, 0.0, S, 22, 0.27, STEEL, 0.05)
    h.box("rail", R - 2.03, R - 1.95, 1.6, S + 0.95, 5.0, 9.27, STEEL, holes=0.7)
    # ------------------------------------------------ rails and posts of the gallery
    for (x0, x1, d0, d1), gaps in ((west, []), (mid, [(19.2, 21.2)]), (east, [])):
        for d in (d0 - 0.08, d1):
            a = x0
            for u, v in gaps + [(x1, x1)]:
                h.box("rail", a, u, S, S + 1.0, d, d + 0.08, WOOD, holes=0.6)
                a = v
        for x in (x0 - 0.08, x1):
            cut = [(13.0, 15.0)] if (x0, x1) == east[:2] else []
            a = d0
            for u, v in cut + [(d1, d1)]:
                if not (x < 3.1 and u > 7.6 and a < 13.9) and not (x > R - G - 0.1 and a < 9.4):
                    h.box("rail", x, x + 0.08, S, S + 1.0, a, u, WOOD)
                elif x < 3.1:
                    h.box("rail", x, x + 0.08, S, S + 1.0, a, 7.6, WOOD), h.box("rail", x, x + 0.08, S, S + 1.0, 13.9, u, WOOD)
                else:
                    h.box("rail", x, x + 0.08, S, S + 1.0, 9.4 + 1.6, u, WOOD) if u > 11.0 else None
                a = v
        for x in (x0 - 0.16, (x0 + x1) / 2 - 1.6, x1 + 0.16):
            for d in (d0 - 0.16, d1 + 0.16):
                h.box("post", x - 0.13, x + 0.13, 0.0, TOP, d - 0.13, d + 0.13, WOOD)
    # ------------------------------------------------ rooms
    for id_, a, b in (("west", L, P1), ("middle", P1 + I, P2), ("east", P2 + I, R)):
        h.room(id_ + " hall", 0, a, b, F, B, "hall")
        h.room(id_ + " gallery", 1, a, b, F, B, "passage")
    things(h)
    return h


def things(h):
    p = h.put
    bale = lambda f, x, d, w=1.8, l=1.4, high=1.15, **m: p("bales", f, x, x + w, d, d + l, high, CLOTH, **m)
    tall = lambda f, x, d, w=1.8, l=1.6: p("bale stack", f, x, x + w, d, d + l, 2.4, CLOTH)
    crate = lambda f, x, d, w=1.3, l=1.3, high=1.15: p("crates", f, x, x + w, d, d + l, high, WOOD)
    # beside each gate something low: who comes in isn't alone in the light
    for x in (3.0, 8.4, 16.8, 22.2, 30.2, 35.4):
        crate(0, x, 0.7, 1.1, 1.0)
    # west hall: cotton. High stacks in the middle of the ways, low ones beside them
    bale(0, 4.2, 3.6), tall(0, 7.6, 5.2), bale(0, 4.0, 7.4, 1.4, 2.0), bale(0, 10.8, 2.6, 1.6, 1.3), tall(0, 4.6, 12.0, 1.6, 2.0), tall(0, 7.6, 9.2, 2.0, 1.3), bale(0, 10.6, 8.6, 1.3, 1.8)
    tall(0, 7.6, 12.6, 1.6, 1.8), bale(0, 10.4, 13.2, 1.4, 1.4), tall(0, 7.0, 16.2, 2.0, 1.5), bale(0, 1.2, 15.6, 1.6, 1.3), bale(0, 3.6, 17.2, 1.6, 1.2), bale(0, 10.4, 17.6, 1.6, 1.3), crate(0, 1.0, 2.2), bale(0, 6.4, 19.2, 1.6, 1.2)
    # middle hall: tea chests and crates, a lorry's cart, a scale
    crate(0, 14.4, 2.4), p("crate stack", 0, 16.4, 17.8, 5.4, 6.8, 2.4, WOOD), crate(0, 19.4, 4.6, 2.0, 1.2), crate(0, 23.2, 2.6), p("crate stack", 0, 22.6, 24.0, 6.6, 8.0, 2.4, WOOD), crate(0, 14.2, 7.5, 1.3, 1.6)
    crate(0, 17.8, 9.2, 1.4, 1.4), p("cart", 0, 20.2, 22.6, 10.4, 11.8, 1.2, WOOD), crate(0, 24.6, 9.7, 1.3, 1.5), crate(0, 15.0, 12.0, 1.6, 1.3), p("crate stack", 0, 17.6, 19.0, 13.2, 14.6, 2.4, WOOD)
    crate(0, 21.4, 14.6, 1.6, 1.3), crate(0, 24.4, 15.6, 1.2, 1.4), crate(0, 14.4, 17.3, 1.4, 1.3), crate(0, 19.0, 17.4, 1.8, 1.2), crate(0, 23.8, 18.8, 1.4, 1.2), crate(0, 14.6, 19.6, 1.4, 1.2)
    # east hall: sacks, spice drums, a brick strongroom without a roof
    h.box("strong wall", 31.8, 35.2, 0.0, 2.6, 6.0, 6.3, BRICK), h.box("strong wall", 31.8, 32.1, 0.0, 2.6, 6.3, 9.0, BRICK)
    sack = lambda f, x, d, w=1.7, l=1.3, high=1.15: p("sacks", f, x, x + w, d, d + l, high, CLOTH)
    drum = lambda f, x, d, w=1.2, l=1.2: p("drums", f, x, x + w, d, d + l, 1.1, STEEL)
    sack(0, 28.0, 2.6), sack(0, 33.6, 7.6, 1.6, 1.3), sack(0, 28.4, 5.2, 1.3, 1.8), sack(0, 35.4, 10.4, 1.8, 1.3), drum(0, 28.8, 9.4), p("sack stack", 0, 30.6, 32.4, 11.6, 13.0, 2.3, CLOTH), sack(0, 34.4, 13.6, 1.4, 1.8)
    drum(0, 28.1, 14.0), crate(0, 25.4, 1.7, 1.0, 1.0), crate(0, 25.0, 4.6, 1.2, 1.0), bale(0, 0.6, 9.4, 1.4, 1.2), sack(0, 31.4, 15.6, 1.8, 1.3), p("sack stack", 0, 35.0, 36.8, 17.0, 18.4, 2.3, CLOTH), drum(0, 28.6, 18.4), sack(0, 31.4, 18.8, 1.7, 1.2), sack(0, 37.6, 15.0, 1.3, 1.5), drum(0, 35.4, 3.0)
    # gallery: what was hoisted up
    crate(1, 2.2, 14.4, 0.7, 1.0), crate(1, 30.9, 13.1, 1.0, 0.95), crate(1, 34.2, 13.95, 1.0, 0.95)
    crate(1, 11.0, 20.6, 0.9, 0.8, 1.1)
    crate(1, 36.95, 9.7, 0.7, 1.0)
    for x, d in ((20.1, 3.6), (19.3, 7.4), (20.1, 11.2), (19.3, 15.0)):
        crate(1, x, d, 1.0, 1.1, 1.1)                       # left lying on the planks
    for x, d in ((3.4, 0.6), (9.4, 0.6), (14.0, 0.6), (17.2, 0.6), (22.9, 0.6), (28.6, 0.6), (30.6, 0.6), (35.4, 0.6), (2.4, 20.2), (7.4, 20.2), (15.0, 20.2), (17.4, 20.2), (22.0, 20.2), (28.4, 20.2), (32.8, 20.2), (36.6, 20.2)):
        crate(1, x, d, 1.4, 1.0, 1.1)
    for x, d in ((11.7, 5.0), (11.7, 8.2), (11.7, 12.0), (11.7, 15.6), (13.6, 6.0), (13.6, 13.4), (25.4, 5.0), (25.4, 12.6), (25.4, 17.4), (25.4, 3.3), (25.4, 9.2), (27.2, 5.0), (27.2, 8.2), (27.2, 12.6), (27.2, 16.0), (0.7, 5.0), (0.7, 16.2), (38.3, 11.6), (38.3, 15.0), (38.3, 17.6), (11.7, 18.4), (27.2, 2.6), (13.6, 9.6)):
        bale(1, x, d, 1.1, 1.4, 1.1)
