"""The first lane as numbers. Proves it can be walked, climbed, drained and lit, then writes chapter 47.
x runs uphill from the harbour (0) to the tram steps (120). Heights are metres above low tide."""
from pathlib import Path
import html, math
SLOPE, FOOT, W, STOREY = .025, 2.4, 3.2, 3.0
FLOOD, AFTER = 3.2, 2.9                      # first episode at its highest; the water that stays for ever
STEPS, RISE, STEP0, END = 24, .167, 103, 120           # the tram steps
st = lambda x: FOOT + SLOPE * min(x, STEP0) + STEPS * RISE * max(0, x - STEP0) / (END - STEP0)
NEAR, MID, MAX_NEAR, MAX_MID = 8, 45, 5, 9             # versions of a house by distance, and how many one picture may hold
DEPTH = dict(N1=6,N2=8,N3=9,N4=9,N5=9,N6=7,N7=10,N8=14,S1=8,S2=9,S3=8,S4=9,S5=10,S6=8)
# between the plots: name, side, x0, x1, depth, height above its ground, what
GAPS = [("Crab Alley","N",13,14.2,9,0,"Open to the sky, leads to the back court"),("Pump court","N",40,52,9,0,"Stone floor, pump, drain grate, stairs to the back"),("Chalk wall","N",69,90,.46,4.2,"Old brick, 46 cm thick, no opening. Behind it the dyers' yard, 10 m deep"),
("Steps, north wall","N",103,120,.5,4,"Holds the ground of the tram street. Two closed shutters, a fig growing from a crack"),("Needle Alley","S",18,19.4,9,0,"Bicycle marks on both walls"),("Drain Alley","S",47,48.6,10,0,"Grate to the undercity"),
("Burnt house","S",59,78,11,None,"No roof, walls up to 12.0 m, stairs that end in the air, a tree inside"),("Godown","S",78,96,14,None,"Iron doors, roof at 15.6 m with a water tank"),("Cart stand","S",96,103,8,.9,"Open ground behind a low wall. Six hand carts, a neem tree, rope swing. First cover below the steps"),("Steps, south wall","S",103,120,.5,4,"Same wall, with a rail and a strip where bicycles are pushed")]
# D'Souza Building, top floor: name, x0, x1 (inside), all 3.4 m from north to south
TOP = [("Stairs",14.43,17.67),("3-A, yours",17.9,22.1),("3-B",22.22,25.32),("Hidden space",25.55,26.65)]
# id, side, x0, x1, storeys, plinth, who, what, enter in step 1
P = [
("N1","N",0,7,2,.9,"Shanta, weighs fish","Scales in front, one room behind, one above. Everything hangs from hooks because of the water",0),
("N2","N",7,13,2,.6,"Old Hari, nets","Net loft. Rope, cork floats, a hatch over the water side",0),
("N3","N",14.2,27,4,.45,"Mrs D'Souza, landlady","**D'Souza Building.** Farid's tea stall, stair hall with the telephone box, flats 1-A to 3-B. You live in 3-A",1),
("N4","N",27,33,2,.45,"Rukmini, tailor","Shop below, two rooms above, tin roof with a patch from another house",1),
("N5","N",33,40,3,.45,"Dr Sen","Clinic, waiting bench, medicine cupboard, home above",0),
("N6","N",52,60,2,.45,"Baba Kale, watch mender","Stall with 60 clocks open to the court, one room above",1),
("N7","N",60,69,3,.45,"The dyers, family of six","Vats behind, wet cloth over the yard, blue hands",0),
("N8","N",90,103,4,.45,"Forty lodgers","**Lal Chawl.** Galleries around a yard, one tap for each floor, the auto driver sleeps here",0),
("S1","S",0,9,1,.1,"Boat mender","Open shed. It's meant to flood: the floor is a slipway",0),
("S2","S",9,18,3,.6,"The porter, his mother","Flour mill below. White dust on the sill that keeps every hand print",0),
("S3","S",19.4,28,3,.45,"Flower seller, two sisters","Buckets in the doorway, jasmine on the stairs. Opposite your window",1),
("S4","S",28,37,3,.45,"Mr Bharucha, pawn shop","Iron door, a counter with a grille, a store of other people's lives",1),
("S5","S",37,47,4,.45,"Ration shop, a teacher above","Sacks, scale, a blackboard on the third floor",0),
("S6","S",48.6,59,3,.45,"Radio repair, lodging house","Aerials on the roof. Voices of stations that no longer exist",1),
]
H = {p[0]: p for p in P}; mid = lambda i: (H[i][2] + H[i][3]) / 2
floor = lambda i: st(mid(i)) + H[i][5]; roof = lambda i: floor(i) + H[i][4] * STOREY
R = {i: roof(i) for i in H}; R["wing"] = roof("N3") - STOREY; R["burnt"] = 12.0; R["godown"] = 15.6; R["court"] = st(24); R["window"] = floor("N3") + 3 * STOREY + .9
# from, to, gap, how
WAY = [("window","wing",.4,"out of the back window, 2.5 m along a ledge 40 cm wide, then onto the roof of the wing"),("wing","N4",.0,"jump"),("N4","court",.0,"pipe"),
("court","N5",.0,"ladder"),("N5","S4",W,"plank"),("S4","S5",.0,"ladder"),("S5","S6",1.6,"jump"),("S6","burnt",.3,"jump"),("burnt","godown",.0,"pipe")]
def seen(lo, hi, fov=80):
    """The most houses one picture can hold between two distances, tried from every 2 m of the lane in 18 directions."""
    B = [(p[2], p[3], 1 if p[1] == "N" else -1, DEPTH[p[0]]) for p in P] + [(g[2], g[3], -1, g[4]) for g in GAPS if g[0] in ("Burnt house", "Godown")]; best = 0
    for x in range(0, STEP0 + 1, 2):
        for y in (-1, 0, 1):
            c = []
            for a, b, s, d in B:
                r = math.hypot(max(a - x, 0, x - b), W / 2 - s * y)
                if lo <= r < hi: c.append([math.degrees(math.atan2(s * W / 2 - y, a + (b - a) * k / 20 - x)) for k in range(21)])
            best = max(best, *(sum(any(abs((q - t + 180) % 360 - 180) <= fov / 2 for q in e) for e in c) for t in range(0, 360, 20)))
    return best
def check():
    assert set(DEPTH) == set(H) and abs(st(STEP0 + 1e-6) - (FOOT + SLOPE * STEP0)) < .01 and all(a[2] < b[1] for a, b in zip(TOP, TOP[1:]))
    assert abs(TOP[1][2] - TOP[1][1] - 4.2) < .01 and abs(TOP[3][2] - TOP[3][1] - 1.1) < .01 and R["wing"] <= R["window"]
    for s in "NS":                                     # every metre of both sides belongs to something
        q = sorted([(p[2], p[3]) for p in P if p[1] == s] + [(g[2], g[3]) for g in GAPS if g[1] == s])
        assert q[0][0] == 0 and q[-1][1] == END and all(abs(a[1] - b[0]) < .01 for a, b in zip(q, q[1:])), (s, q)
    n, m = seen(0, NEAR), seen(NEAR, MID); assert n <= MAX_NEAR and m <= MAX_MID, (n, m)
    real = [x for x in range(END) if not any(l[3] and abs(l[0] - x) <= l[4] for l in L)]; assert real == list(range(78, 87)), real
    assert len(P) == 14 and sum(p[8] for p in P) == 6
    for s in "NS":
        q = sorted(p for p in P if p[1] == s); q.sort(key=lambda p: p[2])
        assert all(a[3] <= b[2] for a, b in zip(q, q[1:])), "plots overlap"
    for a, b, g, how in WAY:
        d = R[b] - R[a]
        if how == "jump": assert g <= 2.5 and -3 <= d <= 1.2, (a, b, d)
        if how == "plank": assert g <= 5 and abs(d) <= .6, (a, b, d)
    assert R["wing"] - R["window"] <= 1.2 and R["window"] - R["wing"] <= 3
    for i in H:
        if i != "S1": assert floor(i) > FLOOD, (i, floor(i))
    # drain: cloudburst 60 mm/h over 120 x 40 m, channel 0.35 x 0.30 m, Manning 0.015
    q = .9 * .06 / 3600 * 120 * 40; a, r = .105, .105 / .95; cap = a * r ** (2/3) * SLOPE ** .5 / .015
    assert cap > 2 * q; n = 17; rise = STOREY / n * 1000; assert 160 <= rise <= 190
    seg = [(x, sum(1 for l in L if l[3] and l[0] - l[4] < x + 8 and l[0] + l[4] > x)) for x in range(0, 120, 8)]
    assert max(c for _, c in seg) <= 8, seg
    ex = sorted(e[0] for e in EX); assert max(b - a for a, b in zip([0] + ex, ex + [120])) <= 60
    dark = [x for x in range(0, 120) if not any(abs(l[0] - x) <= 9 for l in L)]
    assert not dark, dark
    return dict(q=q, cap=cap, rise=rise, seg=max(c for _, c in seg), wet0=FLOOD-FOOT, dry=(FLOOD-FOOT)/SLOPE, after=(AFTER-FOOT)/SLOPE)
# x, side, lamp, real light, reach m, wire from, why
L = [
(3,"N","Bulb under the fish scales",1,5,"N1","She closes last"),
(6,"S","Welding lamp, off. Sparks at 1:40",0,6,"S1","He works when the tide is out"),
(12,"N","Harbour light, green, sweeps every 9 s",1,9,"harbour line","Boats"),
(16,"N","Oil lamp in the tea stall",1,6,"none","Farid doesn't trust the wire"),
(18,"N","Tube in the stair hall, buzzes",1,6,"N3","Rent includes it"),
(23,"S","Bulb over the flower buckets, red paper shade",1,5,"S3","Flowers sell better in it"),
(30,"N","Tube over the sewing machine, dips when it starts",1,6,"N4","Rukmini works till two"),
(34,"S","Window behind a grille, no real light",0,0,"S4","He sleeps with it on"),
(37,"N","Green clinic sign",1,5,"N5","Always lit"),
(46,"N","Sodium street lamp on the court",1,12,"city line","The only one the city repairs"),
(54,"N","Sixty small glows: watch dials, no real light",0,0,"none","Radium paint, invented"),
(55,"N","Bulb on a bendable arm",1,4,"N6","Baba Kale's eyes"),
(57,"S","Radio dial and a blue tube upstairs",1,5,"S6","Someone is always listening"),
(66,"N","Fire under a dye vat",1,6,"none","Blue needs heat"),
(74,"S","Lodger's candle in the burnt house",1,3,"none","Somebody who shouldn't be there"),
(82,"N","None on this wall. Moon and wet stone only",0,8,"–","Darkness has a reason: the chalk door"),
(95,"N","Four gallery bulbs, two broken, one real light",1,8,"N8","Shared by forty people"),
(104,"S","White lamp at the foot of the steps",1,10,"tram line","Goes out when a tram takes the power"),
(116,"S","Tram headlight from the street above, every 6 minutes",1,12,"tram","Long shadows run down the lane"),
(119,"N","Bulb at the tram stop, top of the steps",1,6,"tram line","Someone always waits there"),
]
EX = [(0,"Water steps and the boat shed","By boat or over the mud"),(13.6,"Crab Alley, 1.2 m wide, to the back court","On foot, one at a time"),(18.7,"Needle Alley, 1.4 m wide, to the fish hall road","Bicycle fits"),
(46,"The pump court, 12 × 9 m, stairs to the back","Crowd, cover, five views"),(47.8,"Drain Alley, 1.6 m, grate to the undercity","Opens after level 5"),(68,"The burnt house, open to the back lane","Climb or squeeze"),(110,"The tram steps, 24 steps up to the tram street","Tram, road, light")]
if __name__ == "__main__":
    c = check(); print(c); 
    sx = lambda x: 20 + x * 6.2
    s = [f'<rect x="20" y="118" width="{120*6.2}" height="{W*8}" fill="#1b3a3f"/>', f'<rect x="20" y="118" width="{c["after"]*6.2}" height="{W*8}" fill="#2b6f8a"/>', f'<rect x="{sx(40)}" y="58" width="{12*6.2}" height="60" fill="#1b3a3f"/>']
    tx = lambda x, y, w, z=11, col="#f5ecd9": f'<text x="{x:.0f}" y="{y}" font-size="{z}" fill="{col}" text-anchor="middle">{html.escape(w)}</text>'
    for i, sd, a, b, n, pl, who, what, e in P:
        y = 58 if sd == "N" else 144; s += [f'<rect x="{sx(a):.0f}" y="{y}" width="{(b-a)*6.2-1.5:.0f}" height="59" fill="{"#f2b04a" if e else "none"}" fill-opacity=".22" stroke="{"#f2b04a" if e else "#58c4bb"}" stroke-width="1.5"/>', tx(sx((a+b)/2), y+26, i, 13), tx(sx((a+b)/2), y+43, f"{n} fl", 10, "#b9c9c4")]
    s += [tx(sx(46), 92, "pump court", 11), tx(sx(79.5), 92, "chalk wall", 11), tx(sx(68), 178, "burnt house", 11), tx(sx(87), 178, "godown", 11), tx(sx(112), 134, "tram steps", 11), tx(sx(9), 134, "stays water", 10), tx(60, 30, "harbour", 11, "#58c4bb"), tx(720, 30, "uphill", 11, "#58c4bb")]
    s += [f'<circle cx="{sx(l[0]):.0f}" cy="{122 if l[1]=="N" else 140}" r="3.2" fill="#f2b04a"/>' for l in L if l[3]]
    s += [f'<rect x="{sx(78):.0f}" y="144" width="{18*6.2:.0f}" height="59" fill="none" stroke="#58c4bb" stroke-dasharray="4 4"/>']
    o = ["# 47. The first lane, measured", "", "Everything in step 1 happens here. The numbers live in `bible/lane.py`, which refuses to write this page if a jump is too far, a floor would drown, a drain is too small or a place has no light.", "",
    "```svg", f'<svg viewBox="0 0 790 215" role="img" aria-label="Plan of the first lane: 14 plots on both sides of a street of 120 metres" style="background:#0a1f22;border-radius:10px;width:100%;min-width:640px">{"".join(s)}</svg>', "```", "", "*Yellow: can be entered in step 1. Dots: lamps. Left end: the harbour.*", "",
    "## The ground", "| Fact | Value |", "|---|---|", f"| Length and width | 120 m, {W} m wide, down to 2.1 m at the pawn shop's steps |", f"| Slope | 1 in 40 from the harbour, foot {st(0):.1f} m, to the tram steps at {STEP0} m, {st(STEP0):.2f} m above low tide |", f"| Tram steps | {STEPS} steps, {RISE*1000:.0f} mm high, 350 mm deep, in three flights of 8 with two landings of 4.3 m. A strip for bicycles on the south side |", f"| Tram street | {st(END):.2f} m above low tide. It crosses at the top. The stop with its bench is at 122 m |", "| Paving | Stone slabs to 40 m, then patched concrete, then old tram setts |", f"| Drain | South side, 35 × 30 cm. A cloudburst brings {c['q']*1000:.0f} litres a second, it can carry {c['cap']*1000:.0f}. It backs up when the tide stands above 2.1 m |",
    f"| Highest flood, first episode | {FLOOD} m: {c['wet0']*100:.0f} cm at the foot, dry from {c['dry']:.0f} m on. All living floors stay above it |", f"| Water that stays afterwards | {AFTER} m: the first {c['after']:.0f} m become a landing for boats |", f"| Stairs | 17 steps for each floor, {c['rise']:.0f} mm high, 250 mm deep |", "",
    "**So on day one:** stone below 3.3 m is laid to survive water, ground floors near the foot have hooks and high shelves, doors there open outward, and S1 is a slipway. The flood then needs no rebuilding.", "",
    "## The fourteen plots", "| Plot | Metres | Deep | Floors | Who | What it is | Step 1 |", "|---|---|---|---|---|---|---|"]
    o += [f"| **{i}** | {a:g}–{b:g} | {DEPTH[i]} m | {n} | {who} | {what} | {'Enter' if e else 'Front, and 2 m behind each opening'} |" for i, sd, a, b, n, pl, who, what, e in P]
    o += ["", "**Between them.** Every metre of both sides belongs to something:", "", "| Place | Side | Metres | Deep | What it is |", "|---|---|---|---|---|"] + [f"| {n} | {s} | {a:g}–{b:g} | {d:g} m{f', {h:g} m high' if h else ''} | {w} |" for n, s, a, b, d, h, w in GAPS]
    o += ["", "**The back court** lies behind N3 and N4: from 14.2 to 40 m, 7 m deep, its floor at 3.0 m above low tide. The yard inside the corner of N3 opens into it. Crab Alley and the stairs of the pump court lead there.", "",
    "**What a house must hold:** the six you enter have at least 6 hiding places, 2 ways out and 1 person's day. The eight fronts have at least 2 hiding places you can reach from the street or the roof, 1 person seen or heard at work, and 1 way past or over them. That makes at least 52 hiding places in the lane.", "",
    "## D'Souza Building, from above", "The house is an **L**. The front part runs along the lane, 3.86 m deep with its walls, four floors. The wing goes back from it at the east end, from 22.3 to 27 m, 5.14 m deep, three floors. In the corner is a small yard, open to the back court. So a room of 3.4 m has a window on the lane and one at the back.", "",
    "| Top floor, from west to east | Metres | Wide |", "|---|---|---|"] + [f"| {n} | {a:g}–{b:g} | {b-a:.1f} m |" for n, a, b in TOP] + ["",
    f"- **Height:** the floor of 3-A is {R['window']-.9:.1f} m above low tide, {R['window']-.9-st(20):.1f} m above the lane. The wing's roof ends at the same height.", "- **Roof:** tin on rafters. It falls from the back, 2.85 m inside, to 2.1 m at the lane. The bed stands below the low side.", "- **Wing's roof:** tin with a fall of 1 in 12 to the yard. On its north edge two boards to walk on.", "", "Around the lane, up to 250 × 200 m: roofs you can walk on in the nearest row, outlines behind. The far city is a picture with moving lights.", "",
    "## Every lamp, its wire and its reason", "| At | Side | Lamp | Wire | Why it's there |", "|---|---|---|---|---|"] + [f"| {x} m | {sd} | {n} | {w} | {y} |" for x, sd, n, r, d, w, y in L]
    o += ["", "**One place is dark on purpose:** from 78 to 86 m no real lamp reaches the ground. The rule that faces can be read at 4 m doesn't hold there. It holds everywhere else, and the script checks it.", "", f"No 8 m piece of the lane gets more than {c['seg']} real lights, and the engine allows 8 of each kind. On weak phones the four nearest are real and the others are painted into the walls.", "",
    "## The way over the roofs", "| From | To | How | Up or down |", "|---|---|---|---|"]
    nm = {"window":"Your back window","wing":"Back wing of N3","court":"Back court, Farid's fire","burnt":"Top of the burnt wall","godown":"Godown roof, water tank"}
    o += [f"| {nm.get(a,a+' roof')} | {nm.get(b,b+' roof')} | {how}{f', {g:g} m gap' if g and how in ('jump','plank') else ''} | {R[b]-R[a]:+.1f} m |" for a, b, g, how in WAY]
    o += ["", "The **godown roof** is the edge from which the player sees the city and the sea, and the space behind its tank is the first dry corner. A second way to it runs through the burnt house from the street, for those who can't or won't climb.", "",
    "## Seven ways out", "| At | Way | Fits |", "|---|---|---|"] + [f"| {x:g} m | {n} | {f} |" for x, n, f in EX]
    o += ["", "## Where levels 1 to 5 take place", "| Level | Scene | Exact place |", "|---|---|---|",
    "| 1 | Phone, board, past | N3, flat 3-A, third board from the lane window |", "| 1 | Farid's fire | Back court behind N3 and N4, under a tarpaulin at 24 m |", "| 1 | The operator's slip | Telephone box, N3 stair hall |", "| 1 | The wrong clock | N6, second shelf, left |", "| 1 | The man with your face | S3, top floor window, across the lane and 3 m lower. He looks up at you |",
    "| 2 | The bolted room | N3, flat 3-B |", "| 2 | The newer wall, later your shelter | Between 3-B and the outer wall to N4: 1.1 × 3.4 m |", "| 2 | The porter's memory | S2, flour on the sill |",
    "| 3 | Calendars with the hole | N5, S4, S5, N8 |", "| 3 | Fifty people stop | The pump court |", "| 4 | You, buying flowers | S3, seen from your window |", "| 4 | He waits at the edge | Godown roof |",
    "| 5 | The chalk door | North wall at 82 m, the darkest place in the lane |", "| 5 | The Stopped below | Undercity hall under the court. Grate in Drain Alley is the way back |", "",
    "## Your room, 3-A", "4.2 × 3.4 m, 2.85 m high at the back and 2.1 m at the lane. Door to the stairs in the west, window to the lane in the south (from here you see S3), a second to the back in the north (**the way out in level 1**). The ledge to the wing begins 40 cm from its frame. Boards run east to west, 14 of them, 24 cm wide. Bed under the slope, table, iron stove, washing line, photograph, wardrobe, a wall for the case. A door that's there eleven years ago and not today: east wall, 1.1 m from the window. The hollow board has 9 cm of space below it.", "",
    "## The lane is good when", "| Test | Passes if |", "|---|---|", "| Walk with eyes closed | 4 of 5 people can say from the sound whether they're at the foot, the court or the steps |", "| Black shapes | No two of the 14 outlines are alike |", "| Who lives here? | A stranger guesses the work of 10 of 14 from the front alone |", "| Robbery | From every point there are two ways to run |", "| Rain | After ten minutes water runs in the drain and stands where the numbers say it's low |", "| Bot chase | 200 chases, no one stuck, no place where all are caught |"]
    o += ["", f"**Houses in one picture**, tried from every 2 m in all directions: at most {seen(0,NEAR)} nearer than {NEAR} m and {seen(NEAR,MID)} from there to {MID} m. Chapter 46 pays for exactly that."]
    Path(__file__).with_name("47-first-lane.md").write_text("\n".join(o) + "\n")
