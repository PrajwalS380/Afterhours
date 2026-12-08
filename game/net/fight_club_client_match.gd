class_name FightClubClientMatch
extends ClientMatch
## The phone's side of a fight night on the game server (DR-019 part 3, D-1116). Same prediction and puppets as
## ClientMatch: my own fists are predicted (moves start at once), the server decides every hit, stagger, throw and
## knockout. Everyone's fight pose and breath ride in the snapshot (NetProtocol.apply_melee). The night's shared
## state (FightClubMatch.view(): the bout, the clock, the bracket, the sparring pairs, health in the cage) arrives 4
## times a second in a "fight" event; "fight_bout" says whose name was just called. The venue is built here from code,
## so it is the same basement the server plays in.

signal view_changed(v: Dictionary)
signal bout_called(a: int, b: int)

const MAX_FIGHTERS := 17                ## 16 in the bracket and the sparring coach
const PLACE_JUMP_M := 2.5

var venue: FightClubVenue
var names: Array = []
var size := 8
var view := {}


func _on_event(peer: int, ev: Dictionary) -> void:
	match str(ev.get("type", "")):
		"fight":
			if joined_ok:
				apply_view(ev.get("view"))
			return
		"fight_bout":
			if joined_ok:
				var a := int(ev.get("a", -1))
				var b := int(ev.get("b", -1))
				if a >= 0 and a < bodies.size() and b >= 0 and b < bodies.size():
					bout_called.emit(a, b)
			return
	super(peer, ev)


func _on_join(ev: Dictionary) -> void:
	if joined_ok:
		return   # a reconnect: keep the venue we already have
	var raw: Array = ev.get("names", []) if ev.get("names") is Array else []
	seat = int(ev.get("seat", -1))
	if raw.size() < 2 or raw.size() > MAX_FIGHTERS or seat < 0 or seat >= raw.size():
		rejected.emit(UiKit.t("This fight night couldn't be loaded."))
		return
	match_seed = int(ev.get("seed", 0))
	mode = "fight_club"
	size = 16 if int(ev.get("size", 8)) > 8 else 8
	throwables.visual_only = true   # nobody throws anything in a fight club, but ClientMatch owns one: keep it in the tree
	add_child(throwables)
	venue = FightClubVenue.new()
	add_child(venue)
	venue.build(with_environment)
	var avatars: Array = ev.get("avatars", []) if ev.get("avatars") is Array else []
	for i in raw.size():
		var b: PlayerBody = PlayerScene.instantiate()
		if i < avatars.size() and typeof(avatars[i]) == TYPE_STRING and avatars[i] != "":
			b.avatar_code = AvatarRecipe.from_code(avatars[i]).to_code()
		b.display_name = UiKit.t("You") if i == seat else str(raw[i]).left(32)
		names.append(b.display_name)
		b.team = 100 + i
		b.shooter_id = i + 1
		b.authority = false
		b.puppet = i != seat
		add_child(b)
		b.global_position = FightClubVenue.spar_spot(i / 2) + Vector3((i % 2 - 0.5) * 1.4, 0, 0)
		b.set_visor_color(FightClubMatch.COLORS[i % FightClubMatch.COLORS.size()])
		b.melee = MeleeState.new(b)
		bodies.append(b)
	me = bodies[seat]
	apply_view(ev.get("view"))
	_render_tick = float(ev.get("tick", 0))
	joined_ok = true
	joined.emit()


## The server's view, checked: known states, seats inside the list, at most the bracket's rows. Odd values dropped.
func apply_view(raw) -> void:
	if not raw is Dictionary:
		return
	view = clean_view(raw, bodies.size())
	view_changed.emit(view)


static func clean_view(raw: Dictionary, n: int) -> Dictionary:
	var seat := func(x) -> int:
		var i := int(x) if (x is int or x is float or (x is String and (x as String).is_valid_int())) else -1
		return i if i >= 0 and i < n else -1
	var st := str(raw.get("state", "idle"))
	var v := {"state": st if st in ["idle", "walkout", "round", "break", "result", "done"] else "idle",
		"t": clampf(float(raw.get("t", 0.0)), 0.0, 600.0), "round": clampi(int(raw.get("round", 0)), 0, 9),
		"rounds": clampi(int(raw.get("rounds", 3)), 1, 4), "bout_round": clampi(int(raw.get("bout_round", -1)), -1, 3),
		"a": seat.call(raw.get("a", -1)), "b": seat.call(raw.get("b", -1)), "pairs": [], "bracket": [], "out": {},
		"placing": {}, "hp": []}
	for p in (raw.get("pairs", []) as Array if raw.get("pairs") is Array else []).slice(0, 9):
		if p is Array and p.size() == 2 and seat.call(p[0]) >= 0 and seat.call(p[1]) >= 0:
			v.pairs.append([seat.call(p[0]), seat.call(p[1])])
	for r in (raw.get("bracket", []) as Array if raw.get("bracket") is Array else []).slice(0, 15):
		if r is Array and r.size() == 4 and seat.call(r[1]) >= 0 and seat.call(r[2]) >= 0:
			v.bracket.append([clampi(int(r[0]), 0, 3), seat.call(r[1]), seat.call(r[2]), seat.call(r[3])])
	var out = raw.get("out", {})
	if out is Dictionary:
		for k in out:
			if seat.call(k) >= 0 and str(out[k]) in ["foul", "left"]:
				v.out[seat.call(k)] = str(out[k])
	var pl = raw.get("placing", {})
	if pl is Dictionary:
		for k in pl:
			if seat.call(k) >= 0 and int(pl[k]) in [1, 2, 3, 5, 9]:
				v.placing[seat.call(k)] = int(pl[k])
	for h in (raw.get("hp", []) as Array if raw.get("hp") is Array else []).slice(0, n):
		v.hp.append(clampi(int(h), 0, 100))
	return v


## The server walks fighters between the ropes, the corners and the cage. That's a placement, not a prediction
## miss: a jump further than any fight move (a dodge covers ~2 m) puts my body there without counting a correction.
func _apply_self(snap: Dictionary) -> void:
	var server: Dictionary = snap.bodies[seat]
	if _placed and (server.pos as Vector3).distance_to(me.global_position) > PLACE_JUMP_M:
		_placed = false
	super(snap)


func _apply_match_state(_snap: Dictionary) -> void:
	pass   # everything comes in the "fight" event


func match_id() -> String:
	return "fc-%d-%s" % [match_seed, NetService.match_token().substr(0, 8)]
