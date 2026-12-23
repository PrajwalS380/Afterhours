class_name KvLanePeople
extends RefCounted
## The ten grown-ups of the first lane (chapters 3, 44 and 47), and their night of 40 minutes.
## Places are (metres uphill from the harbour, metres from the middle of the lane, + = north side). In the world:
## x = metres uphill, z = −(metres from the middle), y = the ground there.
## day: [minute they set out for it, place, what they do]. `body`: age, height (m), how heavy (0 thin … 1 heavy).

const FARID_STALL := Vector2(19.6, 2.9)
const TEA_WALL := Vector2(13.6, 2.3)     ## the bench along Crab Alley
const TEA_CRATE := Vector2(22.2, 1.15)
const TEA_STEP := Vector2(20.9, 1.3)
const STAIR_HALL := Vector2(17.05, 3.2)
const TAILOR := Vector2(30, 3.2)
const CLINIC_BENCH := Vector2(35, 2.6)
const CLINIC := Vector2(37, 3.6)
const WATCH_STALL := Vector2(55, 2.6)
const PUMP := Vector2(46, 5.0)
const NETS := Vector2(10, 2.4)
const FLOWERS := Vector2(23, -2.2)
const PAWN := Vector2(33, -3.4)
const PAWN_DOOR := Vector2(32.5, -1.35)
const RADIO := Vector2(54, -2.6)
const MILL := Vector2(11.6, -2.6)
const CHAWL := Vector2(95, 2.4)
const CARTS := Vector2(99, -3.6)
const TRAM_STEPS := Vector2(104, -1.0)
const WATER := Vector2(1.5, 0.6)

## Which door belongs to which floor space: KvResident.path. From first_lane.json and the fronts of KvLanePlan.
const GATES := [[0, 7, 1, 2.1], [7, 13, 1, 8.1], [14.2, 17.8, 1, 17.0], [17.8, 27, 1, 19.9], [27, 33, 1, 28.85], [33, 40, 1, 34.2], [52, 60, 1, 58.07],
	[60, 69, 1, 62.0], [90, 103, 1, 96.3], [9, 18, -1, 10.8], [19.4, 28, -1, 23.6], [28, 37, -1, 32.5], [37, 47, -1, 39.6], [48.6, 59, -1, 53.3], [96, 103, -1, 99.6]]

const CASH := ["Small change", "Purse"]

const ALL := [
	{"id": "kale", "name": "Baba Kale", "hand": "left", "home": "N6", "work": "N6", "friends": ["farid", "hari"], "enemy": "bharucha",
		"fear": "a clock that stops while he looks at it", "habits": ["Winds three clocks at each quarter", "Blows dust that isn't there", "Lets one clock be wrong"],
		"body": {"age": 74, "height": 1.63, "heavy": 0.2}, "pace": 0.8,
		"bag": [["Magnifying glass", 60, 14], ["Watch spring in paper", 5, 9], ["Boiled sweets", 40, 1], ["A brass screw, thinner than a needle", 1, 0, true]],
		"day": [[0, WATCH_STALL, "mend"], [12, TEA_WALL, "drink"], [17, WATCH_STALL, "mend"], [34, PUMP, "wash"], [36, WATCH_STALL, "mend"]]},
	{"id": "farid", "name": "Farid", "hand": "left", "home": "N3", "work": "N3", "friends": ["kale", "sohan"], "enemy": "",
		"fear": "an empty kettle", "habits": ["Pours from high up", "Wipes the same cup twice", "Never sits first"],
		"body": {"age": 58, "height": 1.72, "heavy": 0.55},
		"bag": [["Tea in a cloth bag", 120, 5], ["Small change", 90, 11], ["Matches", 15, 1], ["A green cardamom pod, dried hard", 1, 0, true]],
		"day": [[0, FARID_STALL, "serve"], [20, PUMP, "water"], [22, FARID_STALL, "serve"]]},
	{"id": "dsouza", "name": "Mrs D'Souza", "hand": "left", "home": "N3", "work": "N3", "friends": ["rukmini", "sen"], "enemy": "javed",
		"fear": "a room with the light left on", "habits": ["Counts doors under her breath", "Straightens what hangs crooked", "Pays every bill on its first day"],
		"body": {"age": 67, "height": 1.58, "heavy": 0.6}, "pace": 0.95,
		"bag": [["Ring with eleven keys", 210, 6], ["Rent book", 140, 2], ["Peppermints", 30, 1], ["A rent tag with no number", 4, 0, true]],
		"day": [[0, STAIR_HALL, "count"], [6, FLOWERS, "talk"], [10, STAIR_HALL, "telephone"], [15, CLINIC_BENCH, "sit"], [19, STAIR_HALL, "count"], [31, CHAWL, "knock"], [35, STAIR_HALL, "count"]]},
	{"id": "javed", "name": "Javed", "hand": "left", "home": "N8", "work": "tram street", "friends": ["sohan", "gopi"], "enemy": "dsouza",
		"fear": "one street he won't name", "habits": ["Drums on whatever he leans on", "Looks at the sky before he says a price", "Parks facing out"],
		"body": {"age": 41, "height": 1.75, "heavy": 0.35}, "pace": 1.35,
		"bag": [["Driving gloves", 90, 12], ["Betel leaf in foil", 20, 1], ["Small change", 70, 8], ["A taxi meter's lead seal", 6, 0, true]],
		"day": [[0, TRAM_STEPS, "wait"], [5, TEA_STEP, "drink"], [9, RADIO, "talk"], [14, TRAM_STEPS, "wait"], [24, Vector2(34.9, -1.15), "argue"], [29, Vector2(101, -3.4), "sit"], [36, Vector2(96.2, 2.0), "smoke"]]},
	{"id": "rukmini", "name": "Rukmini", "hand": "right", "home": "N4", "work": "N4", "friends": ["dsouza", "sen"], "enemy": "bharucha",
		"fear": "a knock after midnight", "habits": ["Holds pins in her mouth", "Measures people with her eyes", "Folds every scrap"],
		"body": {"age": 39, "height": 1.60, "heavy": 0.3},
		"bag": [["Cloth tape", 25, 3], ["Folding scissors", 80, 13], ["School receipt", 2, 0], ["A pin with a red head", 1, 0, true]],
		"day": [[0, TAILOR, "sew"], [7, Vector2(24.1, -1.9), "talk"], [9, TAILOR, "sew"], [21, Vector2(47.1, 4.6), "water"], [24, TAILOR, "sew"], [38, TAILOR, "close"]]},
	{"id": "sohan", "name": "Sohan", "hand": "right", "home": "S2", "work": "tram street", "friends": ["farid", "javed"], "enemy": "",
		"fear": "a bag that ticks", "habits": ["Leans left", "Rubs his knees when it's about to rain", "Lifts things to guess their weight"],
		"body": {"age": 63, "height": 1.78, "heavy": 0.5}, "pace": 0.9,
		"bag": [["Head cushion of rope", 260, 4], ["Liniment", 110, 7], ["Roasted corn", 180, 2], ["A porter's button, number 41", 5, 0, true]],
		"day": [[0, CARTS, "load"], [4, MILL, "unload"], [9, TEA_CRATE, "drink"], [15, CARTS, "load"], [20, WATER, "unload"], [26, TEA_CRATE, "sit"], [33, MILL, "rest"]]},
	{"id": "sen", "name": "Dr Sen", "hand": "right", "home": "N5", "work": "N5", "friends": ["rukmini", "dsouza"], "enemy": "hari",
		"fear": "a patient who thanks too early", "habits": ["Washes hands twice", "Writes in capitals", "Never finishes a cup"],
		"body": {"age": 52, "height": 1.69, "heavy": 0.35},
		"bag": [["Two bandages", 70, 10], ["Fever glass in a case", 45, 15], ["Reading glasses", 30, 8], ["A clip for a bandage", 2, 0, true]],
		"day": [[0, CLINIC, "care"], [11, PUMP, "wash"], [13, CLINIC, "care"], [22, Vector2(92.5, 2.3), "care"], [28, TEA_STEP, "drink"], [32, CLINIC, "write"]]},
	{"id": "bharucha", "name": "Mr Bharucha", "hand": "right", "home": "S4", "work": "S4", "friends": ["gopi", "hari"], "enemy": "kale",
		"fear": "somebody coming back for everything", "habits": ["Rings each coin on the counter", "Never says a number first", "Locks a door he's standing beside"],
		"body": {"age": 61, "height": 1.70, "heavy": 0.85}, "pace": 0.95,
		"bag": [["Silver snuff box", 85, 45], ["Purse", 160, 38], ["Folded ledger page", 3, 0], ["Half a pawn ticket", 1, 0, true]],
		"day": [[0, PAWN, "count"], [8, PAWN_DOOR, "watch"], [11, PAWN, "count"], [19, RADIO, "listen"], [23, PAWN_DOOR, "watch"], [27, PAWN, "count"]]},
	{"id": "gopi", "name": "Gopi", "hand": "right", "home": "N8", "work": "the lane", "friends": ["javed", "bharucha"], "enemy": "",
		"fear": "an even number of lamps", "habits": ["Counts aloud", "Touches each post he passes", "Walks on the drain side"],
		"body": {"age": 34, "height": 1.66, "heavy": 0.15}, "pace": 1.2,
		"bag": [["Lamp oil in a tin", 340, 6], ["Two new wicks", 10, 2], ["Rag", 50, 0], ["The burnt end of a lamp wick", 1, 0, true]],
		"day": [[0, Vector2(12, 1.4), "lamp"], [3, Vector2(46, 1.4), "lamp"], [7, Vector2(74, -1.3), "lamp"], [11, Vector2(95, 1.4), "lamp"], [15, Vector2(102.4, 1.3), "lamp"], [18, Vector2(97.4, -2.4), "sit"],
			[23, Vector2(74, -1.3), "lamp"], [27, Vector2(46, 1.4), "lamp"], [31, Vector2(12, 1.4), "lamp"], [35, CHAWL, "smoke"]]},
	{"id": "hari", "name": "Old Hari", "hand": "right", "home": "N2", "work": "N2", "friends": ["kale", "bharucha"], "enemy": "sen",
		"fear": "still water", "habits": ["Turns his good ear, or the other", "Ties a knot while he listens", "Smells the wind first"],
		"body": {"age": 71, "height": 1.67, "heavy": 0.3}, "pace": 0.8,
		"bag": [["Net needle", 30, 5], ["Dried fish in paper", 130, 3], ["Ball of tarred string", 90, 3], ["A knot from a fishing net", 8, 0, true]],
		"day": [[0, NETS, "knot"], [10, WATER, "listen"], [14, NETS, "knot"], [24, TEA_WALL, "drink"], [30, NETS, "knot"], [37, WATER, "listen"]]},
]

## What they say when there is nothing to tell: first a stranger's words, later warmer ones. Not recorded yet.
const SAYS := {
	"kale": ["Mind the small one. It bites.", "Time isn't lost. People put it down somewhere.", "Sit. The quarter is about to strike."],
	"farid": ["The first cup is mine. The second is yours.", "Rain like this keeps honest people in.", "You drink too fast. Like your father."],
	"dsouza": ["Rent is due on Monday.", "Eleven keys. I counted them twice.", "Close the yard door behind you. Please."],
	"javed": ["Not tonight. The tram's still out.", "That cloud over the mill? One hour.", "If you must run, run uphill."],
	"rukmini": ["Collar or hem?", "You stand like someone who's been measured before.", "Bring me that coat. I'll close the tear."],
	"sohan": ["Forty kilos. Not one more.", "My knees say rain until three.", "Carry it low. On the back it kills you."],
	"sen": ["Are you hurt? Then come tomorrow.", "Wash your hands.", "You look better than last week. I mean that."],
	"bharucha": ["Buying or selling?", "I never name a number first.", "Everything comes back. That's the business."],
	"gopi": ["Nineteen, twenty … don't talk to me now.", "Twenty-one lamps. It has to be odd.", "The one by the burnt house goes out by itself."],
	"hari": ["Other ear.", "The wind smells of iron.", "A net is mostly holes. So is a story."],
}


static func all() -> Dictionary:
	var out := {}
	for p: Dictionary in ALL:
		var d := p.duplicate(true)
		d.bag = (p.bag as Array).map(func(t: Array) -> Dictionary: return {"name": t[0], "grams": t[1], "coins": t[2], "odd": t.size() > 3, "kind": "cash" if t[0] in CASH else "thing"})
		d.gates = GATES
		out[p.id] = KvResident.new(d)
	return out
