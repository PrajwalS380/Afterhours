class_name KvPlaces
extends RefCounted
## Where the clues of a case lie in the first lane. The words are the server's (level1_pieces.ts), in the same order:
## after a mistake it moves things on by one place. KvLaneMarks.PLACES has a mark for each.

const ROOM := "your room, 3-A"
const SMALL := ["the telephone box in the stair hall", "a loose brick on the second landing", "Farid's sugar tin", "the foot of the sewing machine", "behind the tailor's mirror", "the hem of a coat nobody collected", "a long clock in the watch stall", "the eleventh tiny drawer", "under a bucket of flowers", "behind the sisters' calendar", "the third shelf of the pawn store", "the pawn ledger", "a radio without its back", "a tin box below the aerials"]
const BIG := ["the coal cellar below the stairs", "the tailor's back store", "the empty case of a tall clock", "the last row of the pawn store", "under the tarpaulin by the aerials"]
## On the roof, where only climbing leads (piece 21). Until then: a place on the floor below.
const NOT_YET := {"a tin box below the aerials": "S6/spot/5", "under the tarpaulin by the aerials": "S6/spot/4"}
## Places in your own room, on the floor and by the walls. The first is the board itself.
const IN_ROOM := ["N3/spot/1", ["N3", 5.0, 0.7, 9.1], ["N3", 7.2, 3.0, 9.1], ["N3", 4.4, 3.0, 9.6], ["N3", 7.3, 0.8, 9.4]]


## INF: it's with a person, or nowhere.
static func at(where: String, clue_id: String, lane: KvLane) -> Vector3:
	if where == ROOM:
		var n := int(clue_id.trim_prefix("c"))
		return _point(IN_ROOM[0 if n == 0 else 1 + n % (IN_ROOM.size() - 1)], lane)
	if NOT_YET.has(where):
		return _point(NOT_YET[where], lane)
	var i := (SMALL + BIG).find(where)
	return _point(KvLaneMarks.place_id(i), lane) if i >= 0 else Vector3.INF


## The same rule as kvPlaceNow on the server.
static func moved(where: String, by: int) -> String:
	for list: Array in [BIG, SMALL]:
		for i in list.size():
			if list[i] == where:
				return list[(i + by) % list.size()]
	return where


static func _point(p: Variant, lane: KvLane) -> Vector3:
	if p is String:
		var m := lane.marks.by_id(p)
		return m.at.origin if m else Vector3.INF
	var h := lane.plan.plot(p[0])
	return Vector3(h.x0 + p[1], h.floor + p[3], KvLanePlan.z_of(h.side, p[2]))
