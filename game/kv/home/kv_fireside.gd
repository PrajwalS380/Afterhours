class_name KvFireside
extends Node3D
## Home (D-1849, D-1851, D-1852): you by your fire on the shore, behind you the wreck and the fort in the last light, and the watch with everything one can do. The first thing one sees, and where every night ends.

const SCENE := "res://game/kv/home/kv_fireside.tscn"
const NIGHT := "res://game/kv/survive/kv_survive_night.tscn"
const FACING := 0.10
const BOOTH := 1 << 12
const STAND := Vector2(-0.86, -3.30)       ## where you are, and where you go so My Story has room
const STAND_STORY := Vector2(1.12, -3.25)
## [where the lens stands, what it looks at, degrees].
const SHOTS := {
	"home": [Vector3(0.0, 2.75, 0.0), Vector3(0.0, 3.01, -10.0), 37.0],
	"near": [Vector3(-0.10, 2.70, -0.42), Vector3(0.0, 2.86, -10.0), 35.0],
	"chest": [Vector3(0.10, 2.72, -0.42), Vector3(0.22, 2.10, -3.70), 31.0],
	"story": [Vector3(0.10, 2.70, -0.25), Vector3(0.10, 2.90, -10.0), 36.0],
	"far": [Vector3(0.0, 2.75, 0.0), Vector3(0.55, 3.75, -10.0), 20.0],
}
## The skies one can live under. sun: where its light comes from, for the edge of you.
const SKIES := {
	"storm": {"file": "storm", "turn": -148.0, "env_k": 1.2, "sun": Vector3(-0.32, 0.16, -0.9), "sun_c": Color(1.0, 0.52, 0.27), "key": 2.3, "sun_k": 2.4, "fill": Color(0.80, 0.78, 1.0), "fill_k": 0.42, "mist": Color(0.80, 0.50, 0.42), "mist_k": 0.24, "glint": 0.5, "goes": 0.14,
		"from": Vector2(0.40, 0.55), "bolts": true, "falls": "rain", "wind": 0.6},
	"snow": {"file": "snow", "turn": -150.0, "env_k": 1.1, "sun": Vector3(-0.35, 0.3, -0.9), "sun_c": Color(1.0, 0.88, 0.80), "key": 1.0, "sun_k": 1.1, "fill": Color(0.84, 0.90, 1.0), "fill_k": 0.50, "mist": Color(0.74, 0.78, 0.86), "mist_k": 0.45, "glint": 0.3, "goes": 0.08,
		"from": Vector2(0.40, 0.55), "bolts": false, "falls": "snow", "wind": 0.35},
	"clear": {"file": "clear", "turn": -150.0, "env_k": 1.0, "sun": Vector3(-0.36, 0.24, -0.9), "sun_c": Color(0.66, 0.82, 1.0), "key": 0.75, "sun_k": 1.7, "fill": Color(0.55, 0.70, 1.0), "fill_k": 0.26, "mist": Color(0.30, 0.42, 0.56), "mist_k": 0.35, "glint": 0.9, "goes": 0.03,
		"from": Vector2(0.40, 0.55), "bolts": false, "falls": "", "wind": 0.3},
	"first_light": {"file": "first", "turn": -120.0, "env_k": 1.0, "sun": Vector3(-0.30, 0.12, -0.9), "sun_c": Color(1.0, 0.64, 0.48), "key": 1.1, "sun_k": 1.7, "fill": Color(0.86, 0.90, 1.0), "fill_k": 0.55, "mist": Color(0.84, 0.70, 0.74), "mist_k": 0.40, "glint": 0.4, "goes": 0.10,
		"from": Vector2(0.40, 0.55), "bolts": false, "falls": "", "wind": 0.45},
}

var land := KvCove.new()
var you := KvBody.new()
var eye := Camera3D.new()
var story := KvStory.kept()
var purse := KvPurse.kept()
var chest: KvChest                       ## the one the tide has left, while you open it
var sky := "storm"
var shot := "home"
var turn := 0.0                          ## rad, you turned by a finger
var _was: Array = []                     ## where the lens comes from
var _to := 1.0                           ## 0…1 of the way to the shot
var _to_s := 1.4
var _air := Environment.new()
var _sun := DirectionalLight3D.new()
var _fill := DirectionalLight3D.new()
var _key := OmniLight3D.new()            ## what the fire throws back from the stones: warm and soft, on your face
var _smooth := Viewport.MSAA_DISABLED
var _snow := CPUParticles3D.new()
var _drops := CPUParticles3D.new()
var fresh := []                          ## what the last night gave that you haven't looked at yet
var _booth := SubViewport.new()                  ## takes the picture of your face
var _lens := Camera3D.new()
var _pose_s := -1.0
var _crackle := AudioStreamPlayer.new()
var _thunder := AudioStreamPlayer.new()
var _at := Vector3.ZERO
var _facing := 0.0
var _wind := AudioStreamPlayer.new()
var face := KvHomeFace.new()
var _t := 0.0
# The film of a great find (chapter 69), s. It waits below 0. The fire goes out and all is still; what you hold wakes by its own light;
# it speaks, the sky answers, and the fire is back.
const NO_FILM := -100.0
const FILM_DARK := 0.8
const FILM_WAKES := 1.7
const FILM_SPEAKS := 3.7
const FILM_BACK := 5.3
const FILM_ENDS := 6.1
var _film := NO_FILM
var _found := ""


func _ready() -> void:
	KvShade.wanted = false                   # close to the fire a shadow has fingers and hair
	name = "Fireside"
	if story.newborn:                        # its number is drawn once
		story.save()
	KvShaders.warm()
	if OS.is_debug_build() and DisplayServer.get_name() != "headless":
		purse.for_testers()
	var we := WorldEnvironment.new()
	_air.background_mode = Environment.BG_COLOR              # the pictures bring their own colours: nothing is bent afterwards
	_air.background_color = Color(0.02, 0.02, 0.03)
	_air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_air.sky = Sky.new()
	_air.sky.radiance_size = Sky.RADIANCE_SIZE_128
	_air.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	if Graphics.tier > 0:
		_air.glow_enabled = true
		_air.glow_intensity = 0.5
		_air.glow_bloom = 0.0
		_air.glow_hdr_threshold = 1.0
	add_child(land)
	_air.sky.sky_material = land.env
	we.environment = _air
	add_child(we)
	_sun.light_specular = 0.35
	_sun.shadow_enabled = Graphics.tier > 0
	_sun.directional_shadow_max_distance = 9.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(_sun)
	_fill.shadow_enabled = false
	_fill.look_at_from_position(Vector3(1.6, 1.5, 3.0), Vector3.ZERO)
	add_child(_fill)
	_key.light_color = Color(1.0, 0.66, 0.42)
	_key.omni_range = 4.5
	_key.light_size = 0.6
	add_child(_key)
	_smooth = get_viewport().msaa_3d         # one person and a few pictures: every phone can draw smooth edges here
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_flakes()
	_build_booth()
	under(story.sky)
	you.who = story.who
	you.close_up = true
	add_child(you)
	KvWorn.prepare(you)
	dress()
	_at = _spot()
	_facing = FACING
	you.place(_at, FACING)
	add_child(eye)
	eye.far = 1500.0
	eye.make_current()
	for v: Array in [[_wind, KvSurviveNight.make_wind(), -20.0], [_crackle, KvFire.make_crackle(), -14.0], [_thunder, KvEdge.make_thunder(), -14.0]]:
		v[0].bus = KvSound.WORLD
		v[0].stream = v[1]
		v[0].volume_db = v[2]
		add_child(v[0])
	_wind.play()
	_crackle.play()
	land.struck.connect(func(after: float) -> void: get_tree().create_timer(after, false).timeout.connect(_thunder.play))
	var layer := CanvasLayer.new()
	face.home = self
	layer.add_child(face)
	add_child(layer)
	_see(0.0)


func _exit_tree() -> void:
	get_viewport().msaa_3d = _smooth


func _spot() -> Vector3:
	var p := _stand()
	return Vector3(p.x, land.ground(p.x, p.y) + 0.015, p.y)


## Between what lies on the left and what lies on the right: on a narrow screen you stand further in.
func _stand() -> Vector2:
	if shot == "story":
		return STAND_STORY
	var wide := face.size.x / maxf(face.size.y, 1.0)
	return Vector2(clampf((0.71 - wide * 0.5) * 2.21, STAND.x, 0.5), STAND.y) if shot == "home" and wide > 0.5 and wide < 2.2 else STAND


## Snow for the snowy sky: a few flakes near the lens are enough, the rest is far away.
func _flakes() -> void:
	_snow.amount = 260
	_snow.lifetime = 7.0
	_snow.preprocess = 7.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(9, 0.5, 7)
	_snow.position = Vector3(0, 7.0, -6.0)
	_snow.direction = Vector3(0.25, -1, 0)
	_snow.initial_velocity_min = 0.7
	_snow.initial_velocity_max = 1.2
	_snow.gravity = Vector3.ZERO
	_snow.scale_amount_min = 0.5
	_snow.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.022, 0.022)
	_snow.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = KvCove.dot()
	m.disable_fog = true
	_snow.material_override = m
	add_child(_snow)
	_drops.amount = 320                      # thin rain that catches the last light
	_drops.lifetime = 0.9
	_drops.preprocess = 1.0
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drops.emission_box_extents = Vector3(7, 0.6, 4.5)
	_drops.position = Vector3(-0.5, 7.2, -5.5)
	_drops.direction = Vector3(0.10, -1, 0)
	_drops.spread = 0.6
	_drops.initial_velocity_min = 8.0
	_drops.initial_velocity_max = 10.0
	_drops.gravity = Vector3.ZERO
	var line := QuadMesh.new()
	line.size = Vector2(0.0035, 0.34)
	_drops.mesh = line
	var thin := StandardMaterial3D.new()
	thin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	thin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	thin.albedo_color = Color(1.0, 0.84, 0.80, 0.20)
	thin.albedo_texture = KvCove.dot()
	thin.disable_fog = true
	_drops.material_override = thin
	add_child(_drops)


## As the Trunk and the Bench say.
func dress() -> void:
	you.become(story.who)
	KvWorn.prepare(you)
	you.set_when = "always"
	you.looks = purse.worn()
	you.wear(story.wear.values().filter(func(k: String) -> bool: return k != ""))
	you.set_wet(0.0)
	hold()
	_pose_s = 0.6


## Your face for the brass frame: the same person in the same light, taken once whenever something changed.
func portrait() -> Texture2D:
	return _booth.get_texture()


func _build_booth() -> void:
	_booth.size = Vector2i(320, 320)
	_booth.msaa_3d = Viewport.MSAA_4X
	_booth.transparent_bg = true
	_booth.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_booth)
	_booth.world_3d = get_viewport().world_3d
	_lens.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_lens.fov = 15.0
	_lens.cull_mask = BOOTH                  # only you: what lies behind is your profile card's own picture
	var soft := Environment.new()            # its own soft light, so your face can be seen under every sky
	soft.background_mode = Environment.BG_COLOR
	soft.background_color = Color.BLACK
	soft.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	soft.ambient_light_color = Color(1.0, 0.93, 0.88)
	soft.ambient_light_energy = 0.85
	soft.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	soft.tonemap_exposure = 1.25
	_lens.environment = soft
	_booth.add_child(_lens)
	_lens.current = true


func _pose(dt: float) -> void:
	if _pose_s < 0.0:
		return
	_pose_s -= dt
	if _pose_s >= 0.0:
		return
	for m: Node in you.find_children("*", "VisualInstance3D", true, false):
		if m is GeometryInstance3D:
			(m as VisualInstance3D).layers |= BOOTH
	var head := you.bone_at("head") + Vector3(0, 0.012, 0)
	var way := Vector3.BACK.rotated(Vector3.UP, _facing - 0.30)
	_lens.look_at_from_position(head + way * 1.55 + Vector3(0, 0.02, 0), head)
	_booth.render_target_update_mode = SubViewport.UPDATE_ONCE


## What stands beside you at home, in the look you have chosen for it.
func hold() -> void:
	var on := purse.worn()
	you.set_over(str(on.get("set", "")))
	you.looks = on
	you.hold(story.carry)


const CHEST_AT := Vector2(0.26, -3.62)

func land_chest(kind: String, id: String) -> void:
	chest_away(false)
	chest = KvChest.make(kind)
	var it: Node3D
	if KvSeaChests.is_dress(id):
		it = Node3D.new()
		var piece := id.get_slice("/", 1)
		it.add_child(KvSet.alone(you, piece) if KvSet.is_single(piece) else KvPieceShapes.thing(piece, "folded"))
	else:
		it = KvGunShape.held(id.get_slice("/", 0))
		KvGunLook.dress(it, id.get_slice("/", 1))
	add_child(chest)
	chest.position = Vector3(CHEST_AT.x, land.ground(CHEST_AT.x, CHEST_AT.y), CHEST_AT.y)
	chest.rotation.y = -0.10
	chest.lay(it)
	chest.gave.connect(func() -> void: Haptics.buzz(45, 0.9))
	chest.opened.connect(func() -> void: Haptics.buzz(30, 0.6))
	look("chest", 1.0)


## Somebody holds a thing out to you before it's yours: a gun in a look, with everything awake that can wake.
func try_on(id: String) -> void:
	var gun := id.get_slice("/", 0)
	var look := id.get_slice("/", 1)
	if gun == "set":
		you.set_over(look)
		return
	you.set_over(str(purse.worn().get("set", "")))
	you.looks = {"set": you.looks.get("set", ""), gun: "%s|%s|0" % [look, ",".join(KvLiving.POWERS)] if KvWakings.is_living(id) else look}
	you.hold("")
	you.hold(gun)
	if you.held is KvGunShape and KvGunLook.grade(look) == 4:
		KvGunLook.deed(you.held, 1.0)          # as it looks after a great night


## The great one: `wait` s until its hatch is open.
func find(id: String, wait: float) -> void:
	if Settings.reduced_motion():
		return
	_found = id
	_film = -wait


func filming() -> bool:
	return _film >= 0.0


## A touch goes on.
func film_skip() -> void:
	if _film > 0.4 and _film < FILM_BACK:
		if _film < FILM_SPEAKS:
			_wakes(false)
		_film = FILM_BACK


func film_off() -> void:
	if filming():
		_wakes(false)
	_film = NO_FILM
	_lit(1.0)


## How much of the page is there while the film runs.
func film_page() -> float:
	return 1.0 if _film < 0.0 else maxf(1.0 - smoothstep(0.0, 0.5, _film), smoothstep(FILM_BACK, FILM_ENDS, _film))


func _wakes(asleep: bool) -> void:
	if you.held is KvGunShape and you.held.living:
		you.held.living.set_process(not asleep)


func _lit(k: float) -> void:
	land.bright = k
	_sun.light_energy = SKIES[sky].sun_k * k
	_fill.light_energy = SKIES[sky].fill_k * k
	_air.ambient_light_energy = maxf(k, 0.10)
	var own := smoothstep(FILM_WAKES, FILM_SPEAKS, _film) if _film > 0.0 else 1.0
	_air.background_energy_multiplier = maxf(k, 0.12 + 0.75 * own)      # what shines back from its metal
	for q: CPUParticles3D in [_drops, _snow]:
		q.speed_scale = maxf(k, 0.02)        # the rain hangs still in the air
	_wind.volume_db = lerpf(-60.0, -20.0, sqrt(k))
	_crackle.volume_db = lerpf(-60.0, -14.0, sqrt(k))


func _run_film(dt: float) -> void:
	if _film == NO_FILM:
		return
	var was := _film
	_film += dt
	if _film < 0.0:
		return
	if was < 0.0:
		try_on(_found)
		_wakes(true)
		turn = 0.0
	var k := 1.0 - smoothstep(0.0, FILM_DARK, _film)
	if _film >= FILM_SPEAKS:
		k = smoothstep(FILM_SPEAKS, FILM_SPEAKS + 0.35, _film)
	_lit(k)
	var gun: KvLiving = you.held.living if you.held is KvGunShape else null
	if was < FILM_WAKES and _film >= FILM_WAKES:
		_wakes(false)
		Haptics.buzz(25, 0.5)
	if gun and _film < FILM_BACK + 0.5:
		gun.rises(smoothstep(FILM_WAKES, FILM_SPEAKS, _film) * (1.0 - smoothstep(FILM_BACK, FILM_BACK + 0.5, _film)))
	if was < FILM_SPEAKS and _film >= FILM_SPEAKS:
		if gun:
			gun.fired()
		land.strike()
		_thunder.play()
		Haptics.buzz(90, 1.0)
	if _film >= FILM_ENDS:
		_film = NO_FILM
		_lit(1.0)


## 0…1: how high you hold it up, and how near the lens is.
func _shows() -> float:
	return 0.0 if _film < 0.0 else smoothstep(0.1, FILM_WAKES, _film) * (1.0 - smoothstep(FILM_BACK - 0.3, FILM_ENDS, _film))


func chest_away(back := true) -> void:
	if chest:
		chest.queue_free()
		chest = null
	if back:
		look("home", 0.9)


func under(which: String) -> void:
	sky = which
	var s: Dictionary = SKIES[which]
	land.under(s)
	_sun.look_at_from_position((s.sun as Vector3) * 10.0, Vector3.ZERO)
	_sun.light_color = s.sun_c
	_sun.light_energy = s.sun_k
	_fill.light_color = s.fill
	_fill.light_energy = s.fill_k
	_snow.emitting = s.falls == "snow"
	_snow.visible = s.falls == "snow"
	_drops.emitting = s.falls == "rain"
	_drops.visible = s.falls == "rain"
	KvBody.wind = Vector3(1.0, 0, 0.35) * (1.0 + 4.0 * s.wind)
	KvBody.rain = 0.0


func look(at_what: String, seconds := 1.4) -> void:
	if shot == at_what:
		return
	_was = _now()
	shot = at_what
	_to = 0.0
	_to_s = seconds if not Settings.reduced_motion() else 0.01


func _shot(which: String) -> Array:
	var s: Array = SHOTS[which]
	return s


func _now() -> Array:
	var b := _shot(shot)
	if _to >= 1.0 or _was.is_empty():
		return b
	var k := smoothstep(0.0, 1.0, _to)
	return [(_was[0] as Vector3).lerp(b[0], k), (_was[1] as Vector3).lerp(b[1], k), lerpf(_was[2], b[2], k)]


func _see(dt: float) -> void:
	_to = minf(_to + dt / _to_s, 1.0)
	var a := _now()
	var near := _shows()
	if near > 0.0:                           # close to what you hold, slowly closer. The lens stays: the land is a picture taken from there
		var on := _at + Vector3(0.0, 1.37, 0.20)
		var from := (a[0] as Vector3).lerp(on, 0.06)
		a = [(a[0] as Vector3).lerp(from, near), ((a[0] as Vector3) + ((a[1] as Vector3) - a[0]).normalized() * 3.0).lerp(on, near), lerpf(a[2], 21.0 - 2.5 * smoothstep(0.0, FILM_BACK, _film), near)]
	var sway := Vector3.ZERO if Settings.reduced_motion() else Vector3.RIGHT * sin(_t * 0.31) * 0.045 + Vector3.UP * sin(_t * 0.23) * 0.02
	eye.global_position = a[0] + sway
	eye.look_at(a[1] + sway * 0.3)
	eye.fov = a[2]


func _process(dt: float) -> void:
	_t += dt
	_run_film(dt)
	_see(dt)
	var to := _spot() - _at
	to.y = 0.0
	var go := Vector3.ZERO
	if to.length() > 0.03:                   # you walk over to where the page has room for you
		go = to.normalized() * minf(1.7, to.length() * 3.5 + 0.15)
		_at += go * dt
		_at.y = lerpf(_at.y, _spot().y, 1.0 - exp(-dt * 4.0))
	var want := atan2(go.x, go.z) * 0.72 if go.length() > 0.5 else FACING + (0.22 if shot != "story" else -0.35) + turn
	_facing = lerp_angle(_facing, want, 1.0 - exp(-dt * 7.0))
	_key.position = _at + Vector3(1.75 if shot != "story" else -1.75, 1.50, 0.75)
	_key.light_energy = SKIES[sky].key * (1.0 + 0.10 * sin(_t * 7.3) + 0.06 * sin(_t * 12.7 + 1.0)) * land.bright
	_key.light_color = Color(1.0, 0.66, 0.42)
	if _film >= 0.0 and _film < FILM_SPEAKS:          # the same lamp, now as the light that comes out of the gun
		var own := smoothstep(FILM_WAKES, FILM_SPEAKS, _film)
		if own > 0.0:
			_key.position = _at + Vector3(0.10, 1.30, 0.62)
			_key.light_color = _own_light()
			_key.light_energy = own * (1.5 + 0.5 * sin(_t * 9.0))
	at_ease(you, Transform3D(Basis(Vector3.UP, _facing), _at), face.page in ["bench", "wakes", "wreck"], _shows())
	if go == Vector3.ZERO:                   # nobody can be painted while walking
		_pose(dt)
	you.move(dt, _at, _facing, go)
	you.look_at_point = eye.global_position if fmod(_t, 14.0) < 9.0 else Vector3(3.0, 1.9, -4.0)


func _own_light() -> Color:
	if you.held is KvGunShape and you.held.living:
		return Color(str(KvLiving.KINDS[you.held.living.kind].designs[you.held.living.design()].light_c))
	return Color(0.85, 0.80, 1.0)


## `up`: 0…1, held up before the lens. `shows`: a small one is held up, where it can be seen. How you stand when nothing hunts you: a long gun low across the body, or just arms.
static func at_ease(you: KvBody, me: Transform3D, shows: bool, up := 0.0) -> void:
	var tall := you.bone_rest("head").y / 1.60
	var long_gun: bool = KvGuns.is_gun(you.held_kind) and KvArms.LONG[you.held_kind] > 0.2
	if long_gun:
		var way := Vector3(0.80, -0.42, 0.42).lerp(Vector3(0.90, 0.24, 0.20), up).normalized()
		var palm := Vector3(-0.13, 1.06, 0.23).lerp(Vector3(-0.19, 1.27, 0.32), up) * tall
		you.held_way = me.basis * way
		you.held_top = me.basis * Vector3(0.35, 0.90, 0.25).normalized()
		you.reach[1] = me * palm
		you.reach[0] = me * (palm + way * 0.36)
		you.reach_k[0] = 1.0
		you.reach_k[1] = 1.0
		you.grip = 1.0
		return
	if KvGuns.is_gun(you.held_kind) and (shows or up > 0.0):      # before the coat
		you.held_way = me.basis * Vector3(0.80, 0.42, 0.42).normalized()
		you.held_top = me.basis * Vector3(-0.42, 0.88, 0.20).normalized()
		you.reach[1] = me * (Vector3(-0.17, 1.22, 0.30).lerp(Vector3(-0.20, 1.22, 0.38), up) * tall)
		you.reach_k[0] = 0.0
		you.reach_k[1] = 1.0 if shows else smoothstep(0.0, 0.6, up)
		you.grip = 1.0
		return
	you.reach_k[0] = 0.0
	you.held_way = Vector3.ZERO
	you.reach_k[1] = 0.0
	you.grip = 0.0
