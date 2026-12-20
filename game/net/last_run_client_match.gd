class_name LastRunClientMatch
extends ClientMatch
## The phone's side of the Last Run on the game server (DR-051, D-1086). Same prediction and puppets as ClientMatch;
## the street is Glass Towers. The run's state (caches, key, hold, time, the courier van) arrives 10 times a second in
## a "last_run" event into a LastRunRules mirror that is never stepped here. The van is drawn where the server says,
## smoothed between updates so it glides instead of hopping. Police and escorts are ordinary bodies (escorts parked
## inside the van until it is stopped).

signal run_changed

var glass: GlassTowersMap
var run: LastRunRules                    ## a mirror for the HUD (LastRunScene.status_line); the server owns the real one
var van: CourierVan
var kinds: Array = []
var cache_nodes := {}
var with_nav := false                    ## tests: a bot plays the phone and needs the navigation mesh
var _van_target := Vector3.ZERO
var _van_yaw := 0.0
var _van_speed := 0.0
var _van_seen := false


func _on_event(peer: int, ev: Dictionary) -> void:
	if str(ev.get("type", "")) == "last_run":
		if joined_ok:
			apply_run_state(ev)
		return
	super(peer, ev)


func _on_join(ev: Dictionary) -> void:
	if joined_ok:
		return   # a reconnect: keep the world we already have
	seat = int(ev.seat)
	match_seed = int(ev.get("seed", 0))
	mode = "last_run"
	throwables.visual_only = true
	add_child(throwables)
	glass = GlassTowersMap.new()
	add_child(glass)
	glass.build(with_nav, with_environment)
	if with_environment:
		glass.palette.night_environment()
	var names: Array = ev.get("names", [])
	var avatars: Array = ev.get("avatars", [])
	var teams: Array = ev.get("teams", [])
	kinds = ev.get("kinds", [])
	for i in names.size():
		var b: PlayerBody = PlayerScene.instantiate()
		if i < avatars.size() and typeof(avatars[i]) == TYPE_STRING and avatars[i] != "":
			b.avatar_code = AvatarRecipe.from_code(avatars[i]).to_code()
		b.display_name = "You" if i == seat else str(names[i])
		b.team = int(teams[i]) if i < teams.size() else LastRunConfig.HOSTILE_TEAM
		b.shooter_id = i + 1
		b.authority = false
		b.puppet = i != seat
		add_child(b)
		b.global_position = LastRunConfig.START + Vector3(0, 0, i * 2.0)
		var kind := str(kinds[i]) if i < kinds.size() else "police"
		b.set_visor_color(LastRunMatch.COLORS.get(kind, LastRunMatch.COLORS.police))
		bodies.append(b)
	me = bodies[seat]
	me.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	van = CourierVan.new()
	van.with_lights = with_environment
	van.realistic = glass.palette.realistic
	add_child(van)
	van.set_physics_process(false)   # drawn where the server says (after add_child: ready would switch it back on)
	run = LastRunRules.new()
	add_child(run)
	run.set_physics_process(false)
	run.player = me
	run.van = van
	run.run_s = float(ev.get("run_s", LastRunConfig.RUN_S))
	run.running = true
	for c in ev.get("caches_all", []):
		if c is Dictionary and c.get("pos") is Vector3:
			var cache := {"id": str(c.get("id", "")), "pos": c.pos, "pay": 0, "state": "closed"}
			run.caches.append(cache)
			cache_nodes[cache.id] = LastRunMatch.make_cache_node(self, cache, with_environment)
	apply_run_state(ev)
	van.global_position = _van_target
	van.rotation.y = _van_yaw
	_render_tick = float(ev.get("tick", 0))
	joined_ok = true
	joined.emit()


## The server's run state onto the mirror. Odd values are ignored.
func apply_run_state(ev: Dictionary) -> void:
	run.time = float(ev.get("time", run.time))
	run.hold = clampf(float(ev.get("hold", 0.0)), 0.0, LastRunConfig.HOLD_S)
	run.have_key = ev.get("key", false) == true
	run.running = ev.get("running", true) == true
	run.courier_stopped = ev.get("courier_stopped", false) == true
	run.paid = maxi(0, int(ev.get("paid", 0)))
	var states: Dictionary = ev.get("caches", {}) if ev.get("caches") is Dictionary else {}
	for c in run.caches:
		var st := str(states.get(c.id, c.state))
		if st in ["closed", "claiming", "opened", "taken"] and st != c.state:
			c.state = st
			LastRunMatch.show_cache_state(cache_nodes.get(c.id), c)
			if st == "opened" and not run.opened.has(c.id):
				run.opened.append(c.id)
	var v: Dictionary = ev.get("van", {}) if ev.get("van") is Dictionary else {}
	if v.get("pos") is Vector3:
		_van_target = v.pos
		_van_seen = true
	_van_yaw = float(v.get("yaw", _van_yaw))
	_van_speed = clampf(float(v.get("speed", 0.0)), 0.0, LastRunConfig.VAN_SPEED)
	var vs := str(v.get("state", van.state))
	if vs in ["waiting", "driving", "leaving", "stopped", "escaped"]:
		van.state = vs
	run_changed.emit()


func _process(delta: float) -> void:
	if not joined_ok or not _van_seen:
		return
	# Glide: carry on at the van's speed toward its newest position, and pull in any gap smoothly.
	var to := _van_target - van.global_position
	if to.length() > 12.0:
		van.global_position = _van_target   # far off (a hitch): jump
	else:
		van.global_position += to * minf(1.0, 8.0 * delta)
	van.rotation.y = lerp_angle(van.rotation.y, _van_yaw, minf(1.0, 8.0 * delta))


func _apply_match_state(_snap: Dictionary) -> void:
	pass   # everything comes in the "last_run" event


func match_id() -> String:
	return "lr-%d-%s" % [match_seed, NetService.match_token().substr(0, 8)]
