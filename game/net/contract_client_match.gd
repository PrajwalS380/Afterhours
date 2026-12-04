class_name ContractClientMatch
extends ClientMatch
## The phone's side of a night contract on the game server (DR-051, D-1085). Same prediction and puppets as
## ClientMatch; the world is the Glass Towers streets, and the contract's state (stage, progress, who carries the
## parcel, the courier noticing you) arrives as a "contract" event 4 times a second into a ContractRules mirror that
## is never stepped here. Rivals, police, the hacker and the courier are bodies the server keeps parked until needed.

signal contract_changed

var glass: GlassTowersMap
var contract: ContractRules              ## a mirror for the HUD (contract_scene.status_line); the server owns the real one
var kinds: Array = []                    ## seat → "me" | "rival" | "guard" | "police" | "hacker" | "courier"
var with_nav := false                    ## tests: a bot plays the phone and needs the navigation mesh


func _on_event(peer: int, ev: Dictionary) -> void:
	if str(ev.get("type", "")) == "contract":
		if joined_ok:
			apply_contract_state(ev)
		return
	super(peer, ev)


func _on_join(ev: Dictionary) -> void:
	if joined_ok:
		return   # a reconnect: keep the world we already have
	seat = int(ev.seat)
	match_seed = int(ev.get("seed", 0))
	mode = "contract"
	throwables.visual_only = true   # grenades: the server deals the damage, we only show them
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
		b.team = int(teams[i]) if i < teams.size() else ContractConfig.HOSTILE_TEAM
		b.shooter_id = i + 1
		b.authority = false
		b.puppet = i != seat
		add_child(b)
		b.global_position = ContractConfig.POINTS.start + Vector3(0, 0, i * 2.0)
		var kind := str(kinds[i]) if i < kinds.size() else "rival"
		b.set_visor_color(ContractMatch.COLORS.get(kind, ContractMatch.COLORS.rival))
		bodies.append(b)
	me = bodies[seat]
	me.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	contract = ContractRules.new()
	add_child(contract)
	contract.set_physics_process(false)   # after add_child: ready would switch it back on
	var k := str(ev.get("kind", "delivery"))
	contract.kind = k if ContractConfig.KINDS.has(k) else "delivery"
	contract.stages = ContractConfig.KINDS[contract.kind].stages
	contract.player = me
	contract.running = true
	apply_contract_state(ev)
	_render_tick = float(ev.get("tick", 0))
	joined_ok = true
	joined.emit()


## The server's contract state onto the mirror. Odd values are clamped or ignored.
func apply_contract_state(ev: Dictionary) -> void:
	contract.stage_index = clampi(int(ev.get("stage", 0)), 0, contract.stages.size())
	contract.time = float(ev.get("time", contract.time))
	contract.progress = maxf(float(ev.get("progress", 0.0)), 0.0)
	contract.spotted = ev.get("spotted", false) == true
	contract.running = ev.get("running", true) == true
	var c := int(ev.get("carrying", -1))
	contract.carrying = bodies[c] if c >= 0 and c < bodies.size() else null
	contract.dropped_at = ev.dropped if ev.get("dropped") is Vector3 else Vector3.INF
	if me:
		# Same slow as the server, so prediction doesn't fight the server's position (T-19).
		me.carry_slow = ContractConfig.ITEM_SLOW if contract.carrying == me else 0.0
	contract_changed.emit()


func _apply_match_state(_snap: Dictionary) -> void:
	pass   # everything comes in the "contract" event


func match_id() -> String:
	return "ct-%d-%s" % [match_seed, NetService.match_token().substr(0, 8)]
