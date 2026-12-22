class_name TrainRide
extends Control
## Riding the local train (SYS-W11, D-1185). You get on at Sodium Bay (the Night Market's station) only while the
## train waits with its doors open, and the ride is a short scene, not free roam: you sit inside a Line 1 coach
## (steel benches, poles, swinging grab handles, ceiling fans, tube lights, the doorway left open the way local
## trains run) while the night city slides past the windows. The train calls at Harbour Road (doors stay shut: that
## station opens with the free-roam city) and comes back round to Sodium Bay, where you get off.
## Everything is built in code in its own 3D world on top of the hub (the hub keeps running underneath).
## Reduced motion: no sway or swinging handles. "Skip the ride" jumps to the arrival.
## Emits `finished` when you step off.

signal finished

const LT := preload("res://game/modes/last_train/last_train_config.gd")   ## the coach's sizes
const ACC := 2.0                      ## m/s² pulling away and braking
const TOP := 16.0                     ## m/s, the same as the train seen from the hub
## The ride, in order: [phase, seconds]. Speeds: close/dwell/open 0, accel/brake ramps, cruise TOP.
const PLAN := [["close", 2.5], ["accel", 8.0], ["cruise", 9.0], ["brake", 8.0], ["dwell", 5.0],
	["accel", 8.0], ["cruise", 9.0], ["brake", 8.0], ["open", 4.0]]
const STOPS := ["Harbour Road", "Sodium Bay"]
const SPAN := 320.0                   ## m of city kept around the train (it wraps)
const CAM := Vector3(-3.2, 1.15, 0.95)
const CAM_ROT := Vector3(-3.0, -38.0, 0.0)
const CITY_Y := -1.2                  ## the sections are drawn from the rail head; this coach's floor is y 0

var reduced := false
var time_scale := 1.0                 ## tests speed the ride up
var sound_on := true
var t := 0.0
var dist := 0.0
var done := false
var _viewport: SubViewport
var _world: Node3D
var _outside: Node3D
var _cam: Camera3D
var _handles: Array[Node3D] = []
var _city: Array[MeshInstance3D] = []
var _masts: MultiMeshInstance3D
var _platforms: Array[Node3D] = []
var _board: Label
var _caption: Label
var _get_off: Button
var _skip: Button
var _run: AudioStreamPlayer
var _fx: AudioStreamPlayer
var _horned := false
var _said := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	reduced = Settings.reduced_motion()
	if DisplayServer.get_name() == "headless":
		sound_on = false
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X if int(Graphics.tier) >= 1 else Viewport.MSAA_DISABLED
	box.add_child(_viewport)
	_world = Node3D.new()
	_viewport.add_child(_world)
	_build_world()
	_build_ui()
	if sound_on:
		var snd: Dictionary = SoundBank.train_sounds()
		_run = AudioStreamPlayer.new()
		_run.stream = snd.run
		_run.volume_db = -30.0
		add_child(_run)
		_run.play()
		_fx = AudioStreamPlayer.new()
		add_child(_fx)
		_play(snd.doors, -8.0)
	_update(0.0)


## Where the ride is at time s: {phase, leg (0 = to Harbour Road, 1 = to Sodium Bay), speed, dist, stop_in}.
static func at(s: float) -> Dictionary:
	var start := 0.0
	var d := 0.0
	var leg := 0
	for i in PLAN.size():
		var ph: String = PLAN[i][0]
		var len: float = PLAN[i][1]
		var u := clampf(s - start, 0.0, len)
		var v0 := 0.0
		var v := 0.0
		match ph:
			"accel":
				v = minf(TOP, ACC * u)
				d += ACC * u * u * 0.5
			"cruise":
				v = TOP
				d += TOP * u
			"brake":
				v0 = TOP
				v = maxf(0.0, v0 - ACC * u)
				d += v0 * u - ACC * u * u * 0.5
		if s < start + len or i == PLAN.size() - 1:
			return {"phase": ph, "leg": leg, "speed": v, "dist": d, "index": i}
		start += len
		if ph == "dwell":
			leg = 1
	return {}


static func total_s() -> float:
	var s := 0.0
	for p in PLAN:
		s += float(p[1])
	return s


## The distance at which the train stands still at each stop (Harbour Road, Sodium Bay).
static func stop_dists() -> Array:
	var out := []
	var s := 0.0
	for p in PLAN:
		s += float(p[1])
		if p[0] == "brake":
			out.append(float(at(s - 0.001).dist))
	return out


func _process(delta: float) -> void:
	if done:
		return
	t += delta * time_scale
	_update(delta)


func _update(delta: float) -> void:
	var a := at(t)
	dist = float(a.dist)
	var speed := float(a.speed)
	var ph := str(a.phase)
	_place_outside()
	# The coach: sway and rail-joint bumps grow with speed; handles swing (not with reduced motion).
	var k := speed / TOP
	if not reduced:
		var bump := 0.0
		var joint := fposmod(dist, 13.0)
		if joint < 0.35:
			bump = -0.012 * k * (1.0 - joint / 0.35)
		_cam.position = CAM + Vector3(0.0, bump + sin(t * 2.1) * 0.004 * k, sin(t * 1.3) * 0.015 * k)
		_cam.rotation_degrees = CAM_ROT + Vector3(0.0, 0.0, sin(t * 0.9) * 0.6 * k)
		var lean := -2.0 * ACC if ph == "accel" else (2.0 * ACC if ph == "brake" else 0.0)
		for i in _handles.size():
			_handles[i].rotation_degrees.z = lean * 1.6 + sin(t * 1.7 + i * 0.7) * 6.0 * k
	if _run != null:
		_run.volume_db = linear_to_db(0.08 + 0.92 * k) - 6.0
		_run.pitch_scale = 0.7 + 0.45 * k
	if sound_on and not _horned and int(a.index) == 2:
		_horned = true
		_play(SoundBank.train_sounds().horn, -10.0)
	_captions(a)
	if ph == "open" and not _get_off.visible:
		_get_off.visible = true
		_skip.visible = false
		if sound_on:
			_play(SoundBank.train_sounds().doors, -8.0)
	if t >= total_s() + 6.0:
		get_off()   # nobody stays on past the doors closing again


func _captions(a: Dictionary) -> void:
	var ph := str(a.phase)
	var next: String = STOPS[int(a.leg)]
	var key := ph + str(a.leg)
	if key == _said:
		return
	_said = key
	_board.text = UiKit.t("LINE 1 · NEXT: %s") % UiKit.t(next).to_upper()
	match ph:
		"close":
			_caption.text = UiKit.t("Doors closing. Please stand clear.")
		"accel", "cruise":
			_caption.text = UiKit.t("Next station: %s") % UiKit.t(next)
		"brake":
			_caption.text = UiKit.t("Arriving at %s") % UiKit.t(next)
		"dwell":
			_board.text = UiKit.t("LINE 1 · %s") % UiKit.t(next).to_upper()
			_caption.text = UiKit.t("Harbour Road. This station opens with the free-roam city; nobody gets on or off here yet.")
		"open":
			_board.text = UiKit.t("LINE 1 · %s") % UiKit.t(next).to_upper()
			_caption.text = UiKit.t("Sodium Bay, for the Night Market. Doors open.")


## Jumps to the arrival at Sodium Bay.
func skip() -> void:
	var s := 0.0
	for i in PLAN.size() - 1:
		s += float(PLAN[i][1])
	t = s
	_update(0.0)


func get_off() -> void:
	if done:
		return
	done = true
	finished.emit()


func _play(stream: AudioStream, db: float) -> void:
	if _fx == null:
		return
	_fx.stream = stream
	_fx.volume_db = db
	_fx.play()


# ---------------------------------------------------------------- the world

func _build_ui() -> void:
	var top := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.03, 0.92)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	top.add_theme_stylebox_override("panel", sb)
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-260, 18)
	top.custom_minimum_size = Vector2(520, 0)
	add_child(top)
	_board = UiKit.label("", 24, Color(1.0, 0.55, 0.1))      # the coach's orange LED board
	_board.name = "Board"
	_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_board)
	_caption = UiKit.label("", 20, UiKit.TEXT)
	_caption.name = "Caption"
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.position = Vector2(-380, -150)
	_caption.custom_minimum_size = Vector2(760, 0)
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_caption.add_theme_constant_override("outline_size", 6)
	add_child(_caption)
	_get_off = UiKit.button("Get off at Sodium Bay", 22, get_off)
	_get_off.name = "GetOff"
	_get_off.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_get_off.position = Vector2(-170, -96)
	_get_off.custom_minimum_size = Vector2(340, 64)
	_get_off.visible = false
	add_child(_get_off)
	_skip = UiKit.button("Skip the ride", 16, skip)
	_skip.name = "Skip"
	_skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.position = Vector2(-200, -70)
	_skip.custom_minimum_size = Vector2(170, 48)
	add_child(_skip)


func _build_world() -> void:
	var real := DisplayServer.get_name() != "headless"
	var we := WorldEnvironment.new()
	we.environment = NightKit.environment("humid haze", Graphics.profile()) if real else Environment.new()
	we.environment.tonemap_exposure = 1.4 if real else 1.0
	_world.add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.position = CAM                          # sitting on the near bench, looking down the coach to the doorway
	_cam.rotation_degrees = CAM_ROT
	_cam.near = 0.05
	_cam.far = 320.0
	_world.add_child(_cam)
	_cam.current = true
	_build_coach()
	_outside = Node3D.new()
	_outside.name = "Outside"
	_world.add_child(_outside)
	_build_city()


## The coach inside, heading +x, floor at y 0: the same Line 1 coach as LAST TRAIN (D-1586, TrainParts.inside): a
## painted shell with open window bays and doorways, then every fitting on it.
func _build_coach() -> void:
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := Color(0.5, 0.58, 0.53)
	var L := LT.COACH_L
	var W := LT.WIDTH
	var H := LT.INSIDE_H
	Train._box(paint, Vector3(0, -0.05, 0), Vector3(L, 0.1, W), Color(0.2, 0.2, 0.2))
	Train._box(paint, Vector3(0, H + 0.05, 0), Vector3(L, 0.1, W), Color(0.72, 0.72, 0.66))
	var from := -L * 0.5
	for d: float in LT.DOORS_X + [L * 0.5 + LT.DOOR_W * 0.5]:
		var to := minf(d - LT.DOOR_W * 0.5, L * 0.5)
		for side: float in [-1.0, 1.0]:
			var z := side * (W * 0.5 - 0.05)
			var mid := (from + to) * 0.5
			Train._box(paint, Vector3(mid, 0.5, z), Vector3(to - from, 1.0, 0.1), green)
			Train._box(paint, Vector3(mid, (1.7 + H) * 0.5, z), Vector3(to - from, H - 1.7, 0.1), green)
			for e: float in [from + 0.08, to - 0.08]:
				Train._box(paint, Vector3(e, 1.35, z), Vector3(0.16, 0.7, 0.1), green)
			if d < L * 0.5:
				Train._box(paint, Vector3(d, (LT.DOOR_H + H) * 0.5, z), Vector3(LT.DOOR_W, H - LT.DOOR_H, 0.1), green)
		from = d + LT.DOOR_W * 0.5
	# The coach ends: a wall with the gangway door to the next coach (its window lit by that coach).
	for ex: float in [-1.0, 1.0]:
		var wx: float = ex * L * 0.5
		for z: float in [-0.975, 0.975]:
			Train._box(paint, Vector3(wx, H * 0.5, z), Vector3(0.1, H, 1.05), green)
		Train._box(paint, Vector3(wx, 2.22, 0), Vector3(0.1, 0.56, 0.9), green)
		Train._box(paint, Vector3(wx, 0.97, 0), Vector3(0.08, 1.94, 0.9), Color(0.16, 0.2, 0.19))
		Train._box(glow, Vector3(wx - ex * 0.05, 1.45, 0), Vector3(0.02, 0.5, 0.5), Color(0.55, 0.62, 0.56))
	var lx0 := -L * 0.5 + 1.5
	while lx0 < L * 0.5 - 1.0:                                                                   # tubes, in the housings of TrainParts.inside
		for z: float in [-0.62, 0.62]:
			Train._box(glow, Vector3(lx0, H - 0.07, z), Vector3(1.2, 0.035, 0.05), Color(1.1, 1.18, 1.12))
		lx0 += 2.5
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.roughness = 0.55
	pm.metallic = 0.15
	var gm := StandardMaterial3D.new()
	gm.vertex_color_use_as_albedo = true
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	for pair in [[paint, pm, "Coach"], [glow, gm, "CoachLights"]]:
		var mi := MeshInstance3D.new()
		mi.name = pair[2]
		mi.mesh = (pair[0] as SurfaceTool).commit()
		mi.material_override = pair[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(mi)
	for lx in [-4.9, 4.9]:                                                                       # the tube lights' light
		var o := OmniLight3D.new()
		o.position = Vector3(lx, H - 0.3, 0)
		o.light_color = Color(0.85, 0.95, 0.9)
		o.light_energy = 1.7
		o.omni_range = 7.5
		_world.add_child(o)
	var parts := Node3D.new()
	parts.name = "CoachParts"
	_world.add_child(parts)
	var inside := PartKit.new(false)
	if not PartKit.cached("ride_inside"):
		TrainParts.inside(inside, 0.0, H, W * 0.5, L, LT.DOORS_X, LT.DOOR_W, LT.DOOR_H)
	inside.commit(parts, "Inside", 40.0, "ride_inside")
	var k := PartKit.new()   # D-1378: caged fans, the overhead rails and their hangers
	if not PartKit.cached("ride_coach"):
		TrainParts.ride_coach(k, L, H)
	k.commit(parts, "Look", 40.0, "ride_coach")
	# Grab handles hanging from the rails: they swing with the train. D-1454: one mesh each (clamp, strap, buckle,
	# ring and grip sleeve, all one finish), so a handle is a single draw call.
	var hk := PartKit.new(false)
	grab_handle(hk)
	var hm := hk.mesh()
	var hx := -8.0
	while hx <= 8.0:
		for side in [-1.0, 1.0]:
			var h := Node3D.new()
			h.position = Vector3(hx, 1.95, side * 0.55)
			var mi := MeshInstance3D.new()
			mi.mesh = hm
			h.add_child(mi)
			_world.add_child(h)
			_handles.append(h)
		hx += 1.0


## A hanging grab handle (D-1454; origin on the rail): a grey clamp round the rail with its screw, a yellow webbing
## strap stitched back on itself, a buckle, a moulded yellow ring and a black grip sleeve along its bottom.
static func grab_handle(k: PartKit) -> void:
	var yellow := Color(0.95, 0.75, 0.1)
	k.box("plastic_gloss", Color(0.55, 0.56, 0.56), Vector3(0, 0.0, 0), Vector3(0.04, 0.05, 0.045))
	k.cyl("plastic_gloss", Color(0.7, 0.7, 0.7), Vector3(0, 0.0, 0.023), Vector3(0, 0.0, 0.03), 0.006, -1.0, 6)
	k.box("plastic_gloss", yellow.darkened(0.15), Vector3(0, -0.15, 0), Vector3(0.026, 0.22, 0.006))
	k.box("plastic_gloss", yellow.darkened(0.25), Vector3(0, -0.1, 0.004), Vector3(0.026, 0.08, 0.003))   # folded back
	for y: float in [-0.065, -0.135]:
		k.box("plastic_gloss", yellow.darkened(0.4), Vector3(0, y, 0.0058), Vector3(0.02, 0.002, 0.001))   # stitching
	k.box("plastic_gloss", Color(0.2, 0.2, 0.2), Vector3(0, -0.265, 0), Vector3(0.032, 0.02, 0.012))   # buckle
	k.torus("plastic_gloss", yellow, Vector3(0, -0.335, 0), Vector3.BACK, 0.06, 0.009, 18, 6)
	k.cyl("plastic_gloss", Color(0.06, 0.06, 0.06), Vector3(-0.035, -0.389, 0), Vector3(0.035, -0.389, 0), 0.012, -1.0, 8)


## The city outside (D-1586): the same street-by-street sections LAST TRAIN runs through (TracksideParts), moved past
## whole, with the overhead-line masts close to the glass.
func _build_city() -> void:
	if DisplayServer.get_name() != "headless":
		for i in int(SPAN / TracksideParts.L):
			var mi := MeshInstance3D.new()
			mi.name = "City%d" % i
			mi.mesh = TracksideParts.section(i)
			mi.material_override = TracksideParts.material()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position.y = CITY_Y
			_outside.add_child(mi)
			_city.append(mi)
		var bed := BoxMesh.new()                      # the ballast bed and the lineside path
		bed.size = Vector3(SPAN, 0.1, 6.6)
		NightKit.mesh(_world, bed, NightKit.paint(Color(0.12, 0.115, 0.11), 1.0), Vector3(0, CITY_Y - 0.1, -4.9))
	# Wire masts just outside the window, every 20 m: they flick past and sell the speed.
	var mast_kit := PartKit.new(false)   # D-1413: a real overhead-line mast, not a post
	TrainParts.ohle_mast(mast_kit)
	var mmm := MultiMesh.new()
	mmm.transform_format = MultiMesh.TRANSFORM_3D
	mmm.mesh = mast_kit.mesh()
	mmm.instance_count = int(SPAN / 20.0)
	_masts = MultiMeshInstance3D.new()
	_masts.multimesh = mmm
	_outside.add_child(_masts)
	# The two platforms, standing where the train stops.
	var stops := stop_dists()
	for i in STOPS.size():
		var p := _platform(str(STOPS[i]))
		p.set_meta("at", float(stops[i]))
		_outside.add_child(p)
		_platforms.append(p)


func _platform(station: String) -> Node3D:
	var p := Node3D.new()
	p.name = "Platform_" + station.replace(" ", "")
	# D-1413: the deck, coping, tactile strip, canopy, lights, benches and bins as real parts.
	var k := PartKit.new()
	if not PartKit.cached("ride_platform"):
		TrainParts.platform(k)
	k.commit(p, "Look", 120.0, "ride_platform")
	var board_m := BoxMesh.new()
	board_m.size = Vector3(4.2, 0.8, 0.06)
	for bx in [-20.0, 4.0, 26.0]:
		NightKit.mesh(p, board_m, NightKit.paint(Color(0.92, 0.86, 0.2), 0.6), Vector3(bx, 2.5, -5.0))
		var l := Label3D.new()
		l.text = station.to_upper()
		l.font_size = 96
		l.pixel_size = 0.0042
		l.modulate = Color(0.08, 0.08, 0.1)
		l.outline_size = 0
		l.position = Vector3(bx, 2.5, -4.96)
		p.add_child(l)
	return p


## Moves the city past the coach for the current distance.
func _place_outside() -> void:
	for i in _city.size():
		_city[i].position.x = fposmod(i * TracksideParts.L - dist + SPAN * 0.5, SPAN) - SPAN * 0.5
	for i in _masts.multimesh.instance_count:
		var x := fposmod(i * 20.0 - dist + SPAN * 0.5, SPAN) - SPAN * 0.5
		_masts.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 1.2, -2.6)))
	for p in _platforms:
		p.position.x = float(p.get_meta("at")) - dist
		p.visible = absf(p.position.x) < 140.0
