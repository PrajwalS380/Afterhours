"""Houses to fight in (K-55, chapter 71): written as rooms, walls with holes, stairs and things to hide behind, all in the
house's own metres: x to the right seen from the street, y up from the ground floor, d into the house (as in common.py).
Every box is something that stops a body. What it does against a bullet stands beside it: `stops` = how many rounds (99 = all)."""
import json

STONE, BRICK, STEEL, WOOD, CLOTH, GLASS = "stone", "brick", "steel", "wood", "cloth", "glass"
STOPS = {STONE: 99, BRICK: 99, STEEL: 99, WOOD: 3, CLOTH: 2, GLASS: 0}


class House:
    def __init__(self, id_, wide, deep, floors, storey, slab=0.3):
        self.id, self.wide, self.deep, self.floors, self.storey, self.slab = id_, wide, deep, floors, storey, slab
        self.boxes, self.rooms, self.holes, self.stairs, self.voids, self.looks = [], [], [], [], [], []

    # ------------------------------------------------ shape
    def box(self, name, x0, x1, y0, y1, d0, d1, stuff=BRICK, **more):
        if min(x1 - x0, y1 - y0, d1 - d0) > 1e-6:
            q = dict(name=name, x0=x0, x1=x1, y0=y0, y1=y1, d0=d0, d1=d1, stuff=stuff, stops=STOPS[stuff], **more)
            self.boxes.append({k: round(v, 4) if isinstance(v, float) else v for k, v in q.items()})

    def room(self, id_, floor, x0, x1, d0, d1, use, small=False, open_=False):
        """`open_`: under the sky. `small`: a store that no way leads through."""
        self.rooms.append(dict(id=id_, floor=floor, x0=x0, x1=x1, d0=d0, d1=d1, use=use, small=small, open=open_))

    def wall(self, axis, a, thick, u0, u1, y0, y1, holes=(), stuff=BRICK, outer=False):
        """A wall that runs along `axis`, from `a` to `a + thick` across it. holes: (kind, from, to, sill, top over the floor of
        its storey[, more])"""
        cut = []
        for h in holes:
            base = y0 if not isinstance(h[-1], dict) or "base" not in h[-1] else h[-1]["base"]
            more = {k: v for k, v in (h[-1] if isinstance(h[-1], dict) else {}).items() if k != "base"}
            q = dict(kind=h[0], axis=axis, a0=a, a1=a + thick, u0=h[1], u1=h[2], y0=base + h[3], y1=base + h[4], outer=outer, floor=int(round(base / self.storey)), **more)
            cut.append(q)
            self.holes.append(q)
        us = sorted({u0, u1, *[v for c in cut for v in (c["u0"], c["u1"])]})
        for a0, a1 in zip(us, us[1:]):
            mid, ys = (a0 + a1) / 2, [y0]
            for c in sorted((c for c in cut if c["u0"] < mid < c["u1"]), key=lambda c: c["y0"]):
                ys += [c["y0"], c["y1"]]
            ys.append(y1)
            for b, t in zip(ys[::2], ys[1::2]):
                self.box("wall", *((a0, a1, b, t, a, a + thick) if axis == "x" else (a, a + thick, b, t, a0, a1)), stuff)

    def floor(self, n, x0, x1, d0, d1, without=(), name="floor", stuff=BRICK, y=None, thick=None):
        """The slab under storey n, without some rectangles (x0, x1, d0, d1)."""
        y = n * self.storey if y is None else y
        xs = sorted({x0, x1, *[min(max(v, x0), x1) for w in without for v in w[:2]]})
        ds = sorted({d0, d1, *[min(max(v, d0), d1) for w in without for v in w[2:]]})
        for e0, e1 in zip(ds, ds[1:]):
            run = None
            for a0, a1 in zip(xs, xs[1:]):
                free = any(w[0] < (a0 + a1) / 2 < w[1] and w[2] < (e0 + e1) / 2 < w[3] for w in without)
                if not free:
                    run = [run[0], a1] if run else [a0, a1]
                if run and (free or a1 == xs[-1]):
                    self.box(name, run[0], run[1], y - (thick or self.slab), y, e0, e1, stuff)
                    run = None
        self.voids += [dict(floor=n, x0=w[0], x1=w[1], d0=w[2], d1=w[3]) for w in without]

    def flight(self, id_, axis, u, way, c0, c1, y0, y1, steps, going, stuff=STONE, thick=0.2):
        """`steps` risers from y0 to y1 along `axis`, the first riser at u, in direction `way` (1, -1). c0, c1: its sides."""
        rise = (y1 - y0) / steps
        for k in range(steps - 1):
            a, b = sorted((u + way * k * going, u + way * (k + 1) * going))
            y = y0 + (k + 1) * rise
            at = (a, b, max(y - thick - rise, y0 if y0 > 0 else 0.0), y, c0, c1) if axis == "x" else (c0, c1, max(y - thick - rise, y0 if y0 > 0 else 0.0), y, a, b)
            self.box("step", *at, stuff)
        self.stairs.append(dict(id=id_, axis=axis, u=u, way=way, c0=c0, c1=c1, y0=y0, y1=y1, steps=steps, going=going, rise=round(rise, 4)))
        return u + way * (steps - 1) * going

    # ------------------------------------------------ things
    def put(self, name, floor, x0, x1, d0, d1, high, stuff=WOOD, up=0.0, **more):
        y = floor * self.storey + up
        self.box(name, x0, x1, y, y + high, d0, d1, stuff, thing=True, **more)

    # ------------------------------------------------ what leans: seen, but nobody meets it
    def slope(self, x0, x1, d0, d1, ya, yb, along="x", without=(), thick=0.12, stuff=STEEL):
        """A roof that rises from ya to yb along `along`, without some rectangles (x0, x1, d0, d1)."""
        xs = sorted({x0, x1, *[min(max(v, x0), x1) for w in without for v in w[:2]]})
        ds = sorted({d0, d1, *[min(max(v, d0), d1) for w in without for v in w[2:]]})
        at = (lambda x, d: ya + (yb - ya) * (x - x0) / (x1 - x0)) if along == "x" else (lambda x, d: ya + (yb - ya) * (d - d0) / (d1 - d0))
        for a, b in zip(xs, xs[1:]):
            for c, e in zip(ds, ds[1:]):
                if not any(w[0] < (a + b) / 2 < w[1] and w[2] < (c + e) / 2 < w[3] for w in without):
                    self.looks.append(dict(kind="slope", stuff=stuff, thick=thick, at=[[a, at(a, c), c], [b, at(b, c), c], [b, at(b, e), e], [a, at(a, e), e]]))

    def face(self, at, stuff=STEEL, thick=0.12):
        """A piece of roof with any four corners [x, y, d] that lie in one plane: for valleys and hips."""
        self.looks.append(dict(kind="slope", stuff=stuff, thick=thick, at=[list(map(float, p)) for p in at]))

    def gable(self, u0, u1, y, high, a, thick, along="x", stuff=BRICK, apex=None):
        """A triangle of wall over a wall that runs along `along`. apex: where its top is, the middle without it."""
        self.looks.append(dict(kind="gable", stuff=stuff, along=along, u0=u0, u1=u1, y=y, high=high, a=a, thick=thick, **(dict(apex=apex) if apex is not None else {})))

    def beam(self, p, q, wide, stuff=WOOD):
        self.looks.append(dict(kind="beam", stuff=stuff, wide=wide, at=[list(p), list(q)]))

    def out(self):
        return dict(id=self.id, size=dict(wide=self.wide, deep=self.deep, floors=self.floors, storey=self.storey, slab=self.slab),
                    rooms=self.rooms, holes=[{k: round(v, 4) if isinstance(v, float) else v for k, v in h.items()} for h in self.holes], stairs=self.stairs, voids=self.voids, boxes=self.boxes, **(dict(looks=self.looks) if self.looks else {}))


def write(house, path):
    q = house.out() if isinstance(house, House) else house
    path.write_text(json.dumps(q, separators=(",", ":")) + "\n", "utf-8")
