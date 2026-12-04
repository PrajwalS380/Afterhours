class_name HeistClientMatch
extends ClientMatch
## The phone's side of a heist on the game server (DR-055, D-1091). Same prediction and puppets as ClientMatch; the
## building is made from the public layout the join carries (rooms, doors, keycard desks, camera spots, never the
## guards' rounds, the cameras' cycles or the twists), so it is the same building the server plays on. The heist's
## state (alarm, police clock, keys, doors, bags, who wears a uniform or carries a bag) arrives 4 times a second in a
## "heist" event into a HeistRules mirror that is never stepped here. Police are bodies the server keeps parked.

signal heist_changed
signal hack_view_changed(v: Dictionary)   ## DR-057: my panel's public view ({} = not hacking)
signal hack_hint(h: Dictionary)

var building: HeistBuilding
var heist: HeistRules                    ## a mirror for the HUD (HeistScene.status_line); the server owns the real one
var kinds: Array = []                    ## seat → "crew" | "guard" | "police"
var props := {}
var with_nav := false                    ## tests: a bot plays the phone and needs the navigation mesh
var intel := {}                          ## the crew's scouting (D-1092): {guards: {i: [rooms]}, keycards: [..], blueprints}
var _lit: Array = []


func _on_event(peer: int, ev: Dictionary) -> void:
	if str(ev.get("type", "")) == "heist":
		if joined_ok:
			apply_heist_state(ev)
		return
	if str(ev.get("type", "")) == "hack_view":
		hack_view_changed.emit(ev.get("view", {}) if ev.get("view") is Dictionary else {})
		return
	if str(ev.get("type", "")) == "hack_hint":
		hack_hint.emit(ev.get("hint", {}) if ev.get("hint") is Dictionary else {})
		return
	super(peer, ev)


func _on_join(ev: Dictionary) -> void:
	if joined_ok:
		return   # a reconnect: keep the world we already have
	var h := HeistLayout.from_dict(ev.layout) if ev.get("layout") is Dictionary else null
	if h == null:
		rejected.emit(UiKit.t("This heist couldn't be loaded."))
		return
	seat = int(ev.seat)
	match_seed = int(ev.get("seed", 0))
	mode = "heist"
	throwables.visual_only = true
	add_child(throwables)
	building = HeistBuilding.new()
	add_child(building)
	if not building.build(h, with_nav, with_environment):
		rejected.emit(UiKit.t("This heist couldn't be loaded."))
		return
	if with_environment:
		building.palette.night_environment()
	building.getaway_entry = int(ev.get("entry", -1)) if h.entries.has(int(ev.get("entry", -1))) else -1
	var names: Array = ev.get("names", [])
	var avatars: Array = ev.get("avatars", [])
	var teams: Array = ev.get("teams", [])
	kinds = ev.get("kinds", [])
	var start := building.getaway_pos()
	for i in names.size():
		var b: PlayerBody = PlayerScene.instantiate()
		if i < avatars.size() and typeof(avatars[i]) == TYPE_STRING and avatars[i] != "":
			b.avatar_code = AvatarRecipe.from_code(avatars[i]).to_code()
		b.display_name = "You" if i == seat else str(names[i])
		b.team = int(teams[i]) if i < teams.size() else HeistConfig.HOSTILE_TEAM
		b.shooter_id = i + 1
		b.authority = false
		b.puppet = i != seat
		add_child(b)
		b.global_position = start + Vector3(i * 1.5, 0.1, 0)
		var kind := str(kinds[i]) if i < kinds.size() else "police"
		b.set_visor_color(HeistMatch.COLORS.get(kind, HeistMatch.COLORS.police))
		bodies.append(b)
	if seat < 0 or seat >= bodies.size():
		rejected.emit(UiKit.t("This heist couldn't be loaded."))
		return
	me = bodies[seat]
	me.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	props = HeistMatch.make_props(self, building, h)
	heist = HeistRules.new()
	add_child(heist)
	heist.set_physics_process(false)   # after add_child: ready would switch it back on
	heist.layout = h
	heist.building = building
	for i in bodies.size():
		if i < kinds.size() and str(kinds[i]) == "crew":
			heist.crew.append(bodies[i])
	heist.police_after = maxf(1.0, float(ev.get("police_after", HeistConfig.POLICE_PEAK_S)))
	heist.running = true
	heist.smart_ok = ev.get("smart_ok", true) == true
	intel = clean_intel(ev.get("intel"), h)
	apply_heist_state(ev)
	_render_tick = float(ev.get("tick", 0))
	joined_ok = true
	joined.emit()


## The server's heist state onto the mirror. Odd values are clamped or ignored.
func apply_heist_state(ev: Dictionary) -> void:
	var r := heist
	r.time = maxf(0.0, float(ev.get("time", r.time)))
	r.running = ev.get("running", true) == true
	r.alarm = ev.get("alarm", false) == true
	r.alarm_why = str(ev.get("why", "")).left(80)
	var left := float(ev.get("police_in", -1.0))
	r.police_at = r.time + left if left >= 0.0 else INF
	r.police_came = ev.get("police_came", false) == true
	var k: Dictionary = ev.get("keys", {}) if ev.get("keys") is Dictionary else {}
	r.keys = {"staff": k.get("staff", false) == true, "vault": k.get("vault", false) == true}
	r.cams_off = ev.get("cams_off", false) == true
	r.disguised = _bodies_of(ev.get("disguised", []))
	r.carrying = _bodies_of(ev.get("carrying", []))
	r.progress = {}
	var prog: Dictionary = ev.get("progress", {}) if ev.get("progress") is Dictionary else {}
	for s in prog:
		var b := _body_at(s)
		var p = prog[s]
		if b and p is Array and p.size() == 3:
			r.progress[b] = {"id": str(p[0]), "s": maxf(0.0, float(p[1])), "need": maxf(0.01, float(p[2]))}
	r.bags_left = clampi(int(ev.get("bags_left", r.bags_left)), 0, 8)
	r.secured = clampi(int(ev.get("secured", 0)), 0, 8)
	r.spotted = clampf(float(ev.get("spotted", 0.0)), 0.0, HeistConfig.SPOT_S)
	for id in ev.get("open", []):
		if building.doors.has(str(id)) and not building.is_open(str(id)):
			building.open_door(str(id))
	var tw: Array[String] = []
	for t in ev.get("twists", []):
		tw.append(str(t).left(30))
	r.twists_seen = tw
	_lit = ev.get("cams", []) if ev.get("cams") is Array else []
	HeistMatch.show_props(props, r.keys, _lit)
	if me:
		# Same slow as the server, so prediction doesn't fight the server's position (T-19).
		me.carry_slow = HeistConfig.BAG_SLOW if r.carrying.has(me) else 0.0
	heist_changed.emit()


## The join's intel, checked: guard rounds of real rooms only, known keycards, the blueprints flag.
static func clean_intel(raw, h: HeistLayout) -> Dictionary:
	var out := {"guards": {}, "keycards": [], "blueprints": false}
	if not raw is Dictionary:
		return out
	var rounds = raw.get("guards", {})
	if rounds is Dictionary:
		for k in rounds:
			var steps = rounds[k]
			if not (k is int or k is float) or not steps is Array or steps.is_empty() or steps.size() > 64 or out.guards.size() >= 8:
				continue
			var clean: Array[int] = []
			for r in steps:
				if (r is int or r is float) and int(r) >= 0 and int(r) < h.rooms.size():
					clean.append(int(r))
			if clean.size() == steps.size():
				out.guards[int(k)] = clean
	for c in (raw.get("keycards", []) if raw.get("keycards") is Array else []):
		if str(c) in ["vault", "staff"] and not out.keycards.has(str(c)):
			out.keycards.append(str(c))
	out.blueprints = raw.get("blueprints", false) == true
	return out


## The deck's request to the server: "start" | "move" (with m) | "hint" | "stop" (DR-057; the server checks it).
func send_hack(op: String, m := {}) -> void:
	var ev := {"type": "hack", "op": op}
	if op == "move":
		ev["m"] = m
	NetService.send_event_to_server(ev)


func _body_at(s) -> PlayerBody:
	var i := int(s)
	return bodies[i] if (s is int or s is float) and i >= 0 and i < bodies.size() else null


func _bodies_of(list) -> Dictionary:
	var out := {}
	if list is Array:
		for s in list:
			var b := _body_at(s)
			if b:
				out[b] = true
	return out


func _apply_match_state(_snap: Dictionary) -> void:
	pass   # everything comes in the "heist" event


func match_id() -> String:
	return "hs-%d-%s" % [match_seed, NetService.match_token().substr(0, 8)]
