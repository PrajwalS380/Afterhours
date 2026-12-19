class_name PhaseLook
extends Node
## The city's light follows the night clock (DR-049 AC3, D-1082). Only in World scenes that ask for it (the Night
## Market today); story scenes keep their own authored look. Everything is a smooth function of city time, so the
## light never jumps: dusk afterglow at 8 PM → sodium night → a warmer, tenser glow in Peak hours → colder for the
## Last Run → deep blue at dawn. Street lamps come on district by district in the first 20 city minutes and go off
## in waves just before 4 AM. Wet roads get the same sky glow, so their reflections change with it (AC10).
## Before the clock has heard from the server, nothing is changed.


## Puts the night look on a World scene: finds its environment, weather and wet-road materials.
static func install(root: Node) -> PhaseLook:
	var pl := PhaseLook.new()
	pl.name = "PhaseLook"
	for n in root.find_children("*", "WorldEnvironment", true, false):
		pl.environment = (n as WorldEnvironment).environment
	for n in root.find_children("*", "Weather", true, false):
		pl.weather = n as Weather
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = [(n as GeometryInstance3D).material_override]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			for i in (n as MeshInstance3D).mesh.get_surface_count():
				mats.append((n as MeshInstance3D).mesh.surface_get_material(i))
		for m in mats:
			if m is ShaderMaterial and (m as ShaderMaterial).shader == NightKit.WET_ROAD and not pl.road_materials.has(m):
				pl.road_materials.append(m)
	root.add_child(pl)
	return pl

## Ambient never drops below the scene's own (players must stay readable, Realism Book Ch 11).
## [city minute, {dawn, glow, ambient (× scene base), exposure (× base), tint, tint_amount}] — the look per moment.
const KEYS := [
	[0.0, {"dawn": 0.30, "glow": 0.55, "ambient": 1.15, "exposure": 1.05, "tint": Color(0.35, 0.30, 0.45), "tint_amount": 0.5}],
	[40.0, {"dawn": 0.0, "glow": 0.95, "ambient": 1.0, "exposure": 1.0, "tint": Color(0.07, 0.065, 0.07), "tint_amount": 0.0}],
	[240.0, {"dawn": 0.0, "glow": 1.05, "ambient": 1.0, "exposure": 1.0, "tint": Color(0.07, 0.065, 0.07), "tint_amount": 0.0}],
	[300.0, {"dawn": 0.0, "glow": 1.12, "ambient": 1.0, "exposure": 1.0, "tint": Color(0.14, 0.05, 0.05), "tint_amount": 0.25}],
	[420.0, {"dawn": 0.0, "glow": 1.0, "ambient": 1.0, "exposure": 1.0, "tint": Color(0.05, 0.07, 0.12), "tint_amount": 0.3}],
	[450.0, {"dawn": 0.0, "glow": 0.9, "ambient": 1.0, "exposure": 1.0, "tint": Color(0.08, 0.10, 0.16), "tint_amount": 0.3}],
	[480.0, {"dawn": 0.85, "glow": 0.45, "ambient": 1.35, "exposure": 1.1, "tint": Color(0.25, 0.32, 0.45), "tint_amount": 0.7}],
]
const LAMP_ON_FROM := 2.0       # the first district's lamps at 8:02 PM …
const LAMP_ON_SPREAD := 18.0    # … the last by 8:20 PM
const LAMP_OFF_FROM := 462.0    # and off again from 3:42 AM
const LAMP_OFF_SPREAD := 14.0
const LAMP_RAMP := 3.0          # city minutes to warm up / cool down (45 real seconds in a 2-hour night)
const DISTRICT_M := 40.0

var environment: Environment
var weather: Weather
var road_materials: Array = []     ## ShaderMaterials of wet roads (their sky_glow follows the sky)
var drift := {}                    ## the Drift's haze on top (SYS-C1, DriftLook.look): tint, tint_amount, ambient
var clock: NightClock              ## defaults to NightClock.current (the menu's clock keeps counting between scenes)
var _base := {}
var _every := 0.5
var _wait := 0.0


func _ready() -> void:
	if clock == null:
		clock = NightClock.current
	if environment:
		_base = {"ambient": environment.ambient_light_energy, "exposure": float(environment.get_meta("exp_base", environment.tonemap_exposure)),
			"fog": environment.fog_light_color}
	# D-65 fallback: weaker phones update the light less often (it still changes smoothly, just in bigger steps).
	_every = 2.0 if Graphics.tier == Graphics.Tier.LOW else 0.5


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or clock == null or not clock.synced():
		return
	_wait = _every
	apply(clock.city_minutes(Time.get_ticks_msec()))


## The Drift's look changed: show it now (with the clock's light when there is one, else on the scene's own).
func set_drift(l: Dictionary) -> void:
	if l == drift:
		return
	drift = l
	if clock and clock.synced():
		apply(clock.city_minutes(Time.get_ticks_msec()))
	elif environment:
		if _base.is_empty():
			_base = {"ambient": environment.ambient_light_energy, "exposure": float(environment.get_meta("exp_base", environment.tonemap_exposure)),
				"fog": environment.fog_light_color}
		environment.ambient_light_energy = float(_base.ambient) * float(drift.get("ambient", 1.0))
		if weather:
			weather.set_base_ambient(environment.ambient_light_energy)
		environment.fog_light_color = (_base.fog as Color).lerp(drift.get("tint", Color.BLACK), float(drift.get("tint_amount", 0.0)))


## The look at a city minute (0 = 8 PM … 480 = 4 AM), blended between the two nearest keys (smoothstep).
static func look(m: float) -> Dictionary:
	m = clampf(m, 0.0, 480.0)
	for i in range(KEYS.size() - 1):
		var a: float = KEYS[i][0]
		var b: float = KEYS[i + 1][0]
		if m <= b:
			var k := smoothstep(a, b, m)
			var x: Dictionary = KEYS[i][1]
			var y: Dictionary = KEYS[i + 1][1]
			var out := {}
			for key in x:
				out[key] = (x[key] as Color).lerp(y[key], k) if x[key] is Color else lerpf(float(x[key]), float(y[key]), k)
			return out
	return (KEYS[KEYS.size() - 1][1] as Dictionary).duplicate()


## How bright a lamp at (x, z) is at city minute m (0…1): districts switch on in turn after 8 PM and off before 4 AM.
static func lamp_level(m: float, x: float, z: float) -> float:
	var cell := Vector2i(floori(x / DISTRICT_M), floori(z / DISTRICT_M))
	var h := absi(hash(cell)) % 1000 / 1000.0
	var h2 := absi(hash(cell * 7 + Vector2i(3, 1))) % 1000 / 1000.0
	var on := LAMP_ON_FROM + h * LAMP_ON_SPREAD
	var off := LAMP_OFF_FROM + h2 * LAMP_OFF_SPREAD
	return smoothstep(on, on + LAMP_RAMP, m) * (1.0 - smoothstep(off, off + LAMP_RAMP, m))


func apply(m: float) -> void:
	var l := look(m)
	if environment:
		if _base.is_empty():
			_base = {"ambient": environment.ambient_light_energy, "exposure": float(environment.get_meta("exp_base", environment.tonemap_exposure)),
				"fog": environment.fog_light_color}
		var amb: float = float(_base.ambient) * float(l.ambient) * float(drift.get("ambient", 1.0))
		environment.ambient_light_energy = amb
		if weather:
			weather.set_base_ambient(amb)
		environment.tonemap_exposure = float(_base.exposure) * float(l.exposure) * Graphics.exposure_scale()   # D-1355
		environment.fog_light_color = (_base.fog as Color).lerp(l.tint, float(l.tint_amount))
		if not drift.is_empty():
			environment.fog_light_color = environment.fog_light_color.lerp(drift.tint, float(drift.tint_amount))
		NightKit.set_sky(environment, float(l.glow), 0.0, float(l.dawn))
	var glow := NightKit.CITY_GLOW * float(l.glow)
	for rm in road_materials:
		if rm is ShaderMaterial:
			(rm as ShaderMaterial).set_shader_parameter("sky_glow", glow.lerp(Color(0.18, 0.24, 0.36), float(l.dawn) * 0.6))
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("street_lamps"):
			if n.has_meta("lamp"):
				set_lamp(n.get_meta("lamp"), lamp_level(m, (n as Node3D).global_position.x, (n as Node3D).global_position.z))


static func set_lamp(lamp: Dictionary, level: float) -> void:
	var light := lamp.light as OmniLight3D
	if not lamp.has("base_energy"):
		lamp.base_energy = light.light_energy
	light.light_energy = float(lamp.base_energy) * level
	var lit := level > 0.03
	light.visible = lit
	(lamp.halo as Node3D).visible = lit
	(lamp.shaft as Node3D).visible = lit
	(lamp.head as StandardMaterial3D).emission_energy_multiplier = 6.0 * level
	lamp.energy = level
