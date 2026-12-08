class_name PoliceClientMatch
extends ClientMatch
## The phone's side of a police call on the game server (DR-058, D-1099). Same prediction and puppets as ClientMatch;
## the world is the Glass Towers streets with the patrol van, and the call's state (the radio text, the stage, who is
## cuffing, violations) arrives in a "police" event 4 times a second into fields the police scene's HUD reads, the same
## names PoliceCallMatch has: `call`, `suspect`, `police.progress`, `time`, `stage`. Hands up, stuns and cuffs come in
## the snapshots (D-1098).

signal police_changed

var glass: GlassTowersMap
var van: PoliceVan
var police: PoliceRules                  ## a mirror for the HUD (never stepped here)
var kinds: Array = []                    ## seat → "police" | "suspect"
var suspect: PlayerBody
var call := {}
var stage := "rob"
var time := 0.0
var violations := 0
var with_nav := false


func _on_event(peer: int, ev: Dictionary) -> void:
	if str(ev.get("type", "")) == "police":
		if joined_ok:
			apply_police_state(ev)
		return
	super(peer, ev)


func _on_join(ev: Dictionary) -> void:
	if joined_ok:
		return   # a reconnect: keep the world we already have
	seat = int(ev.seat)
	match_seed = int(ev.get("seed", 0))
	mode = "police"
	throwables.visual_only = true
	add_child(throwables)
	glass = GlassTowersMap.new()
	add_child(glass)
	glass.build(with_nav, with_environment)
	if with_environment:
		glass.palette.night_environment()
	van = PoliceVan.new()
	van.with_lights = with_environment
	add_child(van)
	van.build(glass.palette, PoliceCallMatch.STATION + Vector3(3.5, 0, 0))
	var names: Array = ev.get("names", [])
	var avatars: Array = ev.get("avatars", [])
	var teams: Array = ev.get("teams", [])
	kinds = ev.get("kinds", [])
	if names.size() > 8:
		rejected.emit(UiKit.t("This call couldn't be loaded."))
		return
	for i in names.size():
		var b: PlayerBody = PlayerScene.instantiate()
		if i < avatars.size() and typeof(avatars[i]) == TYPE_STRING and avatars[i] != "":
			b.avatar_code = AvatarRecipe.from_code(avatars[i]).to_code()
		b.display_name = "You" if i == seat else str(names[i])
		b.team = int(teams[i]) if i < teams.size() else PoliceCallMatch.SUSPECT_TEAM
		b.shooter_id = i + 1
		b.authority = false
		b.puppet = i != seat
		add_child(b)
		b.global_position = PoliceCallMatch.STATION + Vector3(i * 1.5, 0.1, 0)
		var kind := str(kinds[i]) if i < kinds.size() else "suspect"
		b.set_visor_color(PoliceCallMatch.COLORS.get(kind, PoliceCallMatch.COLORS.suspect))
		bodies.append(b)
		if kind == "suspect" and suspect == null:
			suspect = b
	if seat < 0 or seat >= bodies.size() or suspect == null:
		rejected.emit(UiKit.t("This call couldn't be loaded."))
		return
	me = bodies[seat]
	me.give_weapon(load("res://game/data/weapons/volt_taser.tres"))
	police = PoliceRules.new()
	add_child(police)
	police.set_physics_process(false)   # after add_child: ready would switch it back on
	apply_police_state(ev)
	_render_tick = float(ev.get("tick", 0))
	joined_ok = true
	joined.emit()


## The server's call state onto the HUD fields. Odd values are clamped or ignored.
func apply_police_state(ev: Dictionary) -> void:
	time = maxf(0.0, float(ev.get("time", time)))
	var st := str(ev.get("stage", stage))
	stage = st if st in ["rob", "flee", "caught", "booked", "escaped", "time"] else stage
	var text := str(ev.get("call", "")).left(120)
	call = {} if text == "" else {"text": text, "at": float(ev.get("call_at", 0.0)), "pos": PoliceCallMatch.SHOP}
	violations = clampi(int(ev.get("violations", 0)), 0, 99)
	police.progress = {}
	var prog: Dictionary = ev.get("progress", {}) if ev.get("progress") is Dictionary else {}
	for s in prog:
		var i := int(s)
		if (s is int or s is float) and i >= 0 and i < bodies.size():
			police.progress[bodies[i]] = {"suspect": suspect, "s": clampf(float(prog[s]), 0.0, PoliceRules.CUFF_S)}
	police_changed.emit()


func _apply_match_state(_snap: Dictionary) -> void:
	pass   # everything comes in the "police" event


func match_id() -> String:
	return "pc-%d-%s" % [match_seed, NetService.match_token().substr(0, 8)]
