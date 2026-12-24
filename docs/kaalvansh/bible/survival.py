#!/usr/bin/env python3
"""The 720 levels as nights of survival (chapter 58). Kalapur 1 to 25 is written by hand, the rest is worked out from each
land's sky: people, places, minutes, the three waves, what to wear, what still stands at the end. Same input, same output."""
import random
import levels
# land: (first wave, second wave, great storm, wear, good shelters, who else is dangerous)
SKY = {
 "Kalapur": ("steady rain|cold drizzle with wind|warm rain, slippery roofs", "the drains come up|gusts that lift tin roofs|harbour fog", "a storm flood through the lanes|a gale from the sea|a cloudburst with lightning", "raincoat, hood, rubber boots", "upper rooms, stone stair halls, the godown", "robbers, torn wires, the Stopped"),
 "Himavat": ("snowfall|frost after rain|wind on the ridge", "a white-out|avalanches|ice that breaks", "a blizzard of an hour", "wool, padded coat, ice boots, gloves", "caves, snow holes, a rope hut", "wolves, cracks in the ice, the Stopped"),
 "Al Sahra": ("a cold clear night|sand in the wind", "a sandstorm|a flash flood in the dry river", "a wall of sand and frost behind it", "face cloth, long coat, closed boots", "stone houses, buried halls, a dug hole", "quicksand, raiders on sledges, the Stopped"),
 "The Salt Stair": ("salt wind|burning white fog", "crusts that break|a salt storm", "a gale that blinds", "glasses, wrapped hands, smooth coat", "salt caves, a stranded ship", "breaking steps, thirst, the Stopped"),
 "Nilambur Deep": ("warm rain|river fog", "the rivers rise|whirlpools", "a flood wave through the roots", "light clothes, bare or rubber feet, swim bag", "tree houses, tied houseboats", "currents, water snakes, boat robbers"),
 "The Frozen Fall": ("spray that freezes|black ice", "icicles that drop|the river breaks through", "the fall comes down", "waxed coat, ice boots, helmet", "behind the fall, ice halls", "slides, cold water, the Stopped"),
 "Highmere": ("dry frost|snow drift", "the lake ice cracks|a cold that stops engines", "the great cold", "fur, two layers, warm gloves", "railway cars, the hotel, a shared fire", "wolves, thin ice, train robbers"),
 "The Ashfall Rift": ("ash fall|hot wind", "gas pockets|glowing cracks", "a rain of stones", "mask, helmet, thick soles", "lava tubes, stone towers", "gas, breaking ground, the Stopped"),
 "Port Verona": ("cold mist|high water", "the canals rise|rotten floors give way", "the lagoon takes the lower town", "waxed cloak, high boots, mask", "upper halls, bell towers", "duels, false guides, dark water"),
 "The Glass Canyon": ("sharp dust|blinding light", "panes that burst|slides of glass", "a storm of splinters", "leather, glasses, thick gloves", "old mine rooms", "cuts, false reflections, the Stopped"),
 "Cielo Roto": ("wind between the towers|clouds from below", "cables that tear|hail", "a storm that swings the city", "belt with a hook, wind jacket", "inner rooms, lift shafts", "falls, cable robbers"),
 "The Hanging Forest": ("dripping fog|swaying roots", "branches that break|a swarm", "the forest lets go", "hooks, gloves, net shirt", "hollow trunks, nests", "falls, wasps, the Stopped"),
 "Oranthe": ("a sweet heavy mist|warm still air", "pollen that makes tired|gardens that close", "a night of thorns", "cloth over the mouth, long sleeves", "glass houses, the old well", "sleep, silent hunters"),
 "The Rust Plain": ("red rain|dry lightning", "scrap that flies|magnet storms", "a storm of iron", "no metal, thick coat, boots", "buried trains, concrete pipes", "iron traps, raiders, the Stopped"),
 "The Quiet Yards": ("lamp smoke|cold without wind", "trains without drivers|smoke that takes the air", "all wagons roll", "wet cloth, reflecting band, warm coat", "signal cabins, sleeping cars", "trains, the lost, the Stopped"),
 "The Drowned Shelf": ("cold spray|mud that holds", "the tide comes back|wrecks that tip over", "the sea returns", "high boots, float vest", "high wrecks, the old bridge", "tide, mud, wreck robbers"),
 "Shinrai": ("neon rain|cold draught from the trains", "power cuts|streets under water", "a typhoon", "clear coat, dry shoes, umbrella", "stations, towers, bath houses", "trains, falling signs, gangs"),
 "The White Nothing": ("snow without end|no horizon", "wind that wipes tracks out|holes in the snow", "nothing can be seen any more", "white coat, rope, glasses", "a hole of your own, the lost station", "getting lost, the Stopped"),
 "The Twelfth Hour": ("no weather at all|shadows that come late", "hours that race|cold from the clocks", "time tears", "what you wore on your first night", "rooms that still have a tick", "the Hourless"),
 "The Root Bridge": ("warm fog|soft ground", "roots that move|falling earth", "the bridge turns", "hooks, light clothes", "root rooms", "falls, the Stopped"),
 "Vanagiri": ("green rain|leeches and mud", "trees that walk|a river that changes its bed", "the forest moves on", "long sleeves, light coat, boots", "walking villages, tree rooms", "getting left behind, hunters"),
 "The Storm Wall": ("a head wind|cold rain", "whirlwinds|hail like fists", "the wall itself", "tight coat, helmet, rope", "the eye, stone bunkers", "flying things, the Stopped"),
 "The Tin Coast": ("sea fog|sparks in the wind", "ships that break|oil on fire on the water", "a spring tide", "thick gloves, helmet, wet coat", "cut hulls, crane cabins", "falling steel, scrap gangs"),
 "The Long Way Home": ("old rain|the cold of the first night", "roads that end|every storm once more", "all storms together", "the best you have kept", "shelters that others built", "everything you know already"),
}
# Kalapur, 1 to 25: name | opening film | what is special tonight | what stays
HAND = """The first night|You run over wet roofs, reach for a coat, and time stops. You fall and wake up in the lane|12 people, 8 places. Everybody else is as new as you are|A coat of your own
The clothes line|You wake up in a yard, washing swings above you in the rain|Dry clothes hang only high up. Climb, and everybody sees you|The way over the roofs
The door that opens|A stranger pulls you out of the water and goes away|Most rooms are locked. You have to ask, trade or break in|A key
Two stoves|You wake up beside a stove that has just gone out|Only two stoves burn in the whole lane|Your stove
The lane drowns|The harbour wall breaks while you watch|The water takes the ground floors in the first wave. The last level of the lane|The lower lane stays under water for ever
A ship without a crew|A ship breaks through the pier in front of you|New ground: the docks. Ropes, cranes, waves on the edge|The ship lies there from now on
Low tide|You lie on the mud, boats all around|The sea has gone. It comes back in the second wave|A boat of your own
The cold store|You wake up between hooks and ice|It's colder inside than outside|Gloves
Crane night|A crane drops its load beside you|The best shelters hang on chains. Somebody can lower them|The crane works for you
Tide Office|Lamps search the water, loudspeakers call|Guards arrest whoever carries a gun openly. Few places|A guard's coat, worn once
A hundred sellers|You wake up under a stall, legs everywhere|Everything is for sale, nothing is free. The crowd hides you|The market knows your face
Oil and steam|A pan falls, fire runs over the tarpaulins|Fire warms and kills. Rain puts it out in the second wave|Your place at the noodle stall
The auction|A hall full of coats, one after the other is sold|The warmest coats of the island go to those who pay or steal|A coat with a name
Lights out|All lanterns die at the same moment|A night without light, by ear|A lantern that burns longer
The market sinks|The ground groans while people are still dancing|Holes open all night. Only few places|The market stands a storey lower
Glass towers|You wake up in a lift between two floors|New ground: high houses. Every storey is windier|A place on the 12th floor
The long stair|Forty storeys, one stairwell, no power|Up is dry, and everybody knows it|A lift key
Panes|The first window bursts, then the whole front|Glass rains down. Under a roof or away from the walls|A strong coat
The bank opens|The vault stands open, warm and dry|The best shelter of the island, with one door|The vault stays open
The tower leans|A building bends, you slide along the floor|A house falls in the great storm, and it is announced from the beginning|A new gap between the towers
The hill|You wake up in tall grass under the old fort|New ground: open land, no cover, wind|A tent
Old walls|A gate falls shut behind you|Two camps, one inside, one outside|A gate that listens to you
The well|Somebody lets down a rope|Everything that is warm lies under the ground|The way through the hill
The clock hall|Sixty bells ring, the Stopped turn their heads|They walk already in the second wave|You know how they hear
The last night of Kalapur|The sea draws back, all dogs howl|One team gets through. At the end the other island comes out of the fog|The mountains"""

def nights():
    lands = levels.load(); out = []; at = 0
    for l in lands:
        name = "Kalapur" if l["name"].startswith("Kalapur") else {"The Himavat crossing": "Himavat"}.get(l["name"], l["name"])
        assert name in SKY, name
        a, b, c, wear, stand, more = SKY[name]
        crossing = len(l["m"]) in (15, 18, 16)
        for j, (title, _) in enumerate(l["m"]):
            at += 1; r = random.Random(at * 7919)
            last = j == len(l["m"]) - 1
            if at <= 5: people, places, mins = [(12, 8, 8), (16, 8, 9), (20, 10, 10), (24, 12, 11), (30, 15, 12)][at - 1]
            else:
                share = j / max(len(l["m"]) - 1, 1)
                people = 50; places = round((25 - 10 * share) if at <= 25 else (20 - 10 * share)); mins = 15 + round(5 * min(share * 2, 1)) if at <= 25 else 20
                if at % 5 == 0: places = 8
                if last: places, mins = 4, 25
            hand = HAND.split("\n")[at - 1].split("|") if at <= 25 else None
            out.append(dict(n=at, land=l["name"], title=hand[0] if hand else title, hand=hand, people=people, places=places, mins=mins, last=last,
                first=r.choice(a.split("|")), second=r.choice(b.split("|")), storm=r.choice(c.split("|")), wear=wear, stand=stand, more=more, crossing=crossing))
    return out

def rows(d):
    x = []
    if d["hand"]: x += [("How it starts", d["hand"][1]), ("Special tonight", d["hand"][2]), ("What stays", d["hand"][3])]
    team = " (one team, or 4 people playing alone)" if d["last"] else ""
    x += [("People, places, time", f"{d['people']} people, {d['places']} places{team}, about {d['mins']} minutes"),
          ("First wave", d["first"]), ("Second wave", d["second"]), ("Great storm", d["storm"]), ("Wear", d["wear"]), ("What stands longest", d["stand"]), ("Also dangerous", d["more"])]
    return x

if __name__ == "__main__":
    N = nights(); assert len(N) == 720 and len(HAND.split("\n")) == 25
    assert all(0 < d["places"] < d["people"] for d in N)
    assert len({d["title"] for d in N}) == 720, "double title"
    tries = sum(d["people"] / d["places"] for d in N); hours = sum(d["people"] / d["places"] * d["mins"] for d in N) / 60
    k = [d for d in N if d["n"] <= 25]
    print(f"an average player: {tries:.0f} nights, {hours:.0f} hours for all 720; Kalapur: {sum(d['people']/d['places'] for d in k):.0f} nights, {sum(d['people']/d['places']*d['mins'] for d in k)/60:.0f} hours")
