class_name RaidMatch
extends Node3D
## A raid on a business, played (DR-070 part 3, D-1126): the business's own interior (BusinessVenue) with its
## fortifications as props, the owner and their staff inside, police with a warrant or a rival crew outside. Built on
## the same parts as the Job engine (DR-016): PlayerBody, BotBrain on a baked navigation mesh, ShotResolver damage.
##   shutters     the front takes 25 s to break instead of 8 (attackers must stand at it)
##   cameras      the defenders see them coming: attackers gather across the street and wait 10 s first;
##                without cameras they start at the door
##   hidden room  a defender holding USE at the evidence box for 5 s moves it there (the police find nothing)
##   escape exit  the owner can slip out the back (the raid is lost, but nobody takes you)
##   safe         rivals who win get no dirty money (the city applies it)
## The attackers win by holding their goal for 6 s (police: the evidence box in the back; rivals: the till) or when
## every defender is down. The defenders win when the clock runs out (120 s). Results go to the city through the game
## server (business_raid_report); offline it's a practice raid. Movement only through apply_command (T-19).

signal announced(text: String, kind: String)
signal ended(results: Dictionary)

const PlayerScene := preload("res://game/actors/player.tscn")
const C := preload("res://game/business/business_config.gd")
const DEF_TEAM := 1
const ATT_TEAM := 2

var kind := "garage"                     ## the business kind
var raid_kind := "police"                ## police | rival
var fortify := {}
var title := ""
var hold_s := C.RAID_HOLD_S
var player_is_bot := false               ## the sim: a bot plays the owner
var with_environment := true
var match_seed := 1
var nav: NavigationRegion3D
var venue: BusinessVenue
var door: StaticBody3D
var player: PlayerBody
var defenders: Array[PlayerBody] = []
var attackers: Array[PlayerBody] = []
var bodies: Array[PlayerBody] = []
var brains: Array[BotBrain] = []
var brain_of := {}
var bullets := BulletSim.new()
var t := 0.0
var breach := 0.0
var breached := false
var evidence_hold := 0.0
var evidence_moved := false
var goal_hold := 0.0                     ## attackers at their goal (s)
var escaped := false
var result := ""                         ## "" while running, then held | lost
var results := {}
var _wait := 0.0                         ## attackers wait across the street (cameras)
var _n := 0
var _rng := RandomNumberGenerator.new()


func setup(seed_value: int) -> void:
	match_seed = seed_value
	_rng.seed = seed_value
	nav = NavigationRegion3D.new()
	add_child(nav)
	venue = BusinessVenue.new()
	venue.kind = kind
	venue.title = title
	venue.fortify = fortify.duplicate()
	nav.add_child(venue)
	venue.build(with_environment)
	_door()
	_evidence_box()
	_bake()
	add_child(bullets)
	var me := _body(UiKit.t("You"), DEF_TEAM, C.RAID_DEF_SPOTS[0], "def", str(Settings.get_value("profile", "avatar")))
	player = me
	if player_is_bot:
		_brain(me, 0.6, true)
	# A safehouse (DR-076) has the two partners back to back; a business has the owner and two staff.
	var defs := 2 if safehouse() else C.RAID_DEF_SPOTS.size()
	for i in range(1, defs):
		_brain(_body(UiKit.t("Partner") if safehouse() else UiKit.t("Staff %d") % i, DEF_TEAM, C.RAID_DEF_SPOTS[i], "def"), 0.65, true)
	var cams := bool(fortify.get("cameras", false))
	_wait = C.RAID_CAMERA_WARN_S if cams else 0.0
	var dx := door_x()
	for i in (C.RAID_SAFEHOUSE_ATTACKERS if safehouse() else C.RAID_ATTACKERS):
		var at := Vector3(dx - 2.0 + i * 1.4, 0, 13.0 if cams else 7.4)
		var who := (UiKit.t("Officer %d") if raid_kind == "police" else UiKit.t("Rival %d")) % (i + 1)
		_brain(_body(who, ATT_TEAM, at, "att"), 0.35, false)
	announced.emit(opening_line("safehouse" if safehouse() else raid_kind, cams), "alarm")


## The first thing the defenders hear (also used by tests).
static func opening_line(rk: String, cams: bool) -> String:
	var who := UiKit.t("Police with a warrant") if rk == "police" else (UiKit.t("A crew that found your safehouse") if rk == "safehouse" else UiKit.t("A rival crew"))
	return (UiKit.t("%s across the street. The cameras give you %d s.") % [who, int(C.RAID_CAMERA_WARN_S)]) if cams \
		else (UiKit.t("%s at the door!") % who)


## The partners' safehouse (DR-076, D-1128) rather than a business.
func safehouse() -> bool:
	return kind in BusinessVenue.SAFEHOUSES


func door_x() -> float:
	return -1.2 if kind == "garage" else 0.0


func door_out() -> Vector3:
	return Vector3(door_x(), 0, C.D * 0.5 + 1.0)


func breach_need() -> float:
	return C.RAID_BREACH_SHUTTERS_S if fortify.get("shutters", false) else C.RAID_BREACH_S


## The front is barred for the raid: rolled-down shutters, or the locked door.
func _door() -> void:
	door = StaticBody3D.new()
	door.name = "FrontDoor"
	var w := 4.8 if kind == "garage" else 2.8
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, C.CEIL - 0.7, 0.2)
	shape.shape = box
	door.add_child(shape)
	var m := BoxMesh.new()
	m.size = box.size
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = NightKit.paint(Color(0.34, 0.36, 0.38), 0.5, 0.7) if fortify.get("shutters", false) else NightKit.paint(Color(0.29, 0.21, 0.15), 0.7)
	door.add_child(mi)
	nav.add_child(door)
	door.position = Vector3(door_x(), (C.CEIL - 0.7) * 0.5, C.D * 0.5)


func _evidence_box() -> void:
	var m := BoxMesh.new()
	m.size = Vector3(0.6, 0.45, 0.45)
	var mi := NightKit.mesh(self, m, NightKit.paint(Color(0.55, 0.42, 0.26), 0.9), C.RAID_EVIDENCE + Vector3(0, 0.23, -0.6))
	mi.name = "Evidence"


func _bake() -> void:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.5
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.navigation_mesh = nm
	nav.bake_navigation_mesh(false)


func _body(body_name: String, team: int, at: Vector3, side: String, avatar := "") -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = body_name
	b.team = team
	_n += 1
	b.shooter_id = _n
	if side == "att" and raid_kind == "police":
		b.outfit = {"jacket": Color("2b3a52"), "trousers": Color("1b2029")}
	add_child(b)
	if avatar == "":
		avatar = AvatarRecipe.random(_rng).to_code()
	b.set_avatar(avatar)
	b.global_position = at + Vector3(0, 0.05, 0)
	b.reset_physics_interpolation()
	b.set_visor_color(Color(0.35, 0.85, 1.0) if side == "def" else (Color(0.35, 0.5, 1.0) if raid_kind == "police" else Color(1.0, 0.35, 0.3)))
	# Defenders keep a rifle behind the counter; police bring rifles, a rival crew pistols.
	b.give_weapon(load("res://game/data/weapons/vesper9.tres" if side == "att" and raid_kind == "rival" else "res://game/data/weapons/kestrel_ar.tres"))
	b.inventory.add_ammo("pistol", 90)
	b.inventory.add_ammo("rifle", 120)
	b.inventory.add_med("bandage", 2)
	b.inventory.vest_level = 2
	b.set_meta("raid_side", side)
	b.is_bot = b != player and body_name != UiKit.t("You")
	bodies.append(b)
	if side == "def":
		defenders.append(b)
	else:
		attackers.append(b)
	return b


func _brain(b: PlayerBody, difficulty: float, defender: bool) -> BotBrain:
	b.inventory.infinite_ammo = true
	b.is_bot = true
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = true
	brain.careful = true
	brain.objective_provider = bot_objective
	brain.view_range = 30.0
	brain.fov_deg = 120.0
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brains.append(brain)
	brain_of[b] = brain
	return brain


# ---------------------------------------------------------------- what each bot wants

func bot_objective(b: PlayerBody) -> Dictionary:
	if result != "":
		return {}
	if b.get_meta("raid_side", "") == "att":
		if _wait > 0.0:
			return {"pos": b.global_position, "walk": true}
		if not breached:
			var i := attackers.find(b)
			return {"pos": door_out() + Vector3(-1.0 + (i % 3) * 1.0, 0, 0.4 * (i / 3)), "push": true}
		return {"pos": goal_pos(), "push": true}
	var k := defenders.find(b)
	if k == 1 and fortify.get("hidden_room", false) and not evidence_moved and raid_kind == "police":
		return {"pos": C.RAID_EVIDENCE, "interact": true}
	if k >= 0 and k < C.RAID_DEF_SPOTS.size():
		return {"pos": C.RAID_DEF_SPOTS[k], "walk": true}
	return {}


func goal_pos() -> Vector3:
	return C.RAID_EVIDENCE if raid_kind == "police" or safehouse() else C.COUNTER


# ---------------------------------------------------------------- the rules

func _physics_process(dt: float) -> void:
	if result != "" or player == null:
		return
	t += dt
	if _wait > 0.0:
		_wait -= dt
		if _wait <= 0.0:
			announced.emit(UiKit.t("They're crossing the street."), "alarm")
	elif not breached:
		var at_door := attackers.filter(func(a: PlayerBody) -> bool:
			return _up(a) and BusinessLoop.near(a.global_position, door_out(), 2.4)).size()
		if at_door > 0:
			breach += dt
			if breach >= breach_need():
				_breach()
	_evidence(dt)
	_trap()
	var at_goal := attackers.filter(func(a: PlayerBody) -> bool: return breached and _up(a) and BusinessLoop.near(a.global_position, goal_pos(), 1.8)).size()
	goal_hold = goal_hold + dt if at_goal > 0 else maxf(0.0, goal_hold - dt)
	if goal_hold >= C.RAID_SECURE_S:
		announced.emit(UiKit.t("They've secured the back room.") if raid_kind == "police" else (UiKit.t("They're at the vault door. The place is burned.") if safehouse() else UiKit.t("They've cleaned out the till.")), "bad")
		_end("lost")
		return
	if defenders.filter(func(d: PlayerBody) -> bool: return _up(d)).is_empty():
		announced.emit(UiKit.t("Everyone inside is down."), "bad")
		_end("lost")
		return
	if attackers.filter(func(a: PlayerBody) -> bool: return _up(a)).is_empty():
		announced.emit(UiKit.t("They're all down. The raid is over."), "good")
		_end("held")
		return
	if t >= hold_s + (C.RAID_CAMERA_WARN_S if fortify.get("cameras", false) else 0.0):
		announced.emit(UiKit.t("They pull back. You held."), "good")
		_end("held")


func _up(b: PlayerBody) -> bool:
	return is_instance_valid(b) and b.is_alive() and not b.is_downed()


func time_left() -> float:
	return maxf(0.0, hold_s + (C.RAID_CAMERA_WARN_S if fortify.get("cameras", false) else 0.0) - t)


func _breach() -> void:
	breached = true
	nav.remove_child(door)
	door.queue_free()
	door = null
	nav.bake_navigation_mesh(false)
	announced.emit(UiKit.t("They're through the front!"), "alarm")


## The trap with a warning (safehouse upgrade): the first raider through the door is stunned for a moment.
var trap_sprung := false


func _trap() -> void:
	if trap_sprung or not breached or not fortify.get("trap", false):
		return
	for a in attackers:
		if _up(a) and BusinessVenue.indoors(a.global_position) and a.global_position.z > C.D * 0.5 - 1.6:
			trap_sprung = true
			a.stun(C.RAID_TRAP_STUN_S, self)
			announced.emit(UiKit.t("The trap goes off: one of them is stunned."), "good")
			return


## A defender holding USE at the evidence box (hidden room only) moves it out of sight.
func _evidence(dt: float) -> void:
	if evidence_moved or not fortify.get("hidden_room", false):
		return
	var holding := defenders.filter(func(d: PlayerBody) -> bool:
		return _up(d) and d.interact_held and BusinessLoop.near(d.global_position, C.RAID_EVIDENCE, 1.4)).size()
	evidence_hold = evidence_hold + dt if holding > 0 else 0.0
	if evidence_hold >= C.RAID_EVIDENCE_HOLD_S:
		evidence_moved = true
		var box := get_node_or_null("Evidence")
		if box:
			box.visible = false
		announced.emit(UiKit.t("The ledgers are in the hidden room."), "good")


## The owner slips out the back (escape exit only).
func escape() -> bool:
	if result != "" or not fortify.get("escape_exit", false) or not _up(player):
		return false
	if not BusinessLoop.near(player.global_position, C.RAID_EXIT, 1.6):
		return false
	escaped = true
	announced.emit(UiKit.t("Out the back and into the alley."), "info")
	_end("escaped" if safehouse() else "lost")
	return true


## What USE does for the owner here ("" = nothing).
func use_label() -> String:
	if result != "":
		return ""
	if fortify.get("escape_exit", false) and BusinessLoop.near(player.global_position, C.RAID_EXIT, 1.6):
		return UiKit.t("SLIP OUT")
	if fortify.get("hidden_room", false) and not evidence_moved and BusinessLoop.near(player.global_position, C.RAID_EVIDENCE, 1.4):
		return UiKit.t("HIDE")
	return ""


## Damage to repair (0–100): less with shutters and when held (also used by tests).
static func damage_for(res: String, was_breached: bool, shutters: bool) -> int:
	if res == "escaped":
		return 0
	if res == "held":
		return 20 if was_breached else 5
	return 35 if shutters else 50


func _end(res: String) -> void:
	result = res
	for b in brain_of:
		(brain_of[b] as BotBrain).set_physics_process(false)
	results = {"result": res, "kind": raid_kind, "safehouse": safehouse(), "evidence_moved": evidence_moved, "breached": breached, "escaped": escaped,
		"damage": damage_for(res, breached, bool(fortify.get("shutters", false))), "time": t,
		"attackers_down": attackers.filter(func(a: PlayerBody) -> bool: return not _up(a)).size(),
		"defenders_down": defenders.filter(func(d: PlayerBody) -> bool: return not _up(d)).size()}
	ended.emit(results)
