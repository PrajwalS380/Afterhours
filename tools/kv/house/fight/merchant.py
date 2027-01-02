"""The merchant's house, 18 × 16 m on three floors: shop and counting room to the street, behind them a hall over two floors with a
gallery round it, a stair two metres wide, a loft for bales with a terrace over the street."""
from build import BRICK, CLOTH, GLASS, House, STEEL, STONE, WOOD

W, D, T, I = 18.0, 16.0, 0.45, 0.30                    # outside, thickness of outer and inner walls
S = 4.0                                              # storey
L, R, F, B = T, W - T, T, D - T                       # the inner faces
FRONT = 5.45                                         # the front rooms end here
REAR = FRONT + I
MIDX = 9.3                                           # wall between the two front rooms
SIDE = 11.1                                          # right end of the hall
KITCH = 10.25                                        # the stair's place ends here, the kitchen begins behind the wall
VOID = (3.0, 8.7, 8.0, 13.3)
WELL = (12.42, R, 5.85, 10.15)                       # hole in the floors for the stair
DOOR, WIDE, TWO, HIGH = 1.3, 1.6, 2.2, 2.4


def make():
    h = House("merchant", W, D, 3, S)
    top = 3 * S
    door = lambda a, w=WIDE, **m: ("door", a, a + w, 0.0, HIGH, m)
    window = lambda a, w=1.5, sill=0.9, **m: ("window", a, a + w, sill, 2.4, m)
    # ------------------------------------------------ outer walls
    h.wall("x", 0.0, T, 0.0, W, 0.0, 2 * S, [door(1.5, TWO), window(5.0, 2.4), window(10.3, 1.8), door(13.6, WIDE),
           *[("door", a, a + w, 0.0, 2.7, dict(base=S)) for a, w in ((1.6, 1.5), (6.2, 1.5), (11.0, 1.5), (14.9, 1.5))]], outer=True)
    h.wall("x", 0.0, T, 0.0, W, 2 * S, 2 * S + 1.05, outer=True)                                            # the terrace's parapet
    h.wall("d", 0.0, T, T, D - T, 0.0, 2 * S, [door(6.3, DOOR), window(10.0, 1.8), window(10.6, 1.6, base=S)], outer=True)
    h.wall("d", 0.0, T, REAR, D - T, 2 * S, top, [window(7.3, 1.6), window(12.2, 1.6)], outer=True)
    h.wall("d", 0.0, T, T, REAR, 2 * S, 2 * S + 1.05, outer=True)
    h.wall("d", R, T, T, D - T, 0.0, 2 * S, outer=True)                                                    # the neighbour leans on this side
    h.wall("d", R, T, REAR, D - T, 2 * S, top, [window(12.4, 1.6)], outer=True)
    h.wall("d", R, T, T, REAR, 2 * S, 2 * S + 1.05, outer=True)
    h.wall("x", B, T, 0.0, W, 0.0, top, [window(1.3, 1.5), door(4.8, TWO), door(13.0, DOOR), window(15.2, 1.5),
           ("door", 5.1, 6.6, 0.0, HIGH, dict(base=S)), window(8.6, 1.5, base=S), ("door", 13.6, 14.9, 0.0, HIGH, dict(base=S)),
           window(1.4, 1.6, base=2 * S), window(4.6, 1.6, base=2 * S), ("door", 9.4, 10.8, 0.0, HIGH, dict(base=2 * S)), window(13.4, 1.6, base=2 * S)], outer=True)
    # ------------------------------------------------ inner walls
    for f in (0, 1):
        y = f * S
        h.wall("x", FRONT, I, L, R, y, y + S - 0.3, [door(2.0 if f else 5.4, WIDE), door(9.65, DOOR)])
        h.wall("d", MIDX, I, F, FRONT, y, y + S - 0.3, [door(2.3 if f else 3.4, DOOR)])
        h.wall("d", SIDE, I, KITCH + I, B, y, y + S - 0.3, [door(11.4 if f else 13.3, WIDE)])
        h.wall("x", KITCH, I, SIDE, R, y, y + S - 0.3, [door(11.45, 1.2)] if f else [])
    h.wall("x", FRONT, I, 0.0, W, 2 * S, top, [door(1.4, WIDE), window(4.4, 1.8), door(7.6, WIDE), door(11.0, 1.35), window(14.0, 1.8)], outer=True)
    h.wall("d", SIDE, I, KITCH + I, B, 2 * S, top, [door(12.4, WIDE)])
    h.wall("x", KITCH, I, SIDE, R, 2 * S, top)
    # ------------------------------------------------ floors, balconies, roof
    h.box("base", 0.0, W, -0.5, 0.0, 0.0, D, STONE)
    h.floor(1, L, R, F, B, [VOID, WELL])
    h.floor(2, L, R, F, B, [WELL])
    h.floor(3, 0.0, W, FRONT, D, name="roof")
    h.box("floor", -1.7, W - 0.6, S - 0.2, S, -1.7, 0.0, STONE)                                               # balcony to the street
    h.box("rail", -1.7, W - 0.6, S, S + 0.95, -1.7, -1.6, STONE, holes=0.35)
    for x in (-1.7, W - 0.7):
        h.box("rail", x, x + 0.1, S, S + 0.95, -1.6, 0.0, STONE, holes=0.35)
    h.box("floor", 3.6, 16.4, S - 0.2, S, D, D + 1.8, STONE)                                                # and one to the yard, its stair comes up beside it
    h.box("rail", 5.47, 16.4, S, S + 0.95, D + 1.7, D + 1.8, STEEL, holes=0.7)
    h.box("rail", 16.3, 16.4, S, S + 0.95, D, D + 1.7, STEEL, holes=0.7)
    for x in (0.75, 4.7, 8.85, 13.0, W - 1.0):
        h.box("post", x, x + 0.25, 0.0, S - 0.2, -1.65, -1.4, STONE)
    # ------------------------------------------------ stairs
    for f in (0, 1):
        y = f * S
        h.flight("main%d.1" % f, "x", 12.42, 1, 5.85, 7.9, y, y + S / 2, 12, 0.28)
        h.box("landing", 15.5, R, y + S / 2 - 0.2, y + S / 2, 5.85, 10.15, STONE)
        h.flight("main%d.2" % f, "x", 15.5, -1, 8.1, 10.15, y + S / 2, y + S, 12, 0.28)
        h.box("rail", 12.42, 15.5, y + S / 2 if f else y + 1.0, y + S + 0.95, 7.95, 8.05, WOOD)
    h.box("rail", 12.32, 12.42, 2 * S, 2 * S + 0.95, 5.85, 7.95, WOOD, holes=0.6)
    h.box("rail", 12.32, 12.42, 0.0, 1.0, 7.95, 8.05, WOOD)
    h.flight("alley", "d", 5.3, -1, -1.7, -0.05, 0.0, S, 20, 0.27, STEEL, 0.06)                              # up the side of the house to the balcony
    for k in range(0, 19, 2):                         # its rail is solid, in one line with the balcony's: whoever climbs on the very edge glides along it, not into the balcony's end
        h.box("banister", -1.7, -1.61, 0.2 * (k + 1) - 0.1, 0.2 * (k + 2) + 0.9, 5.3 - 0.27 * min(k + 2, 19), 5.3 - 0.27 * k, STEEL, holes=0.7)
    h.flight("hall", "x", 7.56, -1, 8.3, 9.9, 0.0, S, 20, 0.24, WOOD, 0.08)                                       # a wooden stair across the hall: no stair alone decides who gets up
    for d in (8.24, 9.92):
        h.box("rail", 3.05, 7.56, 1.6, S + 0.95, d, d + 0.06, WOOD, holes=0.6)
    a, z = D + 1.85, D + 3.45                         # iron stairs in the yard, one over the other: the second way between the floors
    h.flight("yard", "x", 10.6, -1, a, z, 0.0, S, 20, 0.27, STEEL, 0.06)
    h.box("floor", 3.6, 5.47, S - 0.12, S, D + 1.8, z, STEEL)
    h.box("rail", 3.6, 5.47, S, S + 0.95, z - 0.08, z, STEEL, holes=0.7)
    h.box("rail", 3.6, 3.68, S, S + 0.95, D, z, STEEL, holes=0.7)
    x = h.flight("yard high", "x", 5.47, 1, a, z, S, 2 * S, 20, 0.27, STEEL, 0.06)
    h.box("floor", 9.2, x + 1.6, 2 * S - 0.12, 2 * S, D, D + 1.8, STEEL)
    h.box("floor", x, x + 1.6, 2 * S - 0.12, 2 * S, D + 1.8, z, STEEL)
    h.box("rail", x + 1.55, x + 1.6, 2 * S, 2 * S + 0.95, D, z, STEEL, holes=0.7)
    h.box("rail", 9.2, 9.25, 2 * S, 2 * S + 0.95, D, D + 1.8, STEEL, holes=0.7)
    h.box("rail", 9.2, x, 2 * S, 2 * S + 0.95, D + 1.75, D + 1.8, STEEL, holes=0.7)
    h.box("rail", x, x + 1.6, 2 * S, 2 * S + 0.95, z - 0.05, z, STEEL, holes=0.7)
    # ------------------------------------------------ the hall: columns, the gallery's rail, holes to shoot through
    x0, x1, d0, d1 = VOID
    for x, d in ((x0, d0), (x1, d0), (x0, d1), (x1, d1), ((x0 + x1) / 2, d0), ((x0 + x1) / 2, d1)):
        h.box("post", x - 0.22, x + 0.22, 0.0, 2 * S - 0.3, d - 0.22, d + 0.22, STONE)
    h.box("post", SIDE - 0.05, SIDE + 0.35, 0.0, top, 7.5, 8.5, STONE)
    for a, b, c, d in ((x0, x1, d0 - 0.05, d0 + 0.05), (x0, x1, d1 - 0.05, d1 + 0.05), (x0 - 0.05, x0 + 0.05, 9.92, d1), (x1 - 0.05, x1 + 0.05, d0, d1)):
        h.box("rail", a, b, S, S + 0.95, c, d, WOOD, holes=0.5)
    # ------------------------------------------------ rooms
    for f, a, b in ((0, "shop", "counting"), (1, "salon", "bedroom")):
        h.room(a, f, L, MIDX, F, FRONT, a)
        h.room(b, f, MIDX + I, R, F, FRONT, b)
    h.room("hall", 0, L, SIDE, REAR, B, "hall")
    h.room("stair0", 0, SIDE, R, REAR, KITCH, "stairs")
    h.room("kitchen", 0, SIDE + I, R, KITCH + I, B, "kitchen")
    h.room("gallery", 1, L, SIDE, REAR, B, "passage")
    h.room("stair1", 1, SIDE, R, REAR, KITCH, "stairs")
    h.room("study", 1, SIDE + I, R, KITCH + I, B, "study")
    h.room("terrace", 2, L, R, F, FRONT, "terrace", open_=True)
    h.room("loft", 2, L, SIDE, REAR, B, "loft")
    h.room("stair2", 2, SIDE, R, REAR, KITCH, "stairs")
    h.room("dyes", 2, SIDE + I, R, KITCH + I, B, "dyes")
    things(h)
    return h


def things(h):
    p = h.put
    # shop: a stone counter, shelves of cloth one can lean past, bales
    p("counter", 0, 4.3, 7.0, 2.8, 3.5, 1.1, STONE)
    p("cloth shelf", 0, 0.5, 1.7, 2.7, 3.2, 2.2, WOOD, moves="push")
    p("cloth shelf", 0, 2.4, 2.9, 3.3, 5.0, 2.2, WOOD, moves="push")
    p("bales", 0, 8.2, 9.3, 0.6, 1.9, 1.3, CLOTH)
    p("bales", 0, 8.4, 9.3, 4.72, 5.45, 1.9, CLOTH)
    # counting room
    p("safe", 0, 16.4, 17.4, 4.5, 5.35, 1.4, STEEL)
    p("desk", 0, 12.4, 14.4, 2.7, 3.5, 1.1, WOOD, moves="tip")
    p("ledger shelf", 0, 11.4, 11.9, 0.5, 2.0, 2.2, WOOD, moves="push")
    p("letter chest", 0, 11.3, 12.4, 4.7, 5.35, 1.1, WOOD)
    p("bench", 0, 16.6, 17.4, 1.5, 3.2, 1.1, WOOD)
    # hall: the scale for bales in the middle, benches of stone, a cart
    p("stone bench", 0, 4.6, 7.1, 11.3, 12.2, 1.1, STONE)
    p("bale scale", 0, 9.2, 10.3, 10.6, 11.9, 1.5, STEEL)
    p("bales", 0, 0.6, 1.7, 8.2, 9.7, 1.6, CLOTH)
    p("bales", 0, 1.0, 2.2, 13.9, 15.0, 1.3, CLOTH)
    p("handcart", 0, 7.6, 8.8, 13.9, 14.9, 1.1, WOOD, moves="push")
    p("bales", 0, 9.6, 10.45, 14.3, 15.5, 1.7, CLOTH)
    p("bales", 0, 8.2, 9.2, 5.95, 6.9, 1.4, CLOTH)
    p("bales", 0, 3.4, 4.5, 13.4, 14.6, 2.0, CLOTH)                                          # these two are high: else everything happens in the hall
    p("bales", 0, 7.6, 8.7, 11.2, 12.4, 2.0, CLOTH)
    p("sacks", 0, 13.0, 13.9, 9.6, 10.2, 1.2, CLOTH)                                       # under the stair
    # kitchen
    p("stone hearth", 0, 16.6, 17.55, 11.0, 14.2, 1.1, STONE)
    p("stone table", 0, 13.4, 15.2, 12.3, 13.3, 1.1, STONE)
    p("water jar", 0, 11.5, 12.2, 11.4, 12.1, 1.2, STONE)
    p("grain bins", 0, 11.6, 12.6, 14.75, 15.55, 1.4, STEEL)
    # salon: sofas, a cupboard with mirrors, a heavy table
    p("table", 1, 4.6, 6.8, 2.7, 3.8, 1.1, WOOD, moves="tip")
    p("mirror cupboard", 1, 1, 2.2, 2.7, 3.2, 2.1, WOOD, moves="push")
    p("sofa", 1, 3.45, 5.6, 0.55, 1.35, 1.1, WOOD, moves="push")
    p("piano", 1, 4.3, 6.1, 4.55, 5.35, 1.2, WOOD)
    # bedroom
    p("bed", 1, 13.0, 15.2, 2.6, 4.6, 1.1, WOOD)
    p("wardrobe", 1, 16.9, 17.5, 1.6, 3.4, 2.1, WOOD, moves="push")
    p("clothes cupboard", 1, 11.4, 12.0, 3.7, 5.35, 2.1, WOOD, moves="push")
    p("screen", 1, 12.3, 12.5, 1.3, 2.9, 1.9, CLOTH)
    # gallery: what stands along the walls hides one side of it
    p("chest", 1, 0.5, 1.3, 9.0, 10.3, 1.1, WOOD)
    p("cupboard", 1, 7.3, 8.6, 15.0, 15.5, 2.0, WOOD, moves="push")
    p("chest", 1, 4.4, 5.8, 5.8, 6.4, 1.1, WOOD)
    p("chest", 1, 8.2, 9.3, 5.8, 6.4, 1.1, WOOD)
    p("glass cupboard", 1, 7.75, 9.05, 3.9, 4.4, 2.1, WOOD, moves="push")
    p("glass urn", 1, 8.15, 8.85, 0.5, 1.15, 1.2, STONE)
    p("cupboard", 1, 1.15, 1.7, 5.8, 6.9, 2.0, WOOD, moves="push")
    p("cupboard", 1, 8.8, 9.4, 10.3, 11.7, 2.0, WOOD, moves="push")
    p("cupboard", 1, 10.35, 11.05, 10.6, 11.1, 2.0, WOOD, moves="push")
    p("cupboard", 1, 10.45, 11.05, 13.2, 14.7, 2.0, WOOD, moves="push")
    # study
    p("stone table", 1, 13.6, 15.5, 12.2, 13.1, 1.1, STONE)
    p("map cupboard", 1, 16.9, 17.5, 13.6, 15.2, 1.3, WOOD, moves="push")
    p("globe", 1, 12.95, 13.6, 10.65, 11.3, 1.2, WOOD)
    p("chest", 1, 12.2, 13.2, 14.6, 15.3, 1.1, WOOD)
    p("book shelf", 1, 11.45, 11.95, 13.6, 15.4, 2.2, WOOD, moves="push")
    # terrace: water tank, flower boxes of stone, a store of poles
    p("tank", 2, 15.2, 16.9, 2.6, 4.2, 1.6, STEEL)
    p("stone box", 2, 5.0, 7.2, 1.9, 2.6, 1.1, STONE)
    p("stone box", 2, 11.0, 12.6, 1.6, 2.3, 1.1, STONE)
    p("stone box", 2, 1.4, 2.1, 1.6, 3.4, 1.1, STONE)
    p("stone box", 2, 2.7, 4, 4.6, 5.2, 1.1, STONE)
    p("stone box", 2, 15.5, 16.6, 4.75, 5.4, 1.1, STONE)
    p("poles", 2, 9.3, 10.3, 3.4, 4.9, 1.2, WOOD)
    # loft: a maze of bales, racks of cloth
    for x, d, a, b, z in ((1.4, 7.4, 2.6, 1.3, 1.9), (0.8, 14.05, 1.1, 0.7, 1.2), (6.2, 7.6, 1.3, 2.2, 1.9), (1.7, 11.0, 1.3, 2.4, 1.3), (4.7, 11.7, 2.4, 1.3, 1.9), (9, 11.5, 1.3, 1.3, 1.3), (6.6, 14.1, 2.0, 1.0, 1.9), (4.2, 14.2, 1.3, 1.2, 1.1), (9.9, 5.95, 1.05, 1.3, 1.9)):
        p("bales", 2, x, x + a, d, d + b, z, CLOTH)
    # dye room: vats of stone, a drying rack
    p("vat", 2, 13.2, 14.5, 12.0, 13.3, 1.1, STONE)
    p("vat", 2, 15.8, 17.1, 12.0, 13.3, 1.1, STONE)
    p("cloth roll", 2, 11.2, 11.9, 9.75, 10.2, 1.2, CLOTH)
    p("jars", 2, 15.8, 16.7, 14.4, 15.1, 1.1, STONE)
    p("drying rack", 2, 12.3, 12.8, 14.0, 15.4, 2.0, WOOD, moves="push")
