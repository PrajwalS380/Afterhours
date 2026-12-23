"""Things every pass uses. Inside the tool a house lies like this: x to the right seen from the street, d into the house,
y up. The street wall's outer face is d = 0 and the ground floor is y = 0. All lengths are metres."""


class Refused(Exception):
    """A house that couldn't stand, or that nobody could live in. The text says why, with numbers."""


def refuse(ok, text, *values):
    if not ok:
        raise Refused(text % values if values else text)


class Dice:
    """Our own, so that the same number gives the same house on every machine and for ever."""

    def __init__(self, number):
        self.s = (int(number) * 2654435761 + 1) & 0xFFFFFFFF

    def roll(self):
        self.s = (self.s * 1664525 + 1013904223) & 0xFFFFFFFF
        return ((self.s >> 8) & 0xFFFFFF) / 0x1000000

    def between(self, a, b):
        return a + (b - a) * self.roll()


def solid(kind, id_, mat, x0, x1, y0, y1, d0, d1, **more):
    return dict(kind=kind, id=id_, mat=mat, x0=x0, x1=x1, y0=y0, y1=y1, d0=d0, d1=d1, **more)


def inside(s, x, y, d, e=0.004):
    return s["x0"] - e <= x <= s["x1"] + e and s["y0"] - e <= y <= s["y1"] + e and s["d0"] - e <= d <= s["d1"] + e


def up_to(v, step):
    """Rounds up to the sizes that timber is sold in."""
    n = int(v / step)
    return round((n if n * step >= v - 1e-9 else n + 1) * step, 4)
