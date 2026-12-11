class_name TerritoryClientMatch
extends ClientMatch
## The phone's side of TERRITORY ZERO on the game server (FUT-007 part 2, D-1206). Same prediction and puppets as
## ClientMatch; the world is Pier Zero, and the match state (points, score, clock, waves) arrives in a "territory"
## event 4 times a second into `territory`, a TerritoryRules mirror the scene's HUD reads (never stepped here).

signal points_changed(ids: Array)

const PLACE_JUMP_M := 6.0
const C := preload("res://game/modes/territory/territory_config.gd")

var pier: TerritoryMap
var territory: TerritoryRules
var with_nav := false
var states_received := 0


func _on_event(peer: int, ev: Dictionary) -> void:
	if str(ev.get("type", "")) == "territory":
		if joined_ok:
			apply_territory_state(ev)
		return
	super(peer, ev)


func _on_join(ev: Dictionary) -> void:
	if joined_ok:
		return   # a reconnect: keep the world we already have
	seat = int(ev.seat)
	match_seed = int(ev.get("seed", 0))
	mode = "territory"
	throwables.visual_only = true
	add_child(throwables)
	pier = TerritoryMap.new()
	add_child(pier)
	pier.build(with_nav, with_environment)
	var names: Array = ev.get("names", [])
	var avatars: Array = ev.get("avatars", [])
	var teams: Array = ev.get("teams", [])
	if names.size() != 2 * C.TEAM_SIZE or seat < 0 or seat >= names.size():
		rejected.emit(UiKit.t("This match couldn't be loaded."))
		return
	for i in names.size():
		var b: PlayerBody = PlayerScene.instantiate()
		if i < avatars.size() and typeof(avatars[i]) == TYPE_STRING and avatars[i] != "":
			b.avatar_code = AvatarRecipe.from_code(avatars[i]).to_code()
		b.display_name = "You" if i == seat else str(names[i]).left(24)
		b.team = clampi(int(teams[i]), 0, 1) if i < teams.size() else int(i / float(C.TEAM_SIZE))
		b.shooter_id = i + 1
		b.authority = false
		b.puppet = i != seat
		add_child(b)
		b.global_position = C.spawn_spot(b.team, i % C.TEAM_SIZE)
		b.set_visor_color(C.TEAM_COLORS[b.team])
		bodies.append(b)
	me = bodies[seat]
	var gun := "res://game/data/weapons/kestrel_ar.tres" if (seat + 1) % 3 != 0 else "res://game/data/weapons/mamba.tres"
	me.give_weapon(load(gun))   # the same gun the server gave this seat
	territory = TerritoryRules.new()
	add_child(territory)
	territory.set_physics_process(false)   # after add_child: ready would switch it back on
	territory.bodies = bodies
	territory.reset_points()
	apply_territory_state(ev)
	_render_tick = float(ev.get("tick", 0))
	joined_ok = true
	joined.emit()


## The server's state onto the mirror and the map's rings.
func apply_territory_state(ev: Dictionary) -> void:
	states_received += 1
	var changed := territory.apply_state(ev)
	for id in changed:
		pier.show_point(id, int(territory.points[id].owner))
	if not changed.is_empty():
		points_changed.emit(changed)


## A respawn (or a payphone call-back) moves me far in one step: that's a placement, not a prediction miss.
func _apply_self(snap: Dictionary) -> void:
	var server: Dictionary = snap.bodies[seat]
	if _placed and (server.pos as Vector3).distance_to(me.global_position) > PLACE_JUMP_M:
		_placed = false
	super(snap)


func _apply_match_state(_snap: Dictionary) -> void:
	pass   # everything comes in the "territory" event


func match_id() -> String:
	return "tz-%d-%s" % [match_seed, NetService.match_token().substr(0, 8)]
