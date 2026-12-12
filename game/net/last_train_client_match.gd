class_name LastTrainClientMatch
extends ClientMatch
## The phone's side of LAST TRAIN on the game server (FUT-006 part 2, D-1207). The train stands still in the world
## and everything outside moves from the match clock (D-1204), so the phone only needs the server's clock: it runs
## the map from its own copy of the time and snaps back when the server's "last_train" event (4 a second) disagrees.
## The strongbox and who holds it come in the same event, into `train`, a LastTrainRules mirror the HUD reads.

signal train_changed

const PLACE_JUMP_M := 6.0
const C := preload("res://game/modes/last_train/last_train_config.gd")

var line_map: LastTrainMap
var train: LastTrainRules
var states_received := 0


func _on_event(peer: int, ev: Dictionary) -> void:
	if str(ev.get("type", "")) == "last_train":
		if joined_ok:
			apply_train_state(ev)
		return
	super(peer, ev)


func _on_join(ev: Dictionary) -> void:
	if joined_ok:
		return   # a reconnect: keep the world we already have
	seat = int(ev.seat)
	match_seed = int(ev.get("seed", 0))
	mode = "last_train"
	throwables.visual_only = true
	add_child(throwables)
	var names: Array = ev.get("names", [])
	var avatars: Array = ev.get("avatars", [])
	var teams: Array = ev.get("teams", [])
	if names.size() != C.TEAMS * 2 or seat < 0 or seat >= names.size():
		rejected.emit(UiKit.t("This match couldn't be loaded."))
		return
	train = LastTrainRules.new()
	add_child(train)
	train.set_physics_process(false)   # after add_child: ready would switch it back on
	line_map = LastTrainMap.new()
	line_map.with_environment = with_environment
	add_child(line_map)
	line_map.build()
	line_map.time_source = func() -> float: return train.time
	for i in names.size():
		var b: PlayerBody = PlayerScene.instantiate()
		if i < avatars.size() and typeof(avatars[i]) == TYPE_STRING and avatars[i] != "":
			b.avatar_code = AvatarRecipe.from_code(avatars[i]).to_code()
		b.display_name = "You" if i == seat else str(names[i]).left(24)
		b.team = clampi(int(teams[i]), 0, C.TEAMS - 1) if i < teams.size() else int(i / 2.0)
		b.shooter_id = i + 1
		b.authority = false
		b.puppet = i != seat
		add_child(b)
		b.global_position = C.spawns(b.team)[i % 2]
		b.set_visor_color(LastTrainMatch.VISORS[b.team])
		bodies.append(b)
	me = bodies[seat]
	me.give_weapon(load(str(LastTrainMatch.weapons_for(match_seed)[seat])))   # the same guns the server gave this seat
	me.give_weapon(load("res://game/data/weapons/vesper9.tres"))
	train.bodies = bodies
	train.time = float(ev.get("time", 0.0))
	apply_train_state(ev)
	results.connect(func(_r: Dictionary) -> void: train.running = false)
	_render_tick = float(ev.get("tick", 0))
	joined_ok = true
	joined.emit()


func _process(dt: float) -> void:
	if joined_ok and train.running:
		train.time += dt   # the map runs on this between the server's events


func apply_train_state(ev: Dictionary) -> void:
	states_received += 1
	train.apply_state(ev)
	train_changed.emit()


## A respawn (or a payphone call-back) moves me far in one step: that's a placement, not a prediction miss.
func _apply_self(snap: Dictionary) -> void:
	var server: Dictionary = snap.bodies[seat]
	if _placed and (server.pos as Vector3).distance_to(me.global_position) > PLACE_JUMP_M:
		_placed = false
	super(snap)


func _apply_match_state(_snap: Dictionary) -> void:
	pass   # everything comes in the "last_train" event


func match_id() -> String:
	return "lt-%d-%s" % [match_seed, NetService.match_token().substr(0, 8)]
