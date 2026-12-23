#!/usr/bin/env python3
"""Every rule of passes 1 to 8 with a house that must be refused (K-06, K-07).   python3 tools/kv/house/test_house.py"""
import copy
import json
import multiprocessing
import pathlib
import re
import sys
import unittest

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import draw                                                      # noqa: E402
import frame                                                     # noqa: E402
import layers                                                    # noqa: E402
import marks                                                     # noqa: E402
import openings                                                  # noqa: E402
import plan                                                      # noqa: E402
import roof                                                      # noqa: E402
import services                                                  # noqa: E402
import stairs                                                    # noqa: E402
from common import Dice, Refused                                 # noqa: E402
from make import build                                           # noqa: E402

INPUT = {p.stem: json.loads(p.read_text("utf-8")) for p in sorted((HERE / "examples").glob("*.json"))}


def changed(name="rukmini", **more):
    return dict(copy.deepcopy(INPUT[name]), **more)


def plot_number(n):
    """Builds one plot of 300. Returns why it was refused, or nothing."""
    d = Dice(n)
    floors = 1 + int(d.roll() * 9)
    inp = dict(id="X", wide=round(d.between(3, 40), 1), deep=round(d.between(6, 18), 1), storeys=floors, storey=round(d.between(2.8, 3.3), 2), built=int(d.between(1880, 1995)), number=n,
               income=1 + int(d.roll() * 5), upkeep=3, rooms=[], shop=d.roll() < 0.5, balcony=0.9 if d.roll() < 0.6 else 0, slope=d.between(0, 0.02))
    try:
        build(inp)
    except Refused as e:
        return str(e)
    return ""


class Rules(unittest.TestCase):
    def refused(self, words, call):
        with self.assertRaises(Refused) as e:
            call()
        self.assertIn(words, str(e.exception))

    def broken(self, words, name, change, check):
        """Builds a good house, breaks one thing, and asks the rule again."""
        b = build(changed(name))
        check(b)                                                 # it was right before
        change(b)
        self.refused(words, lambda: check(b))

    # pass 1
    def test_plot(self):
        self.refused("3 to 40", lambda: build(changed(wide=2.8)))
        self.refused("1 to 9", lambda: build(changed(storeys=10)))
        self.refused("above the street", lambda: build(changed(floor_above_street=0.2)))
        self.refused("0.60 to 0.90", lambda: build(changed("shed", floor_above_street=0.5)))
        self.refused("flood line", lambda: build(changed(flood=3.7)))
        self.refused("no 'built'", lambda: build({k: v for k, v in INPUT["rukmini"].items() if k != "built"}))

    # pass 2
    def test_plan(self):
        rooms = lambda b: b["plan"]["rooms"]
        ask = lambda b: plan.check_plan(b["plan"])
        self.broken("It needs 6", "rukmini", lambda b: rooms(b)[0].update(d1=rooms(b)[0]["d0"] + 1.0), ask)
        self.broken("It needs 2.4", "rukmini", lambda b: rooms(b)[0].update(d1=rooms(b)[0]["d0"] + 2.0), ask)
        self.broken("has no door", "rukmini", lambda b: b["plan"].update(doors=[d for d in b["plan"]["doors"] if "0.0.wash" not in (d["a"], d["b"])]), ask)
        self.broken("has no reason", "rukmini", lambda b: rooms(b)[0].update(why=""), ask)
        self.broken("way out", "rukmini", lambda b: b["plan"].update(doors=[d for d in b["plan"]["doors"] if d["b"] not in ("roof", "balcony")]), ask)
        self.broken("lie in each other", "rukmini", lambda b: rooms(b)[0].update(d1=rooms(b)[0]["d1"] + 1.0), ask)
        self.refused("shed", lambda: build(changed(deep=6.0, front_deep=0)))

    # pass 3
    def test_frame(self):
        solids = lambda b, kind: [s for s in b["frame"]["solids"] if s["kind"] == kind]
        ask = lambda b: frame.check_frame(b["plot"], b["frame"])
        self.broken("It needs 230", "rukmini", lambda b: solids(b, "wall")[0].update(thick=0.115), ask)
        self.broken("mm deep", "rukmini", lambda b: solids(b, "joist")[0].update(y1=solids(b, "joist")[0]["y0"] + 0.08), ask)
        self.broken("mm deep", "frame", lambda b: solids(b, "beam")[0].update(y1=solids(b, "beam")[0]["y0"] + 0.2), ask)
        # the wall below the stair wall is gone: what stands on it hangs in the air
        self.broken("no path to the ground", "rukmini", lambda b: b["frame"].update(solids=[s for s in b["frame"]["solids"] if s["id"] != "stair0/0"]), ask)
        self.broken("no path to the ground", "frame", lambda b: b["frame"].update(solids=[s for s in b["frame"]["solids"] if not s["id"].startswith("post0.0/0") and s["id"] != "front/0"]), ask)
        self.broken("foundation", "rukmini", lambda b: solids(b, "wall")[0].update(y0=0.0), ask)
        self.broken("Allowed is 40", "rukmini", lambda b: b["frame"]["solids"].remove(solids(b, "joist")[3]), ask)

    # pass 4
    def test_stairs(self):
        ask = lambda b: stairs.check_stairs(b["plot"], b["frame"], b["stairs"])
        step = lambda b: b["stairs"][0]["steps"]
        self.broken("need 0.8", "rukmini", lambda b: b["stairs"][0].update(width=0.7), ask)
        self.broken("differs by", "rukmini", lambda b: step(b)[3].update(y=step(b)[3]["y"] + 0.006), ask)
        self.broken("160 to 190", "rukmini", lambda b: step(b)[3].update(y=step(b)[3]["y"] + 0.05), ask)
        self.broken("230 to 300", "rukmini", lambda b: step(b)[3].update(d1=step(b)[3]["d0"] + 0.2), ask)
        self.broken("A head needs 2.0", "rukmini", lambda b: b["frame"]["floors"][-1].update(d1=b["frame"]["floors"][-1]["d1"] + 2.0), ask)
        b = build(changed())                                     # an old stair may be crooked on purpose
        b["stairs"][0]["old"] = True
        step(b)[3]["y"] += 0.012
        ask(b)

    # pass 5
    def test_openings(self):
        ask = lambda b: openings.check_openings(b["plot"], b["plan"], b["frame"], b["openings"])
        pick = lambda b, kind: next(o for o in b["openings"] if o["kind"] == kind)
        self.broken("150 on both sides", "rukmini", lambda b: pick(b, "door")["lintel"].update(bear=0.1), ask)
        self.broken("A door is", "rukmini", lambda b: pick(b, "door").update(y1=pick(b, "door")["y0"] + 1.8), ask)
        self.broken("belongs at 0.9", "rukmini", lambda b: pick(b, "window").update(sill=0.6), ask)

        def into_the_post(b):
            o = next(o for o in b["openings"] if o["kind"] == "window" and o["wall"].startswith("front"))
            w = o["u1"] - o["u0"]
            o["u0"], o["u1"] = 0.2, 0.2 + w
        self.broken("cuts the post", "frame", into_the_post, ask)

        def side_by_side(b):
            a, c = [o for o in b["openings"] if o["wall"] == "front/1"][:2]
            w = a["u1"] - a["u0"]
            a["u1"] = c["u0"] - 0.1
            a["u0"] = a["u1"] - w
        self.broken("", "rukmini", side_by_side, ask)

    # pass 6
    def test_roof(self):
        ask = lambda b: roof.check_roof(b["plot"], b["roof"])
        plane = lambda b: b["roof"]["planes"][0]
        self.broken("rain stands", "frame", lambda b: plane(b).update(y0=plane(b)["y1"]), ask)
        self.broken("leaves the roof nowhere", "frame", lambda b: b["roof"].update(spouts=[]), ask)
        self.broken("run down it", "frame", lambda b: b["roof"]["spouts"][0].update(out=0.05), ask)
        self.broken("run into it", "rukmini", lambda b: plane(b).update(d1=-0.05), ask)
        self.broken("need 15", "rukmini", lambda b: b["roof"].update(lap=0.1), ask)
        self.broken("one and a half", "rukmini", lambda b: b["roof"].update(side_lap=1.0), ask)
        self.broken("no roof", "rukmini", lambda b: b["roof"].update(planes=[]), ask)


    # pass 7
    def test_services(self):
        ask = lambda b: services.check_services(b["plot"], b["frame"], b["openings"], b["services"])
        s = lambda b: b["services"]
        house = lambda b: next(w for w in s(b)["wires"] if w["kind"] == "house")
        self.broken("has no meter", "rukmini", lambda b: s(b)["lamps"][0].update(meter="house/nobody"), ask)
        self.broken("has no wire to its meter", "rukmini", lambda b: house(b).update(ends=[]), ask)
        self.broken("ends in the air", "rukmini", lambda b: house(b)["parts"].pop(1), ask)
        self.broken("gets no current", "rukmini", lambda b: s(b).update(wires=[w for w in s(b)["wires"] if w["kind"] != "feed"]), ask)

        def through_the_room(b):
            a, c, _ = house(b)["parts"][0]
            far = (a[0], a[1], a[2] + 1.4)
            house(b)["parts"] += [(a, far, "wall"), (far, a, "ceiling")]
        self.broken("hangs free", "rukmini", through_the_room, ask)

        def across_the_door(b):
            o = next(o for o in b["openings"] if o["kind"] == "shutter")
            y, d = o["y1"] - 0.5, b["plot"]["t"] + services.SKIN
            house(b)["parts"] += [((o["u0"] - 0.3, y, d), (o["u1"] + 0.3, y, d), "wall"), ((o["u1"] + 0.3, y, d), (o["u0"] - 0.3, y, d), "through")]
        self.broken("hang", "rukmini", across_the_door, ask)
        self.broken("Water doesn't climb", "rukmini", lambda b: s(b)["tanks"][0].update(at=(3.0, 0.9, 7.0)), ask)
        self.broken("hangs on no tank", "frame", lambda b: s(b).update(tanks=[]), ask)
        self.broken("has no drain", "rukmini", lambda b: s(b).update(pipes=[q for q in s(b)["pipes"] if q["what"] != "drain"]), ask)

        def drain(b):
            return next(q for q in s(b)["pipes"] if q["what"] == "drain")
        self.broken("doesn't fall", "rukmini", lambda b: drain(b)["points"].insert(1, (0, 0.4, 9.0)), ask)
        self.broken("above the ground", "rukmini", lambda b: drain(b)["points"].pop(), ask)

    # pass 8
    def test_layers(self):
        ask = lambda b: layers.check_layers(b["input"], b["layers"])
        front = lambda b: b["layers"]["coats"][b["layers"]["of"]["front"]]
        self.broken("two colours in one year", "rukmini", lambda b: front(b)["coats"][1].update(year=1931), ask)
        self.broken("lies on the one of", "rukmini", lambda b: front(b)["coats"][1].update(year=1990), ask)
        self.broken("12 to 15", "rukmini", lambda b: front(b).update(plaster=9), ask)
        self.broken("1 to 5", "rukmini", lambda b: front(b)["coats"].clear(), ask)
        self.broken("on a house of 1931", "rukmini", lambda b: front(b)["coats"][0].update(year=1920), ask)
        self.broken("wasn't sold", "rukmini", lambda b: front(b)["coats"][0].update(colour="turquoise"), ask)
        self.refused("two colours in one year", lambda: build(changed(paint=[[1931, "white"], [1931, "green"]])))

    def test_a_broken_corner_shows_the_layers_in_order(self):
        """From the sound wall to the middle of the broken place: newest paint first, brick last, none left out."""
        for name in INPUT:
            b = build(changed(name))
            q = b["layers"]["broken"][0]
            l = dict(b["layers"], broken=[q])                    # this place alone: two may lie over each other
            list_ = l["coats"][l["of"]["front"]]
            order = [c["colour"] for c in reversed(list_["coats"])] + ["plaster", "brick"]
            into = 1 if q["u"] < b["plot"]["w"] / 2 else -1
            self.assertEqual(order[-1], "brick")
            depths = [layers.depth(l, 5, "front", q["u"] + into * q["r"] * k / 50, q["y"], -9) for k in range(50, -1, -1)]
            self.assertEqual(depths, sorted(depths), name)
            self.assertAlmostEqual(depths[-1], 1.0)
            shown = {layers.seen(list_, layers.depth(l, 5, "front", q["u"] + into * q["r"] * k / 400, q["y"], -9)) for k in range(401)}
            self.assertEqual(shown, set(order), name)


class Houses(unittest.TestCase):
    def test_rukmini_has_what_the_chapter_says(self):
        s = build(changed())["services"]
        house = [w for w in s["wires"] if w["kind"] == "house"]
        self.assertEqual(len(house), 6)                          # six wires, one of them stolen from N3
        self.assertEqual([w["meter"] for w in house].count("house/N3"), 1)
        self.assertEqual([t["kind"] for t in s["tanks"]], ["drum", "drum"])
        self.assertEqual(len(s["taps"]), 1)
        self.assertEqual([l["what"] for l in s["lamps"] if l["room"] == "0.0.front"], ["tube"])
        self.assertEqual(sum(l["meter"] == "house/N3" for l in s["lamps"]), 1)

    def test_same_number_same_file(self):
        for name in INPUT:
            self.assertEqual(draw.glb(build(changed(name)))[0], draw.glb(build(changed(name)))[0], name)
        self.assertNotEqual(draw.glb(build(changed("row")))[0], draw.glb(build(changed("row", number=32)))[0])

    def test_rukmini_is_near_the_chapter(self):
        b = build(changed())
        r = {x["use"]: x for x in b["plan"]["rooms"]}
        wide = lambda u: r[u]["x1"] - r[u]["x0"]
        self.assertAlmostEqual(r["shop"]["d1"] - r["shop"]["d0"], 3.6, 2)
        self.assertAlmostEqual(wide("the daughter's room"), 2.4, 2)
        self.assertAlmostEqual(b["stairs"][0]["rise"], 0.176, 3)
        self.assertEqual(len(b["stairs"][0]["steps"]) + 2, 17)       # the landing and the floor above count as steps
        shop = next(o for o in b["openings"] if o["kind"] == "shutter")
        self.assertAlmostEqual(shop["u1"] - shop["u0"], 3.1, 2)
        self.assertEqual(b["plan"]["left_over"], [])

    def test_many_plots(self):
        """300 plots of all sizes: either a house that passes every rule, or a sentence about the plot itself."""
        with multiprocessing.Pool(2) as pool:
            said = pool.map(plot_number, range(300), chunksize=10)
        for n, text in enumerate(said):
            if text:
                self.assertIn("no stairs fit", text, n)
        self.assertGreater(said.count(""), 260)

    def test_shape(self):
        """No broken pieces: every normal points the way the triangle is wound, and every surface is one of chapter 48."""
        text = re.sub(r"[^a-z0-9 ]", "", (HERE.parents[2] / "docs/kaalvansh/bible/48-materials.md").read_text("utf-8").lower())
        words = dict(brick="handmade red", boards="worn floor board", slab="old port slab", grindstone="grindstone step", tin="wavy tin sheet", beam_adze="beam with adze marks", teak_door="teak door",
                     patched_concrete="patched concrete", painted_steel="painted steel", cast_iron="cast iron",
                     coats="blue over green", bakelite="bakelite", enamel="enamel cup", brass="brass worn by hands", drum_blue="drum blue", window_old="window old", lamp_glass="lamp glass")
        for name in INPUT:
            m = draw.draw(build(changed(name)))
            for mat, (vs, ix) in m.parts.items():
                self.assertIn(words[mat], text)
                wrong = 0
                for k in range(0, len(ix), 3):
                    a, b, c = (vs[i][0] for i in ix[k:k + 3])
                    n = draw.cross(draw.add(b, draw.mul(a, -1)), draw.add(c, draw.mul(a, -1)))
                    wrong += draw.dot(n, vs[ix[k]][1]) < -1e-9
                self.assertEqual(wrong, 0, "%s in %s: triangles that face the wrong way" % (mat, name))

    def test_marks(self):
        for name in INPUT:
            kinds = [m["mark"]["kind"] for m in marks.marks(build(changed(name)))]
            self.assertGreaterEqual(kinds.count("way"), 2, name)
            self.assertIn("door", kinds)


if __name__ == "__main__":
    unittest.main()
