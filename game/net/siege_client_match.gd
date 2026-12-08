class_name SiegeClientMatch
extends ClientMatch
## The phone's side of the Siege of the Fort on the game server (DR-021, D-1110). Same prediction and puppets as
## ClientMatch; the Fort is built from the props the join carries (gates, walls, barricades, ladders, field posts), so
## it is the same Fort the server plays on. The siege's shared state arrives 4 times a second in a "siege" event into a
## SiegeRules mirror that is never stepped here; my own action bar, respawn clock and spawn protection come in
## "siege_me". Far bodies arrive less often (interest management, NetProtocol relevance); ClientMatch hides them.

signal siege_changed
signal exploded(pos: Vector3)

var fort: FortMap
var siege: SiegeRules                    ## a mirror for the HUD (SiegeScene lines); the server owns the real one
var with_nav := false                    ## tests: a bot plays the phone and needs the navigation mesh


func _on_event(peer: int, ev: Dictionary) -> void:
	match str(ev.get("type", "")):
		"siege":
			if joined_ok:
				apply_siege_state(ev)
			return
		"siege_me":
			if joined_ok:
				apply_me(ev)
			return
		"siege_boom":
			if joined_ok and ev.get("pos") is Vector3:
				exploded.emit(ev.pos)
			return
	super(peer, ev)


func _on_join(ev: Dictionary) -> void:
	if joined_ok:
		return   # a reconnect: keep the world we already have
	var names: Array = ev.get("names", []) if ev.get("names") is Array else []
	var teams: Array = ev.get("teams", []) if ev.get("teams") is Array else []
	seat = int(ev.get("seat", -1))
	if names.is_empty() or names.size() > SiegeConfig.MAX_PLAYERS or seat < 0 or seat >= names.size():
		rejected.emit(UiKit.t("This siege couldn't be loaded."))
		return
	match_seed = int(ev.get("seed", 0))
	mode = "siege"
	throwables.visual_only = true
	add_child(throwables)
	siege = SiegeRules.new()
	siege.set_physics_process(false)
	add_child(siege)
	siege.set_physics_process(false)   # after add_child: ready would switch it back on
	siege.stages = clean_stages(ev.get("stages"))
	siege.props = clean_props(ev.get("props"))
	var crew_names: Array[String] = []
	for n in (ev.get("crew_names", []) as Array if ev.get("crew_names") is Array else []):
		crew_names.append(str(n).left(32))
	siege.crew_names = crew_names
	fort = FortMap.new()
	add_child(fort)
	fort.build(siege.props, with_nav, with_environment)
	if with_environment:
		fort.palette.night_environment()
	var avatars: Array = ev.get("avatars", []) if ev.get("avatars") is Array else []
	var crews := {}
	for i in names.size():
		var b: PlayerBody = PlayerScene.instantiate()
		if i < avatars.size() and typeof(avatars[i]) == TYPE_STRING and avatars[i] != "":
			b.avatar_code = AvatarRecipe.from_code(avatars[i]).to_code()
		b.display_name = "You" if i == seat else str(names[i]).left(32)
		var t := int(teams[i]) if i < teams.size() else SiegeConfig.DEFENDER_TEAM
		var c := t - SiegeConfig.ATTACKER_TEAM_BASE
		b.team = t if t == SiegeConfig.DEFENDER_TEAM or (c >= 0 and c < SiegeConfig.MAX_ATTACK_CREWS) else SiegeConfig.DEFENDER_TEAM
		b.shooter_id = i + 1
		b.authority = false
		b.puppet = i != seat
		add_child(b)
		b.global_position = FortLayout.TOWER + Vector3(i * 1.5, 0.1, 0)
		b.set_visor_color(SiegeMatch.team_color(b.team))
		bodies.append(b)
		siege.bodies.append(b)
		if b.team == SiegeConfig.DEFENDER_TEAM:
			siege.defenders.append(b)
		else:
			if not crews.has(b.team):
				crews[b.team] = []
			crews[b.team].append(b)
	var top := -1
	for t in crews:
		top = maxi(top, int(t) - SiegeConfig.ATTACKER_TEAM_BASE)
	for c in top + 1:
		siege.attack_crews.append(crews.get(SiegeConfig.ATTACKER_TEAM_BASE + c, []))
		if siege.crew_names.size() <= c:
			siege.crew_names.append(SiegeMatch.CREW_NAMES[c % SiegeMatch.CREW_NAMES.size()])
	for t in siege.teams():
		siege.score[t] = 0
		siege.tower_hold[t] = 0.0
	me = bodies[seat]
	me.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	siege.running = true
	apply_siege_state(ev)
	_render_tick = float(ev.get("tick", 0))
	joined_ok = true
	joined.emit()


## The join's phases: [[id, max_s]] onto the known phases (their titles stay ours). Unknown ids are dropped.
static func clean_stages(raw) -> Array:
	var out := []
	if raw is Array:
		for s in raw:
			if not (s is Array and s.size() == 2):
				continue
			for known in SiegeConfig.STAGES:
				if str(known.id) == str(s[0]):
					var d: Dictionary = (known as Dictionary).duplicate()
					d.max_s = clampf(float(s[1]), 1.0, 3600.0)
					out.append(d)
	return out if not out.is_empty() else SiegeConfig.STAGES.duplicate(true)


## The join's props, checked: known kinds, a sensible place on the map, hp within reach. At most 64.
static func clean_props(raw) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for id in raw:
		var p = raw[id]
		if out.size() >= 64 or not p is Dictionary or not p.get("pos") is Vector3 or str(id).length() > 32:
			continue
		var kind := str(p.get("kind", ""))
		if not kind in ["gate", "wall", "barricade", "mounted_light", "field_post", "ladder"]:
			continue
		var pos: Vector3 = p.pos
		if absf(pos.x) > 400.0 or absf(pos.z) > 400.0 or absf(pos.y) > 60.0:
			continue
		var max_hp := clampf(float(p.get("max_hp", 1.0)), 1.0, 10000.0)
		out[str(id)] = {"kind": kind, "side": "attack" if str(p.get("side", "")) == "attack" else "defend",
			"team": int(p.get("team", SiegeConfig.DEFENDER_TEAM)), "pos": pos, "hp": clampf(float(p.get("hp", max_hp)), 0.0, max_hp),
			"max_hp": max_hp, "plated": p.get("plated", false) == true}
	return out


## The server's siege state onto the mirror. Odd values are clamped or ignored.
func apply_siege_state(ev: Dictionary) -> void:
	var r := siege
	r.time = maxf(0.0, float(ev.get("time", r.time)))
	r.running = ev.get("running", true) == true
	var si := clampi(int(ev.get("stage", r.stage_index)), 0, r.stages.size())
	if si != r.stage_index:
		r.stage_index = si
		r.stage_changed.emit(r.stage_id())
	r.stage_time = maxf(0.0, float(ev.get("stage_time", r.stage_time)))
	var hp: Dictionary = ev.get("hp", {}) if ev.get("hp") is Dictionary else {}
	for id in hp:
		if r.props.has(id):
			var v := clampf(float(hp[id]), 0.0, float(r.props[id].max_hp))
			if v != float(r.props[id].hp):
				r.props[id].hp = v
				fort.show_prop(id, r.props[id])
	var sc: Dictionary = ev.get("score", {}) if ev.get("score") is Dictionary else {}
	for t in sc:
		if r.score.has(int(t)):
			r.score[int(t)] = int(sc[t])
	var hold: Dictionary = ev.get("hold", {}) if ev.get("hold") is Dictionary else {}
	for t in hold:
		if r.tower_hold.has(int(t)):
			r.tower_hold[int(t)] = clampf(float(hold[t]), 0.0, SiegeConfig.TOWER_HOLD_S)
	var h := int(ev.get("holder", -1))
	r.tower_holder = h if r.score.has(h) else -1
	r.foothold_s = clampf(float(ev.get("foothold", 0.0)), 0.0, SiegeConfig.WALLS_FOOTHOLD_S)
	r.courtyard_s = clampf(float(ev.get("courtyard", 0.0)), 0.0, SiegeConfig.COURTYARD_HOLD_S)
	var ch: Dictionary = ev.get("charges", {}) if ev.get("charges") is Dictionary else {}
	r.charges_left = {}
	for t in ch:
		r.charges_left[int(t)] = clampi(int(ch[t]), 0, int(SiegeConfig.ITEMS.breach_charge.cap))
	r.live_charges = []
	for f in (ev.get("fuses", []) as Array if ev.get("fuses") is Array else []):
		if f is Array and f.size() == 2 and f[0] is Vector3 and r.live_charges.size() < 16:
			r.live_charges.append({"pos": f[0], "fuse": clampf(float(f[1]), 0.0, SiegeConfig.CHARGE_FUSE_S), "by": null, "team": -1})
	siege_changed.emit()


## My own siege state: the action bar, the respawn clock and spawn protection.
func apply_me(ev: Dictionary) -> void:
	var a = ev.get("action", [])
	if a is Array and a.size() == 3:
		siege.actions[me] = {"kind": str(a[0]).left(16), "s": maxf(0.0, float(a[1])), "need": maxf(0.01, float(a[2]))}
	else:
		siege.actions.erase(me)
	var dead := float(ev.get("dead", -1.0))
	if dead >= 0.0:
		siege.dead_for[me] = minf(dead, SiegeConfig.RESPAWN_S)
	else:
		siege.dead_for.erase(me)
	me.shield_left = clampf(float(ev.get("shield", 0.0)), 0.0, SiegeConfig.SPAWN_PROTECT_S)


func _apply_match_state(_snap: Dictionary) -> void:
	pass   # everything comes in the "siege" event


func match_id() -> String:
	return "sg-%d-%s" % [match_seed, NetService.match_token().substr(0, 8)]
