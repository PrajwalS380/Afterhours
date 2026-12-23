"""Pass 4, the stairs. Every step is a number here, so a wrong one can be found."""
from math import ceil

from common import refuse
from plan import STAIR, WELL, steps_of


def stairs(p, h, roof_flat):
    out = []
    top = p["storeys"] - (0 if roof_flat else 1)
    for u in h["units"]:
        if not u["kind"]:
            continue
        for fl in range(top):
            out.append(_one(p, u, fl))
    return out


def _one(p, u, fl):
    n, rise = steps_of(p["storey"])
    y, g, e = fl * p["storey"], u["going"], u["c0"] + u["entry"]
    h0, h1 = u["hall"]
    wall_side = (h0, h0 + STAIR) if u["left"] else (h1 - STAIR, h1)
    s = dict(unit=u["i"], floor=fl, kind=u["kind"], old=False, width=STAIR, steps=[], landing=None, rise=rise, going=g)
    if u["kind"] == "straight":
        for k in range(n - 1):
            s["steps"].append(dict(x0=wall_side[0], x1=wall_side[1], d0=e + k * g, d1=e + (k + 1) * g, y=y + (k + 1) * rise, dir=1))
        s["runs"] = [dict(x=wall_side, d0=e, d1=e + (n - 1) * g, y0=y, y1=y + p["storey"], dir=1)]
    else:
        first = ceil(n / 2)
        other = (h1 - STAIR, h1) if u["left"] else (h0, h0 + STAIR)
        far = e + (first - 1) * g
        for k in range(first - 1):
            s["steps"].append(dict(x0=wall_side[0], x1=wall_side[1], d0=e + k * g, d1=e + (k + 1) * g, y=y + (k + 1) * rise, dir=1))
        mid = y + first * rise
        s["landing"] = dict(x0=h0, x1=h1, d0=far, d1=u["c1"], y=mid)
        for k in range(n - first - 1):
            s["steps"].append(dict(x0=other[0], x1=other[1], d0=far - (k + 1) * g, d1=far - k * g, y=mid + (k + 1) * rise, dir=-1))
        s["runs"] = [dict(x=wall_side, d0=e, d1=far, y0=y, y1=mid, dir=1),
                     dict(x=other, d0=far - (n - first - 1) * g, d1=far, y0=mid, y1=y + p["storey"], dir=-1)]
        s["gap"] = far - (n - first - 1) * g - e          # with an odd number the second flight is one step shorter
    return s


def lowest_above(p, f, all_stairs, x, d, y):
    """The lowest thing above a head at this place."""
    best = 99.0
    for z in f["floors"]:
        if z["x0"] < x < z["x1"] and z["d0"] < d < z["d1"]:
            under = z["y"] - (0.12 if p["concrete"] else 0.2)
            if under > y + 0.3:
                best = min(best, under)
    for s in all_stairs:
        l = s["landing"]
        if l and l["x0"] < x < l["x1"] and l["d0"] < d < l["d1"] and l["y"] - 0.15 > y + 0.3:
            best = min(best, l["y"] - 0.15)
        for t in s["steps"]:
            if t["x0"] < x < t["x1"] and t["d0"] <= d <= t["d1"] and t["y"] - 0.3 > y + 0.3:
                best = min(best, t["y"] - 0.3)
    return best


def check_stairs(p, f, all_stairs):
    for s in all_stairs:
        who = "the stairs %d.%d" % (s["unit"], s["floor"])
        refuse(s["width"] >= 0.8 - 1e-6, "%s are %.2f m wide. They need 0.8", who, s["width"])
        base = s["floor"] * p["storey"]
        ys = [base] + sorted([t["y"] for t in s["steps"]] + ([s["landing"]["y"]] if s["landing"] else [])) + [base + p["storey"]]
        rises = [b - a for a, b in zip(ys, ys[1:])]
        for r in rises:
            refuse(0.16 - 1e-6 <= r <= 0.19 + 1e-6 or s["old"], "%s have a step of %.0f mm. Allowed is 160 to 190", who, r * 1000)
        refuse(max(rises) - min(rises) <= 0.005 or s["old"], "one step of %s differs by %.0f mm. Allowed is 5", who, (max(rises) - min(rises)) * 1000)
        for t in s["steps"]:
            refuse(0.23 - 1e-6 <= t["d1"] - t["d0"] <= 0.30 + 1e-6, "%s have a tread of %.0f mm. Allowed is 230 to 300", who, (t["d1"] - t["d0"]) * 1000)
            x, d = (t["x0"] + t["x1"]) / 2, (t["d0"] + t["d1"]) / 2
            free = lowest_above(p, f, all_stairs, x, d, t["y"]) - t["y"]
            refuse(free >= 2.0, "above a step of %s there are only %.2f m. A head needs 2.0", who, free)
