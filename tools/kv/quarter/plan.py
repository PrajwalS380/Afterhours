"""The plan of the port quarter (chapter 63) as one file that rules and looks both read. Run it after a change:
   python3 tools/kv/quarter/plan.py
x runs uphill from the harbour, z south, both in metres, as in the first lane, which keeps its place."""
import json, os, sys

OUT = os.path.join(os.path.dirname(__file__), "../../../game/kv/world/quarter/port_quarter.json")
streets, plots, boxes, corners = [], [], [], []


def street(id, ax, az, bx, bz, half, note=""):
    streets.append({"id": id, "a": [ax, az], "b": [bx, bz], "half": half, "note": note})


def plot(id, x0, x1, z0, z1, floors, kind="house", doors=(), shelter=None, who=""):
    """doors: [side, from the corner with the small numbers to the middle of the door]. No doors: can't be entered."""
    p = {"id": id, "kind": kind, "x0": x0, "x1": x1, "z0": z0, "z1": z1, "floors": floors, "doors": [list(d) for d in doors], "who": who}
    if kind == "house" and not doors:
        p["plinth"] = 0.3              # nobody goes in: its floor lies on a base of stone, as in the lane (K-37)
    if shelter:
        p["shelter"] = list(shelter)
    plots.append(p)


# --- ways. The first five are there already, behind the south side of the lane
street("lane", 1, 0, 102, 0, 1.6)
street("needle_alley", 18.7, 0, 18.7, 14.5, 0.6)
street("drain_alley", 47.8, 0, 47.8, 14.5, 0.7)
street("fish_road", 2, 14.5, 58.5, 14.5, 1.4)
street("back_slit", 58.5, 16.7, 102.3, 16.7, 0.7, "behind the burnt house and the boat hall")
street("cart_way", 99.6, 0, 99.6, 16.7, 1.2, "over the cart stand")
street("slit_end", 58.0, 14.5, 58.0, 16.7, 0.6)
street("quay_way", 2, 14.5, 2, 32, 1.4)
street("quay_mouth", -9, 31, 2, 31, 2.0)
street("quay", -9, 22, -9, 226, 7.0, "bollards, nets, two cranes")
street("net_alley", 35, 14.5, 35, 78, 1.0)
street("tar_alley", 85, 16.7, 85, 78, 1.0)
street("court_street", 35, 38, 104, 38, 3.0)
street("mid_lane", 35, 60.5, 104, 60.5, 1.3, "behind the court houses")
street("rope_street", -9, 78, 110, 78, 2.5, "open shop fronts")
street("yard_road", 22, 78, 22, 226, 2.4)
street("yard_way", 102.3, 16.7, 102.3, 38, 1.1)
street("wall_road", 104, 38, 104, 226, 2.4)
for r in range(6):
    street("yard_lane_%d" % r, 22, 99.4 + 8 * r, 104, 99.4 + 8 * r, 2.0, "between the rows of boxes")
for c in range(6):
    street("yard_gap_%d" % c, 38.05 + 10 * c, 99.4, 38.05 + 10 * c, 153, 1.4)
street("store_road", 22, 153, 104, 153, 2.6)
street("store_gap", 62, 153, 62, 224, 2.0)
street("tar_road", 22, 190, 104, 190, 3.0)
street("end_road", -9, 224, 104, 224, 2.4)

# --- houses
i = 0
for x0, x1 in [(4, 12), (12, 20.5), (20.5, 27), (27, 33.7), (36.3, 45), (45, 53), (53, 62), (62, 72), (72, 83.7), (86.3, 93), (93, 101)]:
    plot("B%d" % (i := i + 1), x0, x1, 18.2, 33.6 if x0 >= 36 else 29.0, 2 + (i * 7) % 3)
i = 0
for x0, x1 in [(36.3, 48), (48, 58), (58, 70), (70, 83.7), (86.3, 101)]:
    i += 1
    plot("M%d" % i, x0, x1, 41.4, 59.0, 2 + (i * 5) % 3, doors=[("-z", 5.0), ("+z", 7.0)] if i == 2 else (), shelter=("room", 4) if i == 2 else None, who="Sail loft" if i == 2 else "")
i = 0
for x0, x1 in [(27, 33.7), (36.3, 46), (46, 55), (55, 64), (64, 74), (74, 83.7), (86.3, 95), (95, 101)]:
    i += 1
    inside = {2: ("room", 4, "Rope maker"), 5: ("room", 4, "Rice kitchen"), 7: ("strong", 6, "Ice store with a cellar")}.get(i)
    plot("R%d" % i, x0, x1, 62.0, 75.4, 2 + (i * 3) % 3, doors=[("+z", 3.5), ("-z", 5.5)] if inside else (), shelter=inside[:2] if inside else None, who=inside[2] if inside else "")
i = 0
for x0, x1 in [(25, 35), (35, 45), (45, 56), (56, 66), (66, 76), (76, 86), (86, 101)]:
    i += 1
    inside = {2: "Lamp shop", 5: "Bicycle workshop"}.get(i)
    plot("T%d" % i, x0, x1, 80.6, 94.0, 2 + (i * 4) % 3, doors=[("-z", 4.0), ("+z", 6.0)] if inside else (), shelter=("room", 4) if inside else None, who=inside or "")
plot("fish_hall", 3, 26, 34, 74, 2, "open_hall", [("-x", 12.0), ("-x", 28.0), ("+x", 12.0), ("+x", 25.5), ("+z", 6.0)], who="Fish hall: iron posts, a roof, no walls")
plot("ferry_hall", 2, 18, 100, 134, 2, "hall", [("-x", 17.0), ("+x", 10.0)], ("strong", 6), "Ferry hall: glass front, tea counter")
plots[-1]["plinth"] = 0.5      # its floor stays above the flood
for i in range(6):
    z = 142 + i * 13.5
    plot("N%d" % (i + 1) + "s", 3, 17, z, z + 10, 1, "shed", [("-x", 3.0), ("+x", 7.0)] if i == 2 else (), ("room", 4) if i == 2 else None, "Net shed")
for i, (x0, x1, z0, z1) in enumerate([(26, 59.5, 156.5, 186), (64.5, 101, 156.5, 186), (26, 59.5, 194, 221), (64.5, 101, 194, 221)]):
    plot("W%d" % (i + 1), x0, x1, z0, z1, 3, "store", who="Warehouse")

# --- 60 steel boxes, 42 below and 18 on top
for r in range(6):
    for c in range(7):
        x, z = 30 + 10 * c, 102.2 + 8 * r
        boxes.append([x, z, 0])
        if (r * 5 + c * 3) % 7 < 3 and sum(b[2] for b in boxes) < 18:
            boxes.append([x, z, 1])
BOX = [6.1, 2.6, 2.44]

# --- corners: three walls and a roof of tin, 2.4 m each way. [id, x, z, open side]
for id, x, z, open_ in [("crane_1", -2.6, 60, "-x"), ("crane_2", -2.6, 140, "-x"), ("nets", -2.6, 176, "-x"), ("bollards", -2.6, 208, "-x"), ("yard_shed", 26.4, 97.4, "-x"),
                        ("scale", 98.6, 149.2, "+x"), ("stair", 98.4, 187.4, "+x"), ("pump", 27.6, 187.4, "-x")]:
    corners.append({"id": id, "x": x, "z": z, "open": open_, "holds": 2})

# openings: from x to x, where the wall behind the south side is gone
ship = {"x0": -32.0, "x1": -18.6, "z0": 120.0, "z1": 212.0, "deck": 8.2, "hold": [134.5, 199.5], "torn": [160.0, 163.0], "shelter": ["strong", 6], "stand": [-26.0, 164.0], "note": "lies against the quay. The side is torn open at `torn` (z), level with the quay"}

coats = [["wool", 41, 66], ["oilskin", 69, 66], ["cotton", 91, 66], ["wool", 53, 48], ["oilskin", 40, 85], ["cotton", 71, 85], ["wool", 10, 106], ["oilskin", 10, 128], ["cotton", 10, 174],
         ["oilskin", 8, 40], ["cotton", 14, 48], ["wool", 20, 56], ["oilskin", 14, 66], ["cotton", 21, 42], ["wool", -26, 150], ["oilskin", -24, 176], ["cotton", 9, 70], ["wool", 91, 71],
         ["wool", 6.5, 62], ["oilskin", 22.5, 70.5], ["cotton", 5, 125], ["wool", -24, 190], ["oilskin", -28, 140], ["cotton", 43.5, 72], ["oilskin", 73.2, 91], ["wool", 42, 91.5]]
# in the tin corners too: a nail in the back wall
coats += [[["wool", "oilskin", "cotton"][i % 3], c["x"], c["z"]] for i, c in enumerate(corners)]

wakes = []
for s in streets[7:]:
    (ax, az), (bx, bz) = s["a"], s["b"]
    long = abs(bx - ax) + abs(bz - az)
    n = int(long // 11)
    for k in range(n + 1):
        t = (k + 0.5) / (n + 1)
        p = [round(ax + (bx - ax) * t, 1), round(az + (bz - az) * t, 1)]
        if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 > 13 ** 2 for q in wakes):
            wakes.append(p)

# --- street lamps, at most 20: what isn't below one is dark on purpose. kind, x, z, towards which side the arm goes
lamps = [["post", 6, 80.2, "-z"], ["post", 36, 75.8, "+z"], ["post", 66, 80.2, "-z"], ["post", 97, 75.8, "+z"],
         ["post", 48, 40.7, "-z"], ["post", 80, 35.3, "+z"], ["post", 11, 31.6, "+z"],
         ["harbour", -15.2, 48, "+x"], ["harbour", -15.2, 98, "+x"], ["harbour", -15.2, 166, "+x"], ["harbour", -15.2, 214, "+x"],
         ["post", 19.9, 104, "+x"], ["post", 19.9, 132, "+x"], ["post", 101.4, 124, "+x"], ["post", 101.6, 52, "+x"],
         ["post", 50, 150.6, "+z"], ["post", 86, 150.6, "+z"], ["post", 44, 187.3, "+z"], ["post", 84, 192.8, "-z"], ["post", 60, 226.2, "-z"]]

# --- what stands in the workshops and stops a body (K-37). They are in the house's own metres: x to the right seen from its street, depth into it
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../house"))
import workshop  # noqa: E402
shops, furniture = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../house/workshops.json"))), {}
for p in plots:
    if p["id"] in shops:
        north, W, D = p["id"][0] in "MT", p["x1"] - p["x0"], p["z1"] - p["z0"]
        mine = workshop.in_the_way(shops[p["id"]]["stands"], 700) + [[x - 0.1, x + 0.1, 0.0, 2.8, d - 0.1, d + 0.1] for x, d in workshop.posts(W, D)]
        furniture[p["id"]] = [[round(v, 2) for v in ((p["x1"] - b, p["x1"] - a, y0, y1, p["z0"] + d0, p["z0"] + d1) if north else (p["x0"] + a, p["x0"] + b, y0, y1, p["z1"] - d1, p["z1"] - d0))] for a, b, y0, y1, d0, d1 in mine]

# --- what stands on the quay (K-37): cranes [x of both rails, z, how far the jib is turned], and blocks [name, x0, x1, from and to above the quay, z0, z1]
cranes = [[-16.6, -0.9, 60, 0.35], [-16.6, -0.9, 140, -0.45]]
quay = []
for x0, x1, z, _ in cranes:
    for x in (x0, x1):
        for s in (-4.5, 4.5):
            quay.append(["crane leg", x - 0.25, x + 0.25, 0, 0.85, z + s - 0.85, z + s + 0.85])
            for k in range(3):                           # it leans towards the middle
                t = lambda h: s - s * 0.38 * (h - 0.8) / 6.1
                a, b = t(0.8 + 2.05 * k), t(2.85 + 2.05 * k)
                quay.append(["crane leg", x - 0.21, x + 0.21, round(0.8 + 2.05 * k, 2), round(2.85 + 2.05 * k, 2), round(z + min(a, b) - 0.21, 2), round(z + max(a, b) + 0.21, 2)])
for z in range(23, 228, 13):
    if all(abs(z - c[2]) > 7 for c in cranes):
        quay.append(["bollard", -17.7, -17.3, 0, 0.55, z - 0.5, z + 0.5])
for x, z, a, b, h in [(-13.4, 171.0, 1.1, 1.5, 0.62), (-12.9, 181.5, 1.4, 1.1, 0.75), (-14.0, 201.0, 1.2, 1.6, 0.66), (1.9, 194.3, 0.9, 1.2, 0.7), (-13.6, 88.0, 1.0, 1.4, 0.6)]:
    quay.append(["net heap", x - a, x + a, 0, h, z - b, z + b])
for z in (156.3, 159.3, 162.3, 165.0, 183.3, 186.3, 189.3, 192.0):
    quay.append(["net post", 2.42, 2.54, 0, 2.5, z - 0.06, z + 0.06])

# --- the box yard (K-38): a ladder at one end of every stack, [x of the steel, z, side, up to how many boxes], and what lies about there
tall = {(b[0], b[1]): 1 for b in boxes}
tall.update({(b[0], b[1]): 2 for b in boxes if b[2] == 1})
climbs = []
for k, ((x, z), n) in enumerate(sorted(tall.items())):
    west = (k * 7 + 3) % 5 < 2 if x > 30 else False
    climbs.append([x if west else round(x + BOX[0], 2), round(z + BOX[2] / 2, 2), "-x" if west else "+x", n])
yard = []                                               # [name, x0, x1, from and to above the ground, z0, z1]
for k, (x, z) in enumerate(sorted(tall)):
    long = (k * 5) % 7                                  # against the long side, out of the way between the rows
    if long == 1:
        yard.append(["pallets", x + 0.7, x + 1.9, 0, 0.72, z + BOX[2], z + BOX[2] + 0.55])
    elif long == 4:
        yard.append(["drums", x + 3.9, x + 5.1, 0, 0.88, z - 0.6, z - 0.01])
    elif long == 6:
        yard.append(["tyres", x + 2.4, x + 3.0, 0, 0.62, z + BOX[2], z + BOX[2] + 0.6])
for x, z in [(25.6, 110.5), (25.6, 126.5), (25.6, 142.5), (100.3, 112.0), (100.3, 136.0)]:
    yard.append(["concrete", x - 0.3, x + 0.3, 0, 0.82, z - 1.0, z + 1.0])

# --- cover along the ways (O-4, D-1936): set down by tools/kv/quarter/cover.py --place, the same form as `yard`
street_things = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "street_things.json")))

# --- what stands in the halls (K-38), as in the workshops: [x0, x1, from and to above the floor, z0, z1, name]
halls = {"fish_hall": [], "ferry_hall": [], "N3s": []}


def clear(id, x0, x1, z0, z1, by=0.42, me=None):
    """Computer players go straight from door to door through a hall: nothing may stand on those lines, nor where a coat hangs."""
    p = next(q for q in plots if q["id"] == id)
    at = {"-x": lambda d: (p["x0"] + 0.7, p["z0"] + d), "+x": lambda d: (p["x1"] - 0.7, p["z0"] + d), "-z": lambda d: (p["x0"] + d, p["z0"] + 0.7), "+z": lambda d: (p["x0"] + d, p["z1"] - 0.7)}
    ends = [at[side](d) for side, d in p["doors"]]
    hit = lambda x, z, by: x0 - by < x < x1 + by and z0 - by < z < z1 + by
    for i, a in enumerate(ends):
        for b in ends[:i]:
            if any(hit(a[0] + (b[0] - a[0]) * k / 200, a[1] + (b[1] - a[1]) * k / 200, by) for k in range(201)):
                return False
    posts = [(x, p["z0"] + 0.4 + (p["z1"] - p["z0"] - 0.8) * k / 5) for x in (p["x0"] + 0.4, (p["x0"] + p["x1"]) / 2, p["x1"] - 0.4) for k in range(6)] if p["kind"] == "open_hall" else []
    others = [((q[0] + q[1]) / 2, (q[4] + q[5]) / 2) for q in halls[id] if q is not me]
    return not any(hit(c[1], c[2], 0.5) for c in coats) and not any(hit(x, z, 0.25) for x, z in posts) and not any(hit(x, z, 0.8) for x, z in others)


for x in (6.6, 10.6, 18.2, 22.2):
    for z in (36.2, 38.6, 41.0, 43.4, 49.4, 53.2, 57.0, 64.8, 67.4, 70.0, 72.4):
        if (z > 45 or (int(x) + int(z * 5)) % 4) and clear("fish_hall", x - 1.5, x + 1.5, z - 0.5, z + 0.5):
            halls["fish_hall"].append([round(x - 1.5, 2), round(x + 1.5, 2), 0, 0.88, z - 0.5, z + 0.5, "fish table"])
for z in (37, 43, 50, 54, 66, 70, 72):
    for x in (4.3, 24.6):
        if clear("fish_hall", x - 0.5, x + 0.5, z - 0.75, z + 0.75) and sum(q[6] == "ice chest" for q in halls["fish_hall"]) < 7:
            halls["fish_hall"].append([x - 0.5, x + 0.5, 0, 0.78, z - 0.75, z + 0.75, "ice chest"])
for x, z in [(x / 10, z / 10) for z in range(490, 640, 5) for x in range(125, 165, 5)]:
    if clear("fish_hall", x - 0.6, x + 0.6, z - 0.6, z + 0.6):
        halls["fish_hall"].append([x - 0.6, x + 0.6, 0, 0.62, z - 0.6, z + 0.6, "scale"])
        break
halls["fish_hall"] += [[16.4, 17.4, 0, 1.0, 72.2, 73.2, "baskets"], [12.0, 13.0, 0, 1.0, 35.0, 36.0, "baskets"]] 
halls["ferry_hall"] += [[13.2, 17.0, 0, 1.08, 128.2, 128.9, "tea counter"], [13.2, 13.9, 0, 1.08, 128.9, 132.4, "tea counter"], [16.4, 17.7, 0, 1.9, 130.2, 133.6, "tea shelf"],
                        [2.3, 2.9, 0, 0.46, 122.4, 125.4, "long bench"], [2.3, 2.9, 0, 0.46, 127.0, 130.0, "long bench"], [2.3, 2.9, 0, 0.46, 103.4, 106.4, "long bench"],
                        [5.2, 8.2, 0, 0.86, 128.6, 129.8, "back to back"], [5.2, 8.2, 0, 0.86, 104.0, 105.2, "back to back"], [9.8, 12.4, 0, 0.86, 104.0, 105.2, "back to back"],
                        [2.3, 7.4, 0, 2.5, 100.3, 101.6, "tickets"], [15.6, 16.8, 0, 0.75, 104.2, 106.6, "trolley"]]
halls["N3s"] += [[4.2, 8.2, 0, 0.9, 177.6, 178.6, "net bench"], [10.6, 15.4, 0, 1.15, 169.6, 170.9, "boat"], [15.6, 16.6, 0, 1.9, 171.4, 173.6, "net shelf"], [6.2, 7.4, 0, 0.7, 169.6, 170.8, "net pile"]]
for id in halls:
    for q in halls[id]:
        if q[6] in ("scale", "baskets") and not clear(id, q[0], q[1], q[4], q[5], me=q):
            print("in the way:", id, q)
furniture.update(halls)

# --- the ship (K-39): cargo in its hold [x0, x1, from and to above its floor, z0, z1, name], on its deck [name, m from the middle line
# (+ to the quay) from, to, height, z0, z1], and the quay it broke [x0, x1, height, z0, z1]
def hold_free(x0, x1, z0, z1, by=0.42):
    """The straight ways between the hole, the coats, the ladder and the place to stand stay free, and the room round the fire."""
    ends = [(-19.0, sum(ship["torn"]) / 2), tuple(ship["stand"]), (-27.4, 178.6)] + [(c[1], c[2]) for c in coats if c[1] < -18]
    for i, a in enumerate(ends):
        for b in ends[:i]:
            if any(x0 - by < a[0] + (b[0] - a[0]) * k / 200 < x1 + by and z0 - by < a[1] + (b[1] - a[1]) * k / 200 < z1 + by for k in range(201)):
                return False
    nx, nz = min(max(-25.0, x0), x1), min(max(170.0, z0), z1)
    return (nx + 25.0) ** 2 + (nz - 170.0) ** 2 > 6.3 ** 2


ship["things"] = []
for x in (-21.3, -27.9):
    for z in range(138, 199, 8):
        for dz in (0, 1.2, -1.2, 2.4):
            if hold_free(x - 0.09, x + 0.09, z + dz - 0.09, z + dz + 0.09, 0.36):
                ship["things"].append([round(x - 0.09, 2), round(x + 0.09, 2), 0, 3.0, z + dz - 0.09, z + dz + 0.09, "pillar"])
                break
for q in [[-31.4, -27.9, 0, 2.55, 134.7, 137.0, "cases"], [-26.8, -23.6, 0, 1.47, 134.8, 136.8, "sacks"], [-22.6, -19.2, 0, 1.7, 134.7, 135.9, "cases"],
          [-31.3, -29.3, 0, 1.25, 193.4, 199.2, "timber"], [-27.4, -23.9, 0, 2.55, 197.0, 199.3, "cases"], [-22.8, -19.6, 0, 1.68, 197.0, 199.2, "sacks"],
          [-31.4, -30.78, 0, 0.88, 152.8, 155.3, "drums"], [-31.4, -29.8, 0, 1.05, 143.2, 145.7, "sacks"], [-20.5, -19.35, 0, 1.7, 147.2, 150.7, "cases"], [-31.4, -30.25, 0, 1.7, 182.8, 186.3, "cases"],
          [-20.0, -19.38, 0, 0.88, 175.0, 177.5, "drums"], [-21.0, -19.4, 0, 0.84, 185.2, 187.2, "sacks"], [-22.6, -21.45, 0, 0.85, 142.4, 143.55, "cases"],
          [-31.4, -30.25, 0, 0.85, 160.6, 161.75, "cases"], [-20.4, -19.3, 0, 0.84, 154.6, 156.2, "sacks"], [-22.4, -21.25, 0, 0.85, 190.6, 191.75, "cases"],
          [-31.4, -29.1, 0, 1.7, 147.6, 149.9, "cases"], [-31.4, -30.25, 0, 2.55, 188.0, 191.5, "cases"], [-20.6, -19.4, 0, 1.05, 139.0, 142.2, "sacks"],
          [-20.5, -19.35, 0, 1.7, 189.6, 193.0, "cases"], [-25.6, -23.3, 0, 0.85, 138.6, 139.75, "cases"], [-26.6, -25.3, 0, 0.63, 193.2, 194.6, "sacks"], [-31.4, -30.25, 0, 1.7, 156.6, 158.9, "cases"]]:
    if hold_free(q[0], q[1], q[4], q[5]):
        ship["things"].append(q)
    else:
        print("in the way in the hold:", q)
ship["deck_things"] = [["hatch", -3.6, 3.6, 1.1, 135.0, 148.5], ["hatch", -3.6, 3.6, 1.1, 160.5, 174.0], ["hatch", -3.6, 3.6, 1.1, 182.5, 196.0],
                       ["derrick", -0.25, 0.25, 6.0, 152.6, 153.1], ["derrick", -0.25, 0.25, 6.0, 177.6, 178.1],
                       ["winch", -2.3, -1.2, 0.9, 152.2, 153.5], ["winch", 1.2, 2.3, 0.9, 152.2, 153.5], ["winch", -2.3, -1.2, 0.9, 177.2, 178.5], ["winch", 1.2, 2.3, 0.9, 177.2, 178.5],
                       ["vent", -4.8, -4.2, 1.6, 157.0, 157.6], ["vent", 2.2, 2.8, 1.6, 149.9, 150.5], ["vent", -1.3, -0.7, 1.6, 180.8, 181.4], ["companion", 0.0, 0.01, 0.01, 178.6, 178.61]]
ship["rubble"] = [[-17.7, -16.3, 0.95, 128.6, 130.9], [-16.2, -14.9, 0.62, 124.9, 126.7], [-17.8, -15.9, 1.15, 120.4, 122.9], [-15.6, -14.4, 0.5, 118.3, 119.7]]

json.dump({"climbs": climbs, "yard": yard, "street_things": street_things, "cranes": cranes, "quay": quay, "furniture": furniture, "about": "Made by tools/kv/quarter/plan.py. Change it there.", "far": [107, 229], "streets": streets, "plots": plots, "box": BOX, "boxes": boxes, "corners": corners,
           "ship": ship, "openings": [[0.6, 3.4], [33.9, 36.1], [83.9, 86.1], [101.2, 103.4]], "coats": coats, "lamps": lamps, "wakes": wakes}, open(OUT, "w"), indent=1)
print(len(streets), "ways", len(plots), "plots", len(boxes), "boxes", len(wakes), "places to wake,", sum(1 for p in plots if "shelter" in p) + len(corners) + 1, "shelters")
