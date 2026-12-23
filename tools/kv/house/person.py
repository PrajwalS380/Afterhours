"""Pass 9, the person (chapter 46): furniture and things, first for the work, then for sleep, food, money, memory, and last the
secret. 40 to 180 things by income. Everything belongs to somebody and lies where its owner can reach it.
The input says who lives here: people=[{id, work, colour, ...}], and rooms may say whose they are ("of")."""
from math import cos, pi, sin, sqrt

import things
from common import Dice, refuse

ORDER = ("work", "sleep", "food", "money", "memory", "secret")
CLOTHS = [(150, 44, 60), (38, 84, 118), (196, 148, 52), (60, 104, 78), (120, 56, 104), (188, 96, 52), (210, 196, 164), (52, 56, 72), (92, 138, 144), (172, 72, 92), (104, 76, 50), (74, 120, 48)]
BOOKS = [(132, 38, 34), (38, 66, 98), (52, 86, 62), (120, 92, 52), (72, 48, 66), (150, 118, 60)]
PAINTS = [(54, 96, 74), (44, 78, 122), (128, 62, 48), (92, 100, 104)]
LEAST, MOST = 40, 180
KNEE, REACH = 0.55, 0.75                          # room to stand in front of furniture, and how far an arm goes from there

# What each kind of work needs: furniture for the work room, then what lies on it. (what, how many, where it may lie, how it looks)
WORK = {
    "tailor": dict(
        front=[("machine", dict(near="lamp")), ("counter", dict(front=True, wide=1.3)), ("shelf", dict(wide=1.06, deep=0.3, rows=(0.1, 0.41, 0.72, 1.03, 1.34, 1.65))), ("dress_stand", dict(near="street")), ("stool", dict(at="machine"))],
        store=[("shelf", dict(wide=1.06, deep=0.3, rows=(0.1, 0.41, 0.72, 1.03, 1.34, 1.65))), ("shelf", dict(wide=1.06, deep=0.3, rows=(0.1, 0.41, 0.72, 1.03, 1.34, 1.65))), ("table", dict(wide=0.9)), ("trunk", {})],
        wall=[("mirror", {}), ("patterns", {}), ("hooks", dict(n=4, hang=("coat", "sari", "sari")))],
        small=[("shears", 2, ("counter", "machine", "table"), {}), ("chalk", 2, ("counter", "machine"), {}), ("tape", 1, ("counter",), {}), ("order_book", 1, ("counter",), {}), ("iron", 1, ("table", "counter"), {}),
               ("small_box", 1, ("machine", "counter"), dict(size=(0.07, 0.03, 0.05), colour=(170, 132, 60))), ("thread", 6, ("machine", "counter", "wall_shelf", "shelf", "table"), dict(colours=CLOTHS)), ("folded", 2, ("counter", "table"), {})],
        day=((0, 26, "sews by the window till two"), (26, 40, "sleeps upstairs")), goods="roll", spot=("machine", "in_machine")),
    "watch mender": dict(
        front=[("bench", dict(near="lamp")), ("stool", dict(at="bench")), ("counter", dict(front=True, wide=1.2, paint=(70, 50, 36))), ("long_clock", {}), ("shelf", dict(wide=0.9, rows=(0.1, 0.55, 1.0, 1.4)))],
        store=[("shelf", {}), ("table", {}), ("trunk", {})],
        wall=[("wall_clock", dict(case=True, r=0.11)), ("wall_clock", dict(r=0.13)), ("wall_clock", dict(r=0.09, colour=(120, 84, 50))), ("wall_clock", dict(case=True, r=0.09)), ("wall_clock", dict(r=0.15, colour=(60, 70, 64))), ("wall_clock", dict(r=0.1)), ("wall_shelf", dict(wide=0.9)), ("hooks", dict(n=3, hang=("coat",)))],
        small=[("drawers", 1, ("bench",), {}), ("lamp_arm", 1, ("bench",), {}), ("eyeglass", 1, ("bench",), {}), ("tray", 2, ("bench", "counter"), {}), ("wheel", 9, ("tray", "bench"), {}), ("pocket_watch", 5, ("tray", "counter", "bench"), {}), ("oil_can", 1, ("bench",), {}), ("alarm_clock", 7, ("wall_shelf", "shelf", "counter"), dict(colours=PAINTS)), ("order_book", 1, ("counter",), {})],
        day=((0, 18, "mends one watch and listens to the others"), (18, 40, "sleeps, but wakes when a clock stops")), goods="alarm_clock", keep=("wall_clock", "pocket_watch"), spot=("long_clock", "in_clock")),
    "doctor": dict(
        front=[("table", dict(near="lamp", wide=1.2)), ("chair", dict(at="table")), ("sick_bed", {}), ("screen", {}), ("glass_case", {}), ("stool", {})],
        store=[("shelf", {}), ("shelf", {}), ("trunk", dict(paint=(222, 220, 212)))],
        wall=[("eye_chart", {}), ("calendar", {}), ("hooks", dict(n=3, hang=("coat",), colour=(214, 214, 206))), ("wall_clock", dict(r=0.13))],
        small=[("basin", 1, ("table",), {}), ("bottle", 14, ("glass_case", "shelf", "table"), dict(colours=[(52, 82, 48), (96, 58, 28), (150, 160, 156)])), ("jar", 6, ("glass_case", "shelf"), dict(colours=[(208, 208, 200), (128, 74, 40)])), ("order_book", 1, ("table",), {}), ("paper", 3, ("table", "shelf"), {}), ("small_box", 6, ("glass_case", "shelf"), dict(size=(0.11, 0.05, 0.07), colours=[(214, 212, 204), (120, 160, 160)]))],
        day=((0, 30, "sees people who come to the back door"), (30, 40, "sleeps on the examination bed")), goods="bottle", spot=("glass_case", "in_food")),
    "lock maker": dict(
        front=[("bench", dict(near="lamp")), ("bench", {}), ("stool", dict(at="bench")), ("shelf", {}), ("crate", {})],
        store=[("shelf", {}), ("sack", {}), ("crate", {})],
        wall=[("key_board", {}), ("key_board", {}), ("hooks", dict(n=3, hang=("coat",)))],
        small=[("vice", 1, ("bench",), {}), ("file", 5, ("bench",), {}), ("lock", 9, ("bench", "shelf"), {}), ("oil_can", 1, ("bench",), {}), ("tray", 1, ("bench",), {}), ("small_box", 4, ("shelf", "bench"), dict(size=(0.2, 0.12, 0.14), colours=PAINTS)), ("order_book", 1, ("bench",), {})],
        day=((0, 14, "files a key"), (14, 40, "sleeps")), goods="lock", spot=("bench", "furniture")),
    "weighs fish": dict(
        front=[("counter", dict(front=True, wide=1.4, paint=(70, 120, 126))), ("crate", {}), ("crate", {}), ("crate", {}), ("drum", {}), ("bucket", {}), ("stool", {})],
        store=[("crate", {}), ("crate", {}), ("sack", {}), ("drum", {})],
        wall=[("net", {}), ("hooks", dict(n=3, hang=("towel", "coat")))],
        small=[("scale", 1, ("counter",), {}), ("knife", 3, ("counter",), {}), ("basin", 2, ("counter", "crate"), {}), ("order_book", 1, ("counter",), {}), ("tray", 2, ("counter",), {})],
        day=((0, 8, "waits for the last boat"), (8, 40, "sleeps, up again at four")), goods="basin", spot=("crate", "in_food")),
    "nets": dict(
        front=[("stool", {}), ("basket", {}), ("basket", {}), ("crate", {}), ("trunk", {})], store=[("sack", {}), ("sack", {}), ("crate", {})],
        wall=[("net", {}), ("net", {}), ("hooks", dict(n=3, hang=("coat",)))],
        small=[("knife", 1, ("crate", "trunk"), {}), ("thread", 4, ("crate", "trunk"), dict(colours=[(92, 104, 84)])), ("lantern", 1, ("crate", "trunk"), {})],
        day=((0, 22, "knots a net and hums"), (22, 40, "sleeps in the chair")), goods="thread", spot=("basket", "furniture")),
    "sells": dict(
        front=[("counter", dict(front=True, wide=1.5)), ("shelf", {}), ("shelf", {}), ("sack", {}), ("sack", {}), ("stool", {})], store=[("sack", {}), ("sack", {}), ("sack", {}), ("crate", {}), ("shelf", {})],
        wall=[("calendar", {}), ("hooks", dict(n=2, hang=("coat",)))],
        small=[("scale", 1, ("counter",), {}), ("jar", 8, ("shelf", "counter"), dict(colours=[(128, 74, 40), (176, 160, 120), (92, 110, 84)])), ("round_tin", 8, ("shelf",), dict(colours=[(150, 98, 40), (44, 78, 122), (152, 44, 36)])), ("order_book", 1, ("counter",), {})],
        day=((0, 12, "counts what was sold"), (12, 40, "sleeps")), goods="round_tin", spot=("sack", "in_food")),
    "carries": dict(front=[("crate", {}), ("sack", {}), ("stool", {})], store=[("sack", {}), ("crate", {})], wall=[("hooks", dict(n=3, hang=("coat", "towel")))], small=[("lantern", 1, ("crate",), {})],
                    day=((0, 6, "comes home and washes"), (6, 40, "sleeps")), goods="sack", spot=("crate", "furniture")),
    "tea": dict(
        front=[("counter", dict(front=True, wide=1.5, paint=(150, 58, 40))), ("bench_long", {}), ("bench_long", dict(wide=1.1)), ("shelf", dict(wide=0.9)), ("stool", {})], store=[("sack", {}), ("crate", {}), ("shelf", {})],
        wall=[("telephone", {}), ("calendar", {}), ("hooks", dict(n=2, hang=("towel",)))],
        small=[("urn", 1, ("counter",), {}), ("glasses", 3, ("counter", "shelf"), {}), ("stove", 1, ("counter",), {}), ("kettle", 2, ("stove", "shelf", "counter"), {}), ("jar", 6, ("shelf", "counter"), dict(colours=[(176, 140, 84), (150, 92, 44), (206, 190, 150)])), ("round_tin", 4, ("shelf",), dict(colours=[(152, 44, 36), (54, 96, 74)]))],
        day=((0, 40, "boils tea over an oil lamp"),), goods="jar", spot=("counter", "in_food")),
    "dyes": dict(
        front=[("vat", dict(colour=(30, 52, 118))), ("vat", dict(colour=(140, 34, 40))), ("vat", dict(colour=(206, 150, 36))), ("bucket", {}), ("crate", {})], store=[("sack", {}), ("sack", {}), ("trunk", {})],
        wall=[("hooks", dict(n=4, hang=("sari", "sari"), colour=(30, 52, 118))), ("hooks", dict(n=4, hang=("towel", "towel"), colour=(140, 34, 40)))],
        small=[("jar", 5, ("crate", "trunk"), dict(colours=[(30, 52, 118), (140, 34, 40), (206, 150, 36)])), ("folded", 2, ("crate", "trunk"), dict(cloths=(((30, 52, 118), 0), ((140, 34, 40), 0), ((206, 150, 36), 0))))],
        day=((4, 34, "stirs the vat and wrings cloth"), (34, 40, "sleeps")), goods="jar", spot=("vat", "in_water")),
    "grinds flour": dict(
        front=[("mill", {}), ("counter", dict(front=True, wide=1.2)), ("flour", {}), ("flour", {}), ("flour", {}), ("sack", {}), ("broom", {})], store=[("flour", {}), ("flour", {}), ("sack", {})],
        wall=[("hooks", dict(n=3, hang=("coat", "towel"), colour=(206, 200, 186))), ("calendar", {})],
        small=[("scale", 1, ("counter",), {}), ("bowl", 3, ("counter",), {}), ("order_book", 1, ("counter",), {})],
        day=((0, 22, "sweeps flour"), (22, 40, "sleeps")), goods="bowl", spot=("mill", "in_machine")),
    "sells flowers": dict(
        front=[("table", dict(wide=1.2)), ("flower_bucket", dict(colour=(232, 128, 24))), ("flower_bucket", dict(colour=(238, 230, 208))), ("flower_bucket", dict(colour=(206, 44, 60))), ("flower_bucket", dict(colour=(228, 180, 40))),
               ("flower_bucket", dict(colour=(196, 92, 148))), ("flower_bucket", dict(colour=(238, 230, 208))), ("stool", {})], store=[("bucket", {}), ("bucket", {}), ("basket", {})],
        wall=[("garlands", {}), ("garlands", {}), ("garlands", {}), ("hooks", dict(n=3, hang=("sari",)))],
        small=[("thread", 3, ("table",), dict(colours=[(222, 212, 190)])), ("basin", 1, ("table",), {}), ("shears", 1, ("table",), {})],
        day=((0, 34, "ties jasmine into strings"), (34, 40, "sleeps")), goods="thread", spot=("flower_bucket", "in_water")),
    "lends on things": dict(
        front=[("grille", dict(front=True, wide=1.7)), ("glass_case", {}), ("long_clock", {}), ("shelf", dict(wide=1.06, rows=(0.1, 0.48, 0.86, 1.24, 1.62))), ("shelf", dict(wide=1.06, rows=(0.1, 0.48, 0.86, 1.24, 1.62))), ("stool", {})],
        store=[("shelf", {}), ("shelf", {}), ("trunk", {}), ("umbrella", {}), ("shoes", {}), ("shoes", {})],
        wall=[("wall_clock", dict(case=True)), ("wall_clock", dict(r=0.1)), ("mirror", {}), ("photo", dict(size=(0.4, 0.3))), ("hooks", dict(n=5, hang=("coat", "coat", "sari")))],
        small=[("violin", 2, ("shelf", "glass_case"), {}), ("typewriter", 2, ("shelf",), {}), ("radio", 2, ("shelf",), {}), ("horn", 1, ("shelf",), {}), ("alarm_clock", 4, ("shelf", "glass_case"), dict(colours=PAINTS)), ("pocket_watch", 5, ("glass_case", "shelf"), {}), ("lock", 2, ("shelf",), {}),
               ("small_box", 6, ("shelf", "glass_case"), dict(size=(0.24, 0.13, 0.16), colours=PAINTS)), ("order_book", 1, ("grille", "shelf"), {}), ("eyeglass", 1, ("glass_case", "shelf"), {})],
        day=((0, 14, "counts behind the grille"), (14, 40, "sleeps with the lamp on")), goods="pocket_watch", keep=("alarm_clock",), spot=("long_clock", "in_clock")),
    "shares out rations": dict(
        front=[("counter", dict(front=True, wide=1.8, paint=(54, 96, 74))), ("sack", {}), ("sack", {}), ("sack", {}), ("flour", {}), ("flour", {}), ("shelf", {}), ("drum", {}), ("stool", {})], store=[("sack", {}), ("sack", {}), ("sack", {}), ("flour", {}), ("crate", {})],
        wall=[("blackboard", {}), ("calendar", {}), ("hooks", dict(n=2, hang=("coat",)))],
        small=[("scale", 1, ("counter",), {}), ("bowl", 2, ("counter",), {}), ("order_book", 2, ("counter",), {}), ("round_tin", 9, ("shelf",), dict(colours=[(150, 98, 40), (44, 78, 122), (152, 44, 36)]))],
        day=((0, 18, "sews up sacks by the scale"), (18, 40, "sleeps")), goods="round_tin", spot=("sack", "in_food")),
    "teaches": dict(front=[], store=[], wall=[("blackboard", {})], small=[], day=((0, 16, "marks papers under a lamp"), (16, 40, "sleeps")), goods="book", spot=("shelf", "in_book")),
    "mends radios": dict(
        front=[("bench", dict(near="lamp")), ("stool", dict(at="bench")), ("counter", dict(front=True, wide=1.2, paint=(44, 78, 122))), ("shelf", dict(wide=1.06, rows=(0.1, 0.48, 0.86, 1.24))), ("shelf", dict(wide=1.06, rows=(0.1, 0.48, 0.86, 1.24)))],
        store=[("shelf", {}), ("crate", {}), ("table", {})], wall=[("wall_shelf", dict(wide=0.9)), ("wall_shelf", dict(wide=0.9)), ("calendar", {}), ("hooks", dict(n=2, hang=("coat",)))],
        small=[("radio", 7, ("shelf", "wall_shelf", "counter", "bench"), {}), ("valve_set", 5, ("bench", "shelf", "wall_shelf"), {}), ("horn", 3, ("shelf", "wall_shelf"), dict(colours=PAINTS)), ("lamp_arm", 1, ("bench",), {}), ("tray", 1, ("bench",), {}), ("small_box", 4, ("shelf", "bench"), dict(size=(0.14, 0.08, 0.1), colours=PAINTS)), ("order_book", 1, ("counter",), {})],
        day=((0, 40, "turns a dial, listens, writes down"),), goods="valve_set", keep=("radio",), spot=("bench", "in_machine")),
    "lets beds": dict(
        front=[("mat", {}), ("mat", {}), ("bucket", {}), ("trunk", {}), ("trunk", {}), ("shoes", {}), ("shoes", {}), ("shoes", {}), ("broom", {})], store=[("mat", {}), ("trunk", {}), ("bucket", {})],
        wall=[("hooks", dict(n=5, hang=("coat", "coat", "towel"))), ("hooks", dict(n=5, hang=("coat", "towel"))), ("key_board", {}), ("calendar", {})],
        small=[("lantern", 1, ("trunk",), {}), ("lunch_tin", 4, ("trunk",), {}), ("bag", 2, ("trunk",), {})],
        day=((0, 20, "queues at the tap, talks low"), (20, 40, "sleeps")), goods="lunch_tin", spot=("trunk", "furniture")),
    "keeps the house": dict(front=[], store=[], wall=[("key_board", {})], small=[], day=((0, 24, "listens to every step on the stairs"), (24, 40, "sleeps")), goods="lock", spot=("shelf", "furniture")),
    "mends boats": dict(front=[], store=[], wall=[], small=[], day=((6, 30, "scrapes a hull when the tide is out"),), goods="rope", spot=("table", "in_machine")),
    "studies": dict(front=[], store=[], wall=[], small=[], day=((0, 20, "reads aloud under the lamp"), (20, 40, "sleeps")), goods="book", spot=("shelf", "in_book")),
}
FIRST = {"sleep": [("bed", {}), ("cupboard", {}), ("trunk", {})], "food": [("sink_table", dict(near="lamp")), ("drum", {}), ("shelf", dict(wide=0.8, deep=0.26, rows=(0.12, 0.5, 0.88, 1.26))), ("stool", {}), ("stool", {})]}
KITCHEN = [("stove", 1, ("sink_table",), {}), ("kettle", 1, ("stove", "sink_table"), {}), ("pot", 3, ("sink_table", "shelf"), {}), ("plate", 4, ("shelf",), {}), ("cup", 4, ("shelf", "sink_table"), {}), ("spoon", 3, ("sink_table", "shelf"), {}), ("knife", 1, ("sink_table",), {}),
           ("grindstone", 1, ("floor", "sink_table"), {}), ("lunch_tin", 1, ("shelf",), {}), ("small_box", 1, ("sink_table",), dict(size=(0.05, 0.015, 0.035), colour=(168, 60, 40), name="matchbox")), ("candle", 1, ("sink_table", "shelf"), {}), ("round_tin", 3, ("shelf",), dict(colours=[(150, 98, 40), (60, 100, 96), (152, 44, 36)]))]
MORE = [("jar", dict(colours=[(128, 74, 40), (150, 140, 110)])), ("cup", {}), ("plate", {}), ("small_box", dict(size=(0.16, 0.09, 0.11), colours=PAINTS)), ("book", {}), ("bottle", {}), ("round_tin", dict(colours=[(150, 98, 40), (44, 78, 122)])), ("bowl", {}), ("candle", {}), ("paper", {}), ("folded", {})]


def job(r):
    if r.get("bare"):                                    # whoever furnishes it does so by hand
        return "hall"
    """What a room is for: work, store, sleep, food, or nothing to live in."""
    u = r["use"].lower()
    if r["place"] in ("hall", "wet"):
        return r["place"]
    for word, what in (("kitchen", "food"), ("store", "store"), ("shop", "work"), ("workshop", "work"), ("clinic", "work")):
        if word in u:
            return what
    return "sleep" if "room" in u or "sleep" in u else "work" if r["place"] == "street" else "store"


def turn(v, a):
    c, s = cos(a), sin(a)
    return (v[0] * c + v[2] * s, v[1], -v[0] * s + v[2] * c)


class Room:
    """The floor of one room in squares of 10 cm: what is free, and whether every door can still be reached."""

    def __init__(self, b, r):
        self.r, self.b = r, b
        p = b["plot"]
        self.y = r["floor"] * p["storey"]
        self.G = 0.1 if (r["x1"] - r["x0"]) * (r["d1"] - r["d0"]) < 45 else 0.16
        self.nx, self.nd = int((r["x1"] - r["x0"]) / self.G), int((r["d1"] - r["d0"]) / self.G)
        self.taken, self.kept, self.solid, self.walls, self.doors = [], [], [], {k: [] for k in ("x0", "x1", "d0", "d1")}, []
        for o in b["openings"]:
            w = next(s for s in b["frame"]["solids"] if s["id"] == o["wall"])
            side = self.side(w)
            if o["floor"] != r["floor"] and w["floor"] != r["floor"] or not side:
                continue
            lo, hi = (r["x0"], r["x1"]) if side[0] == "d" else (r["d0"], r["d1"])
            if o["u1"] <= lo or o["u0"] >= hi:
                continue
            self.walls[side].append((o["u0"] - 0.08, o["u1"] + 0.08, o["y0"] - self.y, o["y1"] - self.y + 0.1))
            if o["kind"] in ("door", "shutter"):
                m, deep = (o["u0"] + o["u1"]) / 2, 0.85 if o["kind"] == "door" else 0.35
                a, c = max(lo, o["u0"] - 0.05), min(hi, o["u1"] + 0.05)
                e = r[side]
                z = (e, e + deep) if side[1] == "0" else (e - deep, e)
                self.kept.append((a, c, *z) if side[0] == "d" else (*z, a, c))
                q = z[0] + 0.3 if side[1] == "0" else z[1] - 0.3
                self.doors.append((m, q) if side[0] == "d" else (q, m))
        for s in b["frame"]["solids"]:
            if s["kind"] == "post" and s["y0"] < self.y + 1 < s["y1"] and s["x1"] > r["x0"] and s["x0"] < r["x1"] and s["d1"] > r["d0"] and s["d0"] < r["d1"]:
                self.solid.append((s["x0"], s["x1"], s["d0"], s["d1"]))
        for s in b["stairs"]:
            if r["place"] == "hall" and s["unit"] == r["unit"]:
                self.solid.append((r["x0"], r["x1"], min(q["d0"] for q in s["steps"]) - 0.9, r["d1"]))
        for h in b["roof"].get("hatches", ()):
            if r["floor"] == p["storeys"] - 1:
                self.kept.append((h["x"] - 0.4, h["x"] + 0.4, h["d"] - 0.6, h["d"] + 0.8))
        v = b["services"]
        for t in v["tanks"]:
            if abs(t["foot"] - self.y) < 0.2:
                self.solid.append((t["at"][0] - t["r"], t["at"][0] + t["r"], t["at"][2] - t["r"], t["at"][2] + t["r"]))
        for t in v["taps"]:
            self.kept.append((t["at"][0] - 0.3, t["at"][0] + 0.3, t["at"][2] - 0.6, t["at"][2]))
        self.lamps = [l["at"] for l in v["lamps"] if l["room"] == r["id"]]
        for q in [(s["at"], s["way"]) for s in v["switches"] if s["room"] == r["id"]] + [(m["fuses"], (0, 0, 1)) for m in v["meters"]]:
            at, way = q
            if abs(at[1] - self.y - 1.4) < 0.4:
                side = self.near_side(at)
                if side:
                    u = at[0] if side[0] == "d" else at[2]
                    self.walls[side].append((u - 0.16, u + 0.16, 0.9, 2.6))
        for l in v["lamps"]:
            if l["room"] == r["id"] and l["hangs"] == "wall":
                side = self.near_side(l["at"])
                if side:
                    u, half = l["at"][0] if side[0] == "d" else l["at"][2], 0.68 if l["what"] == "tube" else 0.15
                    self.walls[side].append((u - half, u + half, 2.2, 2.75))
        self.open = self.ground(where=False)[1]                         # so many doors can be reached before anything stands here
        import blocks
        way = [q for q in blocks.walk(b)]
        for a, c in zip(way, way[1:]):                       # the way from the street up to the roof stays free
            if abs(a[1] - self.y) < 0.3 and abs(c[1] - self.y) < 0.6:
                n = max(1, int(sqrt((a[0] - c[0]) ** 2 + (a[2] - c[2]) ** 2) / 0.2))
                for k in range(n + 1):
                    x, z = a[0] + (c[0] - a[0]) * k / n, -(a[2] + (c[2] - a[2]) * k / n)
                    self.kept.append((x - 0.33, x + 0.33, z - 0.33, z + 0.33))

    def side(self, w):
        """Which side of this room that wall is."""
        r = self.r
        if w["floor"] != r["floor"]:
            return None
        lo, hi = (w["d0"], w["d1"]) if w["axis"] == "x" else (w["x0"], w["x1"])
        a = "d" if w["axis"] == "x" else "x"
        if abs(hi - r[a + "0"]) < 0.02:
            return a + "0"
        return a + "1" if abs(lo - r[a + "1"]) < 0.02 else None

    def near_side(self, at):
        r = self.r
        if not (r["x0"] - 0.05 < at[0] < r["x1"] + 0.05 and r["d0"] - 0.05 < at[2] < r["d1"] + 0.05):
            return None
        gap = {"x0": at[0] - r["x0"], "x1": r["x1"] - at[0], "d0": at[2] - r["d0"], "d1": r["d1"] - at[2]}
        side = min(gap, key=gap.get)
        return side if gap[side] < 0.2 else None

    def free(self, q, more=()):
        r = self.r
        if q[0] < r["x0"] - 1e-6 or q[1] > r["x1"] + 1e-6 or q[2] < r["d0"] - 1e-6 or q[3] > r["d1"] + 1e-6:
            return False
        return not any(q[0] < t[1] - 1e-6 and q[1] > t[0] + 1e-6 and q[2] < t[3] - 1e-6 and q[3] > t[2] + 1e-6 for l in (self.taken, self.solid, more) for t in l)

    def ground(self, body=0.2, enough=99, where=True):
        """The squares on which somebody can stand, from the first door on, and how many doors that reaches. Stops at `enough`."""
        r, G, n = self.r, self.G, self.nd + 1             # one more row and column that are shut: so nobody walks over the rim
        shut = bytearray(n * (self.nx + 1))
        shut[self.nd::n] = b"\1" * (self.nx + 1)
        shut[n * self.nx:] = b"\1" * n
        for t in (*self.taken, *self.solid):
            j0, j1 = max(0, int((t[2] - body - r["d0"]) / G + 0.5)), min(self.nd, int((t[3] + body - r["d0"]) / G + 0.5))
            if j1 > j0:
                full = b"\1" * (j1 - j0)
                for i in range(max(0, int((t[0] - body - r["x0"]) / G + 0.5)), min(self.nx, int((t[1] + body - r["x0"]) / G + 0.5))):
                    shut[i * n + j0:i * n + j1] = full
        cell = lambda q: min(self.nx - 1, max(0, int((q[0] - r["x0"]) / G))) * n + min(self.nd - 1, max(0, int((q[1] - r["d0"]) / G)))
        if not self.doors:
            return set(), 0
        at = [cell(q) for q in self.doors]
        ends = set(at)
        enough = enough if len(ends) == len(at) else 99
        todo = [at[0]] if not shut[at[0]] else []
        seen = list(todo)
        for c in todo:
            shut[c] = 2
        met = len(todo)
        while todo and met < enough:
            k = todo.pop()
            for c in (k + n, k - n, k + 1, k - 1):        # before the first row and column come the shut ones, from behind
                if not shut[c]:
                    shut[c] = 2
                    seen.append(c)
                    todo.append(c)
                    met += c in ends
        return {divmod(c, n) for c in seen} if where else None, sum(shut[c] == 2 for c in at)

    def where(self, side, u, z):
        """A point on the floor: u along that wall, z away from it."""
        r = self.r
        return {"x0": (r["x0"] + z, u), "x1": (r["x1"] - z, u), "d0": (u, r["d0"] + z), "d1": (u, r["d1"] - z)}[side]


TURN = {"d1": 0.0, "d0": pi, "x0": pi / 2, "x1": -pi / 2}


def _rect(side, room, u, w, z0, z1):
    a, c = room.where(side, u - w / 2, z0), room.where(side, u + w / 2, z1)
    return (min(a[0], c[0]), max(a[0], c[0]), min(a[1], c[1]), max(a[1], c[1]))


class Life:
    def __init__(self, inp, b):
        self.inp, self.b, self.dice = inp, b, Dice(inp["number"] + 900)
        self.things, self.rooms = [], {}
        for r in b["plan"]["rooms"]:
            self.rooms[r["id"]] = Room(b, r)

    def put(self, what, shape, room, at, angle, of, why, on=""):
        t = dict(id="%s/%s/%d" % (self.inp["id"], what, 1 + sum(q["what"] == what for q in self.things)), what=what, room=room.r["id"], at=at, turn=angle, of=of, why=why, on=on, shape=shape,
                 kind="furniture" if what in things.FURNITURE else "wall" if what in things.ON_WALL else "small")
        self.things.append(t)
        return t

    def make(self, what, o):
        o = dict(o)
        for one, many in (("colour", "colours"),):
            if many in o:
                o[one] = o[many][int(self.dice.roll() * len(o[many]))]
        return things.shape(what, o, self.dice)

    def stand(self, what, o, room, of, why):
        """Furniture. It looks for the best place along the walls; everything must still be reached after that."""
        s = self.make(what, o)
        lo, hi = s.size()
        w, deep, high = hi[0] - lo[0], hi[2], hi[1]
        r, found = room.r, []
        target = None
        if o.get("near") == "lamp" and room.lamps:
            target = (room.lamps[0][0], room.lamps[0][2])
        elif o.get("near") == "street":
            target = (r["x1"] if self.dice.roll() < 0.5 else r["x0"], r["d0"])
        elif o.get("at"):
            mates = [t for t in self.things if t["room"] == r["id"] and t["what"] == o["at"] and not t.get("used")]
            if mates:                                    # a stool belongs before the bench, half below it
                m = mates[0]
                m["used"] = True
                q = turn((0.0, 0, m["shape"].size()[1][2] + 0.02), m["turn"])
                x, d = m["at"][0] + q[0], -(m["at"][2] + q[2])
                back = turn((0, 0, -0.10), m["turn"])
                spot = (x + back[0], room.y, -d + back[2])
                if m:
                    c = turn((0, 0, 0.18 - 0.10), m["turn"])
                    q = (x + c[0], d - c[2])
                    rect = (q[0] - 0.17, q[0] + 0.17, q[1] - 0.17, q[1] + 0.17)
                    near = [k for k in room.taken + room.solid if not (k[0] <= m["at"][0] <= k[1] + 0.02 and k[2] - 0.02 <= -m["at"][2] <= k[3] + 0.02)]
                    if not any(rect[0] < k[1] and rect[1] > k[0] and rect[2] < k[3] and rect[3] > k[2] for k in room.kept[:len(room.doors)] + near):
                        room.taken.append(rect)
                        if room.ground(enough=room.open, where=False)[1] >= room.open:
                            return self.put(what, s, room, spot, m["turn"], of, why)
                        room.taken.pop()
                    return None
        if o.get("front"):                               # a counter towards the street, beside the way in
            z = 0.42
            u = r["x0"] + w / 2 + 0.05
            while u < r["x1"] - w / 2:
                rect = (u - w / 2, u + w / 2, r["d0"] + z, r["d0"] + z + deep)
                stand = (rect[0], rect[1], rect[3], rect[3] + KNEE)
                if room.free(rect, room.kept) and room.free(stand):
                    gap = min([99] + [abs(u - q[0]) for q in room.doors[:1]])
                    found.append((gap + 0.4 * self.dice.roll(), rect, (u, room.y, -(rect[3])), 0.0))
                u += 0.05
        else:
            for side in ("x0", "x1", "d0", "d1"):
                a, c = (r["d0"], r["d1"]) if side[0] == "x" else (r["x0"], r["x1"])
                u = a + w / 2 + 0.02
                while u <= c - w / 2 - 0.019:
                    if not any(u - w / 2 < q[1] and u + w / 2 > q[0] and high > q[2] and s.size()[0][1] < q[3] for q in room.walls[side]):
                        rect = _rect(side, room, u, w, 0.015, deep + 0.015)
                        before = _rect(side, room, u, min(w, 0.7), deep + 0.02, deep + KNEE)
                        if room.free(rect, room.kept) and room.free(before):
                            m = ((rect[0] + rect[1]) / 2, (rect[2] + rect[3]) / 2)
                            cost = 0.5 * self.dice.roll() + 0.35 * min(u - w / 2 - a, c - u - w / 2, 1.0)
                            if target:
                                cost += 1.5 * sqrt((m[0] - target[0]) ** 2 + (m[1] - target[1]) ** 2)
                            q = room.where(side, u, 0.015)
                            found.append((cost, rect, (q[0], room.y, -q[1]), TURN[side]))
                    u += 0.1
        found.sort(key=lambda q: q[0])
        for _, rect, at, angle in found[:14]:
            room.taken.append(rect)
            if room.ground(enough=room.open, where=False)[1] >= room.open:
                return self.put(what, s, room, at, angle, of, why)
            room.taken.pop()
        return None

    def hang(self, what, o, room, of, why, y=None):
        s = self.make(what, o)
        lo, hi = s.size()
        w, r, found = hi[0] - lo[0], room.r, []
        y = y or o.get("y") or {"mirror": 1.18, "hooks": 1.72, "wall_shelf": 0.0, "key_board": 1.5, "net": 2.0, "eye_chart": 1.55, "patterns": 1.85}.get(what, 1.62)
        if what == "wall_shelf":
            s = self.make(what, dict(o, y=o.get("y", 1.5)))
            lo, hi = s.size()
        down = 1.05 if what == "hooks" and o.get("hang") else 0.0
        stands = [(t["high"], t["rect"]) for t in self.things if t["room"] == r["id"] and t["kind"] == "furniture"]
        for side in ("x0", "x1", "d0", "d1"):
            a, c = (r["d0"], r["d1"]) if side[0] == "x" else (r["x0"], r["x1"])
            u = a + w / 2 + 0.05
            while u <= c - w / 2 - 0.05:
                y0, y1 = y + lo[1] - down, y + hi[1]
                clear = not any(u - w / 2 < q[1] and u + w / 2 > q[0] and y1 > q[2] and y0 < q[3] for q in room.walls[side])
                if clear:
                    rect = _rect(side, room, u, w, 0.0, max(0.1, hi[2]))
                    if any(high > y0 - 0.02 and rect[0] < k[1] and rect[1] > k[0] and rect[2] < k[3] and rect[3] > k[2] for high, k in stands):
                        clear = False                     # not behind something tall
                    elif any(rect[0] < k[1] and rect[1] > k[0] and rect[2] < k[3] and rect[3] > k[2] for k in room.solid):
                        clear = False
                if clear:
                    found.append((self.dice.roll() + (0.3 if side == "d0" else 0.0), side, u, y0, y1))
                u += 0.1
        if not found:
            return None
        _, side, u, y0, y1 = min(found)
        room.walls[side].append((u - w / 2 - 0.04, u + w / 2 + 0.04, y0 - 0.03, y1 + 0.03))
        q = room.where(side, u, 0.002)
        t = self.put(what, s, room, (q[0], room.y + (0 if what == "wall_shelf" else y), -q[1]), TURN[side], of, why)
        return t

    def lay(self, what, o, room, places, of, why):
        """A small thing: on the first place that has room for it. Things in a row, each turned a little."""
        s = self.make(what, o)
        lo, hi = s.size()
        w, dp, high = hi[0] - lo[0], hi[2] - lo[2], hi[1]
        for place in places:
            on = [t for t in self.things if t["room"] == room.r["id"] and t["what"] == place]
            if what == "roll" and self.dice.roll() < 0.5:
                on.reverse()                             # one shelf isn't filled before the next is begun
            for t in on:
                order = list(enumerate(t["shape"].tops))
                if what != "roll" and len(order) > 2:      # what is used often lies between hip and eye
                    order.sort(key=lambda q: abs(q[1][2] - 1.15))
                for k, top in order:
                    if t["at"][1] - room.y + top[2] > (1.72 if why in ("work", "secret") else 1.85) or high > top[5] - 0.01:
                        continue
                    rows = t.setdefault("rows", {}).setdefault(k, [])
                    gap = 0.006 if what in ("book", "roll", "folded") else 0.02 + 0.07 * self.dice.roll()
                    spot = None
                    for row in rows:                       # further along in a row that is there already
                        if row[2] >= dp - 1e-6 and row[0] + gap + w <= top[1]:
                            spot = row
                            break
                    if not spot:
                        z = max([top[3]] + [q[1] + q[2] + 0.012 for q in rows])
                        if z + dp > top[4] + 1e-6:
                            continue
                        row = [top[0] + (0.0 if what in ("book", "roll") else 0.12 * self.dice.roll()), z, dp]
                        if row[0] + gap + w > top[1]:
                            row[0] = top[0]
                        if row[0] + gap + w > top[1] + 0.006:
                            continue
                        rows.append(row)
                        spot = row
                    if what == "roll" and high * 2 < top[5]:   # rolls lie on rolls
                        spot += [0] * (4 - len(spot))
                        spot[3] += 1
                        n = spot[3]
                        lift = (n - 1) * high * 0.93
                        q = turn(((top[0] + top[1]) / 2 + 0.03 * (self.dice.roll() - 0.5), top[2] + lift, spot[1]), t["turn"])
                        if n >= min(3, int(top[5] / high)):
                            spot[0] = top[1]
                        return self.put(what, s, room, (t["at"][0] + q[0], t["at"][1] + q[1], t["at"][2] + q[2]), t["turn"], of, why, t["id"])
                    x = spot[0] + gap - lo[0]
                    spot[0] = x + hi[0]
                    a = 0.0 if what in ("book", "roll", "drawers") else (self.dice.roll() - 0.5) * 0.24
                    q = turn((x, top[2], spot[1] - lo[2]), t["turn"])
                    at = (t["at"][0] + q[0], t["at"][1] + q[1], t["at"][2] + q[2])
                    if why in ("work", "secret") and not self.reaches(room, at, w, dp, t["turn"]):
                        continue
                    return self.put(what, s, room, at, t["turn"] + a, of, why, t["id"])
        return None

    def reaches(self, room, at, w, dp, angle):
        if getattr(room, "count", -1) != len(room.taken):
            room.count, room.reach = len(room.taken), around(room, dict(things=[dict(t, rect=t["rect"]) for t in self.things if "rect" in t]))
        c = turn((0, 0, dp / 2), angle)
        return reached(self.b, None, at[0] + c[0], at[1], -(at[2] + c[2]), room)

    def furnish(self, list_, room, of, why):
        got = []
        for what, o in list_:
            o = dict(o)
            t = self.stand(what, o, room, of, why)
            if t:
                self.note(t)
                got.append(t)
        return got

    def note(self, t):
        """Its place on the floor and its height, for the walls, the blocks and the hands."""
        lo, hi = t["shape"].size()
        pts = [turn((x, 0, z), t["turn"]) for x in (lo[0], hi[0]) for z in (lo[2], hi[2])]
        t["rect"] = (t["at"][0] + min(q[0] for q in pts), t["at"][0] + max(q[0] for q in pts), -(t["at"][2] + max(q[2] for q in pts)), -(t["at"][2] + min(q[2] for q in pts)))
        t["high"] = t["at"][1] - self.rooms[t["room"]].y + hi[1]


def _people(inp, rooms, dice):
    """Who lives here. Rooms that are let have somebody too."""
    if inp.get("people"):
        return [dict(q) for q in inp["people"]]
    works = ["carries", "nets", "sells", "weighs fish", "lock maker"]
    n = max(1, min(12, sum(job(r) == "sleep" for r in rooms)))
    said = " ".join(q["use"] + " " + q["why"] for q in inp["rooms"]).lower()
    first = next((w for w in WORK if w in said), None) or ("sells" if inp.get("shop") else works[int(dice.roll() * len(works))])
    return [dict(id="lives%d" % (k + 1), work=first if k == 0 else works[int(dice.roll() * len(works))]) for k in range(n)]


def person(inp, b):
    L = Life(inp, b)
    d = L.dice
    rooms = [q["r"] if isinstance(q, dict) else q.r for q in L.rooms.values()]
    people = _people(inp, rooms, d)
    first = people[0]
    for p in people:
        refuse(p["work"] in WORK, "nobody knows the work '%s'", p["work"])
        p.setdefault("colour", CLOTHS[int(d.roll() * len(CLOTHS))])
    kit = WORK[first["work"]]
    most = MOST * len(b["plan"]["units"])                # behind each front door a home
    want = inp.get("things") or min(most, max(40, int(40 + 27 * (inp["income"] - 1) + 25 * d.roll() + 9 * (len(people) - 1))))
    of_room = {r["use"]: r["of"] for r in inp["rooms"] if r.get("of")}
    sleepers = [r for r in rooms if job(r) == "sleep"]
    owner = {}
    for r in rooms:
        given = of_room.get(r["use"])
        owner[r["id"]] = next((p for p in people if p["id"] == given), first) if given else first
    for k, r in enumerate(sleepers):
        if r["use"] not in of_room:
            owner[r["id"]] = people[k % len(people)]
    by = lambda what: [r for r in rooms if job(r) == what]
    # where the people of the story stand tonight: nothing is put down there, and the thing beside it stays in reach
    for x, z in inp.get("stands_there", ()):
        for q in L.rooms.values():
            if q.r["floor"] == 0 and q.r["x0"] < x < q.r["x1"] and q.r["d0"] < z < q.r["d1"]:
                q.solid.append((x - 0.25, x + 0.25, z - 0.25, z + 0.25))
    for use, list_ in inp.get("also", {}).items():       # what the story asks for stands first
        for r in rooms:
            if r["use"] == use:
                refuse(L.furnish([(w, o) for w, o in list_], L.rooms[r["id"]], first["id"], "work"), "no room for what the story asks for in the %s", use)
    # 1. the work
    works = by("work") or by("store")[:1] or sleepers[:1]
    for k, r in enumerate(works):
        L.furnish(kit["front"] if k == 0 else kit["store"][:2], L.rooms[r["id"]], first["id"], "work")
    for r in by("store"):
        L.furnish(kit["store"], L.rooms[r["id"]], first["id"], "work")
    main = [L.rooms[r["id"]] for r in works + by("store")]
    def wall(what, o, room, of, why):
        o = dict(o)
        t = L.hang(what, o, room, of["id"], why)
        if t:
            L.note(t)
            for k, h in enumerate(o.get("hang", ())):
                c = o.get("colour") or (of["colour"] if k == 0 else CLOTHS[int(d.roll() * len(CLOTHS))])
                q = turn((-0.14 * (o["n"] - 1) / 2 + 0.28 * k + (0.07 if o["n"] % 2 == 0 and len(o["hang"]) == 1 else 0), 0, 0.0), t["turn"])
                if 0.28 * k < 0.14 * o["n"]:
                    L.note(L.put(h, L.make(h, dict(colour=c, pattern=int(d.roll() * 3))), room, (t["at"][0] + q[0], t["at"][1] + q[1], t["at"][2] + q[2]), t["turn"], of["id"], why, t["id"]))
        return t
    for what, o in kit["wall"]:
        for room in main:
            if wall(what, o, room, first, "work"):
                break
    goods = first.get("goods", 0)
    for k in range(goods):                               # 41 rolls: those people ask for lie in the shop, the rest behind it
        c = CLOTHS[(k * 5 + int(d.roll() * 3)) % len(CLOTHS)]
        o = dict(cloth=c, colour=c, pattern=int(d.roll() * 5), r=d.between(0.045, 0.06), long=d.between(0.78, 0.9))
        for r in (works + by("store")) if k < goods * 0.45 else (by("store") + works):
            if L.lay(kit["goods"], o, L.rooms[r["id"]], ("shelf", "table", "trunk") if kit["goods"] == "roll" else ("wall_shelf", "shelf", "counter", "table", "trunk"), first["id"], "work"):
                break
    for what, n, on, o in kit["small"]:
        for k in range(n):
            for room in main:
                if what in things.FURNITURE:
                    break
                if L.lay(what, o, room, on, first["id"], "work"):
                    break
    # 2. sleep
    for k, r in enumerate(sleepers or works[:1]):
        if len(L.things) > most - 45:                    # a large block: the rest is let to nobody tonight, and locked
            break
        p, room = owner[r["id"]], L.rooms[r["id"]]
        look = dict(sheet=CLOTHS[(k * 3 + 6) % len(CLOTHS)] if p is not first else things.BONE, blanket=p["colour"], pattern=int(d.roll() * 3), wood=(things.TEAK, things.DARK, things.DEAL)[int(d.roll() * 3)])
        poor = inp["income"] <= 1
        bed = L.furnish([("mat" if poor else "bed", look)], room, p["id"], "sleep")
        if not bed and not poor:
            L.furnish([("mat", look)], room, p["id"], "sleep")
        rest = [("trunk", dict(paint=PAINTS[int(d.roll() * 4)]))]
        if inp["income"] >= 2 and (k == 0 or inp["income"] >= 3):
            rest.insert(0, ("cupboard", dict(paint=PAINTS[int(d.roll() * 4)])))
        if p["work"] == "studies":                       # a table under the lamp, and her books
            rest = [("table", dict(near="lamp", wide=0.9, deep=0.5, wood=things.DEAL)), ("chair", dict(at="table")), ("shelf", dict(wide=0.8, deep=0.24, rows=(0.1, 0.42, 0.74, 1.06, 1.38))), ("trunk", dict(paint=p["colour"]))]
        L.furnish(rest, room, p["id"], "sleep")
        wall("hooks", dict(n=4, hang=("coat", "towel") if k else ("sari", "towel")) if first["work"] == "tailor" or k % 2 else dict(n=3, hang=("coat", "towel")), room, p, "sleep")
        if p["work"] == "studies":
            for q in range(p.get("books", 14)):
                L.lay("book", dict(colour=BOOKS[int(d.roll() * 6)], size=(d.between(0.13, 0.17), d.between(0.19, 0.25), d.between(0.015, 0.045))), room, ("shelf",), p["id"], "work")
            for what, o in (("lamp_arm", {}), ("order_book", {}), ("paper", dict(sheets=6)), ("book", dict(lies=True, colour=BOOKS[2])), ("cup", {})):
                L.lay(what, o, room, ("table",), p["id"], "work")
        L.lay("alarm_clock" if k == 0 else "candle", dict(colours=PAINTS) if k == 0 else {}, room, ("trunk", "table", "stool"), p["id"], "sleep")
    # 3. food
    cooks = by("food") or by("wet")[:1] or works[:1]
    for r in cooks[:1]:
        room = L.rooms[r["id"]]
        has = any(abs(q["foot"] - room.y) < 0.2 and r["x0"] < q["at"][0] < r["x1"] and r["d0"] < q["at"][2] < r["d1"] for q in b["services"]["tanks"])
        L.furnish([q for q in FIRST["food"] if q[0] != "drum" or not has] if by("food") else FIRST["food"][2:3], room, first["id"], "food")
        for what, n, on, o in KITCHEN:
            for k in range(n):
                if on[0] != "floor" or not L.stand(what, o, room, first["id"], "food"):
                    L.lay(what, dict(o, r=0.075 + 0.025 * k) if what == "pot" else o, room, on + ("shelf", "table", "crate", "trunk"), first["id"], "food")
        L.furnish([("broom", {}), ("basket", {})], room, first["id"], "food")
    for r in by("wet")[:1]:
        L.furnish([("bucket", {})], L.rooms[r["id"]], first["id"], "food")
    # 4. money, 5. memory
    near = main + [L.rooms[r["id"]] for r in sleepers]
    everywhere = ("counter", "bench", "table", "cupboard", "trunk", "shelf", "crate", "sink_table", "wall_shelf", "stool", "glass_case")
    for room in near:
        if L.lay("small_box", dict(size=(0.2, 0.09, 0.13), colour=(72, 84, 78), name="cash box"), room, everywhere, first["id"], "money"):
            break
    L_memory = [("photo", dict(size=(0.2 + 0.08 * d.roll(), 0.26))), ("calendar", dict(colour=CLOTHS[int(d.roll() * 12)]))]
    for k, r in enumerate(sleepers or works[:1]):
        for what, o in L_memory[: 2 if k == 0 else 1]:
            wall(what, o, L.rooms[r["id"]], owner[r["id"]], "memory")
    if inp["income"] >= 2:
        for room in [L.rooms[r["id"]] for r in cooks[:1]] + near[::-1]:
            if L.lay("radio", {}, room, ("shelf", "table", "trunk", "cupboard"), first["id"], "memory"):
                break
    # 6. the secret
    s = first.get("secret") or dict(what="small_box", size=(0.16, 0.05, 0.11), colour=(96, 80, 60), name="tin box")
    for room in [L.rooms[r["id"]] for r in sleepers if owner[r["id"]] is first] + near:
        t = L.lay(s.get("what", "small_box"), {k: tuple(v) if isinstance(v, list) else v for k, v in s.items() if k in ("size", "colour")}, room, ("cupboard", "bed", "trunk", "shelf", "table", "crate"), first["id"], "secret")
        if t:
            t["name"] = s.get("name", "tin box")
            break
    for t in [t for t in L.things if t["why"] in ("work", "secret") and t["kind"] == "small"]:
        L.note(t)
        q = t["rect"]
        room = L.rooms[t["room"]]
        if not L.reaches(room, ((q[0] + q[1]) / 2, t["at"][1], -(q[2] + q[3]) / 2), 0, 0, 0):
            L.things.remove(t)                           # a bed came to stand before it: it lies somewhere else in this house
    # what gathers in a life: until it's as many as the income allows
    k = tries = 0
    pool = [(room, owner[room.r["id"]]) for room in L.rooms.values() if job(room.r) in ("food", "sleep", "work", "store")]
    while len(L.things) < want and tries < want * 6:
        tries += 1
        room, p = pool[int(d.roll() * len(pool))]
        what, o = MORE[int(d.roll() * len(MORE))]
        if what == "folded":
            o = dict(cloths=[(CLOTHS[int(d.roll() * 12)], int(d.roll() * 4)) for _ in range(2 + int(d.roll() * 3))])
        elif what == "book":
            o = dict(colour=BOOKS[int(d.roll() * 6)], lies=True, size=(0.14, 0.2, d.between(0.015, 0.035)))
        L.lay(what, o, room, ("shelf", "wall_shelf", "table", "trunk", "cupboard", "bench", "sink_table", "crate", "glass_case", "counter", "stool", "bed"), p["id"], {"food": "food", "sleep": "sleep"}.get(job(room.r), "work"))
        if tries % 40 == 39:                             # no room left: another shelf goes up, as it does at home
            room, p = pool[(tries // 40) % len(pool)]
            t = L.hang("wall_shelf", dict(y=1.35 + 0.3 * d.roll()), room, p["id"], "memory")
            if t:
                L.note(t)
    kinds = {}
    for t in L.things:
        kinds.setdefault(t["what"], []).append(t)
    held = {t["on"] for t in L.things}
    keep = {WORK[p["work"]]["goods"] for p in people} | set(kit.get("keep", ()))
    while len(L.things) > want:                          # too many: of what they have most of, one less, but never their goods
        may = [q for w, q in kinds.items() if len(q) > (2 if w in ("coat", "towel", "sari") else 0) and w not in keep and w not in things.FURNITURE and q[-1]["why"] != "secret" and q[-1]["id"] not in held]
        if not may:
            break
        q = max(may, key=len)
        L.things.remove(q.pop())
    for t in L.things:
        if "rect" not in t:
            L.note(t)
    return dict(people=people, things=L.things, rooms=L.rooms, owner={k: p["id"] for k, p in owner.items()}, want=want, kit=first["work"])


def around(room, life):
    """Where somebody can stand. Stools and chairs are pushed aside."""
    light = [t["rect"] for t in life["things"] if t["room"] == room.r["id"] and t["what"] in ("stool", "chair")]
    all_, room.taken = room.taken, [q for q in room.taken if not any(q[0] < k[1] and q[1] > k[0] and q[2] < k[3] and q[3] > k[2] for k in light)]
    got = room.ground()[0]
    room.taken = all_
    return got


def reached(b, life, x, y, d, room):
    """Can somebody of 1.45 m touch this point, standing on ground they can walk to? The floor is y of the room."""
    ground = room.reach
    h = y - room.y
    if h > 1.45 * 1.22 + 0.02:                            # 1.77 m, on the toes, arm up
        return False
    r = room.r
    far = REACH if h > 0.3 else REACH + 0.25              # down on your knees an arm goes further under things
    n = int(far / room.G) + 1
    i0, j0 = int((x - r["x0"]) / room.G), int((d - r["d0"]) / room.G)
    for i in range(i0 - n, i0 + n + 1):
        for j in range(j0 - n, j0 + n + 1):
            if (i, j) in ground and (r["x0"] + (i + 0.5) * room.G - x) ** 2 + (r["d0"] + (j + 0.5) * room.G - d) ** 2 <= far * far:
                return True
    return False


def check_person(inp, b, life):
    names = {p["id"] for p in life["people"]}
    list_ = life["things"]
    homes = len(b["plan"]["units"])
    refuse(LEAST <= len(list_) <= MOST * homes, "%d things. People here have %d to %d", len(list_), LEAST, MOST * homes)
    for t in list_:
        refuse(t["of"] in names, "the %s belongs to nobody", t["what"])
        refuse(t["why"] in ORDER, "nobody knows why the %s is here", t["what"])
    for room in life["rooms"].values():
        _, ok = room.ground(where=False)
        room.reach = around(room, life)
        if job(room.r) != "hall":
            refuse(ok >= room.open, "furniture stands in the way in %s", room.r["use"])
    fur = [t for t in list_ if t["kind"] == "furniture" and t["what"] not in ("stool", "chair", "wall_shelf")]
    for i, a in enumerate(fur):
        for c in fur[:i]:
            if a["room"] == c["room"]:
                q, k = a["rect"], c["rect"]
                refuse(not (q[0] < k[1] - 0.02 and q[1] > k[0] + 0.02 and q[2] < k[3] - 0.02 and q[3] > k[2] + 0.02), "the %s stands in the %s", a["what"], c["what"])
    work = [t for t in list_ if t["why"] == "work" and t["of"] == life["people"][0]["id"]]
    refuse(work, "nothing here shows what %s does", life["people"][0]["id"])
    for t in list_:
        if t["kind"] == "small" and t["why"] in ("work", "secret"):
            q, room = t["rect"], life["rooms"][t["room"]]
            refuse(reached(b, life, (q[0] + q[1]) / 2, t["at"][1], (q[2] + q[3]) / 2, room), "nobody can reach the %s in %s", t["what"], room.r["use"])
