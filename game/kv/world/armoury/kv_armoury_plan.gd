class_name KvArmouryPlan
extends RefCounted
## The Armoury as numbers (K-50): an old customs hall and its range of 100 m. Server and phones read the same ones: what stops a
## body, where everything lies, where the people of straw are at which second.
## Its own metres: 0 is the middle of the line one shoots from, x to the right, the targets lie at -z, the hall at +z.

const HALF := 10.0                       ## m, half the hall
const LONG := 28.0
const EAVES := 6.6
const RIDGE := 10.4
const BAY := 3.5
const POST_X := 5.4                      ## the iron columns
const RANGE := 7.5                       ## half the range
const FAR := 102.0
const DOOR := Vector2(1.8, 2.5)          ## half as wide, the height from where it is round
const TABLE := 0.92                      ## m high
const BENCH := 1.02                      ## the bench one shoots from
const BOOTH := 1.4
const BOOTHS := 8                        ## and at each end a mat to lie on: ten people
const MARKS := [10, 25, 50, 75, 100]     ## m

## [x, z] of the middle; each is 1.1 × 4.4 m
const TABLES := [[-2.35, 5.4], [2.35, 5.4], [-2.35, 11.2], [2.35, 11.2], [-2.35, 17.0], [2.35, 17.0]]
const TABLE_SIZE := Vector2(1.1, 4.4)
const SIDES := [[-8.6, 8.75], [-8.6, 15.75]]                      ## before the left wall, for the parts: 0.8 × 5.6 m
const SIDE_SIZE := Vector2(0.8, 5.6)
const WALL_Z := Vector2(6.6, 17.8)       ## the wall of guns on the right, from … to
const CAGE := Rect2(-9.7, 22.0, 4.6, 5.6)                         ## the store for what was taken away from people
const PLINTHS := [[3.0, 22.4], [5.2, 22.4], [7.4, 22.4], [3.0, 25.2], [5.2, 25.2], [7.4, 25.2], [-1.9, 22.4], [-1.9, 25.2]]
const PLINTH := Vector3(0.95, 0.72, 0.95)
const DIAL := Vector2(3.6, 26.9)         ## the great scale
const GUNS := ["vesper", "revolver", "khatmal", "bagula", "shotgun", "breaker", "kestrel", "shikra", "rifle", "longeye", "longshot", "winch"]

## Round iron plates on chains: x, m away, m high, radius
const PLATES := [[-6.2, 10.0, 1.5, 0.22], [6.2, 10.0, 1.5, 0.22], [-5.4, 25.0, 1.6, 0.25], [5.4, 25.0, 1.6, 0.25], [-3.0, 50.0, 1.7, 0.30], [3.0, 50.0, 1.7, 0.30],
	[-4.6, 75.0, 1.7, 0.36], [4.6, 75.0, 1.7, 0.36], [-2.2, 100.0, 1.9, 0.45], [2.2, 100.0, 1.9, 0.45]]
## People of straw: x, m away, and for those on a rail: m to each side, m/s
const STRAW := [[-3.6, 15.0, 0.0, 0.0], [0.0, 12.0, 0.0, 0.0], [3.6, 15.0, 0.0, 0.0], [0.0, 20.0, 5.6, 1.4], [0.0, 34.0, 5.6, 3.2], [-1.2, 60.0, 0.0, 0.0], [0.0, 66.0, 5.6, 4.6], [1.8, 88.0, 0.0, 0.0]]
const TALL := 1.74


## Where a figure of straw is at a second: → [feet, the way it goes along x in m/s]. They slow down before they turn.
static func straw_at(i: int, t: float) -> Array:
	var s: Array = STRAW[i]
	if s[2] == 0.0:
		return [Vector3(s[0], 0.0, -s[1]), 0.0]
	var w: float = float(s[3]) / float(s[2])
	var a := t * w + i * 1.7
	var soft := sin(a) * (1.0 + 0.16 * (1.0 - sin(a) * sin(a)))             # nearly even between the ends
	var fast: float = cos(a) * (1.16 - 0.48 * sin(a) * sin(a)) * float(s[3])
	return [Vector3(float(s[0]) + soft * float(s[2]), 0.0, -float(s[1])), fast]


## Everything that stops a body or a bullet: [name, lowest corner, highest corner, surface for sound and holes]
static func blocks() -> Array:
	var l := [
		["floor", Vector3(-HALF - 0.6, -0.4, -0.2), Vector3(HALF + 0.6, 0.0, LONG + 0.6), "slab"],
		["range floor", Vector3(-RANGE - 0.5, -0.4, -FAR - 1.0), Vector3(RANGE + 0.5, 0.0, -0.2), "patched_concrete"],
		["wall left", Vector3(-HALF - 0.6, 0.0, 0.0), Vector3(-HALF, RIDGE, LONG), "lime_wash"],
		["wall right", Vector3(HALF, 0.0, 0.0), Vector3(HALF + 0.6, RIDGE, LONG), "lime_wash"],
		["wall back", Vector3(-HALF - 0.6, 0.0, LONG), Vector3(HALF + 0.6, RIDGE, LONG + 0.6), "lime_wash"],
		["front left", Vector3(-HALF - 0.6, 0.0, -0.5), Vector3(-RANGE, RIDGE, 0.0), "lime_wash"],
		["front right", Vector3(RANGE, 0.0, -0.5), Vector3(HALF + 0.6, RIDGE, 0.0), "lime_wash"],
		["front top", Vector3(-RANGE, 3.5, -0.5), Vector3(RANGE, RIDGE, 0.0), "lime_wash"],
		["roof", Vector3(-HALF - 0.6, RIDGE, -0.5), Vector3(HALF + 0.6, RIDGE + 0.3, LONG + 0.6), "boards"],
		["range left", Vector3(-RANGE - 0.5, 0.0, -FAR), Vector3(-RANGE, 5.4, -0.5), "brick"],
		["range right", Vector3(RANGE, 0.0, -FAR), Vector3(RANGE + 0.5, 5.4, -0.5), "brick"],
		["range end", Vector3(-RANGE - 0.5, 0.0, -FAR - 1.0), Vector3(RANGE + 0.5, 5.4, -FAR), "beam_adze"],
		["range roof", Vector3(-RANGE - 0.5, 5.4, -FAR - 1.0), Vector3(RANGE + 0.5, 5.6, -0.5), "tin"],
		["bench", Vector3(-BOOTH * BOOTHS * 0.5, 0.0, -0.95), Vector3(BOOTH * BOOTHS * 0.5, BENCH, -0.35), "teak_door"],
		["cage side", Vector3(CAGE.end.x - 0.05, 0.0, CAGE.position.y), Vector3(CAGE.end.x + 0.05, 2.6, CAGE.end.y + 0.4), "painted_steel"],
		["cage front", Vector3(-HALF, 0.0, CAGE.position.y - 0.05), Vector3(CAGE.end.x, 2.6, CAGE.position.y + 0.05), "painted_steel"],
		["scale", Vector3(DIAL.x - 0.65, 0.0, DIAL.y - 0.5), Vector3(DIAL.x + 0.65, 1.0, DIAL.y + 0.6), "cast_iron"],
	]
	for i in BOOTHS + 1:
		var x := (i - BOOTHS * 0.5) * BOOTH
		l.append(["booth", Vector3(x - 0.03, 0.0, -1.25), Vector3(x + 0.03, 1.75, -0.2), "boards"])
	for t: Array in TABLES:
		l.append(["table", Vector3(t[0] - TABLE_SIZE.x * 0.5, 0.0, t[1] - TABLE_SIZE.y * 0.5), Vector3(t[0] + TABLE_SIZE.x * 0.5, TABLE, t[1] + TABLE_SIZE.y * 0.5), "teak_door"])
	for t: Array in SIDES:
		l.append(["side table", Vector3(t[0] - SIDE_SIZE.x * 0.5, 0.0, t[1] - SIDE_SIZE.y * 0.5), Vector3(t[0] + SIDE_SIZE.x * 0.5, TABLE, t[1] + SIDE_SIZE.y * 0.5), "teak_door"])
	for q: Array in PLINTHS:
		l.append(["plinth", Vector3(q[0] - PLINTH.x * 0.5, 0.0, q[1] - PLINTH.z * 0.5), Vector3(q[0] + PLINTH.x * 0.5, PLINTH.y, q[1] + PLINTH.z * 0.5), "grindstone"])
	for z in range(1, 8):
		for s: float in [-1.0, 1.0]:
			l.append(["column", Vector3(s * POST_X - 0.13, 0.0, z * BAY - 0.13), Vector3(s * POST_X + 0.13, EAVES, z * BAY + 0.13), "cast_iron"])
	return l


## Where a person can come in, 10 of them, looking to the targets.
static func start(i: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3((i % 5 - 2) * 0.32 + (0.16 if i > 4 else 0.0), 0.0, 24.6 - 1.5 * floorf(i / 5.0) - 0.9 * (i % 5)))


## Where one stands to shoot, 10 of them: the first and the last lie on a mat.
static func booth(i: int) -> Transform3D:
	var x := -6.55 if i == 0 else 6.55 if i == 9 else (i - 1 - BOOTHS * 0.5 + 0.5) * BOOTH
	return Transform3D(Basis.IDENTITY, Vector3(x, 0.0, 0.15 if i % 9 else -0.4))


## Where a thing lies, in the words of KvGuns: y runs to the muzzle, z is its top. Its side looks at whoever stands before it.
##   "gun/kestrel" and behind it "trade/kestrel" on the tables; "look/0" … "look/23" on the wall; "part/0" … "part/7" on the
##   side tables; "living/0" … "living/7": the stones for the nests
static func spot(id: String, gun := "") -> Transform3D:
	var p := id.split("/")
	var i := int(p[1])
	match p[0]:
		"gun", "trade":
			i = GUNS.find(p[1])
			var t: Array = TABLES[i / 2]
			var s := signf(t[0])
			return _leaning(Vector3(t[0] + s * (-0.27 if p[0] == "gun" else 0.26), TABLE + 0.085, t[1] + (-1.08 if i % 2 == 0 else 1.08)), s, 0.42, p[1])
		"look":
			return _leaning(Vector3(HALF - 0.17, 0.86 + 0.46 * (3 - i / 6), lerpf(WALL_Z.x, WALL_Z.y, (i % 6 + 0.5) / 6.0)), 1.0, PI / 2, gun if gun else "kestrel")
		"part":
			var t: Array = SIDES[i / 4]
			return _leaning(Vector3(t[0] + 0.05, TABLE + 0.07, t[1] - 2.1 + 1.4 * (i % 4)), -1.0, 0.42, gun)
	var q: Array = PLINTHS[i]
	return Transform3D(Basis.IDENTITY, Vector3(q[0], PLINTH.y, q[1]))


## The middle of a gun lies at `at`. s: which way is away from the eye along x. tilt: 0 flat, a quarter turn: it hangs on a wall.
static func _leaning(at: Vector3, s: float, tilt: float, gun: String) -> Transform3D:
	var y := Vector3(0, 0, s)
	var z := Vector3(s * cos(tilt), sin(tilt), 0.0)
	var mid: float = (float(KvArms.LONG[gun]) - float(KvArms.BACK[gun])) * 0.5 if KvArms.LONG.has(gun) else 0.0
	return Transform3D(Basis(y.cross(z), y, z), at - y * mid)
