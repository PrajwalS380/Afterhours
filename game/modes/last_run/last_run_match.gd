class_name LastRunMatch
extends Node3D
## One Last Run on the Glass Towers streets (DR-051 AC5–AC8, D-1086): the map, the player, the night's caches, the
## courier van with its escorts (parked inside until it is stopped) and police patrols sized by the phase table. Used
## by the Last Run scene (offline practice / the game server) and by the bot sim, where a bot plays.

const PlayerScene := preload("res://game/actors/player.tscn")
const COLORS := {"me": Color(0.35, 0.85, 1.0), "escort": Color(1.0, 0.35, 0.3), "police": Color(0.35, 0.5, 1.0)}

var match_seed := 1
var player_is_bot := false
var with_environment := true
var police_mult := 1.2                ## the Last Run phase's police multiplier (night.ts NIGHT_PHASES_DEFAULT)
var map: GlassTowersMap
var rules: LastRunRules
var player: PlayerBody
var van: CourierVan
var bodies: Array[PlayerBody] = []
var brains: Array[BotBrain] = []
var brain_of := {}
var bullets := BulletSim.new()
var cache_nodes := {}                 ## cache id → Node3D (the crate and its light)
var _escorts: Array[PlayerBody] = []
var _n := 0


func setup(cache_list: Array, have_key: bool, seconds: float, seed_value: int) -> void:
	match_seed = seed_value
	map = GlassTowersMap.new()
	add_child(map)
	map.build()
	if with_environment:
		map.palette.night_environment()
	add_child(bullets)
	player = _body("You", LastRunConfig.PLAYER_TEAM, LastRunConfig.START, "me")
	player.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	player.inventory.add_ammo("rifle", 210)
	player.inventory.add_med("bandage", 4)
	if player_is_bot:
		player.display_name = "Runner (bot)"
		_brain(player, 0.8)
	for i in LastRunConfig.police_count(police_mult):
		var cop := _bot("Officer %d" % (i + 1), "police", LastRunConfig.POLICE_POSTS[i])
		(brain_of[cop] as BotBrain).waypoints.assign([LastRunConfig.POLICE_POSTS[i], LastRunConfig.POLICE_POSTS[(i + 1) % LastRunConfig.POLICE_POSTS.size()]])
	van = CourierVan.new()
	van.with_lights = with_environment
	van.realistic = map.palette.realistic
	van.route = LastRunConfig.VAN_LOOP
	add_child(van)
	van.global_position = LastRunConfig.VAN_LOOP[0]
	for i in LastRunConfig.VAN_ESCORTS:
		var e := _bot("Escort %d" % (i + 1), "escort", Vector3(0, 0, -200 - i * 2))
		e.extract()                       # inside the van until it stops
		(brain_of[e] as BotBrain).set_physics_process(false)
		_escorts.append(e)
	rules = LastRunRules.new()
	rules.spawn_escorts = _spawn_escorts
	add_child(rules)
	rules.start(player, cache_list, have_key, seconds, van)
	for c in rules.caches:
		cache_nodes[c.id] = make_cache_node(self, c, with_environment)
	rules.cache_changed.connect(_on_cache_changed)


func _body(body_name: String, team: int, at: Vector3, look: String) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = body_name
	b.team = team
	_n += 1
	b.shooter_id = _n
	add_child(b)
	b.global_position = at
	b.reset_physics_interpolation()
	b.set_visor_color(COLORS[look])
	b.inventory.vest_level = 2
	b.set_meta("lastrun_kind", look)
	bodies.append(b)
	return b


func _bot(label: String, look: String, at: Vector3) -> PlayerBody:
	var b := _body(label, LastRunConfig.HOSTILE_TEAM, at, look)
	b.give_weapon(load("res://game/data/weapons/vesper9.tres"))   # solo-friendly: pistols, like the contracts
	b.inventory.vest_level = 1
	var brain := _brain(b, 0.3)
	brain.view_range = 22.0
	return b


func _brain(b: PlayerBody, difficulty: float) -> BotBrain:
	b.inventory.infinite_ammo = true
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = true
	brain.objective_provider = bot_objective
	brain.view_range = 40.0
	brain.fov_deg = 110.0
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brains.append(brain)
	brain_of[b] = brain
	return brain


func _spawn_escorts(at: Vector3) -> void:
	for i in _escorts.size():
		var e := _escorts[i]
		e.respawn(at + Vector3(2.0 if i == 0 else -2.0, 0, 1.5))
		(brain_of[e] as BotBrain).set_physics_process(true)


func teams() -> Array:
	return bodies.map(func(b: PlayerBody) -> int: return b.team)


func kinds() -> Array:
	return bodies.map(func(b: PlayerBody) -> String: return str(b.get_meta("lastrun_kind", "me")))


# ---------------------------------------------------------------- caches on the street

## A cache in the street: a crate with a glowing strip, a light pool and a tag. Phones online build the same.
static func make_cache_node(parent: Node, c: Dictionary, with_environment: bool) -> Node3D:
	var n := Node3D.new()
	n.name = "Cache_" + str(c.id)
	parent.add_child(n)
	n.global_position = c.pos
	var crate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 0.8, 0.8)
	crate.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.2, 0.16)
	mat.roughness = 0.8
	crate.material_override = mat
	crate.position.y = 0.4
	n.add_child(crate)
	if Greybox.use_realism():   # D-1445: a steel site box over the plain crate
		crate.visible = false
		var k := PartKit.new()
		if not PartKit.cached("lr_cache_box"):
			cache_box(k)
		k.commit(n, "Box", 120.0, "lr_cache_box")
	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(1.22, 0.06, 0.82)
	strip.mesh = sm
	strip.name = "Strip"
	strip.material_override = NightKit.glow_mat(Color(0.3, 1.0, 0.8), 3.0)
	strip.position.y = 0.62
	n.add_child(strip)
	if Greybox.use_realism():   # a thin light band round the box's foot, clear of the hasp (D-1445)
		sm.size = Vector3(1.21, 0.025, 0.81)
		strip.position.y = 0.17
	if with_environment:
		var l := OmniLight3D.new()
		l.name = "Glow"
		l.light_color = Color(0.3, 1.0, 0.8)
		l.light_energy = 1.2
		l.omni_range = 5.0
		l.position.y = 1.0
		n.add_child(l)
	var tag := Label3D.new()
	tag.name = "Tag"
	tag.text = UiKit.t("CACHE")
	tag.font_size = 56
	tag.pixel_size = 0.008
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 1.6
	tag.modulate = Color(0.3, 1.0, 0.8)
	n.add_child(tag)
	return n


## The cache as a steel job-site box 1.2 × 0.8 × 0.8 (D-1445; origin on the ground): a body with pressed ribs on
## every side and a drip rail, a crowned lid with a folded lip and a piano hinge, a hasp and a closed padlock on the
## front, a lifting handle at each end, skids underneath, a stencilled panel and scuffs and rust on the edges.
static func cache_box(k: PartKit) -> void:
	var paint := Color(0.2, 0.26, 0.18)
	k.box("paint", paint, Vector3(0, 0.36, 0), Vector3(1.16, 0.62, 0.76))                              # body
	for i in 7:   # ribs on the long faces
		var x := -0.48 + i * 0.16
		for sz: float in [-1.0, 1.0]:
			k.box("paint", paint.lightened(0.05), Vector3(x, 0.35, sz * 0.385), Vector3(0.05, 0.5, 0.012))
	for i in 3:   # and on the ends
		var z := -0.22 + i * 0.22
		for sx: float in [-1.0, 1.0]:
			k.box("paint", paint.lightened(0.05), Vector3(sx * 0.585, 0.35, z), Vector3(0.012, 0.5, 0.05))
	k.box("paint", paint.darkened(0.1), Vector3(0, 0.665, 0), Vector3(1.19, 0.02, 0.79))                # drip rail
	k.blob("paint", paint, Vector3(0, 0.72, 0), Vector3(0.6, 0.05, 0.4), Basis.IDENTITY, 0.18)       # crowned lid
	k.box("paint", paint.darkened(0.05), Vector3(0, 0.69, 0), Vector3(1.22, 0.04, 0.82))               # its folded lip
	k.cyl("metal", Color(0.3, 0.3, 0.28), Vector3(-0.56, 0.69, -0.41), Vector3(0.56, 0.69, -0.41), 0.012, -1.0, 8)   # hinge
	for sx: float in [-1.0, 1.0]:   # end handles
		k.box("metal_dark", Color(0.12, 0.12, 0.12), Vector3(sx * 0.6, 0.55, -0.1), Vector3(0.03, 0.04, 0.03))
		k.box("metal_dark", Color(0.12, 0.12, 0.12), Vector3(sx * 0.6, 0.55, 0.1), Vector3(0.03, 0.04, 0.03))
		k.cyl("metal_dark", Color(0.12, 0.12, 0.12), Vector3(sx * 0.625, 0.55, -0.1), Vector3(sx * 0.625, 0.55, 0.1), 0.012, -1.0, 8)
	for sz: float in [-0.28, 0.28]:   # skids
		k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(0, 0.025, sz), Vector3(1.18, 0.05, 0.08))
	var front := 0.41
	k.box("metal", Color(0.35, 0.35, 0.33), Vector3(0, 0.62, front), Vector3(0.08, 0.14, 0.012))      # hasp
	k.box("metal", Color(0.35, 0.35, 0.33), Vector3(0, 0.55, front + 0.01), Vector3(0.05, 0.04, 0.02))   # staple
	k.box("metal_bright", Color(0.7, 0.58, 0.3), Vector3(0, 0.46, front + 0.025), Vector3(0.06, 0.07, 0.025))   # padlock
	k.torus("metal_bright", Color(0.75, 0.75, 0.73), Vector3(0, 0.51, front + 0.025), Vector3.FORWARD, 0.022, 0.005, 12, 6)
	k.box("paint_matte", Color(0.78, 0.74, 0.6), Vector3(-0.34, 0.42, front - 0.012), Vector3(0.3, 0.12, 0.004))   # stencil panel
	k.fine = true
	for i in 4:   # stencil bars and scuffs
		k.box("paint_matte", paint.darkened(0.4), Vector3(-0.44 + i * 0.065, 0.42, front - 0.009), Vector3(0.04, 0.06, 0.002))
	for c: Vector3 in [Vector3(-0.58, 0.36, 0.38), Vector3(0.58, 0.36, 0.38), Vector3(-0.58, 0.36, -0.38), Vector3(0.58, 0.36, -0.38)]:
		k.box("metal_dark", Color(0.3, 0.2, 0.12), c, Vector3(0.025, 0.6, 0.025))
	k.box("metal_dark", Color(0.32, 0.22, 0.13), Vector3(0.25, 0.08, front - 0.008), Vector3(0.5, 0.06, 0.004))
	k.fine = false


func _on_cache_changed(id: String) -> void:
	show_cache_state(cache_nodes.get(id), rules.cache_by_id(id))


static func show_cache_state(n: Node3D, c: Dictionary) -> void:
	if n == null or c.is_empty():
		return
	var done: bool = c.state in ["opened", "taken"]
	(n.get_node("Strip") as Node3D).visible = not done
	if n.has_node("Glow"):
		(n.get_node("Glow") as Node3D).visible = not done
	(n.get_node("Tag") as Label3D).text = UiKit.t("OPENED") if c.state == "opened" else (UiKit.t("TAKEN") if c.state == "taken" else UiKit.t("CACHE"))
	(n.get_node("Tag") as Label3D).modulate = UiKit.MUTED if done else Color(0.3, 1.0, 0.8)


# ---------------------------------------------------------------- what each bot wants

func bot_objective(b: PlayerBody) -> Dictionary:
	if rules == null or not rules.running:
		return {}
	if b == player:
		return runner_goal(rules, player)
	return {}


## The sim's runner (and the online sim's phone bot): the nearest closed cache while holding a key, else the van.
static func runner_goal(r: LastRunRules, me: PlayerBody) -> Dictionary:
	if r.have_key:
		var best := {}
		var best_d := INF
		for c in r.caches:
			if c.state == "closed":
				var d := me.global_position.distance_to(c.pos)
				if d < best_d:
					best_d = d
					best = c
		if not best.is_empty():
			return {"pos": best.pos, "interact": true}
	if r.van and r.van.state in ["driving", "leaving", "waiting"]:
		return {"pos": r.van.global_position}
	return {"pos": LastRunConfig.START}
