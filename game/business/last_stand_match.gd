class_name LastStandMatch
extends RaidMatch
## The last stand, a duo mission for partners (DR-076 part 3, D-1134): the two partners back to back in their
## safehouse while a crew comes at them in waves (2, 2, 3, 3). The front is open; from wave 3 one of them also comes
## through the alley door. Between waves an 8 s breather (the downed stand up, wounds dressed, mags refilled; partners wear heavy vests). Both partners
## down = lost; every wave cleared = won. Online the game server hosts it and reports to the city (duo_report:
## both paid per wave held); offline it's practice with a bot partner. Reuses RaidMatch's bodies, brains and nav.

var wave := 0                           ## 1-based while a wave is on; 0 before the first
var cleared := 0                        ## waves held
var breather := 0.0
var partner: PlayerBody


func setup(seed_value: int) -> void:
	match_seed = seed_value
	_rng.seed = seed_value
	raid_kind = "rival"
	if not kind in BusinessVenue.SAFEHOUSES:
		kind = "basement"
	nav = NavigationRegion3D.new()
	add_child(nav)
	venue = BusinessVenue.new()
	venue.kind = kind
	venue.title = title
	venue.fortify = fortify.duplicate()
	nav.add_child(venue)
	venue.build(with_environment)
	_bake()
	add_child(bullets)
	breached = true                         # the front is open from the start
	player = _body(UiKit.t("You"), DEF_TEAM, C.LAST_STAND_SPOTS[0], "def", str(Settings.get_value("profile", "avatar")))
	if player_is_bot:
		_brain(player, 0.6, true)
	partner = _body(UiKit.t("Partner"), DEF_TEAM, C.LAST_STAND_SPOTS[1], "def")
	_brain(partner, 0.65, true)
	for d in defenders:
		d.inventory.vest_level = 3
	breather = 3.0
	announced.emit(UiKit.t("Back to back. They're coming."), "alarm")


func waves_total() -> int:
	return C.LAST_STAND_WAVES.size()


func _spawn_wave() -> void:
	wave += 1
	var n: int = C.LAST_STAND_WAVES[wave - 1]
	for i in n:
		var back := wave >= 3 and i == n - 1
		var at := C.LAST_STAND_ALLEY if back else Vector3(-3.0 + i * 1.6, 0, 9.5 + (i % 2) * 1.5)
		_brain(_body(UiKit.t("Raider %d") % (attackers.size() + 1), ATT_TEAM, at, "att"), C.LAST_STAND_RAIDER_SKILL, false)
	announced.emit(UiKit.t("Wave %d of %d: %d of them.") % [wave, waves_total(), n], "alarm")


func _clear_wave() -> void:
	for a in attackers.duplicate():
		var br: BotBrain = brain_of.get(a)
		if br:
			brains.erase(br)
			brain_of.erase(a)
			br.queue_free()
		bodies.erase(a)
		a.queue_free()
	attackers.clear()
	for d in defenders:   # patch up: the downed stand, everyone's wounds are dressed and mags refilled
		if is_instance_valid(d) and not d.is_dead():
			d.respawn(d.global_position)


func bot_objective(b: PlayerBody) -> Dictionary:
	if result != "":
		return {}
	if b.get_meta("raid_side", "") == "att":
		var targets := defenders.filter(func(d: PlayerBody) -> bool: return _up(d))
		return {"pos": (targets[0] as PlayerBody).global_position if not targets.is_empty() else Vector3.ZERO, "push": true}
	var k := defenders.find(b)
	return {"pos": C.LAST_STAND_SPOTS[k], "walk": true} if k >= 0 and k < C.LAST_STAND_SPOTS.size() else {}


func _physics_process(dt: float) -> void:
	if result != "" or player == null:
		return
	t += dt
	if defenders.filter(func(d: PlayerBody) -> bool: return _up(d)).is_empty():
		announced.emit(UiKit.t("You're both down."), "bad")
		_end("lost")
		return
	if breather > 0.0:
		breather -= dt
		if breather <= 0.0:
			_spawn_wave()
		return
	if wave > 0 and attackers.filter(func(a: PlayerBody) -> bool: return _up(a)).is_empty():
		cleared = wave
		_clear_wave()
		if cleared >= waves_total():
			announced.emit(UiKit.t("That was the last of them. You held, together."), "good")
			_end("won")
			return
		announced.emit(UiKit.t("Wave cleared. Patch up: %d s.") % int(C.LAST_STAND_BREATHER_S), "good")
		breather = C.LAST_STAND_BREATHER_S
		return
	if t >= C.LAST_STAND_CAP_S:
		announced.emit(UiKit.t("They pull back before the end."), "info")
		_end("lost")


func time_left() -> float:
	return maxf(0.0, C.LAST_STAND_CAP_S - t)


func use_label() -> String:
	return ""


func escape() -> bool:
	return false


func _end(res: String) -> void:
	result = res
	for b in brain_of:
		(brain_of[b] as BotBrain).set_physics_process(false)
	results = {"result": res, "mode": "last_stand", "waves": cleared, "of": waves_total(), "time": t,
		"partner_up": _up(partner), "you_up": _up(player)}
	ended.emit(results)
