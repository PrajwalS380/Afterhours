class_name FightClubMatch
extends Node3D
## One fight-club night without UI (DR-019 part 2, D-1115): the venue, a bracket of 8 or 16 seeded by rating, the bouts
## in the cage one at a time, and everyone else sparring in pairs in the warm-up ropes (D-94: nobody watches from the
## side; a sparring coach makes up an odd number). Used by the fight club scene (you plus bots) and the bot sim in CI.
##
## A bout: up to 2 rounds of 60 s; a knockout ends it, otherwise the judges' points (damage landed, +5 for a throw)
## decide. Venue rules: only fights in the cage (between the two in the bout) and between sparring partners inside the
## ropes count; hitting anyone else is a foul that raises the attacker's Heat and gets them thrown out, which forfeits
## their next bout. A fighter who leaves (or drops) forfeits the bout too, and keeps what they already earned (AC9).
## No betting (D-93): there is nothing to wager on and the purse comes from the game's reward table.

signal announced(text: String, kind: String)            ## kind: "bout", "ko", "result", "foul", "info"
signal bout_started(a: PlayerBody, b: PlayerBody)
signal bout_ended(winner: PlayerBody, loser: PlayerBody, how: String)
signal ended(results: Dictionary)

const PlayerScene := preload("res://game/actors/player.tscn")
const C := preload("res://game/modes/fight_club/fight_club_config.gd")
const NAMES := ["Razor Lal", "Tin Can", "Monsoon", "Kettle", "Brick Babu", "Night Shift", "Salt", "Gully Ghost",
	"Hammerhead", "Lefty Rao", "Static", "Mango Fist", "Ironside", "Tarpaulin", "Low Tide", "Copper", "Ferryman"]
const COLORS := [Color("ff8a3d"), Color("3de0ff"), Color("b06bff"), Color("6bff8a"), Color("ff4fa0"), Color("ffe14a"),
	Color("4a7dff"), Color("ff5b4a")]

var match_seed := 1
var with_environment := true
## Timings (FightClubConfig's by default; CI's online smoke test shortens them).
var round_s := C.ROUND_S
var bout_rounds := C.BOUT_ROUNDS
var walkout_s := C.WALKOUT_S
var result_s := C.RESULT_S
var venue: FightClubVenue
var bracket := FightBracket.new()
var fighters: Array[PlayerBody] = []
var bodies: Array[PlayerBody] = []       ## every body: the fighters (seats 0..n−1), then the coach (online seat order)
var rules: Node = null                   ## no LastCallRules here (ServerMatch's shared tick checks this)
var people: Array[int] = []              ## fighter indices played by people (no FightBrain)
var coach: PlayerBody                    ## the venue's sparring partner (not in the bracket)
var id_of := {}                          ## body → id
var body_of := {}                        ## id → body
var brain_of := {}                       ## body → FightBrain
var rating_of := {}                      ## id → rating
var record := {}                         ## id → {"fought", "won", "kos", "landed", "knockdowns", "heat", "fouls"}
var removed := {}                        ## id → "foul" | "left"
var state := "idle"                      ## idle · walkout · round · break · result · done
var state_t := 0.0                       ## s left in this state
var round_no := 0
var bout := {}                           ## the bracket's bout being fought
var bout_a: PlayerBody
var bout_b: PlayerBody
var points := {}                         ## body → judges' points in this bout
var results := {}
var time_s := 0.0
var counts := {"bouts": 0, "kos": 0, "decisions": 0, "forfeits": 0, "fouls": 0}
var pairs: Array = []                    ## [[a, b, spot]] sparring in the warm-up ropes
var _ko_for := {}                        ## body → s on the floor after a sparring knockout
var rng := RandomNumberGenerator.new()


## n fighters (people first, then bots), a bracket of `size` (8 or 16). people_names/ratings for the people.
func setup(seed_value: int, n: int, size: int, people_names: Array = [], people_ratings: Array = []) -> void:
	match_seed = seed_value
	rng.seed = seed_value
	venue = FightClubVenue.new()
	add_child(venue)
	venue.build(with_environment)
	var names := NAMES.duplicate()
	var entries := []
	for i in mini(n, size):
		var is_person := i < people_names.size()
		var fname: String = str(people_names[i]) if is_person else str(names[(i + seed_value) % names.size()])
		var id := "p%d" % i if is_person else "b%d" % i
		var rating: float = float(people_ratings[i]) if is_person and i < people_ratings.size() else (1000.0 if is_person else rng.randf_range(850.0, 1650.0))
		var b := _body(fname, i, COLORS[i % COLORS.size()])
		id_of[b] = id
		body_of[id] = b
		rating_of[id] = rating
		record[id] = {"fought": 0, "won": 0, "kos": 0, "landed": 0, "knockdowns": 0, "heat": 0, "fouls": 0, "won_h": 0, "lost_h": 0}
		entries.append({"id": id, "rating": rating})
		if is_person:
			people.append(i)
		else:
			_brain(b, skill_for(rating))
	coach = _body("Sparring coach", 99, Color("d0d0d0"))
	_brain(coach, 0.35)
	bodies.assign(fighters + [coach])
	bracket.setup(entries, size)
	for b in fighters:
		var at := FightClubVenue.spar_spot(fighters.find(b) / 2)
		b.global_position = at + Vector3((fighters.find(b) % 2 - 0.5) * 1.4, 0, 0)
		b.reset_physics_interpolation()
	_pair_warmup()
	state = "idle"
	state_t = 3.0   # a moment in the ropes before the first bout
	announced.emit(UiKit.t("Bracket of %d. Everyone fights; nobody bets.") % size, "info")


## Rating → how sharp a bot fighter's reads are.
static func skill_for(rating: float) -> float:
	return clampf((rating - 800.0) / 900.0, 0.1, 0.95)


func _body(fname: String, team: int, color: Color) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = fname
	b.team = 100 + team          # everyone on their own side: anyone can be struck (the venue rules decide what counts)
	b.shooter_id = team + 1
	add_child(b)
	b.set_visor_color(color)
	b.melee = MeleeState.new(b)
	var me := b
	b.melee.landed.connect(func(target: PlayerBody, kind: String, blocked: bool, dmg: float) -> void:
		_on_landed(me, target, kind, blocked, dmg))
	b.melee.knocked_out.connect(func(by: PlayerBody) -> void: _on_ko(me, by))
	if team != 99:
		fighters.append(b)
	return b


func _brain(b: PlayerBody, skill: float) -> FightBrain:
	var brain := FightBrain.new()
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed, skill)
	brain_of[b] = brain
	return brain


func in_bout(b: PlayerBody) -> bool:
	return b != null and (b == bout_a or b == bout_b) and state in ["walkout", "round", "break", "result"]


func is_removed(b: PlayerBody) -> bool:
	return removed.has(id_of.get(b, ""))


## The venue rules: the two in the bout may hit each other; sparring partners in the ropes may; nothing else counts.
func legal(att: PlayerBody, tgt: PlayerBody) -> bool:
	if in_bout(att) and in_bout(tgt):
		return true
	if in_bout(att) or in_bout(tgt):
		return false
	return FightClubVenue.in_warmup(att.global_position) and FightClubVenue.in_warmup(tgt.global_position)


# ---------------------------------------------------------------- the night

func _physics_process(dt: float) -> void:
	if state == "done":
		return
	time_s += dt
	_warmup_tick(dt)
	state_t -= dt
	match state:
		"idle":
			if state_t <= 0.0:
				_next_bout()
		"walkout":
			if state_t <= 0.0:
				_start_round(1)
		"round":
			if state_t <= 0.0:
				if round_no < bout_rounds:
					_break()
				else:
					_decide()
		"break":
			if state_t <= 0.0:
				_start_round(round_no + 1)
		"result":
			if state_t <= 0.0:
				_next_bout()


func _next_bout() -> void:
	bout_a = null
	bout_b = null
	bout = bracket.next_bout()
	if bout.is_empty():
		_finish()
		return
	bout_a = body_of[bout.a]
	bout_b = body_of[bout.b]
	points = {bout_a: 0.0, bout_b: 0.0}
	round_no = 0
	for i in 2:
		var b: PlayerBody = bout_a if i == 0 else bout_b
		b.vitals.health = Vitals.MAX_HEALTH
		b.melee.reset()
		_ko_for.erase(b)
		_to_corner(b, i)
		var br: FightBrain = brain_of.get(b)
		if br:
			br.opponent = bout_b if i == 0 else bout_a
			br.ring_center = C.CAGE_CENTER
			br.ring_radius = C.CAGE_RADIUS
			br.drive = false     # in the corner until the bell
	_pair_warmup()
	state = "walkout"
	state_t = walkout_s
	announced.emit(bout_title() + ": %s vs %s" % [bout_a.display_name, bout_b.display_name], "bout")
	bout_started.emit(bout_a, bout_b)


## "Quarter-final", "Final" … (translated).
func bout_title() -> String:
	if bout.is_empty():
		return ""
	return title_for(bracket.rounds.size(), int(bout.round))


static func title_for(n_rounds: int, r: int) -> String:
	var left := n_rounds - 1 - r
	match left:
		0: return UiKit.t("Final")
		1: return UiKit.t("Semi-final")
		2: return UiKit.t("Quarter-final")
	return UiKit.t("Round of %d") % (2 << left)


func _to_corner(b: PlayerBody, i: int) -> void:
	b.global_position = FightClubVenue.corner(i)
	var to := C.CAGE_CENTER - b.global_position
	b.rotation.y = atan2(-to.x, -to.z)
	b.velocity = Vector3.ZERO
	b.reset_physics_interpolation()


func _start_round(n: int) -> void:
	round_no = n
	state = "round"
	state_t = round_s
	for b in [bout_a, bout_b]:
		var br: FightBrain = brain_of.get(b)
		if br:
			br.drive = true
	announced.emit(UiKit.t("Round %d") % n, "bout")


func _break() -> void:
	state = "break"
	state_t = C.BREAK_S
	for i in 2:
		var b: PlayerBody = bout_a if i == 0 else bout_b
		b.melee.reset()       # breath back; health stays as it is
		_to_corner(b, i)
		var br: FightBrain = brain_of.get(b)
		if br:
			br.drive = false
	announced.emit(UiKit.t("End of round %d") % round_no, "info")


## Time's up: the judges' points, then strikes landed, then the better seed.
func _decide() -> void:
	var pa := float(points.get(bout_a, 0.0))
	var pb := float(points.get(bout_b, 0.0))
	var w := bout_a
	if pb > pa or (pb == pa and bout_b.melee.stats.landed > bout_a.melee.stats.landed):
		w = bout_b
	elif pb == pa and bout_b.melee.stats.landed == bout_a.melee.stats.landed and bracket.seed_of(id_of[bout_b]) < bracket.seed_of(id_of[bout_a]):
		w = bout_b
	_end_bout(w, "points")


func _end_bout(winner: PlayerBody, how: String) -> void:
	if not state in ["walkout", "round", "break"]:
		return
	var loser := bout_b if winner == bout_a else bout_a
	bracket.report(int(bout.round), int(bout.index), id_of[winner], how)
	for b in [bout_a, bout_b]:
		var r: Dictionary = record[id_of[b]]
		r.fought += 1
		r.heat += C.HEAT_PER_BOUT
	var wr: Dictionary = record[id_of[winner]]
	wr.won += 1
	if _is_person(winner) and _is_person(loser):   # only bouts between two people move a fight rating (no bot farming)
		wr.won_h += 1
		record[id_of[loser]].lost_h += 1
	counts.bouts += 1
	match how:
		"ko":
			wr.kos += 1
			counts.kos += 1
			announced.emit(UiKit.t("%s wins by knockout") % winner.display_name, "ko")
		"points":
			counts.decisions += 1
			announced.emit(UiKit.t("%s wins on points (%d – %d)") % [winner.display_name, int(round(float(points.get(winner, 0.0)))),
				int(round(float(points.get(loser, 0.0))))], "result")
		_:
			counts.forfeits += 1
			announced.emit(UiKit.t("%s wins: the other fighter left") % winner.display_name, "result")
	bout_ended.emit(winner, loser, how)
	state = "result"
	state_t = result_s
	for b in [winner, loser]:
		var br: FightBrain = brain_of.get(b)
		if br:
			br.drive = false


# ---------------------------------------------------------------- hits, knockouts and fouls

func _on_landed(att: PlayerBody, tgt: PlayerBody, kind: String, _blocked: bool, dmg: float) -> void:
	if is_removed(att):
		return
	if not legal(att, tgt):
		_foul(att)
		return
	if in_bout(att) and state == "round":
		points[att] = float(points.get(att, 0.0)) + dmg + (C.KNOCKDOWN_POINTS if kind == "grapple" else 0.0)
		record[id_of[att]].landed += 1
		if kind == "grapple":
			record[id_of[tgt]].knockdowns += 1


func _on_ko(victim: PlayerBody, by: PlayerBody) -> void:
	if in_bout(victim) and in_bout(by):
		_end_bout(by, "ko")
	else:
		_ko_for[victim] = 0.0


func _foul(att: PlayerBody) -> void:
	if att == coach:
		return
	var id: String = id_of[att]
	record[id].fouls += 1
	record[id].heat += C.HEAT_FOUL
	counts.fouls += 1
	announced.emit(UiKit.t("%s hit someone outside the ring and is thrown out") % att.display_name, "foul")
	_remove(att, "foul")


## A fighter leaves (AC9: a drop forfeits the round, not what was already earned).
func drop(b: PlayerBody) -> void:
	if b and id_of.has(b) and not is_removed(b):
		announced.emit(UiKit.t("%s left the venue") % b.display_name, "info")
		_remove(b, "left")


func _remove(b: PlayerBody, why: String) -> void:
	var id: String = id_of[b]
	removed[id] = why
	var br: FightBrain = brain_of.get(b)
	if br:
		br.drive = false
		br.opponent = null
	b.remove_from_group("players")
	b.visible = false
	b.set_physics_process(false)
	b.global_position = Vector3(7.0, -30.0 - fighters.find(b), 16.0)
	if in_bout(b):
		_end_bout(bout_b if b == bout_a else bout_a, "forfeit")
	else:
		bracket.forfeit(id)
	_pair_warmup()


# ---------------------------------------------------------------- the warm-up ropes

## Everyone not in the cage spars with a partner (the coach makes up an odd number). A person keeps the spot nearest
## to them; fighters coming back from the cage are walked to their spot.
func _pair_warmup() -> void:
	var waiting: Array[PlayerBody] = []
	for b in fighters:
		if not is_removed(b) and b != bout_a and b != bout_b:
			waiting.append(b)
	var coach_in := waiting.size() % 2 == 1
	if coach_in:
		waiting.append(coach)
	var cbr: FightBrain = brain_of[coach]
	cbr.drive = coach_in
	if not coach_in:
		cbr.opponent = null
		coach.global_position = Vector3(7.2, 0.05, 12.6)   # by the stairs, out of the ropes
		coach.reset_physics_interpolation()
	# Keep current partners where both still wait; then pair the rest in order.
	var left := waiting.duplicate()
	var out: Array = []
	for p in pairs:
		if left.has(p[0]) and left.has(p[1]):
			out.append([p[0], p[1], -1])
			left.erase(p[0])
			left.erase(p[1])
	for k in range(0, left.size() - 1, 2):
		out.append([left[k], left[k + 1], -1])
	# Spots: pairs with a person first (nearest free spot), then the rest.
	var free := []
	for s in 8:
		free.append(s)
	out.sort_custom(func(x: Array, y: Array) -> bool: return int(_has_person(x)) > int(_has_person(y)))
	for p in out:
		var anchor: PlayerBody = p[0] if _is_person(p[0]) else p[1]
		var best: int = free[0] if not free.is_empty() else 0
		var best_d := INF
		for s in free:
			var d := anchor.global_position.distance_to(FightClubVenue.spar_spot(s))
			if d < best_d:
				best_d = d
				best = s
		free.erase(best)
		p[2] = best
		for k in 2:
			var b: PlayerBody = p[k]
			var other: PlayerBody = p[1 - k]
			if not FightClubVenue.in_warmup(b.global_position):   # back from the cage, or the coach coming in
				b.global_position = FightClubVenue.spar_spot(best) + Vector3((k - 0.5) * 1.6, 0, 0)
				b.velocity = Vector3.ZERO
				b.reset_physics_interpolation()
				b.vitals.health = Vitals.MAX_HEALTH
				b.melee.reset()
			var br: FightBrain = brain_of.get(b)
			if br:
				br.opponent = other
				br.ring_center = FightClubVenue.spar_spot(best)
				br.ring_radius = C.SPAR_RADIUS
				br.drive = true
	pairs = out


func _is_person(b: PlayerBody) -> bool:
	return people.has(fighters.find(b))


func _has_person(p: Array) -> bool:
	return _is_person(p[0]) or _is_person(p[1])


## Sparring knockouts get up again after a few seconds; health comes back slowly between spars.
func _warmup_tick(dt: float) -> void:
	for b in _ko_for.keys():
		if in_bout(b):
			_ko_for.erase(b)
			continue
		_ko_for[b] += dt
		if _ko_for[b] >= C.WARMUP_KO_RESET_S:
			_ko_for.erase(b)
			b.melee.reset()
			b.vitals.health = Vitals.MAX_HEALTH * 0.6


# ---------------------------------------------------------------- the end

func _finish() -> void:
	state = "done"
	for br in brain_of.values():
		(br as FightBrain).drive = false
	var size := bracket.size
	var purse := int(C.PURSE.get(size, 0))
	var rows := []
	var most_landed := ""
	var best_landed := -1
	for id in bracket.seeds:
		if int(record[id].landed) > best_landed:
			best_landed = int(record[id].landed)
			most_landed = id
	for id in bracket.seeds:
		var r: Dictionary = record[id]
		var placing := bracket.placing(id)
		var share := float(C.PURSE_SHARE.get(placing, 0.0))
		var paid := int(purse * share) if removed.get(id, "") != "foul" else 0
		var xp := int(r.fought) * C.XP_BOUT + int(r.won) * C.XP_WIN + (C.XP_CHAMPION if placing == 1 else 0)
		var titles: Array[String] = []
		if placing == 1:
			titles.append("Iron Jaw" if int(r.knockdowns) == 0 else "Basement Champion")
		if id == most_landed and best_landed > 0:
			titles.append("Quick Hands")
		rows.append({"id": id, "seat": bodies.find(body_of[id]), "name": (body_of[id] as PlayerBody).display_name, "seed": bracket.seed_of(id), "placing": placing,
			"fought": r.fought, "won": r.won, "kos": r.kos, "purse": paid, "xp": xp, "heat": r.heat, "titles": titles,
			"removed": removed.get(id, ""), "fouls": r.fouls, "won_h": r.won_h, "lost_h": r.lost_h, "person": _is_person(body_of[id])})
	results = {"size": size, "champion": (body_of[bracket.champion()] as PlayerBody).display_name if bracket.champion() != "" else "",
		"champion_id": bracket.champion(), "purse": purse, "fighters": rows, "seconds": int(time_s),
		"bouts": counts.bouts, "kos": counts.kos, "decisions": counts.decisions, "forfeits": counts.forfeits, "fouls": counts.fouls}
	announced.emit(UiKit.t("%s wins the bracket") % str(results.champion), "result")
	ended.emit(results)


## Everything the HUD shows, by seat (an index into `bodies`), as plain data: the scene reads it offline, and the game
## server sends it to phones (FightClubClientMatch) so both draw the same night.
func view() -> Dictionary:
	var seat_of := func(b: PlayerBody) -> int: return bodies.find(b)
	var br := []
	for r in bracket.rounds.size():
		for bm in bracket.rounds[r]:
			if bm.how == "bye" or bm.a == "" or bm.b == "":
				continue
			br.append([r, seat_of.call(body_of[bm.a]), seat_of.call(body_of[bm.b]), seat_of.call(body_of[bm.winner]) if bm.winner != "" else -1])
	var out := {}
	var placing := {}
	for i in fighters.size():
		var id: String = id_of[fighters[i]]
		if removed.has(id):
			out[i] = removed[id]
		var pl := bracket.placing(id)
		if pl > 0:
			placing[i] = pl
	var hp := []
	for b in bodies:
		hp.append(int(ceil(b.vitals.health)))
	return {"state": state, "t": snappedf(maxf(state_t, 0.0), 0.1), "round": round_no, "title": bout_title(),
		"rounds": bracket.rounds.size(), "bout_round": int(bout.get("round", -1)),
		"a": seat_of.call(bout_a) if bout_a else -1, "b": seat_of.call(bout_b) if bout_b else -1,
		"pairs": pairs.map(func(p: Array) -> Array: return [seat_of.call(p[0]), seat_of.call(p[1])]),
		"bracket": br, "out": out, "placing": placing, "hp": hp}


func row_for(id: String) -> Dictionary:
	for r in results.get("fighters", []):
		if r.id == id:
			return r
	return {}
