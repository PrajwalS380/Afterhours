class_name DriftLook
extends Node
## The Drift on the player's screen (SYS-C1, D-1172). The server's orchestrator (server/src/world/drift.ts) owns the
## steps; this node only shows the current one. It reads `drift_state` once when the scene opens and again after a
## reconnect, so a player who drops mid-Drift jumps straight to the current step (AC2) — past steps are not replayed.
## Everything is a smooth function of "seconds since this step began", so a late joiner sees exactly what everyone
## else sees. Photosensitivity: nothing flashes faster than once every 4 seconds, and with reduced motion on there is
## no camera shake and the warning light stays steady. `replay()` plays a finished Drift offline (the "Drift memory",
## AC4) on a fast local clock.

## A copy of the server's script (DRIFT_SCRIPT, version 1): [id, seconds after the start, kind, district].
const SCRIPT := [["warning", 0, "warning", ""], ["tremor_1", 60, "tremor", ""], ["tremor_2", 120, "tremor", ""],
	["final_last_call", 180, "last_call", ""], ["quake", 1140, "quake", ""], ["sea_pulls_back", 1170, "sea", ""],
	["collapse_docks", 1200, "collapse", "docks"], ["collapse_old_port", 1230, "collapse", "old_port"],
	["cliffs_split", 1260, "cliffs", ""], ["range_rises", 1290, "range", ""], ["dawn", 1440, "dawn", ""],
	["crossing_opens", 1500, "end", ""]]
const POLL_S := 20.0                 ## while a Drift is scheduled or running
const IDLE_POLL_S := 300.0           ## otherwise (nothing to show)
const REPLAY_STEP_S := 9.0           ## the Drift memory gives every step this long
const SIREN_HZ := 0.25               ## one slow pulse every 4 seconds (no fast flashing)
const DRIFT_TINT := Color(0.42, 0.16, 0.08)
const DAWN_TINT := Color(0.55, 0.38, 0.30)
## Where the districts' dust rises, seen from the Night Market (bearing in degrees, distance in metres).
## 0° = north (−z), looking up the market lane through the north arch.
const PLUMES := {"docks": [-16.0, 190.0], "old_port": [12.0, 230.0], "cliffs": [34.0, 260.0], "range": [-34.0, 300.0],
	"": [0.0, 220.0]}

var api = SocialApi.new()
var world_id := ""
var auto_poll := true                ## tests set false and call set_state themselves
var phase_look: PhaseLook            ## the scene's light, which gets the Drift's haze on top
var rig: CameraRig                   ## gets the shake (never with reduced motion)
var reduced := false
var state := {}                      ## the last drift_state (status, step, kind, step_at, next_at, collapsed, server_time)
var current := {}                    ## the look being shown (tests read it)
var _offset_ms := 0                  ## server time − local ticks
var _poll_left := 0.0
var _polling := false
var _replay_steps: Array = []
var _replay_t := -1.0
var _layer: CanvasLayer
var _banner: PanelContainer
var _caption: Label
var _next: Label
var _plumes := {}                    ## district → CPUParticles3D
var _rumble: AudioStreamPlayer       ## SYS-C1 sound (D-1182): volume follows the shaking
var _siren: AudioStreamPlayer        ## the slow warning wail while the look has a siren
var _rubble: AudioStreamPlayer       ## one crash when a collapse, the cliffs or the range begins
var _last_kind := ""
var sound_on := true                 ## tests and headless runs set false


## Puts the Drift on a World scene, next to its PhaseLook and camera.
static func install(root: Node, pl: PhaseLook = null, camera_rig: CameraRig = null) -> DriftLook:
	var d := DriftLook.new()
	d.name = "DriftLook"
	d.phase_look = pl
	d.rig = camera_rig
	root.add_child(d)
	return d


## What a step looks like `since` seconds after it began: shake (0…1), tint, tint_amount, ambient (× normal),
## siren (0…1, slow pulse), dust (0…1 plumes on the skyline) and the caption.
static func look(kind: String, since: float, reduced_motion := false) -> Dictionary:
	var l := {"shake": 0.0, "tint": DRIFT_TINT, "tint_amount": 0.0, "ambient": 1.0, "siren": 0.0, "dust": 0.0,
		"caption": caption(kind), "kind": kind}
	since = maxf(since, 0.0)
	var pulse := 0.5 + 0.5 * sin(TAU * SIREN_HZ * since)
	match kind:
		"warning":
			l.siren = pulse
			l.tint_amount = 0.12 + 0.06 * pulse
		"tremor":
			l.shake = 0.15 + 0.45 * exp(-since / 5.0)
			l.siren = pulse
			l.tint_amount = 0.16
		"last_call":
			l.tint_amount = 0.12
			l.shake = 0.08
		"quake":
			l.shake = 0.35 + 0.65 * exp(-since / 12.0)
			l.tint_amount = 0.32
			l.dust = minf(1.0, since / 10.0) * 0.6
			l.siren = pulse
		"sea":
			l.shake = 0.3
			l.tint_amount = 0.3
			l.dust = 0.6
		"collapse", "cliffs", "range":
			l.shake = 0.3 + 0.4 * exp(-since / 6.0)
			l.tint_amount = 0.36
			l.dust = 1.0
			l.ambient = 0.92
		"dawn":
			l.tint = DAWN_TINT
			l.tint_amount = 0.35 * minf(1.0, since / 30.0)
			l.ambient = 1.0 + 0.2 * minf(1.0, since / 30.0)
			l.dust = maxf(0.0, 0.6 - since / 60.0)
		"end":
			l.tint = DAWN_TINT
			l.tint_amount = maxf(0.0, 0.35 - since / 60.0)
	if reduced_motion:
		l.shake = 0.0
		if kind in ["warning", "tremor", "quake"]:
			l.siren = 0.6   # a steady warning colour instead of a pulse
	return l


## What the banner says for a step.
static func caption(kind: String) -> String:
	match kind:
		"warning":
			return UiKit.t("THE DRIFT — get to high ground. The island is moving.")
		"tremor":
			return UiKit.t("THE DRIFT — tremors. Stay away from the waterfront.")
		"last_call":
			return UiKit.t("THE DRIFT — the final LAST CALL is on in every district.")
		"quake":
			return UiKit.t("THE DRIFT — the big quake. Hold on.")
		"sea":
			return UiKit.t("THE DRIFT — the sea is pulling back.")
		"collapse":
			return UiKit.t("THE DRIFT — a district is going under.")
		"cliffs":
			return UiKit.t("THE DRIFT — the cliffs have split.")
		"range":
			return UiKit.t("THE DRIFT — a new range rises from the sea.")
		"dawn":
			return UiKit.t("THE DRIFT — dawn over a changed island.")
		"end":
			return UiKit.t("After the Drift — the crossing is open.")
	return ""


## The script entry for a step id ([] if unknown).
static func step_of(id: String) -> Array:
	for s in SCRIPT:
		if s[0] == id:
			return s
	return []


func _ready() -> void:
	reduced = Settings.reduced_motion()
	_build_banner()
	if DisplayServer.get_name() == "headless":
		sound_on = false
	if auto_poll and world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""


## Asks the server for the current step now (the scene opening, or the connection coming back: AC2).
func poll_now() -> void:
	if _polling or world_id == "" or not is_inside_tree():
		return
	_polling = true
	var r: Dictionary = await api.drift_state(world_id)
	_polling = false
	if not is_inside_tree():
		return
	if r.ok and r.data is Dictionary:
		set_state(r.data, Time.get_ticks_msec())
	_poll_left = POLL_S if is_live() else IDLE_POLL_S


## Takes a drift_state reply, received at local tick `local_ms`.
func set_state(d: Dictionary, local_ms: int) -> void:
	state = d
	_offset_ms = int(d.get("server_time", 0)) - local_ms
	for district in d.get("collapsed", []):
		_plume(str(district))
	_show(local_ms)


## A Drift is running (or paused) — there is something to show.
func is_live() -> bool:
	return str(state.get("status", "")) in ["running", "paused"] and int(state.get("step", -1)) >= 0


## Plays a finished Drift offline: `steps` from drift_recap (or the whole script when empty).
func replay(steps: Array) -> void:
	_replay_steps = []
	for s in steps:
		_replay_steps.append({"kind": str(s.get("kind", "")), "district": str(s.get("district", ""))})
	if _replay_steps.is_empty():
		for s in SCRIPT:
			_replay_steps.append({"kind": s[2], "district": s[3]})
	_replay_t = 0.0


## The replay has shown every step.
func replay_done() -> bool:
	return _replay_t >= REPLAY_STEP_S * _replay_steps.size()


func _process(delta: float) -> void:
	if _replay_t >= 0.0:
		_replay_t += delta
		var i := mini(int(_replay_t / REPLAY_STEP_S), _replay_steps.size() - 1)
		var s: Dictionary = _replay_steps[i]
		if s.kind == "collapse":
			_plume(s.district)
		elif s.kind in ["cliffs", "range"]:
			_plume(s.kind)
		_apply(look(s.kind, _replay_t - i * REPLAY_STEP_S, reduced), -1.0)
		return
	if auto_poll:
		_poll_left -= delta
		if _poll_left <= 0.0:
			_poll_left = POLL_S
			poll_now()
	if not state.is_empty():
		_show(Time.get_ticks_msec())


func _show(local_ms: int) -> void:
	var kind := str(state.get("kind", ""))
	if not is_live() and kind != "end":
		_apply({}, -1.0)
		return
	var now := local_ms + _offset_ms
	var since := (now - int(state.get("step_at", now))) / 1000.0
	if kind in ["cliffs", "range"]:
		_plume(kind)
	var l := look(kind, since, reduced)
	if kind == "end" and since > 60.0:
		l = {}
	var next_at := int(state.get("next_at", 0))
	_apply(l, (next_at - now) / 1000.0 if next_at > 0 else -1.0)


## Sound levels for a look (dB, -80 = silent). Reduced motion keeps everything 6 dB quieter (D-1173 plan).
static func sound_levels(l: Dictionary, reduced_motion := false) -> Dictionary:
	if l.is_empty():
		return {"rumble": -80.0, "siren": -80.0}
	var quiet := -6.0 if reduced_motion else 0.0
	var shake := float(l.get("shake", 0.0))
	var dust := float(l.get("dust", 0.0))
	var r := maxf(shake, dust * 0.4)
	return {"rumble": -80.0 if r < 0.02 else lerpf(-26.0, -4.0, clampf(r, 0.0, 1.0)) + quiet,
		"siren": -80.0 if float(l.get("siren", 0.0)) <= 0.0 else -16.0 + quiet}


func _sound(l: Dictionary) -> void:
	if not sound_on:
		return
	if _rumble == null:
		var bank: Dictionary = SoundBank.drift_sounds()
		_rumble = _player(bank.rumble)
		_siren = _player(bank.siren)
		_rubble = _player(bank.rubble)
	var lv := sound_levels(l, reduced)
	for pair in [[_rumble, lv.rumble], [_siren, lv.siren]]:
		var p := pair[0] as AudioStreamPlayer
		var db := float(pair[1])
		if db <= -79.0:
			if p.playing:
				p.stop()
		else:
			p.volume_db = lerpf(p.volume_db, db, 0.1) if p.playing else db
			if not p.playing:
				p.play()
	var kind := str(l.get("kind", ""))
	if kind != _last_kind and kind in ["quake", "collapse", "cliffs", "range"]:
		_rubble.volume_db = -8.0 + (-6.0 if reduced else 0.0)
		_rubble.play()
	_last_kind = kind


func _player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	if AudioServer.get_bus_index("World") >= 0:
		p.bus = "World"
	add_child(p)
	return p


func _apply(l: Dictionary, next_in: float) -> void:
	current = l
	_sound(l)
	var on := not l.is_empty()
	if rig:
		rig.shake = float(l.get("shake", 0.0))
	if phase_look:
		phase_look.set_drift(l)
	for k in _plumes:
		var p := _plumes[k] as CPUParticles3D
		p.visible = on and float(l.get("dust", 0.0)) > 0.05   # keeps emitting: shows at full height at once
	if _banner:
		_banner.visible = on and str(l.get("caption", "")) != ""
		if _banner.visible:
			_caption.text = l.caption
			var s := float(l.get("siren", 0.0))
			_banner.self_modulate = Color(1.0, 1.0 - 0.35 * s, 1.0 - 0.45 * s)
			_next.visible = next_in > 0.0
			if next_in > 0.0:
				_next.text = UiKit.t("Next: %s") % ("%d:%02d" % [int(next_in) / 60, int(next_in) % 60])


func _build_banner() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_banner = PanelContainer.new()
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_left = -340
	_banner.offset_right = 340
	_banner.offset_top = 14
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.32, 0.05, 0.03, 0.82)
	sb.border_color = Color(1.0, 0.45, 0.25, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_banner.add_theme_stylebox_override("panel", sb)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	_layer.add_child(_banner)
	var col := VBoxContainer.new()
	_banner.add_child(col)
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", 20)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_caption)
	_next = Label.new()
	_next.add_theme_font_size_override("font_size", 15)
	_next.add_theme_color_override("font_color", Color(1.0, 0.85, 0.75))
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_next)


## A tall dust column on the skyline where a district fell (one per district, made once).
func _plume(district: String) -> void:
	if _plumes.has(district) or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var at: Array = PLUMES.get(district, PLUMES[""])
	var a := deg_to_rad(float(at[0]))
	var p := CPUParticles3D.new()
	p.name = "DriftDust_" + district
	p.amount = 70 if Graphics.tier == Graphics.Tier.LOW else 140
	p.lifetime = 14.0
	p.preprocess = 10.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 45.0
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 12.0
	p.gravity = Vector3(1.5, 0.4, 0.0)
	p.scale_amount_min = 40.0
	p.scale_amount_max = 80.0
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.3))
	curve.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	# Dark dust, warmed from below by the burning city, fading into the haze as it rises.
	ramp.set_color(0, Color(0.30, 0.16, 0.08, 0.0))
	ramp.set_color(1, Color(0.09, 0.07, 0.07, 0.0))
	ramp.add_point(0.12, Color(0.26, 0.15, 0.09, 0.42))
	ramp.add_point(0.5, Color(0.15, 0.11, 0.10, 0.34))
	p.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true   # the haze would hide them; their colour already has the distance in it
	m.albedo_texture = _puff()
	quad.material = m
	p.mesh = quad
	p.visible = false
	add_child(p)
	p.top_level = true
	p.global_position = Vector3(sin(a) * float(at[1]), 10.0, -cos(a) * float(at[1]))
	_plumes[district] = p


static var _puff_tex: Texture2D


## A soft round puff (made once, 64×64).
static func _puff() -> Texture2D:
	if _puff_tex:
		return _puff_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 2.2))
	_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex
