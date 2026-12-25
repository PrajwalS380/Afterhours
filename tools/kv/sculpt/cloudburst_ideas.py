"""The first gate of chapter 67: three ideas for Cloudburst as black shapes beside the plain Kestrel.
  python3 cloudburst_ideas.py --plain DIR/kestrel_near --out sheet.webp"""
import argparse
from math import cos, pi, sin

import numpy as np
from PIL import Image

import cloudburst as cb
from field import Clay, claw, cloud, side_view, water

OUT, SIDE = (1, 0, 0), (1, 0, 0)


def magazine_and_grip(cell):
    m = Clay(cb.LO, cb.HI, cell)
    e = cb.enamel(cell, m)
    guard, drop, mag = cb.glass(cell)
    m.stroke([(0, 0.004, -0.026, .0028, .0052), (0, -0.018, -0.020, .0026, .0052), (0, -0.0275, 0.004, .0026, .0052), (0, -0.0275, 0.028, .0026, .0052), (0, -0.020, 0.046, .0028, .0052), (0, -0.010, 0.054, .0030, .005)], 0.002, up=SIDE)
    m.stroke([(0, 0.036, 0.12, .010, .010), (0, 0.036, 0.496, .010, .010)], 0.002)
    return m, e, guard, drop, mag


def thunderhead(cell):
    """A tower of cloud on the shoulder, its rain hangs under the barrel as glass, and one bolt leaves it."""
    m, e, guard, _, mag = magazine_and_grip(cell)
    rng = np.random.default_rng(4)
    sky = Clay(cb.LO, cb.HI, cell)
    heads = [(.010, .020, -.115, .024), (.010, .012, -.150, .032), (.010, .002, -.190, .040), (.010, -.016, -.228, .046), (.010, -.050, -.215, .036), (.010, .022, -.262, .034), (.010, -.022, -.282, .038), (.010, -.070, -.262, .034), (.010, -.098, -.236, .022), (.010, -.046, -.170, .024)]
    cloud(sky, heads, rng, melt=.003, flat=.62, steps=((12, .46), (4, .40)))
    sky.stroke([(0, .040, -.300, .010, .012), (0, .046, -.240, .020, .016), (0, .046, -.150, .013, .014), (0, .042, -.090, .008, .012)], .006, up=SIDE)      # the anvil's flat top: the eye looks along it
    cloud(sky, [(.009, .030, s, .020 + .006 * sin(i * 1.9)) for i, s in enumerate(np.linspace(.128, .400, 9)) if not .19 < s < .27], rng, melt=.003, flat=.7, steps=((8, .44),))
    g = Clay(cb.LO, cb.HI, cell)
    for i, s in enumerate(np.linspace(.272, .425, 12)):                     # rain that hangs: each drop another length
        l = .040 + .036 * abs(sin(i * 2.3 + .4))
        x = .008 * (i % 2)
        g.stroke([(x, .012, s, .0012, .0012), (x, .012 - l * .7, s - .006, .0018, .0018), (x, .012 - l, s - .010, .0052, .0050), (x, .006 - l, s - .0105, .0020, .0020)], .001)
    for path, r in (([(.022, .060), (-.004, .110), (.006, .118), (-.030, .190)], 0), ([(.036, .400), (.008, .436), (.022, .444), (-.010, .478), (.004, .484), (-.020, .528)], .0055), ([(.008, .436), (-.030, .452), (-.024, .462), (-.056, .486)], .0036), ([(.036, .420), (.050, .452), (.044, .458), (.056, .500)], .0036)):
        if r:
            p = [(.004, y, s, max(r * (1 - i / len(path)), .0008), max(r * .8 * (1 - i / len(path)), .0008)) for i, (y, s) in enumerate(path)]
            for a, b in zip(p[:-1], p[1:]):
                m.stroke([a, b], .0005, up=SIDE)
    return [(m, 0), (e, 1), (sky, 1), (guard, 2), (g, 2), (mag, 2)]


def waterspout(cell):
    """The whole gun turns: rings of water, narrow at the magazine, wider and wider to the mouth and to the shoulder."""
    m, e, guard, drop, mag = magazine_and_grip(cell)
    for s0, s1, r0, r1, n, lean in ((.128, .470, .024, .044, 9, .020), (-.100, -.305, .020, .058, 7, -.026)):
        for i in range(n):
            t = i / (n - 1.0)
            r, s = r0 + (r1 - r0) * t ** 1.3, s0 + (s1 - s0) * t
            if .18 < s < .27:
                r = .0245
            drop_ = max(0.0, r - .024)                                   # above it stays under the line of sight, so it grows downwards
            ring = []
            for a in np.linspace(0, 2 * pi, 28):
                ring.append((min(r, .030) * sin(a), .030 - drop_ + min(r, .036 + drop_) * cos(a) * (1 if cos(a) < 0 else min(1, (.040 + drop_) / r)), s + lean * cos(a) * r / .030, .0036 + .0030 * t, .0020 + .0016 * t))
            m.stroke(ring, .001, up=lambda p: np.array([p[0] + 1e-5, p[1] - .02, 0]))
            if i > n - 4:                                                # what flies off
                a = np.array([.004, .030 - drop_ - r, s - lean * r / .030])
                m.stroke(claw(a, np.array([0, -.5, .86 * np.sign(lean)]), np.array([0, -.86, -.5 * np.sign(lean)]), np.array(OUT, float), .050, 230, .0048), .003, up=OUT)
    return [(m, 0), (e, 1), (guard, 2), (drop, 2), (mag, 2)]


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--cell", type=float, default=0.8)
    a.add_argument("--plain", required=True)
    a.add_argument("--out", required=True)
    a = a.parse_args()
    cell, full = a.cell / 1000, (-cb.HI[0],) + cb.LO[1:]
    wave = lambda c: [(p[2], p[1]) for p in cb.make(c)]
    rows, old = [], None
    for name, f in (("breaking wave", wave), ("thunderhead", thunderhead), ("waterspout", waterspout)):
        clays = f(cell)
        if f is not wave:
            cb.clear([c for c, _ in clays], cell)
            clays = [(c.mirror(.002), k) for c, k in clays]
        img, black = side_view([c.whole().spread(full, cb.HI) for c, _ in clays], [cb.COLOURS[k] for _, k in clays])
        if old is None:
            old = cb.outline(a.plain, cell, black.shape)
            plain = np.stack([np.where(old, 235, 26)] * 3, -1).astype(np.uint8)
            rows.append(np.hstack([plain, plain * 0 + 26]))
        shape = np.stack([np.where(black, 235, 26)] * 3, -1).astype(np.uint8)
        if f is wave:                                                    # the one I would build
            shape[:6], shape[-6:] = (230, 170, 60), (230, 170, 60)
        rows.append(np.hstack([shape, img]))
        print("%s: %.0f%% new or cut away" % (name, 100 * (black ^ old).sum() / black.sum()))
    img = Image.fromarray(np.vstack(rows))
    img.resize((1600, int(1600 * img.height / img.width)), Image.LANCZOS).save(a.out, quality=84)


if __name__ == "__main__":
    main()
