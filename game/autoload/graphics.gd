extends Node
## Quality tiers (GFX-001) and per-tier rendering settings (GFX-003), autoload "Graphics".
## Tier "auto" picks Low / Medium / High from the phone's RAM and GPU; players can override it.
## Android can't switch renderers without a restart, so Low uses the Mobile renderer with everything
## stripped down; phones without Vulkan fall back to the Compatibility renderer automatically (T-24).

enum Tier { LOW, MEDIUM, HIGH }

## What each tier does. Tuned for the reference phones in D-20 / D-29.
const PROFILES := {
	Tier.LOW: {"scale": 0.7, "msaa": Viewport.MSAA_DISABLED, "fps": 30, "shadows": false, "shadow_size": 1024,
		"fog": false, "rain": 250, "light_fade": 40.0, "far_fade": 180.0, "lod_threshold": 4.0, "probes": false},
	Tier.MEDIUM: {"scale": 0.85, "msaa": Viewport.MSAA_DISABLED, "fps": 60, "shadows": true, "shadow_size": 2048,
		"fog": true, "rain": 700, "light_fade": 70.0, "far_fade": 260.0, "lod_threshold": 2.0, "probes": false},
	Tier.HIGH: {"scale": 1.0, "msaa": Viewport.MSAA_2X, "fps": 60, "shadows": true, "shadow_size": 4096,
		"fog": true, "rain": 1400, "light_fade": 110.0, "far_fade": 340.0, "lod_threshold": 1.0, "probes": true},
}
const TIER_NAMES := {"low": Tier.LOW, "medium": Tier.MEDIUM, "high": Tier.HIGH}

var tier: Tier = Tier.MEDIUM
var detected: Tier = Tier.MEDIUM
var detected_reason := ""
var _forced := -1                    ## look test (G1): a tier forced for a moment, without saving it

signal tier_changed(new_tier: Tier)


func _ready() -> void:
	detected = detect()
	refresh()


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


func profile() -> Dictionary:
	return PROFILES[tier]


## Re-reads the setting ("auto" / "low" / "medium" / "high") and applies it to the current scene.
func refresh() -> void:
	var choice := str(Settings.get_value("graphics", "quality_tier"))
	tier = TIER_NAMES.get(choice, detected) if _forced < 0 else _forced as Tier
	var p := profile()
	var vp := get_viewport()
	vp.scaling_3d_scale = p.scale
	vp.msaa_3d = p.msaa
	var cap := int(Settings.get_value("graphics", "fps_cap"))
	Engine.max_fps = cap if cap > 0 else int(p.fps)
	RenderingServer.directional_shadow_atlas_set_size(int(p.shadow_size), true)
	get_viewport().mesh_lod_threshold = float(p.lod_threshold)
	if is_inside_tree() and get_tree().current_scene:
		apply(get_tree().current_scene)
	tier_changed.emit(tier)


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
			env.fog_enabled = p.fog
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
