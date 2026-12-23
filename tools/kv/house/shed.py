"""S1, the boat mender's shed (chapter 47), built by hand: a tin roof on posts over the slipway, a wall of boards at the back, a boat on
trestles. The harbour comes in twice a day. The lane keeps its own blocks and marks here too."""
import things
import wares
from common import Dice

W, DEEP = 9.0, 8.0


class Place:
    """What the drawing asks of a room."""
    def __init__(self, r):
        self.r, self.y = r, 0.0


def build(inp, p):
    room = dict(id="0.0.front", unit=0, floor=0, x0=0.1, x1=W - 0.1, d0=0.1, d1=DEEP - 0.1, place="street", service=False, use="slipway", why="boats are mended here")
    first = inp["people"][0]
    b = dict(input=inp, plot=p, plan=dict(units=[dict(i=0, x0=0.1, x1=W - 0.1, left=True, kind=None, going=0.0, hall=(0, 0), side=(0, W), d1=DEEP, c0=DEEP, c1=DEEP, core=0.0, entry=0.0)], rooms=[room], doors=[], balcony=0.0, behind=0.0),
             frame=dict(solids=[], floors=[]), stairs=[], openings=[], services=dict(meters=[], wires=[], lamps=[], switches=[], taps=[], tanks=[], pipes=[], ports=[]),
             roof=dict(kind="tin", y=p["roof"], pitch=0.0, ridge=0.0, top=p["roof"], one=False, planes=[], hatches=[], bars=[], spouts=[]),
             layers=dict(coats=[dict(plaster=13.0, coats=[dict(year=inp["built"], colour="white")], reach=99.0, tiles=False)], of={"front": 0, "back": 0, room["id"]: 0}, broken=[], bare=[]), changes=[], wear=[], traces=[], marks=[])
    dice, list_ = Dice(inp["number"]), []
    for k, (what, x, up, d, turn, o) in enumerate(inp["stands"]):
        o = {a: tuple(v) if isinstance(v, list) else v for a, v in o.items()}
        s = things.shape(what, o, dice)
        kind = "furniture" if what in things.FURNITURE else "wall" if what in things.ON_WALL else "small"
        list_.append(dict(id="%s/%s/%d" % (inp["id"], what, k + 1), what=what, room=room["id"], at=(x, up + ground(p, x), -d), turn=turn, of=first["id"], why="work", on="", shape=s, kind=kind, high=s.size()[1][1]))
    b["person"] = dict(people=inp["people"], things=list_, rooms={room["id"]: Place(room)}, owner={room["id"]: first["id"]}, want=len(list_), kit=first["work"])
    return b


def ground(p, x):
    """The slipway falls to the harbour; it rises along the lane, which is −x here."""
    return p["slip"] - p["slip_lean"] * x


def inside(x, y, d):
    return False


def walk(b):
    return [[4.5, 0.0, 1.8], [4.5, 0.0, -0.7]]


def wear(list_):
    return list_


def draw(m, b):
    from draw import tin_plane
    p = b["plot"]
    top = p["roof"]                                      # its upper side
    xs, ds = (0.1, 4.4, 8.7), (0.0, 3.9, 7.8)
    for x in xs:                                         # old masts, standing on stones
        for d in ds:
            y = ground(p, x)
            m.box("grindstone", x - 0.06, x + 0.26, y - 0.35, y + 0.16, d - 0.06, d + 0.26, shelter=0.2)
            m.box("beam_adze", x, x + 0.2, y + 0.16, top - 0.34, d, d + 0.2, grain="y", shelter=0.5)
            for s in (-1, 1):                            # braces
                if 0.0 < x + s * 0.7 < W:
                    m.bar("beam_adze", (x + 0.1, top - 1.05, d + 0.1), (x + 0.1 + s * 0.65, top - 0.38, d + 0.1), 0.08, 0.09, 0.8)
    for d in ds:
        m.box("beam_adze", 0.0, W, top - 0.34, top - 0.16, d + 0.02, d + 0.18, grain="x", shelter=0.7)
    fall = 0.03                                          # what the plan leaves for a slope
    line = lambda d: top - 0.004 - fall * d
    for k in range(11):
        x = 0.12 + (W - 0.24) * k / 10
        m.bar("beam_adze", (x, line(-0.3) - 0.1, -0.3), (x, line(DEEP) - 0.1, DEEP), 0.06, 0.12, 0.9)
    for k in range(8):
        d = -0.2 + 1.15 * k
        m.box("beam_adze", 0.0, W, line(d) - 0.045, line(d) - 0.012, d - 0.03, d + 0.03, grain="x")
    dice = Dice(b["input"]["number"] + 5)
    n = 5
    for j in range(n):                                   # sheets of different age, one of them missing its corner
        a, z = -0.12 + (W + 0.24) * j / n, -0.12 + (W + 0.24) * (j + 1) / n + 0.06
        for k, (q, e) in enumerate(((-0.35, 2.6), (2.45, 5.4), (5.25, DEEP + 0.2))):
            tin_plane(m, (a, z), (q, line(q)), (e, line(e)), True, 1, lift=0.006, rise=0.002 * (j % 2), mat="rusted_tin" if dice.roll() < 0.55 else "tin")
    # the back: boards, not one like the other
    x = 0.0
    k = 0
    while x < W - 0.05:
        w = min(0.16 + 0.12 * dice.roll(), W - x)
        y = ground(p, x + w)
        m.box("boards" if k % 5 else "teak_door", x + 0.006, x + w - 0.006, y - 0.1 + 0.12 * dice.roll(), top - 0.36 - 0.1 * dice.roll(), DEEP - 0.1 + 0.012 * (k % 2), DEEP - 0.07 + 0.012 * (k % 2), grain="y", shelter=0.4)
        x, k = x + w, k + 1
    for y in (1.0, 2.2):
        m.box("beam_adze", 0.0, W, y - 0.05, y + 0.05, DEEP - 0.17, DEEP - 0.1, grain="x")
    # a slipway is laid of beams across the fall, with two rails of iron
    for k in range(9):
        x = 0.5 + k
        y = ground(p, x)
        m.box("beam_adze", x - 0.09, x + 0.09, y - 0.1, y + 0.035, 1.4, 7.0, grain="d", shelter=0.4)
    for d in (3.5, 5.7):
        m.bar("cast_iron", (0.2, ground(p, 0.2) + 0.06, d), (W - 0.1, ground(p, W - 0.1) + 0.06, d), 0.05, 0.06, 0.3)


HIDE = None
OPEN = True                                                  # no front wall: from the street one sees its back
