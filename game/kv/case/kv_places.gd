class_name KvPlaces
extends RefCounted
## Where the clues of a case lie in the first lane. The words are the server's (level1_pieces.ts), in the same order:
## after a mistake it moves things on by one place. Each is a mark of the lane, or [house, metres from its small x side,
## metres into it, height above its ground floor].

const ROOM := "your room, 3-A"
const SMALL := [
	["the telephone box in the stair hall", "N3/spot/2"], ["a loose brick on the second landing", ["N3", 1.4, 3.6, 5.6]], ["Farid's sugar tin", "N3/spot/5"],
	["the foot of the sewing machine", "N4/spot/2"], ["behind the tailor's mirror", "N4/spot/3"], ["the hem of a coat nobody collected", "N4/spot/4"],
	["a long clock in the watch stall", "N6/spot/1"], ["the eleventh tiny drawer", "N6/spot/3"], ["under a bucket of flowers", "S3/spot/1"],
	["behind the sisters' calendar", "S3/spot/3"], ["the third shelf of the pawn store", "S4/spot/1"], ["the pawn ledger", "S4/spot/3"],
	["a radio without its back", "S6/spot/1"], ["a tin box below the aerials", "S6/spot/5"],
]
const BIG := [
	["the coal cellar below the stairs", ["N3", 0.6, 0.75, 0.5]], ["the tailor's back store", "N4/spot/1"], ["the case of a tall clock without its works", "N6/spot/2"],
	["the last row of the pawn store", ["S4", 4.6, 6.6, 0.6]], ["under the tarpaulin by the aerials", "S6/spot/4"],
]
## Places in your own room, on the floor and by the walls. The first is the board itself.
const IN_ROOM := ["N3/spot/1", ["N3", 5.0, 0.7, 9.1], ["N3", 7.2, 3.0, 9.1], ["N3", 4.4, 3.0, 9.6], ["N3", 7.3, 0.8, 9.4]]


## INF: it's with a person, or nowhere.
static func at(where: String, clue_id: String, lane: KvLane) -> Vector3:
	if where == ROOM:
		var n := int(clue_id.trim_prefix("c"))
		return _point(IN_ROOM[0 if n == 0 else 1 + n % (IN_ROOM.size() - 1)], lane)
	for p: Array in SMALL + BIG:
		if p[0] == where:
			return _point(p[1], lane)
	return Vector3.INF


## The same rule as kvPlaceNow on the server.
static func moved(where: String, by: int) -> String:
	for list: Array in [BIG, SMALL]:
		for i in list.size():
			if list[i][0] == where:
				return list[(i + by) % list.size()][0]
	return where


static func _point(p: Variant, lane: KvLane) -> Vector3:
	if p is String:
		var m := lane.marks.by_id(p)
		return m.at.origin if m else Vector3.INF
	var h := lane.plan.plot(p[0])
	return Vector3(h.x0 + p[1], h.floor + p[3], KvLanePlan.z_of(h.side, p[2]))
