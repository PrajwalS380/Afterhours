#!/usr/bin/env python3
"""Every rule of passes 1 to 12 with a house that must be refused (K-06, K-07, K-09).   python3 tools/kv/house/test_house.py"""
import copy
import json
import multiprocessing
import pathlib
import re
import sys
import unittest

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import changes                                                   # noqa: E402
import compare                                                   # noqa: E402
import draw                                                      # noqa: E402
import frame                                                     # noqa: E402
import layers                                                    # noqa: E402
import marks                                                     # noqa: E402
import openings                                                  # noqa: E402
import outline                                                   # noqa: E402
import person                                                    # noqa: E402
import plan                                                      # noqa: E402
import roof                                                      # noqa: E402
import services                                                  # noqa: E402
import stairs                                                    # noqa: E402
import things                                                    # noqa: E402
import versions                                                  # noqa: E402
import wear                                                      # noqa: E402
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

    # pass 9
    def test_person(self):
        check = lambda b: person.check_person(b["input"], b, b["person"])
        self.broken("belongs to nobody", "rukmini", lambda b: b["person"]["things"][5].update(of="a stranger"), check)
        self.broken("People here have 40 to 180", "rukmini", lambda b: b["person"]["things"].__delitem__(slice(30, None)), check)
        self.broken("nobody can reach", "rukmini", lambda b: next(t for t in b["person"]["things"] if t["what"] == "shears").update(at=(3.0, 1.9, -2.0)), check)
        def block(b):
            r = b["person"]["rooms"]["0.1.front"]
            r.taken.append((r.r["x0"], r.r["x1"], 1.6, 2.0))
        self.broken("furniture stands in the way", "rukmini", block, check)
        def into(b):
            a, c = [t for t in b["person"]["things"] if t["room"] == "0.1.front" and t["what"] in ("bed", "trunk")]
            c["rect"] = a["rect"]
        self.broken("stands in the", "rukmini", into, check)
        self.refused("nobody knows the work", lambda: build(changed(people=[dict(id="x", work="flies")])))

    # pass 10
    def test_changes(self):
        check = lambda b: changes.check_changes(b["input"], b, b["changes"])
        self.broken("0 changes", "rukmini", lambda b: b["changes"].clear(), check)
        self.broken("tin patch of 1900 on a house of 1931", "rukmini", lambda b: b["changes"][0].update(year=1900), check)
        self.broken("no window left", "rukmini", lambda b: b["openings"].__setitem__(slice(None), [o for o in b["openings"] if o["wall"] != "back/1" or o["u0"] == b["changes"][3]["u"][0]]), check)
        self.refused("no place for this change", lambda: build(changed("frame", changes=[dict(what="tin patch")])))

    # pass 11: no dirt without a reason
    def test_wear(self):
        check = lambda b: wear.check_wear(b["input"], b, b["wear"])
        def one(what, face, u, y):
            return lambda b: b["wear"].append(dict(what=what, face=face, u=u, y=y, strong=0.5, why="none"))
        self.broken("no wet ground", "rukmini", one("damp", "0.1.front/x0", (1, 2), (2.99, 3.6)), check)
        self.broken("climbs from the ground to 90 cm", "rukmini", one("damp", "0.0.front/x0", (1, 2), (0.0, 1.4)), check)
        self.broken("where rain never comes", "rukmini", one("algae", "0.0.front/x0", (1, 2), (0.0, 0.5)), check)
        self.broken("sunny side", "rukmini", one("algae", "front", (1, 2), (0.0, 0.5)), check)
        self.broken("no iron above", "rukmini", one("rust", "back", (0.1, 0.2), (0.5, 1.0)), check)
        self.broken("touch a wall between 0.9 and 1.2", "rukmini", one("hands", "0.0.front/d1", (1.55, 1.7), (1.8, 2.1)), check)
        self.broken("where there is no door", "rukmini", one("hands", "0.0.front/d1", (4.0, 4.2), (0.9, 1.2)), check)
        self.broken("no flame below", "rukmini", one("soot", "0.1.front/x0", (1, 2), (4.0, 5.0)), check)
        self.broken("a step worn 40 mm", "rukmini", lambda b: b["stairs"][0]["steps"][2].update(worn=0.04), check)
        for name in INPUT:
            for w in build(changed(name))["wear"]:
                self.assertTrue(w["why"], name)

    # pass 12
    def test_marks_rules(self):
        check = lambda b: marks.check_marks(b, b["marks"])
        out = lambda kind, keep=0: (lambda b: b["marks"].__setitem__(slice(None), [m for m in b["marks"] if m["mark"]["kind"] != kind] + [m for m in b["marks"] if m["mark"]["kind"] == kind][:keep]))
        self.broken("5 places to hide something. It takes 6", "rukmini", out("spot", 5), check)
        self.broken("a house without a person", "rukmini", out("life"), check)
        self.broken("1 ways out", "rukmini", out("way", 1), check)
        self.broken("doesn't live here", "rukmini", lambda b: next(m for m in b["marks"] if m["mark"]["kind"] == "life")["mark"].update(who="nobody"), check)
        def high(b):
            b["spots"] = marks.spots(b)
            q = next(q for q in b["spots"] if q["room"] == "0.0.front")
            q["at"] = (q["at"][0], 1.95, q["at"][2])
        self.broken("out of reach for 1.45 m", "rukmini", high, check)
        front = build(changed(enter=False))                      # only a front: fewer places are enough, all in the street
        self.assertGreaterEqual(sum(m["mark"]["kind"] == "spot" for m in front["marks"]), marks.FRONT)

    # neighbours
    def test_neighbours(self):
        a = compare.looks(build(changed()))
        self.assertEqual(compare.differ(a, a), [])
        self.refused("only 0 of 6 differ from a house 30 m away", lambda: compare.check_neighbours(a, [(a, 30.0, False)]))
        compare.check_neighbours(a, [(a, 230.0, False)])         # far enough
        b = dict(compare.looks(build(changed("narrow"))), outline=a["outline"])
        self.assertGreaterEqual(len(compare.differ(a, b)), 4)
        self.refused("the same outline as a house in sight", lambda: compare.check_neighbours(a, [(b, 30.0, True)]))
        tried = []
        def never(inp):
            tried.append(inp["number"])
            return build(changed())
        self.refused("a person has to look at this plot", lambda: compare.choose(changed(), [(a, 30.0, True)], never))
        self.assertEqual(tried, list(range(4, 25)))              # its own number and 20 more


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

    def test_rukmini_all_twelve_lines(self):
        """Lines 9 to 12 of chapter 46, word for word."""
        b = build(changed())
        list_ = b["person"]["things"]
        n = lambda what, **more: sum(t["what"] == what and all(t.get(k) == v for k, v in more.items()) for t in list_)
        self.assertEqual(len(list_), 118)
        self.assertEqual(n("roll"), 41)
        self.assertEqual(n("bed"), 2)
        for what in ("machine", "chalk", "mirror", "order_book"):
            self.assertGreaterEqual(n(what), 1, what)
        self.assertGreaterEqual(n("book", of="rukmini_daughter"), 10)
        self.assertEqual([t["name"] for t in list_ if t["why"] == "secret"], ["tin with 12 letters"])
        self.assertEqual([q["what"] for q in b["changes"]], ["tin patch", "lantern hook", "aerial", "closed window"])
        self.assertEqual({t["what"] for t in b["traces"]}, {"thread in the door frame", "needle marks"})
        steps = b["stairs"][0]["steps"]
        self.assertEqual([round(t["worn"] * 1000) for t in steps[2:6]], [11] * 4)
        self.assertLess(max(t["worn"] for t in steps[6:]), 0.006)
        self.assertTrue(any(w["what"] == "damp" and w["y"] == (0.0, 0.9) and "drain" in w["why"] for w in b["wear"]))
        self.assertTrue(any(w["what"] == "algae" and w["face"] == "back" for w in b["wear"]))
        where = [q["where"] for q in marks.spots(b)]
        for q in ("under step 4", "inside the machine", "behind the mirror", "the hem of a coat", "tin with 12 letters", "behind the closed window"):
            self.assertIn(q, where)
        self.assertEqual({m["mark"]["to"].split("/")[1] for m in b["marks"] if m["mark"]["kind"] == "way"} & {"street", "back", "roof"}, {"street", "back", "roof"})

    def test_two_people_with_one_plan(self):
        """The same rooms, the same walls: what lies there says who lives there."""
        a = build(changed())
        b = build(changed(things=None, people=[dict(id="baba_kale", work="watch mender", goods=9), dict(id="brother", work="nets")],
                          rooms=[dict({k: v for k, v in r.items() if k != "of"}) for r in INPUT["rukmini"]["rooms"]]))
        self.assertEqual([(r["x0"], r["d1"], r["place"]) for r in a["plan"]["rooms"]], [(r["x0"], r["d1"], r["place"]) for r in b["plan"]["rooms"]])
        shop = lambda h: {t["what"] for t in h["person"]["things"] if t["room"] == "0.0.front"}
        both = shop(a) & shop(b)
        self.assertLess(len(both), 0.5 * min(len(shop(a)), len(shop(b))), both)       # a stool and a counter are in both
        self.assertGreaterEqual(sum(t["what"] in ("wall_clock", "alarm_clock", "pocket_watch", "long_clock") for t in b["person"]["things"]), 15)

    def test_every_work_has_a_house(self):
        for work in person.WORK:
            b = build(changed(things=None, people=[dict(id="one", work=work, goods=6)], rooms=[{k: v for k, v in r.items() if k != "of"} for r in INPUT["rukmini"]["rooms"]]))
            self.assertGreaterEqual(len(b["person"]["things"]), 40, work)

    def test_every_thing_is_whole(self):
        """Its triangles face the way its light falls, it stands on y = 0 or hangs, and it has no more than 1,000 of them."""
        for what in things.MAKERS:
            s = things.shape(what, {}, Dice(3))
            wrong = 0
            for k in range(0, len(s.ix), 3):
                a, b, c = (s.vs[i] for i in s.ix[k:k + 3])
                n = draw.cross(draw.add(b[0], draw.mul(a[0], -1)), draw.add(c[0], draw.mul(a[0], -1)))
                wrong += draw.dot(n, draw.add(draw.add(a[1], b[1]), c[1])) < -1e-9
            self.assertLessEqual(wrong, len(s.ix) // 3 * 0.15, what)       # only rims, where two sides share one light
            self.assertLessEqual(len(s.ix) // 3, 1000, what)
            if what not in things.ON_WALL and what != "wall_shelf":
                self.assertAlmostEqual(s.size()[0][1], 0.0, 2, what)

    def test_a_street_of_different_houses(self):
        """Six plots of the same size with six people. Heights differ, as in the first lane; the tool finds the rest."""
        works = ("tailor", "watch mender", "doctor", "sells", "nets", "lock maker")
        plots = [dict(id="S%d" % k, wide=7.0, deep=9.5, slope=0.02, storeys=2 + k % 3, storey=2.8 if k < 3 else 3.3, built=1890 + 13 * k, number=50 + k, income=1 + k % 4, upkeep=1 + k % 4, rooms=[], shop=k % 2 == 0,
                      balcony=0.9 if k % 3 else 0, at=[8.0 * k, 0.0], people=[dict(id="p%d" % k, work=w)]) for k, w in enumerate(works)]
        done = [compare.looks(b) for b in compare.street(plots, build)]
        for i, a in enumerate(done):
            for c in done[:i]:
                self.assertGreaterEqual(len(compare.differ(a, c)), 4)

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
                     coats="blue over green", bakelite="bakelite", enamel="enamel cup", brass="brass worn by hands", drum_blue="drum blue", window_old="window old", lamp_glass="lamp glass", rusted_tin="rusted tin")
        for name in INPUT:
            m = draw.draw(build(changed(name)))
            for mat, (vs, ix) in m.parts.items():      # things and traces have their own test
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

    def test_corners_are_closed(self):
        """The ends of the front and back wall belong to the side walls: without them one sees through a 23 cm slit (K-11)."""
        for detail in range(4):
            b = build(changed("shed"))
            w, high = b["plot"]["w"], b["plot"]["storey"]
            for x in (0.0, w):
                holes = [(0.1, high / 2), (0.1, high - 0.2), (0.1, 0.3), (b["plot"]["d"] - 0.1, high / 2), (b["plot"]["d"] - 0.1, 0.3)]
                for vs, ix in draw.draw(b, detail).parts.values():
                    for k in range(0, len(ix), 3):
                        q = [vs[i][0] for i in ix[k:k + 3]]
                        if all(abs(v[0] - x) < 0.001 for v in q) and vs[ix[k]][1][0] * (x - w / 2) > 0:
                            e = lambda a, c, at: (c[2] - a[2]) * (at[1] - a[1]) - (c[1] - a[1]) * (-at[0] - a[2])
                            sides = lambda at: [e(q[m], q[(m + 1) % 3], at) for m in range(3)]
                            holes = [at for at in holes if not (min(sides(at)) >= -1e-9 or max(sides(at)) <= 1e-9)]
                self.assertEqual(holes, [], "version %d, the wall at x = %s: nothing is drawn at these places" % (detail, x))

    def test_versions(self):
        """K-11: the same outline with far fewer triangles. outline.py looks from all 48 sides; here four are enough."""
        for name in ("rukmini", "frame", "shed"):
            b = build(changed(name))
            for detail, off in outline.differences(b, [(1, 0.0), (6, 0.5), (11, -0.25), (14, 0.0)]).items():
                self.assertLessEqual(off, 1.0, "version %d of %s: its outline is off by so many percent" % (detail, name))
            count = lambda parts: sum(len(p[1]) // 3 for p in parts)
            full = count(draw.draw(b).parts.values())
            plain, middle, far = (count(versions.version(b, d)) for d in (1, 2, 3))
            self.assertLess(plain, full * 0.7, name)
            self.assertLess(middle, plain * 0.8, name)
            self.assertLess(far, middle * 0.75, name)
            for d in (1, 2, 3):
                for vs, ix in versions.version(b, d):
                    for k in range(0, len(ix), 3):
                        p, q, r = (vs[i] for i in ix[k:k + 3])
                        n = draw.cross(draw.add(q[0], draw.mul(p[0], -1)), draw.add(r[0], draw.mul(p[0], -1)))
                        self.assertGreaterEqual(draw.dot(n, p[1]), -1e-9, "%s, version %d: a triangle that faces the wrong way" % (name, d))


if __name__ == "__main__":
    unittest.main()
