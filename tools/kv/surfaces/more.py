"""K-08: the other 28 of the first 37. Each gives: colour (light 0–1), height in mm, metres across. Things are drawn on a smaller
square than walls, because the eye comes nearer to them."""
import numpy as np

from brush import N, bend, cells, cloud, cracks, flat, mix, per, rgb, soft, step, stones

Y, X = np.mgrid[:N, :N].astype(float)


def spots(seed, count, small, large, fn, power=3.0):
    """Puts `count` things on the square. fn(dx, dy, size, r) gives a picture around the thing; the strongest wins."""
    r = np.random.default_rng(seed)
    out = np.zeros((N, N))
    for _ in range(count):
        x, y, s = r.random() * N, r.random() * N, small + (large - small) * r.random() ** power
        dx, dy = (X - x + N / 2) % N - N / 2, (Y - y + N / 2) % N - N / 2
        out = np.maximum(out, fn(dx, dy, s, r))
    return out


def patches(seed, count, low, high, ragged):
    """Square patches with ragged borders. Gives: how far inside in pixels (below 0: outside), which one (0: none)."""
    r = np.random.default_rng(seed)
    who = np.zeros((N, N), int); inside = np.full((N, N), -99.0)
    rx, ry = cloud(seed + 1, 2.0, 3, 160) * ragged, cloud(seed + 2, 2.0, 3, 160) * ragged
    for i in range(count):
        x, y, w, h = r.random() * N, r.random() * N, r.uniform(low, high) / 2, r.uniform(low, high) / 2
        dx, dy = np.abs((X + rx - x + N / 2) % N - N / 2), np.abs((Y + ry - y + N / 2) % N - N / 2)
        d = np.minimum(w - dx, h - dy)
        who = np.where(d > 0, i + 1, who); inside = np.where(d > 0, d, np.maximum(inside, d))
    return inside, who


def chips(seed, much, low=8, high=260):
    """Where paint or enamel has come off, with sharp corners. Gives: gone (0–1), the ring around it (0–1)."""
    a = cloud(seed, 1.25, low, high) + cloud(seed + 1, 2, 1, 6) * .5
    return step(much, much + .07, a), step(much - .28, much, a) * (1 - step(much, much + .07, a))


# --- stone, brick, plaster -----------------------------------------------------------------------------------------------

def granite_sett():
    """Granite sett: 12.5 cm rows, cut by hand, backs rounded by a hundred years of wheels, sand in the joints."""
    m = 4.0
    e, num, u, v = stones(401, 32, lambda i, r: r.uniform(.75, 1.2, 20), 2.2, .5, round_=2.4)
    inside = step(-.8, 1.2, e)
    back = (1 - (2 * u - 1) ** 4) * (1 - (2 * v - 1) ** 4)
    grains = np.random.default_rng(402).random((N, N))
    h = inside * (6 + per(num, 403, -2, 2) + back * 5 + (u - .5) * per(num, 404, -2, 2)) + cloud(405, 1.6, 4, 300) * .5 * inside
    c = mix(flat(rgb(112, 110, 108)), flat(rgb(134, 122, 114)), per(num, 406, 0, 1))
    c = mix(c, flat(rgb(88, 90, 94)), step(.6, .9, per(num, 407, 0, 1)))
    c *= (1 + per(num, 408, -.12, .12) + (grains > .86) * .22 - (grains < .16) * .3 + cloud(409, 1.2, 4, 300) * .06)[..., None]
    c = mix(c, c * .55, step(.7, 1.9, cloud(410, 1.7, 2, 40)) * .8)      # oil from carts
    joint = flat(rgb(74, 66, 54)) * (1 + cloud(411, .8, 20, 300) * .2)[..., None]
    joint = mix(joint, flat(rgb(62, 70, 40)), step(.9, 1.6, cloud(412, 1.5, 3, 100)) * .7)      # something green lives there
    return mix(joint, c, inside), h, m


def painted_brick():
    """Painted brick: the wall's own bond under three coats of thick paint. Off at the corners of bricks, dark where hands go."""
    m = 4.08
    e, num, u, v = stones(421, 48, lambda i, r: ([23.0, 11.0] * 12)[:24], 2.6, .8, round_=1.6)
    inside = step(-1.4, 2.4, e)
    gone, ring = chips(422, 1.72, 10, 240)
    gone = np.clip(gone + step(1.05, 1.15, cloud(424, 1.2, 10, 240)) * (1 - step(1, 4, e)) * inside, 0, 1)
    roll = cloud(425, .7, 40, 400)
    h = inside * (4 + per(num, 426, -1.5, 1.5)) + cloud(427, 1.6, 6, 200) * .4 + roll * .1 - gone * .9 + ring * .25
    c = flat(rgb(170, 152, 112)) * (1 + roll * .025 + cloud(428, 1.6, 2, 160) * .06 + per(num, 429, -.03, .03))[..., None]
    c = mix(c, c * .62, (1 - inside) * .5)
    c = mix(c, flat(rgb(92, 82, 66)), step(.3, 2.3, cloud(430, 1.6, 1, 60)) * .55)
    under = mix(flat(rgb(136, 126, 108)), mix(flat(rgb(132, 78, 60)), flat(rgb(112, 62, 52)), per(num, 431, 0, 1)), inside)
    c = mix(c, under * (1 + cloud(432, 1, 10, 300) * .12)[..., None], gone)
    return c, h, m


def broken_edge():
    """Broken edge: what a wall is inside. Halves of bricks at all angles, lumps of lime, crumbs."""
    m = 2.0
    push, pull = cloud(441, .9, 8, 300) * 2.2, cloud(443, .9, 8, 300) * 2.2
    e, k = np.full((N, N), -99.0), np.zeros((N, N), int)
    r = np.random.default_rng(442)
    for i in range(420):                                              # a brick is 23 × 11 × 7.5 cm; these are pieces of it
        x, y, a, w, t = r.random() * N, r.random() * N, r.normal(0, .45), r.uniform(18, 62), r.choice((19, 19, 28))
        dx, dy = (X + push - x + N / 2) % N - N / 2, (Y + pull - y + N / 2) % N - N / 2
        p, q = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
        d = np.minimum(np.minimum(w - p - q * r.uniform(-.7, .7), p + w + q * r.uniform(-.5, .5)), t - np.abs(q))
        k = np.where(d > 0, i, k); e = np.where(d > 0, d, np.maximum(np.minimum(e, 99), d))
    bit = step(.5, 4, e)
    face = (X * per(k, 445, -1, 1) + Y * per(k, 446, -1, 1)) * .3
    face = face - soft(face, 60)
    h = bit * (9 + per(k, 447, -6, 8)) + np.clip(face, -8, 8) * bit * .35 + cloud(448, 1.5, 4, 300) * 2.0
    c = mix(flat(rgb(142, 82, 62)), flat(rgb(112, 60, 50)), per(k, 449, 0, 1))
    c = mix(c, flat(rgb(168, 112, 82)), step(.75, 1, per(k, 450, 0, 1)))
    c = c * (1 + cloud(451, .9, 8, 400) * .15)[..., None]
    lime = flat(rgb(160, 148, 126)) * (1 + cloud(452, 1, 6, 400) * .16)[..., None]
    c = mix(lime, c, bit)
    return mix(c, lime, step(.5, 1.2, cloud(453, 1.3, 6, 300)) * .85), h, m


def damp_stained():
    """Damp-stained: water that came, stood, dried and came back. Brown rims one inside the other, salt, blisters, black mould."""
    m = 4.0
    a = cloud(461, 2.3, 1, 60) + cloud(462, 1.4, 8, 200) * .06
    h = cloud(463, 2.1, 1, 60) * 2 + cloud(464, 1.0, 10, 400) * .18
    c = flat(rgb(178, 170, 150)) * (1 + cloud(465, 1.5, 2, 300) * .05)[..., None]
    for k, (at, how) in enumerate(((-.5, .3), (.05, .45), (.45, .6), (.9, .5))):
        t = a + cloud(466 + k, 2.2, 1, 30) * .3
        c = mix(c, c * rgb(238, 228, 208), step(at, at + .12, t) * .8)
        c = mix(c, flat(rgb(112, 82, 50)), np.exp(-((t - at) / .03) ** 2) * min(1, how * 1.7))         # the rim: what the water carried
    blister = step(.9, 1.4, cloud(471, 1.2, 8, 90)) * step(.1, .5, a)
    off = step(1.35, 1.42, cloud(472, 1.3, 6, 200) * .7 + a * .45)
    salt = step(.7, 2.0, cloud(473, 1.0, 10, 300)) * np.exp(-((a - .15) / .4) ** 2)
    mould = step(1.0, 2.0, cloud(474, .9, 12, 300) * .8 + a * .5) * step(-.2, .8, cloud(475, 2, 1, 8))
    c = mix(c, flat(rgb(200, 198, 190)), salt * .55)
    c = mix(c, flat(rgb(126, 110, 86)) * (1 + cloud(476, 1, 8, 300) * .14)[..., None], off)
    c = mix(c, flat(rgb(42, 44, 38)), mould * .75)
    return c, h + blister * 1.6 + salt * .5 - off * 2.5, m


def patched_cement():
    """Patched cement: five repairs of five years, each its own grey, with the sweep of the trowel. Cracks go around them."""
    m = 4.0
    inside, who = patches(481, 9, 150, 460, 5)
    d1, _, at = cells(484, 6)
    sweep = np.sin(d1 * 60 + cloud(485, 1.6, 2, 60) * 1.2) * step(-.3, 1.0, cloud(486, 1.8, 2, 30))
    crack = np.clip(cracks(487, 6, .02, .3) + (np.abs(inside) < 1.3) * step(-.5, .5, cloud(488, 1.6, 2, 60)), 0, 1)
    pit = step(2.0, 2.6, cloud(489, .5, 40, 300))
    c = mix(flat(rgb(140, 134, 124)), flat(rgb(122, 118, 112)), step(-1, 1, cloud(490, 2, 1, 20)))
    c = np.where(who[..., None] > 0, mix(flat(rgb(108, 106, 102)), flat(rgb(152, 147, 138)), per(who, 491, 0, 1)), c)
    c *= (1 + sweep * .02 + cloud(492, 1.4, 2, 300) * .07 - pit * .3)[..., None]
    c = mix(c, flat(rgb(50, 46, 42)), crack * .8)
    c = mix(c, c * .68, step(.4, 2.0, cloud(493, 1.7, 1, 60, stretch=(2, .5))) * .7)
    h = cloud(494, 2, 1, 60) * 1.4 + (who > 0) * step(0, 5, inside) * 1.6 + sweep * .16 - crack * 2 - pit * .8 + cloud(495, 1, 20, 400) * .1
    return c, h, m


# --- wood ----------------------------------------------------------------------------------------------------------------

def _wood(seed, across, rings, knots, high):
    """Grain along x inside rows of `high` pixels. Gives: ring 0–1, fibre, knot, number of the row."""
    row = np.floor(Y / high).astype(int)
    v = Y / high % 1
    heart = per(row, seed, -.8, 1.8)
    q = (v - heart) * rings + cloud(seed + 1, 2.0, 1, 40, stretch=(.3, 3)) * .6 + per(row, seed + 2, 0, 99)
    knot = np.zeros((N, N)); r = np.random.default_rng(seed + 3)
    for _ in range(knots):
        y0, x0, s = (r.integers(N // high) + r.uniform(.3, .7)) * high, r.random() * N, high * r.uniform(.05, .11)
        dx = (X - x0 + N / 2) % N - N / 2; d = np.hypot(dx / 1.8, Y - y0); on = row == int(y0 // high)
        q += np.exp(-(d / (s * 2.6)) ** 2) * 2.4 * on; knot = np.maximum(knot, (1 - step(s * .5, s, d)) * on)
    return (.5 + .5 * np.sin(q * 2 * np.pi)) ** 2, cloud(seed + 4, .7, 4, 480, stretch=(.07, 4)), knot, row, v


def teak_door():
    """Teak door: planks of 16 cm, oiled each year until somebody stopped. Straight grain, long pores, old varnish in the low places."""
    m = 2.56
    ring, fibre, knot, row, v = _wood(501, 1, 7, 3, 64)
    joint = 1 - step(.6, 1.8, np.minimum(v, 1 - v) * 64)
    pore = step(1.5, 2.2, cloud(506, .5, 4, 480, stretch=(.06, 4)))
    var = step(-.5, 1.3, cloud(507, 1.6, 2, 160, stretch=(.4, 2)) + per(row, 510, -.5, .5))      # varnish that stayed
    dent = step(1.9, 2.5, cloud(508, 1.2, 8, 160))
    c = mix(flat(rgb(118, 78, 46)), flat(rgb(96, 62, 38)), per(row, 509, 0, 1))
    c = mix(c, flat(rgb(66, 40, 24)), ring * .55)
    c *= (1 + fibre * .08 - pore * .35)[..., None]
    c = mix(c, flat(rgb(132, 112, 88)) * (1 + fibre * .1)[..., None], (1 - var) * .28)     # dry and grey
    c = mix(c, c * .5, dent * .5)
    c = mix(c, flat(rgb(26, 18, 13)), np.clip(joint + knot * .5, 0, 1))
    return c, -joint * 2.5 - ring * .22 - pore * .25 + fibre * .06 + var * .08 - dent * .8 + knot * .2, m


def beam_adze():
    """Beam with adze marks: shallow scoops as wide as a hand, one after the other along the wood, black from kitchen smoke."""
    m = 2.56
    ring, fibre, knot, row, v = _wood(521, 1, 11, 9, 128)
    r = np.random.default_rng(526)
    h = np.full((N, N), -99.0)
    for _ in range(520):                                              # each blow takes a scoop out; what stands between stays
        x, y, a, b = r.random() * N, r.random() * N, r.uniform(26, 48), r.uniform(15, 26)
        dx, dy = (X - x + N / 2) % N - N / 2, (Y - y + N / 2) % N - N / 2
        h = np.maximum(h, 1 - (dx / a + r.uniform(-.1, .1)) ** 2 - (dy / b) ** 2)
    scoop = np.clip(h, -.5, 1)
    split = step(2.0, 2.6, cloud(527, .9, 2, 300, stretch=(.05, 5)))
    c = mix(flat(rgb(98, 74, 52)), flat(rgb(70, 50, 36)), ring * .8)
    c *= (1 + fibre * .09 + cloud(528, 1.6, 2, 80) * .1)[..., None]
    c = mix(c, flat(rgb(40, 30, 24)), step(-.6, 1.8, cloud(529, 1.8, 1, 40)) * .65)          # smoke
    c = mix(c, c * 1.3, step(.1, -.3, scoop) * .4)
    c = mix(c, flat(rgb(20, 15, 12)), np.clip(split + knot * .6, 0, 1))
    return c, -scoop * 3.4 - split * 4 - ring * .3 + fibre * .14, m


def burnt_timber():
    """Burnt timber: the coal has split into cushions along and across the grain. Grey ash on top, brown wood deep in the gaps."""
    m = 2.0
    push, pull = cloud(541, 1.4, 3, 90) * 6, cloud(542, 1.4, 3, 90) * 6
    e, num, u, v = stones(543, 32, lambda i, r: r.uniform(.4, 1.5, 22), 2.6, 1.6, round_=4)
    e, num = bend(e, push, pull), bend(num, push, pull)
    cush = step(-1, 9, e)
    glaze = cloud(544, 1.0, 10, 400, stretch=(.3, 2))
    ash = step(.2, 1.9, cloud(545, 1.3, 2, 300) + cush * .5 - .2)
    c = flat(rgb(30, 29, 29)) * (1 + per(num, 546, -.25, .25) + glaze * .12)[..., None]
    c = mix(c, flat(rgb(118, 114, 108)), ash * .42)
    c = mix(c, flat(rgb(52, 34, 24)), (1 - step(-2, 1.5, e)) * .8)
    return c, cush * 5 + per(num, 547, -1.4, 1.4) * cush + glaze * .2 + ash * .15, m


# --- metal ---------------------------------------------------------------------------------------------------------------

def painted_steel():
    """Painted steel: municipal green from a brush, runs that dried, chips down to red primer and rust that crept below the paint."""
    m = 2.0
    brush = cloud(561, .8, 4, 420, stretch=(3, .25))
    gone, ring = chips(562, 1.75, 8, 260)
    deep = step(2.05, 2.2, cloud(562, 1.25, 8, 260) + cloud(563, 2, 1, 6) * .5)
    creep = step(1.35, 1.75, cloud(562, 1.25, 8, 260) + cloud(563, 2, 1, 6) * .5) * (1 - gone)
    bleed = soft(gone, 5); bleed = np.maximum(bleed, sum(np.roll(gone, k, 0) * (1 - k / 90) for k in range(6, 84, 6)) / 9)
    c = flat(rgb(70, 98, 84)) * (1 + brush * .03 + cloud(564, 1.7, 1, 100) * .06)[..., None]
    c = mix(c, flat(rgb(120, 134, 122)), step(.2, 2.2, cloud(565, 1.8, 1, 40)) * .35)         # chalky from the sun
    c = mix(c, flat(rgb(104, 72, 50)), np.clip(bleed, 0, 1) * .45)
    c = mix(c, flat(rgb(122, 58, 42)), gone)
    c = mix(c, flat(rgb(84, 54, 38)) * (1 + cloud(566, .9, 20, 400) * .2)[..., None], deep)
    return c, brush * .05 - gone * .25 + ring * .1 + creep * .3 + deep * cloud(567, .8, 20, 400) * .12 + cloud(568, 2.2, 1, 12) * .5, m


def cast_iron():
    """Cast iron: the sand of the mould is still in it, below ten coats of black. Rust where the paint is thin."""
    m = 1.0
    sand = cloud(581, .8, 30, 420)
    fill = cloud(582, 1.4, 4, 100)
    thin = step(1.7, 2.5, sand * .5 + cloud(583, 1.4, 4, 160))
    chip, ring = chips(584, 2.0, 6, 200)
    c = flat(rgb(48, 47, 46)) * (1 + sand * .06 + fill * .06)[..., None]
    c = mix(c, flat(rgb(86, 80, 72)), step(.5, 2.4, cloud(586, 1.5, 2, 200)) * .4)               # dust and soot
    c = mix(c, flat(rgb(104, 64, 42)) * (1 + sand * .15)[..., None], np.clip(thin * .7 + chip, 0, 1))
    return c, sand * .16 + fill * .3 - chip * .5 + ring * .12, m


def brass():
    """Brass worn by hands: brown skin of years, green in the pits, and yellow where people touch it."""
    m = 0.6
    a = cloud(601, 1.5, 3, 160)
    worn = step(-.5, .9, a)
    pit = step(1.7, 2.4, cloud(602, .8, 14, 300))
    hair = cloud(603, .5, 2, 480, stretch=(7, .08)) + cloud(604, .5, 2, 480, stretch=(.1, 7)) * .7
    c = mix(flat(rgb(118, 88, 48)), flat(rgb(214, 172, 94)), worn)
    c *= (1 + hair * .035 + cloud(605, 1.4, 2, 200) * .06)[..., None]
    c = mix(c, flat(rgb(84, 104, 82)), pit * .7 * (1 - worn * .6))
    return c, cloud(606, 2, 2, 40) * .06 + hair * .006 * worn - pit * .12, m


def shutter_slats():
    """Shutter slats: 8 cm each, bent forward, hooked into the next. Grease in the hooks, kicks near the ground, old paint."""
    m = 3.84
    row, v = np.floor(Y / (N / 48)).astype(int) % 48, Y / (N / 48) % 1
    curve = np.sin(np.pi * np.clip(v / .84, 0, 1)) ** .7 * 9 - np.where(v > .84, 4.0 - 14 * np.abs(v - .92), 0)
    dent = cloud(621, 2.3, 2, 26)
    kick = step(1.0, 2.4, np.abs(dent))
    scr = step(2.0, 2.8, cloud(622, .5, 2, 400, stretch=(5, .1)))
    gone, ring = chips(623, 1.95, 8, 260)
    c = flat(rgb(112, 122, 126)) * (1 + per(row, 625, -.05, .05) + cloud(626, 1.5, 2, 300, stretch=(2, .5)) * .06)[..., None]
    c = mix(c, flat(rgb(158, 160, 158)), scr * .5)
    c = mix(c, flat(rgb(36, 33, 30)), step(.8, .96, v) * (.65 + .2 * np.clip(cloud(627, 1.4, 2, 200, stretch=(.3, 3)), -1, 1)))
    c = mix(c, flat(rgb(118, 74, 48)), gone * .85)
    c = mix(c, c * .6, step(.6, 2.2, cloud(628, 1.6, 1, 60)) * .6)
    return c, curve + dent * 2.2 * kick - gone * .2, m


def gun_steel():
    """Gun steel: blued, nearly black, wiped with oil a thousand times. Silver on the ridges, brown in the scratches."""
    m = 0.4
    brush = cloud(641, .5, 2, 500, stretch=(9, .06))
    worn = step(1.0, 3.2, cloud(642, 1.3, 3, 300, stretch=(1.4, .7)))
    scr = step(2.5, 3.1, cloud(643, .4, 1, 500, stretch=(8, .07))) + step(2.7, 3.2, cloud(644, .4, 1, 500, stretch=(.2, 5)))
    rust = step(2.0, 2.7, cloud(645, 1.0, 10, 260))
    c = flat(rgb(56, 59, 66)) * (1 + brush * .05 + cloud(646, 1.6, 1, 60) * .1)[..., None]
    c = mix(c, flat(rgb(132, 132, 134)), np.clip(worn * .55 + scr * .5, 0, 1))
    c = mix(c, flat(rgb(88, 60, 44)), rust * .6)
    return c, brush * .004 - scr * .012 - rust * .02, m


def wire_bundle():
    """Wire bundle: 16 wires of 8 mm beside each other, black, grey and faded red, dust on top, tape around some."""
    m = 0.512
    row, v = np.floor(Y / 16).astype(int) % 64, Y / 16 % 1
    sag = cloud(661, 2, 1, 6, stretch=(3, .3))
    round_ = np.sqrt(np.clip(1 - (2 * v - 1) ** 2, 0, 1))
    tape = np.zeros((N, N))
    r = np.random.default_rng(662)
    for i in range(64):
        if r.random() < .45:
            x0, w = r.random() * N, r.uniform(30, 90)
            tape = np.maximum(tape, (row == i) * ((X - x0) % N < w))
    turns = np.sin((X * .35 + Y * .25)) * tape
    kind = per(row, 663, 0, 1)
    c = np.where((kind < .62)[..., None], rgb(42, 41, 42), np.where((kind < .84)[..., None], rgb(96, 95, 92), rgb(122, 58, 48)))
    c = c * (1 + cloud(664, 1.4, 2, 300, stretch=(.3, 4)) * .1)[..., None]
    c = mix(c, flat(rgb(30, 31, 36)), tape * .8)
    c = mix(c, flat(rgb(120, 112, 98)), step(.75, 1, round_) * step(-.6, 1.8, cloud(665, 1.2, 4, 300)) * .45)      # dust lies on the backs
    c = mix(c, c * .25, 1 - step(.1, .65, round_))
    return c, round_ * 4 + tape * .5 + turns * .15 + sag * .3, m


def enamel():
    """Enamel cup: white glass on iron, a chip with a black edge and a rust heart, hairlines, tea."""
    m = 0.6
    a = spots(681, 15, 6, 34, lambda dx, dy, s, r: np.clip(1.25 - np.hypot(dx * r.uniform(.7, 1.3), dy) / s, 0, 1.2))
    a = a + cloud(682, 1.2, 10, 200) * .04 * (a > .02)
    gone, black, heart = step(.2, .26, a), step(.2, .26, a) * (1 - step(.42, .55, a)), step(.6, .8, a)
    hair = cracks(683, 5, .008, 1.0)
    c = flat(rgb(212, 210, 200)) * (1 + cloud(684, 1.8, 1, 60) * .025)[..., None]
    c = mix(c, flat(rgb(168, 132, 84)), step(.9, 2.6, cloud(685, 1.7, 1, 80)) * .4)
    c = mix(c, flat(rgb(74, 66, 58)), hair * .6)
    c = mix(c, flat(rgb(50, 47, 46)), gone)
    c = mix(c, flat(rgb(28, 27, 29)), black)
    c = mix(c, flat(rgb(112, 68, 42)) * (1 + cloud(686, .9, 20, 300) * .2)[..., None], heart)
    return c, cloud(687, 2, 2, 24) * .08 - gone * .45 - hair * .02, m


# --- cloth, paper, leather -----------------------------------------------------------------------------------------------

def tarpaulin():
    """Tarpaulin: a coarse weave under wax, folded for years: the folds stay, cracked and pale. Dirt sits in the hollows."""
    m = 2.0
    weave = np.sin(X * 2 * np.pi / 4) * np.sin(Y * 2 * np.pi / 4)
    fold = np.zeros((N, N))
    for at, how in ((0, 1), (.25, .6), (.5, .9), (.75, .5)):
        for q, o in ((X, 700), (Y, 720)):
            d = (q / N - at + .5) % 1 - .5 + cloud(o + int(at * 4), 2, 1, 9) * .003
            fold = np.maximum(fold, np.exp(-(d * N / 3.2) ** 2) * how)
    crease = np.abs(cloud(701, 2.0, 2, 40)); crease = np.exp(-(crease / .06) ** 2) * step(0, 1, cloud(702, 2, 1, 6))
    h = cloud(703, 2.4, 1, 12) * 7 + fold * 2.2 + crease * 1.5 + weave * .12
    c = flat(rgb(62, 82, 78)) * (1 + weave * .05 + cloud(704, 1.6, 1, 200) * .08)[..., None]
    c = mix(c, flat(rgb(132, 138, 126)), np.clip(fold * .5 + crease * .35, 0, 1) * step(-1, 1, cloud(705, 1, 8, 300)))
    c = mix(c, flat(rgb(74, 62, 46)), step(.2, 2, cloud(706, 1.6, 1, 120) - cloud(703, 2.4, 1, 12) * .5) * .3)
    return c, h, m


def cotton():
    """Cotton shirt: washed a hundred times. Soft creases, thin where it rubs, sweat that dried with a rim. Light, so that it can be tinted."""
    m = 1.0
    fold = np.abs(cloud(721, 2.6, 2, 16, stretch=(1.6, .6))); fold = np.exp(-(fold / .8) ** 2)
    slub = cloud(722, .6, 4, 480, stretch=(6, .05)) + cloud(723, .6, 4, 480, stretch=(.05, 6))
    a = cloud(724, 2.1, 1, 30) + cloud(725, 1.4, 8, 200) * .1
    c = flat(rgb(192, 187, 174)) * (1 + slub * .03 - fold * .05)[..., None]
    c = mix(c, flat(rgb(166, 148, 112)), step(.5, 1.6, a) * .35 + np.exp(-((a - .5) / .04) ** 2) * .22)
    c = mix(c, c * .7, step(1.3, 2.6, cloud(726, 1.4, 3, 120)) * .5)
    return c, cloud(727, 2.3, 1, 24) * 2.2 + fold * 3.0 + slub * .05, m


def jute():
    """Jute sack: threads of 2.5 mm, over and under, some thick, some missing. Rests of flour, a chalk stroke."""
    m = 0.32
    p = 8
    bx, by = cloud(741, 1.8, 2, 40) * 1.8, cloud(742, 1.8, 2, 40) * 1.8
    x, y = (X + bx) % N, (Y + by) % N
    ix, iy = np.floor(x / p).astype(int) % (N // p), np.floor(y / p).astype(int) % (N // p)
    r = np.random.default_rng(743)
    wx, wy = r.uniform(.6, 1.05, N // p)[ix], r.uniform(.6, 1.05, N // p)[iy]
    tx, ty = 1 - ((x / p % 1 - .5) * 2 / wx) ** 2, 1 - ((y / p % 1 - .5) * 2 / wy) ** 2
    over = (ix + iy) % 2
    up, down = np.where(over, tx, ty), np.where(over, ty, tx)
    top = np.maximum(np.clip(up, 0, 1), np.clip(down, 0, 1) * .55)
    twist = np.where(over, np.sin((y + x * .6) * 1.6), np.sin((x + y * .6) * 1.6))
    fuzz = step(1.5, 2.6, cloud(744, .8, 20, 480))
    c = flat(rgb(150, 122, 82)) * (1 + np.where(over, r.uniform(-.14, .14, N // p)[ix], r.uniform(-.14, .14, N // p)[iy]) + twist * .06 + cloud(745, 1.5, 1, 100) * .09)[..., None]
    c = mix(flat(rgb(44, 34, 24)), c, step(0, .5, top))
    c = mix(c, flat(rgb(190, 172, 136)), fuzz * .4)
    c = mix(c, flat(rgb(196, 188, 170)), step(1.0, 2.2, cloud(746, 1.5, 1, 160)) * step(.3, .8, top) * .55)
    return c, top * 1.4 + twist * .02 + cloud(747, 2.4, 1, 10) * 1.5, m


def leather():
    """Old leather: small cells between creases, dry and cracked at the bends, nearly black and shining where a hand holds it."""
    m = 0.4
    d1, d2, who = cells(761, 120)
    q1, q2, _ = cells(762, 15)
    push = cloud(763, 1.4, 3, 100)
    line = 1 - step(0, .28, d2 - d1)
    crease = (1 - step(0, .09, bend(q2 - q1, push * 8, cloud(764, 1.4, 3, 100) * 8))) * step(-.4, .8, cloud(765, 1.8, 1, 12))
    held = step(-.4, 2.2, cloud(766, 1.7, 2, 60))
    c = flat(rgb(92, 63, 43)) * (1 + per(who, 767, -.05, .05) + cloud(768, 1.6, 1, 200) * .12)[..., None]
    c = mix(c, flat(rgb(58, 35, 24)), held * .7)
    c = mix(c, c * .6, line * .4)
    c = mix(c, flat(rgb(156, 118, 82)), crease * .55 * (1 - held))
    return c, -line * .05 * (1 - held * .6) - crease * .3 + cloud(769, 2.2, 1, 30) * .5, m


def _print(r, x0, y0, w, h, size, ink, grey):
    """A block of printed lines that nobody can read: strokes in the size of words."""
    y = y0
    while y + size < y0 + h:
        x = x0 + (r.integers(0, 3) == 0) * size
        end = x0 + w - (r.random() < .16) * r.random() * w * .6
        while x < end - 2:
            k = int(min(r.integers(2, 8) * max(size * .55, 1.6), end - x))
            for j in range(k):
                if r.random() < .84:
                    top = y + (0 if r.random() < .3 else size * .25)
                    ink[int(top) % N:int(y + size * .78) % N, int(x + j) % N] = np.maximum(ink[int(top) % N:int(y + size * .78) % N, int(x + j) % N], grey * r.uniform(.65, 1))
            x += k + max(size * .45, 1.4)
        y += size * 1.45


def newspaper():
    """Newspaper: two pages of 60 cm, columns, a grey picture, folded twice, yellow from the edge. Nothing on it can be read."""
    m = 1.2
    r = np.random.default_rng(781)
    ink = np.zeros((N, N)); edge = np.full((N, N), 99.0)
    for py in (0, 512):
        for px in (0, 341, 682):
            edge = np.where((X >= px) & (X < px + 342) & (Y >= py) & (Y < py + 512), np.minimum.reduce([X - px, px + 341 - X, Y - py, py + 511 - Y]), edge)
            _print(r, px + 16, py + 14, 306, 30, 24, ink, .9)
            y = py + 50
            while y < py + 470:
                high = r.uniform(70, 150); high = min(high, py + 498 - y)
                cols = int(r.integers(3, 6)); w = 306 / cols
                pic = r.integers(0, cols) if r.random() < .6 else -1
                if r.random() < .6:
                    _print(r, px + 16, y, 306, 14, 9, ink, .85); y += 15; high -= 15
                for k in range(cols):
                    if k == pic:
                        a, b, c_, d = int(y), int(y + high * .8), int(px + 16 + k * w), int(px + 12 + (k + 1) * w)
                        g = cloud(int(r.integers(9999)), 2, 1, 20)[a:b, c_:d]
                        ink[a:b, c_:d] = np.clip(.45 + g * .22, .08, .85)
                    else:
                        _print(r, px + 16 + k * w, y, w - 6, high - 4, 2.6, ink, .62)
                y += high + 5
    ink = soft(ink, .45)
    fold = np.exp(-(((Y - 256) % 512 - 0) / 1.6) ** 2) + np.exp(-(((Y - 256) % 512 - 512) / 1.6) ** 2)
    for q in (170, 511, 853):
        fold += np.exp(-((X - q + cloud(783, 2, 1, 9)) / 1.4) ** 2)
    crush = np.exp(-(np.abs(cloud(784, 2, 2, 60)) / .05) ** 2)
    c = flat(rgb(176, 166, 138)) * (1 + cloud(785, 1.5, 1, 300) * .04)[..., None]
    c = mix(c, flat(rgb(150, 116, 68)), (1 - step(0, 40, edge + cloud(786, 1.4, 2, 90) * 9)) * .6)
    c = mix(c, flat(rgb(34, 33, 34)), ink * .86)
    c = mix(c, c * .72, np.clip(fold, 0, 1) * .5 + crush * .12)
    c = mix(c, flat(rgb(60, 52, 40)), (edge < 1.0) * .7)
    return c, cloud(787, 2.3, 1, 30) * 1.6 + crush * .5 + np.clip(fold, 0, 1) * .9 + step(0, 2, edge) * .3, m


def poster_layers():
    """Posters in layers: twenty years of glue and paper, torn to the one before and the one before that. Shapes only, no words."""
    m = 4.0
    r = np.random.default_rng(801)
    paper = [(178, 62, 44), (214, 176, 78), (52, 96, 118), (196, 188, 166), (92, 122, 88), (150, 74, 96), (210, 128, 62), (70, 66, 92)]
    c = flat(rgb(150, 138, 112)) * (1 + cloud(802, 1.2, 3, 300) * .1)[..., None]
    h = np.zeros((N, N))
    for i in range(76):
        x, y, w, t = r.random() * N, r.random() * N, r.uniform(100, 175), r.uniform(150, 250)
        dx, dy = (X - x) % N, (Y - y) % N
        lean = r.uniform(-.03, .03); dx, dy = dx + (dy - t / 2) * lean, dy - (dx - w / 2) * lean
        tear = cloud(810 + i, 1.5, 2, 220)
        d = np.minimum.reduce([dx, w - dx, dy, t - dy]) - 1
        # it's torn from one side; along the tear the white heart of the paper shows
        side = (dx / w - .5) * r.uniform(-1, 1) + (dy / t - .5) * r.uniform(-1, 1)
        there = .95 + r.uniform(-.9, .5) * (i < 64) - side * 1.6 + tear * .42
        on = step(0, 1.5, d) * step(0, .05, there); heart = on * (1 - step(.03, .16, there))
        a, b = rgb(*paper[r.integers(8)]), rgb(*paper[r.integers(8)])
        u, v = dx / w, dy / t
        kind = r.integers(4)
        fig = [np.hypot(u - .5, (v - .42) * t / w) < .3, (v > .62) & (v < .8), (np.sin(np.arctan2(v - .4, u - .5) * 14) > 0) & (v < .75), np.abs(u - .5 + (v - .5) * .5) < .16][kind]
        q = mix(flat(a), flat(b), fig.astype(float))
        ink = np.zeros((N, N))
        for s_ in range(int(r.integers(1, 4))):
            v0 = r.uniform(.06, .9); hi = r.uniform(.025, .07)
            word = np.sin(u * r.uniform(30, 60) + np.sin(u * 23 + i) * 2) > -.35
            ink = np.maximum(ink, ((v > v0) & (v < v0 + hi) & (u > .1) & (u < r.uniform(.6, .92)) & word).astype(float))
        q = mix(q, flat(rgb(36, 32, 36)) if r.random() < .6 else flat(rgb(214, 206, 186)), ink * .9)
        old = r.uniform(.3, .75)
        q = mix(q, flat(rgb(176, 162, 130)) * (.75 + tear * .06)[..., None], old)
        q = mix(q, flat(rgb(206, 198, 180)), heart)
        c = mix(c, q, on)
        h += on * .28 + heart * -.1 + on * (1 - step(0, 5, d)) * .15
    wrinkle = np.exp(-(np.abs(cloud(860, 1.8, 3, 100, stretch=(.6, 1.6))) / .07) ** 2)
    runs = cloud(861, 1.0, 4, 200, stretch=(4, .2))
    c = mix(c, c * .62, step(.4, 2.2, runs) * .6)
    c = mix(c, c * .8, wrinkle * .4)
    return c, h + wrinkle * .5 + cloud(862, 2, 2, 50) * .8, m


# --- ground, plants ------------------------------------------------------------------------------------------------------

def mud():
    """Lane mud: trodden, prints of bare feet and sandals, a wheel went through, straw and small stones."""
    m = 4.0
    h = cloud(881, 1.9, 1, 200) * 5 + cloud(882, 1.1, 20, 400) * .7
    r = np.random.default_rng(883)
    prints = np.zeros((N, N)); rim = prints.copy()
    for _ in range(34):
        x, y, a = r.random() * N, r.random() * N, r.random() * 2 * np.pi
        dx, dy = (X - x + N / 2) % N - N / 2, (Y - y + N / 2) % N - N / 2
        p, q = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
        d = np.minimum(np.hypot((p - 11) / 21, q / 11.5), np.hypot((p + 20) / 11, q / 9))          # ball and heel, 26 cm
        prints = np.maximum(prints, 1 - step(.75, 1.05, d)); rim = np.maximum(rim, np.exp(-((d - 1.15) / .16) ** 2))
    way = (Y - 330 + cloud(884, 2.4, 1, 4, stretch=(9, .8)) * 9)
    rut = np.exp(-(way / 9) ** 2) + np.exp(-((way - 290) / 9) ** 2)
    h += -prints * 11 + rim * (1 - prints) * 4 - rut * 14 + (np.exp(-((np.abs(way) - 19) / 6) ** 2) + np.exp(-((np.abs(way - 290) - 19) / 6) ** 2)) * 5
    d1, _, who = cells(885, 60)
    stone = (per(who, 886, 0, 1) > .955) * (1 - step(.7, 1, d1 / per(who, 890, .08, .4)))
    straw = step(3.0, 3.4, cloud(887, .5, 2, 400, stretch=(3, .12)) ) + step(3.0, 3.4, cloud(888, .5, 2, 400, stretch=(.12, 3)))
    wet_ = step(2, -9, h)
    c = mix(flat(rgb(112, 92, 68)), flat(rgb(76, 60, 44)), wet_) * (1 + cloud(889, 1.2, 4, 400) * .1)[..., None]
    c = mix(c, flat(rgb(104, 98, 90)), stone)
    c = mix(c, flat(rgb(158, 134, 84)), np.clip(straw, 0, 1) * .8)
    return c, h + stone * 5 + straw, m


def patched_concrete():
    """Patched concrete: small stones show where the skin wore off, a joint each 2 m, mended squares, cracks, oil."""
    m = 4.0
    inside, who = patches(901, 5, 130, 330, 2.5)
    d1, _, k = cells(904, 150)
    worn = step(.1, 1.2, cloud(905, 1.7, 1, 60))
    pebble = (1 - step(.25, .42, d1)) * (per(k, 906, 0, 1) > .4) * worn * (who == 0)
    joint = np.exp(-(((X + 1.5) % 512 - 1.5) / 1.5) ** 2) + np.exp(-(((Y + 1.5) % 512 - 1.5) / 1.5) ** 2)
    joint = np.clip(joint, 0, 1) * (who == 0)
    crack = np.clip(cracks(907, 5, .016, .5) * (who == 0) + (np.abs(inside) < 1.1) * .8, 0, 1)
    broom = cloud(908, .7, 4, 400, stretch=(5, .1))
    c = flat(rgb(124, 121, 114)) * (1 + cloud(909, 1.5, 1, 400) * .08 + broom * .02)[..., None]
    c = np.where((who > 0)[..., None], c * (1 + per(who, 910, -.15, .1))[..., None], c)
    c = mix(c, mix(flat(rgb(142, 132, 118)), flat(rgb(92, 90, 90)), per(k, 911, 0, 1)), pebble * .7)
    c = mix(c, flat(rgb(48, 44, 38)), np.clip(crack * .85 + joint * .8, 0, 1))
    oil = step(1.0, 1.9, cloud(912, 2, 1, 40)); c = mix(c, c * .62, oil * .8)
    return c, cloud(913, 2.1, 1, 80) * 2 + pebble * .9 + broom * .12 * (1 - worn) - crack * 2.5 - joint * 5 + (who > 0) * 1.5, m


def moss():
    """Wall moss: cushions between 1 and 6 cm, bright at the tips, black below, yellow where it dries out. Wall between them."""
    m = 2.0
    h = np.zeros((N, N)); tone = h.copy()
    grow = cloud(921, 1.1, 3, 60) + .75
    for a, tall, s in ((30, 9, 922), (62, 6, 924), (110, 3.5, 926)):
        d1, _, who = cells(s, a)
        d1 = bend(d1, cloud(s + 50, 1.2, 8, 200) * 3, cloud(s + 51, 1.2, 8, 200) * 3)
        t = np.sqrt(np.clip(1 - (d1 * 1.55) ** 2, 0, 1)) * tall * step(-.3, .7, grow + per(who, s + 1, -.7, .7))
        tone = np.where(t > h, per(who, s + 1), tone); h = np.maximum(h, t)
    fur = cloud(930, .8, 40, 400)
    on = step(.3, 1.2, h)
    wall = flat(rgb(118, 110, 92)) * (1 + cloud(931, 1.2, 3, 400) * .13)[..., None]
    wall = mix(wall, flat(rgb(62, 66, 44)), step(-.6, 1, cloud(932, 1.5, 3, 200)) * .7)
    c = mix(flat(rgb(28, 36, 18)), flat(rgb(76, 90, 38)), h / 10 + fur * .16 + .12)
    c = mix(c, flat(rgb(108, 100, 50)), step(.4, 1, tone) * .4)
    return mix(wall, c, on), h * 1.3 + fur * .5 * on + cloud(933, 1.4, 4, 200) * .4, m


# --- glass, rubber, bakelite: for the see-through ones the height says how much dust lies there ----------------------------

def window_old():
    """Old window glass: drawn by hand, so it waves. Dust, dried drops with rims, one wipe of a sleeve."""
    m = 2.0
    dust = np.clip(.3 + cloud(941, 1.6, 1, 200) * .13 + cloud(942, 1.0, 4, 200, stretch=(4, .25)) * .08, 0, 1)
    drop = spots(943, 260, 2, 9, lambda dx, dy, s, r: np.exp(-((np.hypot(dx, dy) - s) / 1.1) ** 2) * r.uniform(.3, 1))
    wipe = step(.2, 1.4, cloud(944, 2, 1, 5) + cloud(945, .7, 2, 300, stretch=(3, .1)) * .15)
    dust = np.clip(dust * (1 - wipe * .75) + drop * .3, 0, 1)
    c = mix(flat(rgb(76, 92, 86)), flat(rgb(168, 160, 142)), dust * 1.3)
    return c, cloud(946, 2.6, 1, 14, stretch=(.5, 2)) * .0 + dust * .1, m


def bottle():
    """Bottle glass: green-brown, small bubbles, a ring where the label was, dust and finger marks."""
    m = 0.4
    dust = np.clip(.22 + cloud(961, 1.5, 1, 250) * .13, 0, 1)
    glue = step(1.5, 1.7, cloud(962, 1.4, 3, 160)) * step(0, 1, cloud(963, 2, 1, 5))
    bubble = spots(964, 60, 1.5, 6, lambda dx, dy, s, r: np.exp(-((np.hypot(dx / 1.8, dy) - s) / 1.0) ** 2))
    c = mix(flat(rgb(48, 66, 34)), flat(rgb(142, 134, 108)), dust * 1.1)
    c = mix(c, flat(rgb(168, 150, 112)), glue * .6)
    c = mix(c, flat(rgb(118, 138, 84)), bubble * .5)
    return c, dust * .1 + glue * .08, m


def tyre():
    """Tyre: zigzag grooves across the tread, worn flat in the middle, cracks from the sun, road dust in the grooves."""
    m = 0.64
    v = Y / 256 % 1                                                   # one groove line each 16 cm, blocks between
    zig = np.abs((X / 64) % 1 - .5) * 34
    groove = np.minimum(np.abs((Y + zig) % 64 - 32 + 0), 40)
    cut = np.minimum(np.abs((X + np.floor((Y + zig) / 64) % 2 * 32 + (Y % 64) * .25) % 64 - 32), 40)
    block = step(3.5, 6.5, groove) * step(1.8, 3.8, cut + 40 * (np.sin(np.pi * v) < .5))
    crack = cracks(981, 40, .05, .6)
    c = flat(rgb(48, 47, 47)) * (1 + cloud(982, 1.3, 2, 400) * .12)[..., None]
    c = mix(flat(rgb(96, 86, 70)) * (1 + cloud(983, 1, 8, 300) * .15)[..., None], c, block)
    c = mix(c, flat(rgb(112, 104, 90)), step(.2, 2.2, cloud(984, 1.3, 3, 300)) * .3)
    c = mix(c, c * .5, crack * .7)
    return c, block * 6 - crack * .6 * block + cloud(985, 1.2, 4, 300) * .15, m


def bakelite():
    """Bakelite: brown with darker clouds from the press, dull where fingers go, hairlines, dirt in them."""
    m = 0.4
    swirl = cloud(1001, 1.8, 1, 90, stretch=(1.5, .7)); swirl = np.sin(swirl * 3 + cloud(1002, 2, 1, 20))
    hair = cracks(1003, 4, .007, .9)
    dull = step(.2, 1.6, cloud(1004, 1.8, 1, 60))
    c = mix(flat(rgb(40, 26, 21)), flat(rgb(60, 38, 29)), swirl * .5 + .5)
    c = mix(c, flat(rgb(104, 82, 66)), dull * .22)
    c = mix(c, flat(rgb(22, 16, 13)), hair * .8)
    return c, cloud(1005, 2.2, 1, 20) * .05 - hair * .05 + dull * cloud(1006, .8, 40, 400) * .004, m


MORE = {f.__name__: f for f in (granite_sett, painted_brick, broken_edge, damp_stained, patched_cement, teak_door, beam_adze, burnt_timber,
                                painted_steel, cast_iron, brass, shutter_slats, gun_steel, wire_bundle, enamel, tarpaulin, cotton, jute, leather,
                                mud, patched_concrete, moss, window_old, bottle, newspaper, poster_layers, tyre, bakelite)}
# Smooth things don't need 1024 dots
HALF = {"brass", "enamel", "window_old", "bottle", "bakelite", "cotton", "cast_iron"}
# Their height is so rough that the file would get too large: softened by this many dots before it's stored
SOFTER = {"jute": 1.0, "moss": 1.0, "broken_edge": .8}
# A fold, a joint or a row of nails would lie right on the edge of the square: pushed aside
ASIDE = {"tarpaulin", "patched_concrete", "boards"}
# Long grain shows the blocks of the file at the edge: stored finer
FINE = {"boards": 96, "teak_door": 96, "beam_adze": 96, "leather": 96}
