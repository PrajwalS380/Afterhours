"""The workshop row, 24 × 12 m on two floors: an engine hall under a crane, a gallery all round it, two bays with steel shutters."""
from build import BRICK, CLOTH, GLASS, House, STEEL, STONE, WOOD

W, D, T, I = 24.0, 12.0, 0.40, 0.30
S = 4.0
L, R, F, B = T, W - T, T, D - T
HALL = 15.2                                          # right end of the engine hall
BAY = HALL + I
PART = 7.9                                            # wall between foundry and engines
MID = 6.2                                            # wall between the bay to the street and the store behind it
VOID = (2.4, 12.9, 2.3, 9.2)
STAIR = (2.6, 9.04)                                  # the stair's hole in the gallery, along x
TOP = 8.6
DOOR, WIDE, HIGH = 1.3, 1.6, 2.4


def make():
    h = House("works", W, D, 2, S, 0.25)
    door = lambda a, w=WIDE, **m: ("door", a, a + w, 0.0, HIGH, m)
    window = lambda a, w=1.6, sill=0.9, **m: ("window", a, a + w, sill, 2.6, m)
    # three steel shutters to the street: one up, one half down, one down until somebody pulls it
    h.wall("x", 0.0, T, 0.0, W, 0.0, TOP, [("shutter", 1.6, 5.0, 0.0, 3.2, dict(down=0.0)), ("shutter", 8.6, 12.0, 0.0, 3.2, dict(down=0.62)), ("shutter", 17.4, 20.8, 0.0, 3.2, dict(down=0.0)),
           window(5.6, base=S), window(16.4, 1.8, base=S), ("door", 19.2, 20.6, 0.0, HIGH, dict(base=S)), window(21.4, base=S)], outer=True)
    h.wall("d", 0.0, T, T, D - T, 0.0, TOP, [door(5.2, WIDE), window(8.4), window(4.0, base=S), window(7.4, base=S)], outer=True)
    h.wall("d", R, T, T, D - T, 0.0, TOP, [window(2.4, 2.0), window(2.4, base=S)], outer=True)
    h.wall("x", B, T, 0.0, W, 0.0, TOP, [door(12.6, WIDE), window(1.4), door(16.3, 1.5),
           window(0.7, base=S), window(6.0, base=S), window(20.4, base=S)], outer=True)
    h.wall("d", HALL, I, F, B, 0.0, TOP, [door(3.6, 2.2), door(9.0, WIDE), ("door", 2.6, 4.2, 0.0, HIGH, dict(base=S)), ("door", 9.6, 11.0, 0.0, HIGH, dict(base=S)), ("window", 5.0, 6.0, 0.9, 2.0, dict(base=S))])
    h.wall("d", PART, I, F, 9.2, 0.0, 7.0, [("door", 0.9, 3.1, 0.0, 2.6, {}), ("door", 6.3, 8.5, 0.0, 2.6, {}), ("door", 0.55, 2.15, 0.0, 2.6, dict(base=S)), ("window", 4.4, 6.4, 0.9, 2.0, dict(base=S))])      # the crane runs over it
    h.wall("x", MID, I, BAY, R, 0.0, S - 0.25, [door(18.0, WIDE), window(21.2, 1.6)])
    h.wall("x", MID, I, BAY, R, S, TOP, [door(16.2, WIDE), door(21.6, DOOR)])
    # ------------------------------------------------ floors
    h.box("base", 0.0, W, -0.5, 0.0, 0.0, D, STONE)
    h.floor(1, L, HALL, F, B, [VOID, (STAIR[0], STAIR[1], 9.2, B)], stuff=STEEL, thick=0.12)
    h.floor(1, HALL, R, F, B, [(18.9, R, 8.3, B)])
    h.floor(2, 0.0, W, 0.0, D, name="roof", y=TOP + 0.1, thick=0.1, stuff=STEEL)
    h.box("canopy", 13.6, 23.6, S - 0.55, S - 0.45, -2.4, 0.0, STEEL)                                      # a tin roof over the pavement: the way out of the drawing office
    for x in (13.8, 18.4, 23.2):
        h.box("post", x, x + 0.14, 0.0, S - 0.55, -2.3, -2.16, STEEL)
    # ------------------------------------------------ stairs
    h.flight("steel", "x", STAIR[1], -1, 9.45, 11.55, 0.0, S, 24, 0.28, STEEL, 0.05)
    h.box("rail", STAIR[0], STAIR[1], 2.0, S + 0.95, 9.3, 9.38, STEEL, holes=0.7)
    h.box("rail", STAIR[1], STAIR[1] + 0.08, S, S + 0.95, 9.2, B, STEEL, holes=0.7)
    x = 18.9                                          # a stair of stone in the other half, turning at a landing
    h.flight("stone.1", "x", x, 1, 8.3, 9.92, 0.0, S / 2, 12, 0.28)
    h.box("landing", x + 11 * 0.28, R, S / 2 - 0.2, S / 2, 8.3, B, STONE)
    h.flight("stone.2", "x", x + 11 * 0.28, -1, 9.98, B, S / 2, S, 12, 0.28)
    h.box("rail", x, x + 11 * 0.28, 1.0, S + 1.05, 9.92, 9.98, STEEL)
    h.box("rail", x, R, S, S + 1.05, 8.22, 8.3, STEEL)
    # ------------------------------------------------ the gallery, the crane one can walk over
    x0, x1, d0, d1 = VOID
    h.box("crane walk", 10.9, 12.3, S - 0.12, S, d0, d1, STEEL)
    for x in (10.9, 12.22):
        h.box("rail", x, x + 0.08, S, S + 1.05, d0, d1, STEEL)
    for a, b, c, d in ((x0, 10.9, d0 - 0.05, d0 + 0.03), (12.3, x1, d0 - 0.05, d0 + 0.03), (x0, STAIR[0], d1, d1 + 0.08), (STAIR[1], 10.9, d1, d1 + 0.08), (12.3, x1, d1, d1 + 0.08), (x0 - 0.05, x0 + 0.03, d0, d1), (x1 - 0.03, x1 + 0.05, d0, d1)):
        h.box("rail", a, b, S, S + 1.05, c, d, STEEL)
    for x in (x0, 8.05, x1):
        for d in (d0 - 0.12, d1 + 0.12) if x != 8.05 else (d0 - 0.12,):
            h.box("post", x - 0.12, x + 0.12, 0.0, TOP, d - 0.12, d + 0.12, STEEL)
    for d in (d0 - 0.3, d1 + 0.06):
        h.box("crane rail", L, HALL, TOP - 1.35, TOP - 1.1, d, d + 0.24, STEEL)
    # ------------------------------------------------ rooms
    h.room("foundry", 0, L, PART, F, B, "foundry")
    h.room("engines", 0, PART + I, HALL, F, B, "engines")
    h.room("bay", 0, BAY, R, F, MID, "bay")
    h.room("store", 0, BAY, R, MID + I, B, "stairs")
    h.room("west gallery", 1, L, PART, F, B, "passage")
    h.room("east gallery", 1, PART + I, HALL, F, B, "passage")
    h.room("drawing", 1, BAY, R, F, MID, "drawing")
    h.room("landing", 1, BAY, R, MID + I, B, "stairs")
    things(h)
    return h


def things(h):
    p = h.put
    # foundry: the furnace in the middle, moulds, sand
    p("furnace", 0, 3.2, 5.0, 4.7, 6.5, 2.2, BRICK)
    h.box("chimney", 3.4, 4.8, 2.2, TOP, 4.9, 6.3, BRICK)
    p("moulds", 0, 5.4, 7.0, 3.5, 4.2, 1.1, STONE)
    p("mould stack", 0, 2.4, 3.8, 2.3, 2.9, 1.2, STONE)
    p("sand box", 0, 0.5, 1.6, 2.0, 3.8, 1.1, STONE)
    p("ingots", 0, 5.6, 7.0, 8.0, 8.8, 1.1, STEEL)
    p("coke", 0, 1.2, 2.3, 8.1, 9.2, 1.2, STONE)
    p("tool cupboard", 0, 5.4, 7.0, 0.45, 1.0, 2.1, STEEL, moves="push")
    # engines: a boat's engine on its bed, lathes, plates on edge, a drill press
    p("engine bed", 0, 10.6, 13.2, 5, 6.4, 1.4, STEEL)
    p("lathe", 0, 9.5, 11.7, 8, 8.8, 1.2, STEEL)
    p("plates", 0, 9.2, 11.2, 1.8, 2.4, 1.5, STEEL)
    p("drill press", 0, 13.0, 13.8, 7.6, 8.4, 2.1, STEEL)
    p("drums", 0, 13.9, 15.1, 1.0, 2.2, 1.1, STEEL)
    p("work bench", 0, 10.1, 12.1, 10.7, 11.5, 1.1, WOOD, moves="tip")
    # bay: a van's body on stands, tyres, a compressor
    p("hull", 0, 18.0, 21.4, 2.3, 3.9, 1.5, WOOD)
    p("tyres", 0, 21.9, 23.0, 0.6, 1.5, 1.3, CLOTH)
    p("tyres", 0, 22.7, 23.5, 4.3, 5.0, 1.3, CLOTH)
    p("tyres", 0, 16.25, 17.15, 0.8, 1.8, 1.3, CLOTH)
    p("compressor", 0, 16.2, 17.3, 4.6, 5.5, 1.2, STEEL)
    # store under the stairs
    p("steel shelf", 0, 20.6, 22.6, 6.95, 7.5, 2.2, STEEL)
    p("crates", 0, 15.6, 16.6, 7.0, 7.8, 1.2, WOOD)
    p("crates", 0, 17.0, 18.0, 8.6, 9.5, 1.2, WOOD)
    # gallery
    p("plate box", 1, 0.45, 1.25, 6.0, 7.2, 1.1, STEEL)
    p("tool cupboard", 1, 5, 6.4, 0.45, 0.95, 2.0, STEEL, moves="push")
    p("plate box", 1, 11.4, 12.7, 0.45, 1.1, 1.1, STEEL)
    p("rope drum", 1, 14.1, 15.1, 5.6, 6.8, 1.1, WOOD)
    p("plate box", 1, 0.45, 1.25, 7.9, 8.8, 1.1, STEEL)
    p("tool cupboard", 1, 0.45, 0.95, 9.5, 10.6, 2.0, STEEL, moves="push")
    p("plate box", 1, 13.5, 14.5, 10.95, 11.55, 1.1, STEEL)
    p("plates", 1, 9.0, 10.0, 0.45, 1.1, 1.1, STEEL)
    p("tool cupboard", 1, 11.6, 12.2, 10.3, 11.55, 2.0, STEEL, moves="push")
    p("rope drum", 1, 9.4, 10.3, 9.5, 10.4, 1.1, WOOD)
    # drawing office
    p("cupboard", 1, 16.2, 16.7, 0.8, 2.2, 2.1, WOOD, moves="push")
    p("drawing table", 1, 17.6, 19.8, 2.6, 3.7, 1.1, WOOD, moves="tip")
    p("chest", 1, 15.55, 16.1, 4.35, 4.95, 1.1, WOOD)
    p("plan chest", 1, 21.4, 22.8, 2.7, 3.7, 1.1, STEEL)
    p("cupboard", 1, 18.4, 20.4, 5.6, 6.15, 2.1, WOOD, moves="push")
    # landing: wooden shapes for casting
    p("crates", 1, 22.1, 23.2, 7.1, 7.8, 1.2, WOOD)
    p("pattern rack", 1, 17, 17.5, 8.8, 10.4, 2.1, WOOD, moves="push")
    p("wheel patterns", 1, 19.6, 20.9, 7.5, 8.15, 1.2, WOOD)
    p("crates", 1, 15.6, 16.5, 7.4, 8.4, 1.1, WOOD)
