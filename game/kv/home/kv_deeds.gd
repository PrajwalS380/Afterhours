class_name KvDeeds
extends RefCounted
## What you did tonight. It only listens: alone and in a shared night the same things are heard, only in another order
## (somebody goes down, then comes the blow that did it, or the other way round).

const SAME_S := 0.7                      ## a blow and a fall this close together belong together

var downs := 0
var hits := 0
var blows := 0
var shots := 0
var shots_hit := 0
var heads := 0
var coats := 0
var _mine := {}                          ## who → [when, with what]: my last hit
var _down := {}                          ## who → when they went down
var _by_me := {}                         ## who lies there because of me → with what
var _beaten := {}                        ## who is out because of me → with what


func hit(t: float, who: String, by: String, how: Dictionary, arm: String) -> void:
	if who == "me" or who.begins_with("s/"):
		return
	if by != "me":
		if float(how.get("hurt", 0.0)) > 0.0:
			_mine.erase(who)                     # somebody else was the last one
			if _down.has(who) and t - _down[who] <= SAME_S and not _by_me.has(who):
				_down.erase(who)                 # and it was theirs
		return
	if float(how.get("hurt", 0.0)) <= 0.0:
		return
	hits += 1
	if how.get("how", "") == "shot":
		shots_hit += 1
		heads += 1 if how.get("part", "") == "head" else 0
	_mine[who] = [t, arm]
	if _down.has(who) and t - _down[who] <= SAME_S:
		_fell(who, arm)


func went_down(t: float, who: String) -> void:
	_down[who] = t
	if _mine.has(who) and t - _mine[who][0] <= SAME_S:
		_fell(who, _mine[who][1])


func _fell(who: String, arm: String) -> void:
	if not _by_me.has(who):
		_by_me[who] = arm
		downs += 1


func up_again(who: String) -> void:
	_down.erase(who)
	_by_me.erase(who)


func went_out(t: float, who: String) -> void:
	if not _by_me.has(who) and _mine.has(who) and t - _mine[who][0] <= SAME_S and not _down.has(who):
		_fell(who, _mine[who][1])                # straight out
	if _by_me.has(who):
		_beaten[who] = _by_me[who]


## `lying`: those who still lie there because of you when your night ends count too.
func beaten() -> int:
	return _all().size()


func _all() -> Dictionary:
	var a := _beaten.duplicate()
	a.merge(_by_me)
	return a


func arms() -> Dictionary:
	var out := {}
	var a := _all()
	for who: String in a:
		var k: String = a[who] if a[who] != "" else "fists"
		out[k] = int(out.get(k, 0)) + 1
	return out


func night(rules: KvSurvive, up: bool) -> Dictionary:
	var me: KvSurvive.Person = rules.people["me"]
	var at := me.out_at if me.out_at >= 0.0 and not up else rules.t
	var before := rules.people.values().filter(func(p: KvSurvive.Person) -> bool: return p.id != "me" and p.state == "out" and (up or p.out_at < at)).size()
	return {"level": rules.level, "people": rules.people.size(), "before": before, "lasted": at / rules.long, "up": up, "won": rules.winner != "" and rules.winner == me.team,
		"beaten": beaten(), "downs": downs, "hits": hits, "blows": blows, "shots": shots, "shots_hit": shots_hit, "heads": heads, "seconds": roundi(at), "arms": arms(), "coats": coats}
