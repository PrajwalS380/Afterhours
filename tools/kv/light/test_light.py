#!/usr/bin/env python3
"""Tests of the light calculator (K-02).   python3 tools/kv/light/test_light.py"""
import pathlib
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import calc                                                       # noqa: E402
import exact                                                      # noqa: E402
from places import lane, room                                     # noqa: E402


def face(L, block, axis, side):
    return [i for i, f in enumerate(L["faces"]) if L["names"][f["block"]] == block and f["axis"] == axis and f["side"] == side]


class Light(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        place = room()
        cls.L = calc.light(place)
        cls.L["names"] = [b[0] for b in place["blocks"]]

    def test_one_lamp_over_an_empty_floor(self):
        """The rule every book has: candela × cosine / distance²."""
        place = dict(id="x", blocks=[["floor", -4, 4, -0.2, 0, -4, 4, 0, 0.0]], lamps=[dict(at=[0, 2, 0], lumen=1000, group="a", size=0.0)])
        L = calc.light(place)
        i = next(i for i, f in enumerate(L["faces"]) if f["axis"] == 1 and f["side"] == 1)
        e, f = L["whole"][i][..., 0], L["faces"][i]
        for x in (0.1, 1.1, 2.1):
            iu, iv = int((x - f["u0"]) / 0.2), int((0.1 - f["v0"]) / 0.2)
            d2 = x * x + 0.01 + 4
            r = calc.reach_of(place["lamps"][0])
            want = 1000 / (4 * np.pi) * 2 / d2 ** 1.5 * (1 - (d2 ** 0.5 / r) ** 4) ** 2
            self.assertAlmostEqual(e[iv, iu] / want, 1, 1)

    def test_less_than_8_percent_wrong(self):
        e, stored, plain, near = exact.compare(160, 1500)
        each = lambda a, k: np.mean(np.abs(a[k] - e[k]) / np.maximum(e[k], 0.05 * e.mean()))
        self.assertLess(each(stored, slice(None)), 0.08)
        self.assertLess(each(stored, near), each(plain, near), "the fine line makes inner edges better, not worse")

    def test_it_is_darker_below_the_table(self):
        g = self.L["groups"].index("bulb")
        floor = [(self.L["faces"][i], self.L["first"][i][..., g]) for i in face(self.L, "floor", 1, 1)]

        def at(x, z):
            f, e = next((f, e) for f, e in floor if f["u0"] <= x <= f["u1"] and f["v0"] <= z <= f["v1"])
            return e[min(int((z - f["v0"]) / (f["v1"] - f["v0"]) * e.shape[0]), e.shape[0] - 1), min(int((x - f["u0"]) / (f["u1"] - f["u0"]) * e.shape[1]), e.shape[1] - 1)]
        self.assertLess(at(0.9, -2.5), 0.02)
        self.assertGreater(at(1.3, -1.2), 5)

    def test_nothing_is_stored_where_things_stand(self):
        for f in self.L["faces"]:
            if self.L["names"][f["block"]] == "floor" and f["axis"] == 1 and f["side"] == 1:
                x, z = (f["u0"] + f["u1"]) / 2, (f["v0"] + f["v1"]) / 2
                self.assertFalse(3.4 < x < 4.0 and -3.1 < z < -2.5, "the floor below the crate")

    def test_faces_do_not_lie_on_each_other(self):
        area = 0
        for i in face(self.L, "floor", 1, 1):
            f = self.L["faces"][i]
            area += (f["u1"] - f["u0"]) * (f["v1"] - f["v0"])
        inside = 4.2 * 3.4 - 4 * 0.06 ** 2 - 0.6 ** 2 - 0.25 ** 2 + 0.9 * 0.23       # room, legs, crate, pillar, the door's sill
        self.assertAlmostEqual(area, inside, 2)

    def test_edges(self):
        lines = calc.edges(self.L)
        self.assertGreater(len(lines), 60)
        crate = [v for (i, s), v in lines.items() if i in face(self.L, "crate", 0, 0)]
        self.assertTrue(crate and all(v.shape[0] == calc.FINE_N for v in crate))
        for v in lines.values():
            self.assertTrue((abs(v[-1] - 1) < 0.35).all(), "after 25 cm the line is nearly gone")

    def test_same_place_same_files(self):
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            for d in (a, b):
                calc.write(room(), calc.light(room(), 16, 2), d, 16)
            for p in pathlib.Path(a).iterdir():
                self.assertEqual(p.read_bytes(), (pathlib.Path(b) / p.name).read_bytes(), p.name)

    def test_the_lane_is_made_of_14_houses(self):
        self.assertEqual(sum(b[0][0] in "NS" and b[0][1:].isdigit() for b in lane()["blocks"]), 14)


if __name__ == "__main__":
    unittest.main()
