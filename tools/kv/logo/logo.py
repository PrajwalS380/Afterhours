"""The logo of KAALVANSH, drawn by us as SVG. The K is a door of light that opens on a wet lane at night, with somebody standing
in it, and the two hands of a watch. Between them only the 17th minute still glows. Units are Android's: 108 wide, 18...90 is
seen, a circle of 33 is always safe.
python3 tools/kv/logo/logo.py <folder> writes back.svg, front.svg, mono.svg and icon.svg; render.js makes the pictures."""
import math, random, sys

AX, AY = 43.6, 55.0                       # where the hands are pinned
RING = 27.0
HANDS = ((52.0, 41.5, 7.0), (126.5, 40.0, 9.4))        # [degrees, length, width]: the two arms of the K
DOOR = (29.8, 42.4, 24.0, 60.0, 86.0)     # left, right, top, the wet ground, where its mirror image ends


def at(deg, r):                           # clockwise from 12
    a = math.radians(deg)
    return AX + r * math.sin(a), AY - r * math.cos(a)


def hand(deg, long, wide):
    """A sword hand: broad from the pin down, a long point at the end. Two halves, so that one side catches the light."""
    def p(along, off):
        x, y = at(deg, along)
        a = math.radians(deg)
        return "%.2f %.2f" % (x + off * math.cos(a), y + off * math.sin(a))
    out = []
    for s in (-1, 1):
        out.append("M%s L%s C%s %s %s C%s %s %s Z" % (p(0, 0), p(0, s * wide * .36), p(long * .2, s * wide * .40), p(long * .42, s * wide * .5), p(long * .60, s * wide * .5), p(long * .76, s * wide * .5), p(long * .88, s * wide * .24), p(long, 0)))
    return out


def ticks(colour, glow, soft=True):
    """The minutes between the hands, and the one that glows."""
    o = []
    for m in range(11, 20):
        if m != 17:
            five = m % 5 == 0
            (x0, y0), (x1, y1) = at(m * 6, RING - (3.8 if five else 2.0)), at(m * 6, RING)
            o.append('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="%s" stroke-width="%s" opacity="%.2f"/>' % (x0, y0, x1, y1, colour, 1.3 if five else .7, .7 if five else .45))
    (x0, y0), (x1, y1) = at(102, RING - 6.2), at(102, RING + 2.0)
    line = '<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke-linecap="round" ' % (x0, y0, x1, y1)
    if soft:
        o.append(line + 'stroke="#ff5a14" stroke-width="7" opacity=".5" filter="url(#wide)"/>' + line + 'stroke="#ff8a2a" stroke-width="3.4" opacity=".9" filter="url(#near)"/>')
    o.append(line + 'stroke="%s" stroke-width="1.8"/>' % glow)
    return "".join(o)


def person(ink):
    """Somebody in a long raincoat, collar up, weight on one leg, one hand in the pocket. Feet at y = 60."""
    return ('<g fill="%s"><path d="M35.0 41.6 C34.3 40.9 34.2 39.7 34.5 38.8 C34.8 37.8 35.5 37.3 36.2 37.35 C37.1 37.4 37.75 38.1 37.8 39.1 C37.85 40.1 37.5 41 37.0 41.6 L37.0 42.4 L35.0 42.4 Z"/>'
            '<path d="M34.6 40.9 L35.3 41.7 L36.9 41.7 L37.5 40.8 L38.0 42.0 C39.3 42.4 40.0 43.0 40.2 44.3 C40.5 46.2 40.7 48.0 40.35 49.2 C40.1 49.9 39.5 50.2 39.1 50.1 C39.3 52.4 39.75 54.6 40.1 56.9 L38.2 57.3 L38.35 59.5 L39.0 60 L37.1 60 L36.7 57.3 L36.3 53.9 L35.6 57.2 L34.9 60 L33.2 60 L33.8 59.4 L34.0 57.1 L32.3 56.6 C32.9 54.2 33.2 51.8 33.15 49.4 L32.9 47.4 L32.75 50.9 C32.7 51.9 31.9 52.0 31.8 51.0 C31.65 48.6 31.7 46.0 32.0 44.4 C32.25 43.1 33.0 42.4 34.1 42.0 Z"/></g>' % ink)


DEFS = '''<defs>
<radialGradient id="night" cx="54" cy="46" r="62" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#1d3a48"/><stop offset=".5" stop-color="#0d1c27"/><stop offset="1" stop-color="#04080d"/></radialGradient>
<radialGradient id="lamp" cx="36" cy="50" r="44" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#ffa04a" stop-opacity=".46"/><stop offset=".45" stop-color="#d9601c" stop-opacity=".16"/><stop offset="1" stop-color="#d9601c" stop-opacity="0"/></radialGradient>
<linearGradient id="lit" x1="54" y1="22" x2="54" y2="86" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#fff3d2"/><stop offset=".45" stop-color="#f3c878"/><stop offset="1" stop-color="#c98a3a"/></linearGradient>
<linearGradient id="dark" x1="54" y1="22" x2="54" y2="86" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#d9a552"/><stop offset=".5" stop-color="#9a6526"/><stop offset="1" stop-color="#5e3a17"/></linearGradient>
<filter id="wide" x="-3" y="-6" width="7" height="13"><feGaussianBlur stdDeviation="3.4"/></filter>
<filter id="near" x="-2" y="-4" width="5" height="9"><feGaussianBlur stdDeviation="1.1"/></filter>
<filter id="shade" x="-.5" y="-.5" width="2" height="2"><feGaussianBlur stdDeviation="1.3"/></filter>
<linearGradient id="door" x1="0" y1="24" x2="0" y2="60" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#ffdc9a"/><stop offset=".55" stop-color="#fff6df"/><stop offset="1" stop-color="#ffe3a8"/></linearGradient>
<linearGradient id="mirror" x1="0" y1="60" x2="0" y2="86" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#ffcf7e"/><stop offset=".5" stop-color="#f0a048"/><stop offset=".8" stop-color="#c86f28" stop-opacity=".8"/><stop offset="1" stop-color="#8a4216" stop-opacity="0"/></linearGradient>
<linearGradient id="ground" x1="0" y1="58" x2="0" y2="64" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#010407" stop-opacity=".45"/></linearGradient>
<filter id="wave" x="-.4" y="-.1" width="1.8" height="1.2"><feTurbulence type="fractalNoise" baseFrequency="0.05 0.55" numOctaves="2" seed="17"/><feDisplacementMap in="SourceGraphic" scale="4.2" xChannelSelector="R" yChannelSelector="B"/></filter>
<filter id="spill" x="-2" y="-1" width="5" height="3"><feGaussianBlur stdDeviation="5"/></filter>
<linearGradient id="gone" x1="0" y1="60" x2="0" y2="84" gradientUnits="userSpaceOnUse"><stop offset=".35" stop-color="#fff"/><stop offset=".95" stop-color="#000"/></linearGradient><mask id="fade"><rect width="108" height="108" fill="url(#gone)"/></mask></defs>'''


def back():
    rng = random.Random(317)
    o = ['<rect width="108" height="108" fill="url(#night)"/><rect width="108" height="108" fill="url(#lamp)"/><rect y="58" width="108" height="50" fill="url(#ground)"/>']
    for i in range(46):                   # rain, far and near
        x, y, l = rng.uniform(0, 112), rng.uniform(-6, 104), rng.uniform(4, 13)
        o.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#a9d3e6" stroke-width="%.2f" opacity="%.2f"/>' % (x, y, x - l * .16, y + l, rng.uniform(.18, .42), rng.uniform(.07, .22)))
    return "".join(o)


def door(light, mirror, dark, soft=True):
    l, r, top, wet, end = DOOR
    box = lambda y0, y1, fill, more="": '<rect x="%s" y="%s" width="%s" height="%s" fill="%s" %s/>' % (l, y0, r - l, y1 - y0, fill, more)
    o = [box(top, end, "#ff9a3c", 'opacity=".55" filter="url(#spill)"')] if soft else []
    if soft:                              # the wet stone gives the door back, broken by the rain; and the person too
        o.append('<g filter="url(#wave)">%s<g mask="url(#fade)"><g transform="translate(0 120) scale(1 -1)" opacity=".8">%s</g></g></g>' % (box(wet, end, mirror), person(dark)))
        return "".join(o) + box(top, wet, light) + person(dark)
    # in one colour the person is a hole in the door
    return ('<mask id="hole"><rect width="108" height="108" fill="#fff"/>%s</mask><g mask="url(#hole)">%s</g>' % (person("#000"), box(top, wet, light))
            + "".join(box(wet + .9 + i * 3.5, wet + 3.4 + i * 3.5, light, 'opacity="%.2f"' % (1 - i * .09)) for i in range(7)))


def front(ink=None):
    """ink: one colour for everything, as Android's one-colour icons want it."""
    hands = [hand(*h) for h in HANDS]
    if ink:
        return door(ink, ink, ink, False) + ticks(ink, ink, False) + "".join('<path d="%s" fill="%s" stroke="%s" stroke-width=".3"/>' % (d, ink, ink) for h in hands for d in h)
    o = [ticks("#cfe3ea", "#ffe2b0"), door("url(#door)", "url(#mirror)", "#0a0d10")]
    rng = random.Random(3)
    marks = []
    for h in hands[::-1]:
        o.append('<g transform="translate(.6 1.6)" filter="url(#shade)" opacity=".8">%s</g>' % "".join('<path d="%s" fill="#000"/>' % d for d in h))
        for k, d in enumerate(h):         # the light comes from the door behind and from above
            o.append('<path d="%s" fill="url(#%s)"/>' % (d, "lit" if k == 0 else "dark"))
    for deg, long, wide in HANDS:
        c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
        for i in range(24):               # fine scratches along the metal
            a, off, l = rng.uniform(6, long * .85), rng.uniform(-.45, .45) * wide, rng.uniform(1.5, 6)
            (x, y), (x1, y1) = at(deg, a), at(deg, a + l)
            marks.append('<line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="%s" stroke-width=".13" opacity="%.2f"/>' % (x + off * c, y + off * s, x1 + off * c + rng.uniform(-.3, .3), y1 + off * s, rng.choice(("#3a220b", "#fff6dc")), rng.uniform(.15, .5)))
        for i in range(8):                # rain on it
            a, off, q = rng.uniform(9, long * .8), rng.uniform(-.34, .34) * wide, rng.uniform(.26, .66)
            x, y = at(deg, a)
            x, y = x + off * c, y + off * s
            marks.append('<ellipse cx="%.2f" cy="%.2f" rx="%.2f" ry="%.2f" fill="#2a1a0c" opacity=".5"/><ellipse cx="%.2f" cy="%.2f" rx="%.2f" ry="%.2f" fill="#ffe0a4" opacity=".6"/><circle cx="%.2f" cy="%.2f" r="%.2f" fill="#fff"/>'
                         % (x, y + q * .22, q, q * 1.2, x, y, q * .86, q * 1.02, x + q * .3, y - q * .42, q * .24))
    o.append('<clipPath id="metal"><path d="%s"/></clipPath><g clip-path="url(#metal)">%s</g>' % (" ".join(d for h in hands for d in h), "".join(marks)))
    pin = '<circle cx="%s" cy="%s" ' % (AX, AY)
    o.append(pin + 'r="4.3" fill="#000" opacity=".55" filter="url(#shade)"/>' + pin + 'r="3.7" fill="url(#dark)"/>' + pin + 'r="3.0" fill="url(#lit)"/>' + pin + 'r="1.1" fill="#2a1a0c"/>')
    return "".join(o)


def svg(inner, box="0 0 108 108", extra=""):
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s">%s%s%s</svg>' % (box, DEFS, extra, inner)


if __name__ == "__main__":
    to = sys.argv[1].rstrip("/") + "/"
    clip = '<clipPath id="c"><rect x="18" y="18" width="72" height="72" rx="14"/></clipPath>'
    for name, text in {"back": svg(back()), "front": svg(front()), "mono": svg(front("#ffffff")), "icon": svg('<g clip-path="url(#c)">%s</g>' % (back() + front()), "18 18 72 72", clip),
                       "square": svg(back() + front(), "18 18 72 72")}.items():
        open(to + name + ".svg", "w").write(text)
