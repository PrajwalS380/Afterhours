"""Neighbours (chapter 46): two houses are compared before one is accepted. Outline, openings, roof, colours, things in front and
the biggest accident: at least four of the six must differ from every house within 200 m, and the outline from all that can be
seen together with it. If not, the next number is tried, 20 times. Then a person has to fix the plot."""
from common import Refused, refuse
from layers import COLOURS

NEAR, TRIES, LEAST = 200.0, 20, 4
WHAT = ("outline", "openings", "roof", "colours", "things in front", "accident")


def looks(b):
    """What somebody remembers of a house."""
    p, h, r, l = b["plot"], b["plan"], b["roof"], b["layers"]
    front = [o for o in b["openings"] if o["wall"].startswith("front/")]
    top = r["top"] if r["kind"] == "tin" else p["storeys"] * p["storey"] + r.get("parapet", 0.0)
    coat = l["coats"][l["of"]["front"]]
    first = [r_["id"] for r_ in h["rooms"] if r_["place"] == "street"]
    seen = {"%s in the shop" % t["what"] for t in b["person"]["things"] if t["room"] in first and t["kind"] == "furniture"} if any(o["kind"] == "shutter" for o in front) else set()
    broken = max((q for q in l["broken"] if q["face"] == "front"), key=lambda q: q["r"] * q["deep"], default=None)
    big = next((q["what"] for q in b["changes"] if q["what"] in ("tin patch", "awning", "aerial")), "")
    return dict(outline=(p["w"], p["storeys"], top + p["up"], bool(h["balcony"]), r["kind"]),
                openings={(o["kind"], o["floor"], round((o["u0"] + o["u1"]) / 2 / 0.4), round((o["u1"] - o["u0"]) / 0.3)) for o in front},
                roof=(r["kind"], bool(r.get("one")), round(r.get("pitch", 0) * 20), tuple(sorted(q["what"] for q in b["changes"] if q["what"] in ("tin patch", "aerial"))), len(r.get("cabins", ())), sum(t["foot"] > p["storeys"] * p["storey"] - 1 for t in b["services"]["tanks"])),
                colours=(coat["coats"][-1]["colour"], coat["coats"][-2]["colour"] if len(coat["coats"]) > 1 else ""),
                front=seen | {q["what"] for q in b["changes"] if q["what"] not in ("tin patch", "closed window", "aerial")} | {o["kind"] for o in front if o["floor"] == 0} | ({"balcony"} if h["balcony"] else set()),
                accident=(round(broken["u"] / p["w"] * 4), round(broken["y"] / 1.2), round(broken["r"] / 0.25)) if broken else (big,))


def _colour(a, b):
    return sum(abs(x - y) for x, y in zip(COLOURS[a][1], COLOURS[b][1]))


def differ(a, b):
    """The names of what is different."""
    got = []
    (w0, n0, t0, b0, r0), (w1, n1, t1, b1, r1) = a["outline"], b["outline"]
    if n0 != n1 or abs(w0 - w1) >= 0.8 or abs(t0 - t1) >= 0.6 or r0 != r1:
        got.append("outline")
    if len(a["openings"] ^ b["openings"]) >= 2:
        got.append("openings")
    if a["roof"] != b["roof"]:
        got.append("roof")
    if _colour(a["colours"][0], b["colours"][0]) >= 60:
        got.append("colours")
    if len(a["front"] ^ b["front"]) >= 2:
        got.append("things in front")
    if a["accident"] != b["accident"]:
        got.append("accident")
    return got


def check_neighbours(own, others):
    """others: (looks, metres away, whether both are seen together)."""
    for look, far, together in others:
        d = differ(own, look)
        if far <= NEAR:
            refuse(len(d) >= LEAST, "only %d of 6 differ from a house %.0f m away: %s", len(d), far, ", ".join(d) or "nothing")
        if together:
            refuse("outline" in d, "the same outline as a house in sight, %.0f m away", far)


def choose(inp, others, build):
    """The first number that gives a house of its own."""
    why = ""
    for k in range(TRIES + 1):
        try:
            b = build(dict(inp, number=inp["number"] + k))
            check_neighbours(looks(b), others)
            return b
        except Refused as e:
            why = str(e)
    raise Refused("20 numbers tried, a person has to look at this plot: " + why)


def street(plots, build):
    """plots: inputs with at=[x, z] in metres. Houses are made one after the other; each looks at those that stand already."""
    done = []
    for inp in plots:
        others = []
        for b in done:
            (x0, z0), (x1, z1) = inp["at"], b["input"]["at"]
            far = ((x0 - x1) ** 2 + (z0 - z1) ** 2) ** 0.5
            others.append((looks(b), far, far < 60.0))
        done.append(choose(inp, others, build))
    return done
