"""Writes chapters 41 (episodes) and 42 (launch suits) from ep.txt and suits6.txt, and 43 (screen drawings)."""
import html
from pathlib import Path
H = Path(__file__).parent; rows = lambda f, n: [p for p in (l.split("|") for l in (H/f).read_text().strip().split("\n")) if len(p) == n or 1/0]
o = ["# 41. The episodes, night by night", "", "Each episode runs for 3 to 5 nights inside one month. Everyone sees the same opening. New players can join at level 1, and those who miss it can play it later as a memory.", "", "**The shape of each:** *signs* for a week, the *first night* turns a rule of the city upside down, the *middle nights* make it personal, the *last night* is one great scene, and then the city keeps the change.", ""]
for n, t, q, s, a, b, c, k, al, mi, ca in rows("ep.txt", 11) + rows("ep2.txt", 11):
    o += [f"## Month {n}: {t}", f"*{q}*", "", "| Part | What happens |", "|---|---|", f"| Signs before | {s} |", f"| First night | {a} |", f"| Middle nights | {b} |", f"| Last night | {c} |", f"| Stays for ever | {k} |", f"| Playing alone | {al} |", f"| Only for you | {mi} |", f"| Care | {ca} |", ""]
o += ["## Months 25 to 60", "Every one has its heart, its great scene and its lasting change fixed now. The night-by-night page of each is written nine months before it runs, so that it can use what players really did and voted. That's on purpose: a city that remembers its players can't have their part written for them.", "", "| Month | Episode | The heart of it | The last night | What stays |", "|---|---|---|---|---|"] + ["| " + " | ".join(r) + " |" for r in rows("ep3.txt", 5)] + ["", "## Before an episode is called ready", "| Part | Check |", "|---|---|", "| Opening | Seen by everyone in the first 3 minutes of their night, also when late |", "| Great scene | Played by 30 testers, 5 times, with 50 bots and with 8 people |", "| Lasting change | Tested for old players, new players, homes in the way, and the map |", "| Memory version | Playable alone, two years later, without the vote |", "| Off switch | The city is whole and logical at every moment in which we stop it |", "| Words | Four languages by native readers |", "| Rewards | Free ones for playing. A suit of the theme in the shop, never needed |", "", "**Order of making:** 1, 2 and 3 before launch. Then 7 and 4, because they are the kindest and need the fewest new places. 6 needs the mountains, so it can't come before the first crossing is built. If the mountains are late, 8 and 9 come first."]
(H/"41-episodes.md").write_text("\n".join(o)+"\n")
o = ["# 42. The six launch suits, stage by stage", "", "Enough detail to make each one without asking. Prices are planning values in coins (1 coin is about ₹1). Stage 1 is yours when you get the suit. Stages 2 to 7 open by deeds, in any order you like to do them, and none can be bought.", ""]
for i, (n, pr, st, cut, mat, jew, mv, ent, ban, gun, we, de, snd, chk) in enumerate(rows("suits6.txt", 14)):
    d = de.split(" / "); assert len(d) == 7, n
    free = pr == "Free"
    o += [f"## {i+1}. {n}", f"*{st}*", "", "| Part | Design |", "|---|---|", f"| How to get it | {'Free for every founding player who finishes level 25' if free else pr + ' coins, directly'} |", f"| Cut | {cut} |", f"| Cloth | {mat} |", f"| Small things | {jew} |", f"| 2 Movement | {mv} |", f"| 3 Entrance | {ent} |", f"| 4 Banner | {ban} |", f"| 5 Gun finish | {gun} |", f"| 6 Weather | {we} |", "| 7 Memory | Your five greatest nights inside the lining, chosen by you |", f"| Sound | {snd} |", f"| Must be tested | {chk} |", "", "**Deeds for stages 2 to 7:** " + " · ".join(d[1:] if free else d[:6]) + "." + ("" if free else f" *One more for those who love it:* {d[6]}. It adds a small mark that only you can see."), ""]
idea = {}
for l in (H/"18-suits.md").read_text().split("\n"):
    c = [x.strip() for x in l.strip("|").split("|")]
    if l.startswith("| ") and len(c) == 4 and c[0].isdigit(): idea[int(c[0])] = (c[1].replace(" ★", ""), c[2], c[3])
assert sorted(idea) == list(range(1, 121))
HOW = {111: "In the shop only after level 100 of the story: 1,499 coins", 119: "Given to everyone who finishes level 720. Never sold", 120: "Given to one champion each season. Never sold"}
o += ["## The other 114, one by one", "Same rules, same 7 stages, 1,499 coins each unless it says otherwise. Two are made each month. The idea of each is in chapter 18; here's everything its maker needs.", ""]
R = rows("suits114.txt", 11); assert [int(r[0]) for r in R] == list(range(7, 121))
for n, st, cl, sm, en, ba, gu, we, de, so, te in R:
    k = int(n); d = de.split(" / "); assert len(d) == 6, n
    o += [f"### {n}. {idea[k][0]}", f"*{st}*", "", "| Part | Design |", "|---|---|", f"| How to get it | {HOW.get(k, '1,499 coins, directly')} |", f"| 1 Cloth | {idea[k][1]}. {cl} |", f"| Small things | {sm} |", f"| 2 Movement | {idea[k][2].lstrip('– ')} |", f"| 3 Entrance | {en} |", f"| 4 Banner | {ba} |", f"| 5 Gun finish | {gu} |", f"| 6 Weather | {we} |", "| 7 Memory | Your five greatest nights inside the lining |", f"| Sound | {so} |", f"| Must be tested | {te} |", "", "**Deeds:** " + " · ".join(d) + ".", ""]
o[0] = "# 42. All 120 suits, stage by stage"; o[2] = "Enough detail to make each one without asking. The first six come at launch. " + o[2].split(". ", 1)[1]
(H/"42-launch-suits.md").write_text("\n".join(o)+"\n")

G, T, I, S, P = "#f2b04a", "#58c4bb", "#f5ecd9", "#b9c9c4", "#0a1f22"
def t(x, y, s, z=13, c=I, a="start", b=0): return f'<text x="{x}" y="{y}" font-size="{z}" fill="{c}" text-anchor="{a}"{" font-weight=\'700\'" if b else ""}>{html.escape(s)}</text>'
def box(x, y, w, h, s="", c=T, f="none", dash=0, r=5): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" stroke="{c}" stroke-width="1.6"{" stroke-dasharray=\'5 4\'" if dash else ""}/>' + (t(x+w/2, y+h/2+4, s, 12.5, I, "middle") if s else "")
def ci(x, y, r, s="", c=T, dash=0): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{c}" stroke-width="1.6"{" stroke-dasharray=\'5 4\'" if dash else ""}/>' + (t(x, y+4, s, 11.5, I, "middle") if s else "")
def ln(x1, y1, x2, y2, c=S, w=1.4): return f'<path d="M{x1} {y1}L{x2} {y2}" stroke="{c}" stroke-width="{w}" fill="none"/>'
def person(x, y, k=1, c=S): return f'<path d="M{x-14*k} {y}q0 {-44*k} {14*k} {-46*k}q{14*k} {2*k} {14*k} {46*k}z" fill="none" stroke="{c}" stroke-width="1.6"/><circle cx="{x}" cy="{y-56*k}" r="{9*k}" fill="none" stroke="{c}" stroke-width="1.6"/>'
SC = [
("Your room, the main menu", "Turn with a finger. What needs you glows softly. Nothing is written until you touch it.",
 ln(0,235,640,235)+ln(120,0,120,235)+ln(520,0,520,235)+box(20,60,80,120,"wardrobe")+box(150,40,130,95,"the board",G)+box(310,35,90,110,"window")+box(425,70,75,165,"door",G)+box(540,150,80,80,"safe")+box(160,185,150,45,"bed: end the night")+box(330,195,40,32,"phone")+box(385,195,30,32,"radio")+person(250,290,.9)),
("On the island, nothing wrong", "The usual state. Two invisible sticks, one button that knows what is near. The clock is your level.",
 ln(0,215,640,215)+box(60,40,130,175)+box(210,75,90,140)+box(430,20,160,195)+person(330,285,1.25,I)+person(380,212,.5)+ci(90,235,38,"move",S,1)+ci(560,235,30,"talk",G)+ci(500,262,17,"")+ci(605,180,17,"")+t(620,28,"3:24",15,G,"end",1)),
("Someone holds you up", "The world slows to half for you both. Four answers around your thumb. Their finger, eyes and breath tell you if they mean it.",
 person(330,270,2,I)+ln(330,170,380,195,I,3)+ln(380,195,368,195,I,3)+"".join(ci(x,y,27,s,G) for x,y,s in((515,215,"give"),(575,160,"bluff"),(585,235,"run"),(500,150,"fight")))+f'<path d="M20 22h{300}" stroke="{G}" stroke-width="5"/>'+t(20,48,"4 seconds, as a burning match",12,S)),
("Trade", "Two open hands. Each puts things in. Both hold for one second to agree. Changing anything lets go.",
 box(40,60,240,130)+box(360,60,240,130)+t(160,48,"mine",14,S,"middle")+t(480,48,"theirs",14,S,"middle")+box(60,85,50,50,"coat")+box(120,85,50,50,"₹300")+box(380,85,50,50,"odd thing",G)+ci(160,242,30,"hold")+ci(480,242,30,"hold")),
("The case wall", "Drag clues, tie threads. A thread that can't be true sags. Holding two clues together compares them.",
 box(30,20,580,215,"",S)+"".join(box(x,y,70,48,s) for x,y,s in((60,40,"tea cup"),(190,60,"ticket"),(330,38,"photo"),(480,70,"ledger"),(110,150,"wet print"),(390,160,"voice")))+ln(130,64,190,82,G)+ln(260,82,330,62,G)+ln(400,62,480,92,G)+f'<path d="M180 174q105 60 210 10" fill="none" stroke="{S}" stroke-dasharray="4 4"/>'+box(230,250,180,34,"I know who it was",G)),
("The past, eight seconds", "The room turns old. A thin ring runs out. You walk, look and listen, but touch nothing.",
 box(100,40,440,200,"",T,"none",1)+person(260,225,1.4,T)+person(360,225,1.4,T)+box(430,100,60,130,"a door",G)+ci(590,45,22,"6",G)+t(320,275,"drag back: hold one moment",13,S,"middle")),
("Accusing", "One face, one reason, two proofs. The button is cold until all four are there.",
 "".join(person(90+i*105,130,1,I if i==2 else S) for i in range(5))+ci(300,95,62,"",G)+box(60,165,150,40,"why: a debt")+box(230,165,120,40,"proof 1")+box(370,165,120,40,"proof 2")+box(510,165,100,40,"say it",G)+t(320,255,"Wrong once: the city believes you, and someone pays",13,S,"middle")),
("The map", "Your own ink. What you haven't walked is blank paper. Slide the edge for floors: under, street, inside, roof.",
 f'<path d="M50 60q90 -45 190 -20t170 10q80 -10 150 40q20 90 -60 130q-120 40 -250 15q-150 20 -200 -40q-30 -60 0 -135z" fill="none" stroke="{I}" stroke-width="1.6"/>'+ln(120,120,300,150)+ln(300,150,420,110)+ln(300,150,330,240)+ci(190,132,6,"",G)+t(200,120,"home",12,G)+box(596,50,26,190)+"".join(t(609,75+i*48,s,11,I,"middle") for i,s in enumerate(("roof","in","street","under")))),
("The wardrobe", "Your mirror. Drag to turn. The small sun, rain and night at the bottom change the light, because clothes are for weather.",
 person(200,270,3.4,I)+"".join(box(350+(i%4)*66,45+(i//4)*66,56,56,"",G if i==1 else T) for i in range(8))+t(350,32,"coats   suits   guns   watch",13,S)+box(350,190,190,44,"warm 4 · dry 3 · quiet 5")+ci(80,265,14,"")+ci(115,265,14,"")+ci(150,265,14,"")),
("The shop", "A quiet street. Nothing flashes. Price in rupees and coins, stage list and what it does not do.",
 person(150,265,2.9,I)+t(330,60,"The Clockmaker",22,G,b=1)+t(330,88,"A coat for the day the clock runs again",13,S)+"".join(ci(342+i*40,122,14,str(i+1)) for i in range(7))+t(330,166,"Stages 2 to 7: only by what you do",13,I)+box(330,190,120,42,"try in rain")+box(465,190,140,42,"1,499 · ₹1,499",G)+t(330,262,"You can give it back within 48 hours, unworn",12,S)),
("Button editor", "Real scene behind. Touch a button and pull. The little range starts at once.",
 ci(90,225,44,"move")+ci(560,220,34,"fire",G)+ci(480,245,24,"aim")+ci(595,150,20,"jump")+ci(530,160,20,"crouch")+box(190,20,260,120)+t(205,45,"size",13,S)+ln(260,41,430,41,T,3)+t(205,72,"see-through",13,S)+ln(290,68,430,68,T,3)+t(205,99,"tap · hold · double",13,I)+t(205,125,"shape   colour   symbol",13,I)+box(190,240,90,34,"undo")+box(300,240,130,34,"try it now",G)),
("The end of a night", "A lamp, a table, what you brought. The newspaper lands. One question for tomorrow.",
 ln(0,200,640,200)+"".join(box(60+i*70,155,54,40,s) for i,s in enumerate(("₹640","coat","key","odd")))+f'<path d="M400 60l170 -18l20 120l-170 18z" fill="none" stroke="{I}" stroke-width="1.6"/>'+t(425,95,"THE NIGHT PAPER",14,I,b=1)+t(428,118,"A robber gave it back",13,S)+t(320,250,"Why was the cup still warm?",19,G,"middle")),
]
o = ["# 43. Drawings of the twelve main screens", "", "Plain sketches of place and order, not of looks. Words inside the frames name things for us; the player sees pictures. Yellow is what the eye should find first.", ""]
for n, why, d in SC:
    o += [f"## {n}", why, "", "```svg", f'<svg viewBox="0 0 640 300" role="img" aria-label="{html.escape(n)}: {html.escape(why)}" style="background:{P};border-radius:10px;width:100%;min-width:560px;max-width:760px">{d}</svg>', "```", ""]
o += ["## The same screens when something is wrong", "| Screen | Empty | Loading | Failed | First time |", "|---|---|---|---|---|",
"| Room | One chair, one lamp | The lamp warms up | The lamp flickers, everything saved still works | Only the phone glows |",
"| Island | Always people | A tram ride with a view | Fog closes in, you're home with the last save | One stranger, one roof |",
"| Hold-up | – | – | Hands drop, nothing moves | The first robber can be talked down |",
"| Trade | \"Nothing to give\" is a gesture | Hands stay open | Both keep their own | Farid trades first, unfairly in your favour |",
"| Case wall | One nail, one thread | Paper turns over | Clues are shown from the phone's memory | One question, two clues |",
"| Map | A torn corner | Ink spreads | Old ink stays | One lane |",
"| Wardrobe | One raincoat on a hook | Cloth outline first | The thing you wore stays | Meera: \"It'll rain.\" |",
"| Shop | – | Shutters half open | Shutter down, honest sentence, no coins lost | Closed until level 5 |",
"| Buttons | – | – | Last good layout | Offered after 10 minutes, never before |",
"| End of night | \"Nothing. And you're home.\" | The kettle boils | \"The paper is late.\" It comes later | The first page is about you |"]
(H/"43-screen-drawings.md").write_text("\n".join(o)+"\n")
