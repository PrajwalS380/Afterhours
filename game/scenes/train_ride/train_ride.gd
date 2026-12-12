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

const ACC := 2.0                      ## m/s² pulling away and braking
const TOP := 16.0                     ## m/s, the same as the train seen from the hub
## The ride, in order: [phase, seconds]. Speeds: close/dwell/open 0, accel/brake ramps, cruise TOP.
const PLAN := [["close", 2.5], ["accel", 8.0], ["cruise", 9.0], ["brake", 8.0], ["dwell", 5.0],
	["accel", 8.0], ["cruise", 9.0], ["brake", 8.0], ["open", 4.0]]
const STOPS := ["Harbour Road", "Sodium Bay"]
const SPAN := 160.0                   ## m of city kept around the train (it wraps)
const CAM := Vector3(-3.2, 1.15, 0.95)
const CAM_ROT := Vector3(-3.0, -38.0, 0.0)
const WIN := 30                       ## lit windows per block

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
var _buildings: MultiMeshInstance3D
var _windows: MultiMeshInstance3D
var _masts: MultiMeshInstance3D
var _lamps: MultiMeshInstance3D
var _platforms: Array[Node3D] = []
var _board: Label
var _caption: Label
var _get_off: Button
var _skip: Button
var _run: AudioStreamPlayer
var _fx: AudioStreamPlayer
var _horned := false
var _said := ""
var _b_pos: PackedVector3Array
var _w_pos: PackedVector3Array
var _m_pos: PackedFloat32Array
var _l_pos: PackedFloat32Array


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
	_world.add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.position = CAM                          # sitting on the near bench, looking down the coach to the doorway
	_cam.rotation_degrees = CAM_ROT
	_cam.near = 0.05
	_cam.far = 220.0
	_world.add_child(_cam)
	_cam.current = true
	_build_coach()
	_outside = Node3D.new()
	_outside.name = "Outside"
	_world.add_child(_outside)
	_build_city()


## The coach inside, heading +x, floor at y 0, the far wall (with windows and the open doorway) at z −1.45.
func _build_coach() -> void:
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := Color(0.42, 0.55, 0.5)          # the painted inside, scuffed
	var floor_c := Color(0.2, 0.2, 0.2)
	var steel := Color(0.62, 0.64, 0.66)
	var dark := Color(0.08, 0.08, 0.09)
	var cream := Color(0.78, 0.74, 0.62)
	var L := 19.4
	var W := 2.9
	var H := 2.55
	Train._box(paint, Vector3(0, -0.05, 0), Vector3(L, 0.1, W), floor_c)
	Train._box(paint, Vector3(0, H + 0.05, 0), Vector3(L, 0.1, W), cream)                       # ceiling
	Train._box(paint, Vector3(0, H * 0.5, 1.5), Vector3(L, H, 0.1), green)                     # the wall behind you
	# The far wall: solid below 0.95 m and above 1.85 m, open window bays (two bars each) between pillars, and
	# one doorway left open the way local trains run.
	var door_x := 2.6
	for seg in [[-L * 0.5, door_x - 0.75], [door_x + 0.75, L * 0.5]]:
		var len: float = seg[1] - seg[0]
		var cx: float = (seg[0] + seg[1]) * 0.5
		Train._box(paint, Vector3(cx, 0.475, -1.5), Vector3(len, 0.95, 0.1), green)
		Train._box(paint, Vector3(cx, (1.85 + 2.1) * 0.5, -1.5), Vector3(len, 0.25, 0.1), green)
		for by in [1.25, 1.55]:
			Train._box(paint, Vector3(cx, by, -1.47), Vector3(len, 0.025, 0.025), steel)
	Train._box(paint, Vector3(0, (2.1 + H) * 0.5, -1.5), Vector3(L, H - 2.1, 0.1), green)
	# The coach ends: a wall with the gangway door to the next coach (its window lit by that coach).
	for ex in [-1.0, 1.0]:
		var wx: float = ex * L * 0.5
		Train._box(paint, Vector3(wx, H * 0.5, -0.95), Vector3(0.1, H, 1.0), green)
		Train._box(paint, Vector3(wx, H * 0.5, 0.95), Vector3(0.1, H, 1.0), green)
		Train._box(paint, Vector3(wx, 2.25, 0), Vector3(0.1, 0.6, 0.9), green)
		Train._box(paint, Vector3(wx, 0.95, 0), Vector3(0.08, 1.9, 0.9), dark)                       # gangway door
		Train._box(glow, Vector3(wx - ex * 0.05, 1.45, 0), Vector3(0.02, 0.5, 0.5), Color(0.55, 0.62, 0.56))
	var x := -L * 0.5
	while x < L * 0.5:
		if absf(x + 0.12 - door_x) > 0.9:
			Train._box(paint, Vector3(x + 0.12, 1.4, -1.5), Vector3(0.24, 0.9, 0.1), green)          # pillar
		x += 1.35
	Train._box(paint, Vector3(door_x - 0.8, 1.05, -1.5), Vector3(0.12, 2.1, 0.14), dark)            # door frame
	Train._box(paint, Vector3(door_x + 0.8, 1.05, -1.5), Vector3(0.12, 2.1, 0.14), dark)
	Train._box(paint, Vector3(door_x, 1.1, -1.42), Vector3(0.05, 2.2, 0.05), steel)                 # grab pole
	# Benches along both walls (steel slats), poles, the overhead rails.
	for side in [-1.0, 1.0]:
		var z: float = side * 1.12
		for seg in [[-L * 0.5 + 0.3, door_x - 1.0], [door_x + 1.0, L * 0.5 - 0.3]]:
			var len: float = seg[1] - seg[0]
			var cx: float = (seg[0] + seg[1]) * 0.5
			Train._box(paint, Vector3(cx, 0.46, z), Vector3(len, 0.06, 0.5), steel)
			Train._box(paint, Vector3(cx, 0.23, z + side * 0.2), Vector3(len, 0.46, 0.06), dark)
		Train._box(paint, Vector3(0, 1.95, side * 0.55), Vector3(L, 0.035, 0.035), steel)    # overhead rail
	for px in [-6.0, -2.0, 6.0]:
		Train._box(paint, Vector3(px, H * 0.5, 0), Vector3(0.045, H, 0.045), steel)
	for fx in [-6.0, 0.0, 6.0]:                                                                 # ceiling fans
		Train._box(paint, Vector3(fx, H - 0.1, 0), Vector3(0.9, 0.04, 0.12), dark)
		Train._box(paint, Vector3(fx, H - 0.1, 0), Vector3(0.12, 0.04, 0.9), dark)
	for lx in [-7.5, -4.5, -1.5, 1.5, 4.5, 7.5]:                                              # tube lights
		Train._box(glow, Vector3(lx, H - 0.04, -0.9), Vector3(1.2, 0.04, 0.06), Color(1.1, 1.18, 1.12))
		Train._box(glow, Vector3(lx, H - 0.04, 0.9), Vector3(1.2, 0.04, 0.06), Color(1.1, 1.18, 1.12))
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
	for lx in [-4.5, 4.5]:                                                                       # the tube lights' light
		var o := OmniLight3D.new()
		o.position = Vector3(lx, H - 0.3, 0)
		o.light_color = Color(0.85, 0.95, 0.9)
		o.light_energy = 1.1
		o.omni_range = 7.0
		_world.add_child(o)
	# Grab handles hanging from the rails: they swing with the train.
	var hm := BoxMesh.new()
	hm.size = Vector3(0.025, 0.26, 0.012)
	var loop_m := TorusMesh.new()
	loop_m.inner_radius = 0.052
	loop_m.outer_radius = 0.068
	loop_m.rings = 12
	loop_m.ring_segments = 6
	var yellow := NightKit.paint(Color(0.95, 0.75, 0.1), 0.5)
	var hx := -8.0
	while hx <= 8.0:
		for side in [-1.0, 1.0]:
			var h := Node3D.new()
			h.position = Vector3(hx, 1.95, side * 0.55)
			NightKit.mesh(h, hm, yellow, Vector3(0, -0.16, 0))
			NightKit.mesh(h, loop_m, yellow, Vector3(0, -0.33, 0), Vector3(PI * 0.5, 0, 0))
			_world.add_child(h)
			_handles.append(h)
		hx += 1.0


## The city: dark blocks with lit windows, overhead wire masts close by, sodium lamps below, two platforms.
func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var n := 46
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var bmm := MultiMesh.new()
	bmm.transform_format = MultiMesh.TRANSFORM_3D
	bmm.mesh = bm
	bmm.instance_count = n
	var wq := QuadMesh.new()
	wq.size = Vector2(0.55, 0.75)
	var wmm := MultiMesh.new()
	wmm.transform_format = MultiMesh.TRANSFORM_3D
	wmm.use_colors = true
	wmm.mesh = wq
	wmm.instance_count = n * WIN
	_b_pos = PackedVector3Array()
	_w_pos = PackedVector3Array()
	for i in n:
		var far := i % 2 == 1
		var size := Vector3(rng.randf_range(6, 14), rng.randf_range(10, 28) if far else rng.randf_range(7, 16), rng.randf_range(6, 10))
		var px := i * (SPAN / n) + rng.randf_range(-1.0, 1.0)
		var pz := -(30.0 if far else 15.0) - size.z * 0.5
		_b_pos.append(Vector3(px, size.y * 0.5 - (11.0 if far else 13.0), pz))
		bmm.set_instance_transform(i, Transform3D(Basis.from_scale(size), Vector3.ZERO))
		var cols := maxi(2, int(size.x / 1.6))
		var rows := maxi(2, int(size.y / 2.8))
		for w in WIN:
			var cx := (w % cols) - (cols - 1) * 0.5
			var ry := int(w / cols) % rows
			_w_pos.append(Vector3(px + cx * 1.5, -(11.0 if far else 13.0) + 1.6 + ry * 2.8, pz + size.z * 0.5 + 0.05))
			var warm := rng.randf() < 0.65
			var c := Color(1.0, 0.68, 0.36) if warm else Color(0.66, 0.82, 1.0)
			wmm.set_instance_color(i * WIN + w, c * rng.randf_range(0.9, 2.2) if rng.randf() < 0.55 else Color(0.04, 0.04, 0.05))
	_buildings = MultiMeshInstance3D.new()
	_buildings.multimesh = bmm
	_buildings.material_override = NightKit.paint(Color(0.11, 0.1, 0.11), 0.8)
	_buildings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outside.add_child(_buildings)
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.vertex_color_use_as_albedo = true
	_windows = MultiMeshInstance3D.new()
	_windows.multimesh = wmm
	_windows.material_override = wm
	_windows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outside.add_child(_windows)
	# The city's glow on the low cloud: a far backdrop, orange at the horizon fading to deep blue.
	var g := Gradient.new()
	g.set_color(0, Color(0.75, 0.38, 0.16))
	g.set_color(1, Color(0.02, 0.025, 0.05))
	g.add_point(0.35, Color(0.18, 0.1, 0.12))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 1.0)
	gt.fill_to = Vector2(0.5, 0.0)
	var sky_m := StandardMaterial3D.new()
	sky_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_m.albedo_texture = gt
	sky_m.disable_fog = true
	var sky := QuadMesh.new()
	sky.size = Vector2(600, 120)
	NightKit.mesh(_world, sky, sky_m, Vector3(0, 20, -120))
	# Wire masts just outside the window, every 18 m: they flick past and sell the speed.
	var mm := BoxMesh.new()
	mm.size = Vector3(0.22, 7.0, 0.22)
	var mmm := MultiMesh.new()
	mmm.transform_format = MultiMesh.TRANSFORM_3D
	mmm.mesh = mm
	var masts := int(SPAN / 18.0)
	mmm.instance_count = masts
	_m_pos = PackedFloat32Array()
	for i in masts:
		_m_pos.append(i * 18.0)
	_masts = MultiMeshInstance3D.new()
	_masts.multimesh = mmm
	_masts.material_override = NightKit.paint(Color(0.12, 0.12, 0.13), 0.5, 0.6)
	_outside.add_child(_masts)
	# Sodium street lamps on the road below.
	var lm := SphereMesh.new()
	lm.radius = 0.35
	lm.height = 0.7
	var lmm := MultiMesh.new()
	lmm.transform_format = MultiMesh.TRANSFORM_3D
	lmm.mesh = lm
	var lamps := int(SPAN / 14.0)
	lmm.instance_count = lamps
	_l_pos = PackedFloat32Array()
	for i in lamps:
		_l_pos.append(i * 14.0 + 5.0)
	_lamps = MultiMeshInstance3D.new()
	_lamps.multimesh = lmm
	_lamps.material_override = NightKit.glow_mat(Color(1.0, 0.6, 0.2), 3.0)
	_outside.add_child(_lamps)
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
	var concrete := NightKit.paint(Color(0.42, 0.41, 0.39), 0.85)
	var deck := BoxMesh.new()
	deck.size = Vector3(90, 1.2, 4.0)
	NightKit.mesh(p, deck, concrete, Vector3(0, -0.6, -3.7))
	var edge := BoxMesh.new()
	edge.size = Vector3(90, 0.02, 0.2)
	NightKit.mesh(p, edge, NightKit.glow_mat(Color(1.0, 0.82, 0.1), 0.4), Vector3(0, 0.01, -1.85))
	var roof := BoxMesh.new()
	roof.size = Vector3(90, 0.08, 4.6)
	NightKit.mesh(p, roof, NightKit.paint(Color(0.3, 0.33, 0.32), 0.45, 0.6), Vector3(0, 3.5, -3.7))
	var tube := BoxMesh.new()
	tube.size = Vector3(1.6, 0.06, 0.1)
	var tm := NightKit.glow_mat(Color(0.85, 0.95, 0.9), 2.4)
	var post := BoxMesh.new()
	post.size = Vector3(0.18, 3.5, 0.18)
	var pm := NightKit.paint(Color(0.18, 0.19, 0.2), 0.4, 0.7)
	for k in 11:
		var x := -40.0 + k * 8.0
		NightKit.mesh(p, tube, tm, Vector3(x, 3.4, -3.4))
		NightKit.mesh(p, post, pm, Vector3(x + 4.0, 1.75, -5.2))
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
	var b := _buildings.multimesh
	var w := _windows.multimesh
	for i in _b_pos.size():
		var base := _b_pos[i]
		var x := fposmod(base.x - dist * (0.55 if i % 2 == 1 else 1.0) + SPAN * 0.5, SPAN) - SPAN * 0.5   # far blocks drift slower
		var tr := b.get_instance_transform(i)
		tr.origin = Vector3(x, base.y, base.z)
		b.set_instance_transform(i, tr)
		for k in WIN:
			var wp := _w_pos[i * WIN + k]
			w.set_instance_transform(i * WIN + k, Transform3D(Basis(), Vector3(x + (wp.x - base.x), wp.y, wp.z)))
	for i in _m_pos.size():
		var x := fposmod(_m_pos[i] - dist + SPAN * 0.5, SPAN) - SPAN * 0.5
		_masts.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 1.2, -2.6)))
	for i in _l_pos.size():
		var x := fposmod(_l_pos[i] - dist * 0.8 + SPAN * 0.5, SPAN) - SPAN * 0.5
		_lamps.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(x, -3.5, -9.0)))
	for p in _platforms:
		p.position.x = float(p.get_meta("at")) - dist
		p.visible = absf(p.position.x) < 140.0
