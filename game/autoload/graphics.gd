extends Node
## Quality tiers (GFX-001) and per-tier rendering settings (GFX-003), autoload "Graphics".
## Tier "auto" picks Low / Medium / High from the phone's RAM and GPU; players can override it.
## Android can't switch renderers without a restart, so Low uses the Mobile renderer with everything
## stripped down; phones without Vulkan fall back to the Compatibility renderer automatically (T-24).

enum Tier { LOW, MEDIUM, HIGH }

## What each tier does. Tuned for the reference phones in D-20 / D-29.
const PROFILES := {
	Tier.LOW: {"scale": 0.7, "msaa": Viewport.MSAA_DISABLED, "fps": 30, "shadows": false, "shadow_size": 1024,
		"fog": true, "rain": 250, "light_fade": 40.0, "far_fade": 180.0, "lod_threshold": 4.0, "probes": false, "draw_calls": 150,
		"texture_bias": 1.0},
	Tier.MEDIUM: {"scale": 0.85, "msaa": Viewport.MSAA_DISABLED, "fps": 60, "shadows": true, "shadow_size": 2048,
		"fog": true, "rain": 700, "light_fade": 70.0, "far_fade": 260.0, "lod_threshold": 2.0, "probes": false, "draw_calls": 350,
		"texture_bias": 0.4},
	Tier.HIGH: {"scale": 1.0, "msaa": Viewport.MSAA_2X, "fps": 60, "shadows": true, "shadow_size": 4096,
		"fog": true, "rain": 1400, "light_fade": 110.0, "far_fade": 340.0, "lod_threshold": 1.0, "probes": true, "draw_calls": 450,
		"texture_bias": 0.0},
}
const TIER_NAMES := {"low": Tier.LOW, "medium": Tier.MEDIUM, "high": Tier.HIGH}

var tier: Tier = Tier.MEDIUM
var detected: Tier = Tier.MEDIUM
var detected_reason := ""
var _forced := -1                    ## look test (G1): a tier forced for a moment, without saving it
var menu_mode := false               ## GFX-004: lobby and menus run cooler (30 FPS, lower resolution)
var _scene: Node

const MENU_SCENES := ["res://game/scenes/boot/boot.tscn"]
const MENU_FPS := 30
const MENU_SCALE := 0.75             ## × the tier's resolution scale

signal tier_changed(new_tier: Tier)
## The automatic fallback lowered quality below what the player picked by hand (shown once, GFX-001).
signal auto_lowered(text: String)

## Automatic fallback (GFX-001, D-65): one ladder for the whole session. Each tier has EFFECT_STEPS cuts
## (volumetric fog, SSR, shadow size, rain, resolution); after the last one the next lower tier starts.
const EFFECT_STEPS := 5
const MIN_SCALE := 0.6
var ladder := FallbackLadder.new()
var chosen: Tier = Tier.MEDIUM       ## the tier before any automatic step
var _told_lowered := false


var thermal: ThermalWatch          ## GFX-004: phone heat → one step down (Android 10+; elsewhere it does nothing)


func _ready() -> void:
	if not NetService.is_server_mode():
		AppTheme.install()   # D-1318: one look for every control
	detected = detect()
	refresh()
	thermal = ThermalWatch.new()
	add_child(thermal)
	EventBus.sound_heard.connect(func(_p: Vector3, kind: String, _l: float) -> void:
		if kind == "gunshot":
			ladder.note_combat(_now()))
	if not NetService.is_server_mode():
		get_tree().node_added.connect(_on_node_added)   # D-1355: brightness on every scene's light


## D-1355: the player's Brightness (Settings → Graphics, 0–100, 50 = the scene as authored) as a multiplier on each
## scene's exposure: 0 → ×0.57, 100 → ×1.74 (±0.8 stops), so a dark night stays readable on a dim phone screen in
## daylight, or darker for a dark room. Every scene keeps its own authored exposure; this only scales it.
static func brightness_factor(v: int) -> float:
	return pow(2.0, float(clampi(v, 0, 100) - 50) / 50.0 * 0.8)


func exposure_scale() -> float:
	return brightness_factor(int(Settings.get_value("graphics", "brightness")))


## Saves the player's brightness and puts it on every scene light now (night-clock scenes pick it up on their next
## step: PhaseLook multiplies by exposure_scale() too).
func set_brightness(v: int) -> void:
	Settings.set_value("graphics", "brightness", clampi(v, 0, 100))
	if is_inside_tree():
		for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			_brighten(n as WorldEnvironment)


func _on_node_added(n: Node) -> void:
	if n is WorldEnvironment:
		_brighten_later.call_deferred(weakref(n))   # after the scene has given it its environment; it may be gone by then


func _brighten_later(ref: WeakRef) -> void:
	var we := ref.get_ref() as WorldEnvironment
	if we:
		_brighten(we)


## Scales `we`'s exposure from the value its scene authored (kept in meta "exp_base"; set once).
func _brighten(we: WorldEnvironment) -> void:
	if not is_instance_valid(we) or we.environment == null:
		return
	var env := we.environment
	if not env.has_meta("exp_base"):
		env.set_meta("exp_base", env.tonemap_exposure)
	env.tonemap_exposure = float(env.get_meta("exp_base")) * exposure_scale()


## Notices scene changes (lobby ↔ match) so menus can run cooler. A pointer compare per frame: free.
func _process(dt: float) -> void:
	var cur := get_tree().current_scene
	if cur != _scene:
		_scene = cur
		var menu := cur != null and cur.scene_file_path in MENU_SCENES
		if menu != menu_mode:
			menu_mode = menu
			refresh()
	if auto_fallback_active():
		var change := ladder.feed(_now(), dt * 1000.0)
		if change != 0:
			_on_ladder_changed()


## The fallback watches only real play: not in menus, not while the look test forces a tier, not on battery saver.
func auto_fallback_active() -> bool:
	return not menu_mode and _forced < 0 and not battery_saver() and not Engine.is_editor_hint()


## The phone reported a thermal warning (GFX-004): one step down at once. Called by the Android thermal hook.
func thermal_warning() -> void:
	if ladder.thermal_warning(_now()) != 0:
		_on_ladder_changed()


## Which tier and how many cuts the ladder step means: step 0..EFFECT_STEPS cuts the chosen tier; after that
## the next lower tier starts again with no cuts.
static func effective(chosen_tier: int, step: int) -> Dictionary:
	var drop := mini(step / (EFFECT_STEPS + 1), chosen_tier)
	var cuts := step - drop * (EFFECT_STEPS + 1)
	return {"tier": chosen_tier - drop, "cuts": mini(cuts, EFFECT_STEPS)}


static func max_step_for(chosen_tier: int) -> int:
	return chosen_tier * (EFFECT_STEPS + 1) + EFFECT_STEPS


func _on_ladder_changed() -> void:
	refresh()
	var choice := str(Settings.get_value("graphics", "quality_tier"))
	if not _told_lowered and choice in TIER_NAMES and tier < chosen:
		_told_lowered = true
		auto_lowered.emit(UiKit.t("Effects lowered to stay smooth"))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Best guess for this phone. 64-bit Android phones with ≤4 GB RAM or entry GPUs → Low;
## ≥8 GB with a flagship GPU → High; everything else → Medium.
func detect() -> Tier:
	var ram_gb := float(OS.get_memory_info().get("physical", 0)) / (1024.0 * 1024.0 * 1024.0)
	var gpu := RenderingServer.get_video_adapter_name().to_lower()
	detected_reason = "%.1f GB RAM · %s" % [ram_gb, gpu if gpu != "" else "unknown GPU"]
	return classify(ram_gb, gpu)


static func classify(ram_gb: float, gpu: String) -> Tier:
	var flagship := ["adreno (tm) 7", "adreno (tm) 8", "adreno 7", "adreno 8", "immortalis", "mali-g7", "xclipse"]
	var entry := ["mali-g52", "mali-g57", "mali-g51", "adreno (tm) 5", "adreno (tm) 61", "adreno 5", "adreno 61", "powervr"]
	if ram_gb > 0.0 and ram_gb <= 4.5:
		return Tier.LOW
	for e in entry:
		if gpu.contains(e):
			return Tier.LOW
	if ram_gb >= 7.0:
		for f in flagship:
			if gpu.contains(f):
				return Tier.HIGH
	return Tier.MEDIUM


func tier_name(t: Tier = tier) -> String:
	return ["Low", "Medium", "High"][t]


## The current tier's settings with the fallback's cuts applied (ladder order: most costly, least visible first).
func profile() -> Dictionary:
	return as_wished(cut_profile(tier, cuts()), str(Settings.get_value("graphics", "shadows")), str(Settings.get_value("graphics", "aa")),
		str(Settings.get_value("graphics", "texture")), float(Settings.get_value("graphics", "render_scale")))


## What the player set by hand on the Graphics page stands above the tier ("auto" = the tier's own).
static func as_wished(p: Dictionary, shadows: String, aa: String, texture: String, render: float) -> Dictionary:
	if shadows != "auto":
		p["shadows"] = shadows == "on"
	p["msaa"] = {"off": Viewport.MSAA_DISABLED, "2x": Viewport.MSAA_2X, "4x": Viewport.MSAA_4X}.get(aa, p.msaa)
	p["texture_bias"] = {"low": 1.0, "high": -0.3}.get(texture, p.texture_bias)
	p["scale"] = clampf(float(p.scale) * clampf(render, 0.5, 1.0), 0.35, 1.0)
	return p


func cuts() -> int:
	if not auto_fallback_active():
		return 0
	return int(effective(chosen, ladder.step).cuts)


static func cut_profile(t: int, n: int) -> Dictionary:
	var p: Dictionary = PROFILES[t].duplicate()
	p["volumetric"] = n < 1          # 1: volumetric fog → plain distance fog with the same reach (fairness)
	p["ssr"] = n < 2                 # 2: screen-space reflections off
	if n >= 3:                       # 3: half-size shadows
		p["shadow_size"] = int(p.shadow_size) / 2
	if n >= 4:                       # 4: half the rain
		p["rain"] = int(p.rain) / 2
	if n >= 5:                       # 5: lower resolution
		p["scale"] = maxf(MIN_SCALE, float(p.scale) * 0.85)
	return p


## Re-reads the setting ("auto" / "low" / "medium" / "high") and applies it to the current scene.
func refresh() -> void:
	var choice := str(Settings.get_value("graphics", "quality_tier"))
	var picked: Tier = TIER_NAMES.get(choice, detected) if _forced < 0 else _forced as Tier
	if battery_saver() and _forced < 0:
		picked = Tier.LOW
	if picked != chosen:
		chosen = picked
		ladder.step = 0
		_told_lowered = false
	ladder.max_step = max_step_for(chosen)
	var e := effective(chosen, ladder.step if auto_fallback_active() else 0)
	tier = e.tier as Tier
	ladder.budget_ms = 1000.0 / float(fps_for(int(Settings.get_value("graphics", "fps_cap")), int(PROFILES[tier].fps), false, false))
	var p := profile()
	var vp := get_viewport()
	vp.scaling_3d_scale = float(p.scale) * (MENU_SCALE if menu_mode else 1.0)
	vp.msaa_3d = p.msaa
	Engine.max_fps = fps_for(int(Settings.get_value("graphics", "fps_cap")), int(p.fps), menu_mode, battery_saver())
	RenderingServer.directional_shadow_atlas_set_size(int(p.shadow_size), true)
	get_viewport().mesh_lod_threshold = float(p.lod_threshold)
	# GFX-006: texture detail. A positive bias samples smaller mipmaps: less memory bandwidth and heat on Low phones,
	# slightly softer surfaces up close. Gameplay readability (outlines, HUD, enemies) doesn't depend on it.
	vp.texture_mipmap_bias = float(p.texture_bias)
	if is_inside_tree() and get_tree().current_scene:
		apply(get_tree().current_scene)
	tier_changed.emit(tier)


## Battery saver (GFX-004): Low effects and 30 FPS whatever the tier, for long sessions and hot phones.
func battery_saver() -> bool:
	return bool(Settings.get_value("graphics", "battery_saver"))


## The frame cap: the player's choice (0 = the tier's), never above 30 in menus or with battery saver on.
static func fps_for(cap: int, tier_fps: int, menu: bool, saver: bool) -> int:
	var fps := cap if cap > 0 else tier_fps
	if menu or saver:
		fps = mini(fps, MENU_FPS)
	return fps


## Uses `t` until force_tier(-1) — for the G1 look test, which compares tiers on the same phone.
## The player's saved choice is not changed.
func force_tier(t: int) -> void:
	_forced = t
	refresh()


## Applies the tier to a scene: shadows, fog, light fade distances, far-mesh fade (GFX-005).
func apply(root: Node) -> void:
	var p := profile()
	for n in root.find_children("*", "DirectionalLight3D", true, false):
		(n as DirectionalLight3D).shadow_enabled = p.shadows
	for n in root.find_children("*", "WorldEnvironment", true, false):
		var env: Environment = (n as WorldEnvironment).environment
		if env:
			env.fog_enabled = p.fog and not env.has_meta("no_fog")   # the lobby terrace is a view, not a match (D-1556)
			if not env.has_meta("vol_orig"):
				env.set_meta("vol_orig", env.volumetric_fog_enabled)
				env.set_meta("ssr_orig", env.ssr_enabled)
			var vol := bool(env.get_meta("vol_orig")) and bool(p.volumetric)
			if bool(env.get_meta("vol_orig")) and not vol:
				# Fairness: replace volumetric fog with distance fog that hides as much, so nobody sees further.
				env.fog_enabled = true
				env.fog_density = maxf(env.fog_density, env.volumetric_fog_density * 0.6)
			env.volumetric_fog_enabled = vol
			env.ssr_enabled = bool(env.get_meta("ssr_orig")) and bool(p.ssr)
	for n in root.find_children("*", "OmniLight3D", true, false):
		var l := n as OmniLight3D
		if l.has_meta("flash"):
			continue
		l.distance_fade_enabled = true
		l.distance_fade_begin = p.light_fade
		l.distance_fade_length = 15.0
		l.shadow_enabled = false
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.has_meta("far_fade"):
			mi.visibility_range_end = p.far_fade
			mi.visibility_range_end_margin = 20.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
