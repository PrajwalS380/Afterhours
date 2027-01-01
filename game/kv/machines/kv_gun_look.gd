class_name KvGunLook
extends RefCounted
## The looks for Bronze and Silver Chests (K-49, chapter 65; the sculpted ones are chapter 67): numbers for a formula, never a picture, and never anything a rule could ask for.
##   KvGunLook.dress(gun, "night_bus")                  # any KvGunShape; "" = its normal look
##   KvGunLook.deed(gun, 0.4)                           # the turning ones: how much was done tonight, 0 … 1
##   KvGunLook.of("kestrel")                            # what this gun can wear, by grade
## a, b, c: colours. on: how much on steel, on wood, on rubber. For what each number does see kv_gun_looks.gdshaderinc.

## Each has a pattern, a relief (deep, m) and one thing that hangs beside the barrel (off: how far from it): no look differs by colour only (D-1931).
const PAINTED := {
	"night_bus": {"pattern": 43, "a": "1f4468", "b": "d8c79c", "c": "a8322a", "deep": 0.0005},
	"mango_crate": {"pattern": 44, "a": "c58a3c", "b": "8e2f1a", "c": "4a2c14", "deep": -0.0006},
	"ferry": {"pattern": 40, "a": "d9d4c4", "b": "1c6a68", "c": "c4552a", "deep": 0.0006},
	"kite": {"pattern": 45, "a": "b23a2a", "b": "e0a63a", "c": "f0e6d0", "deep": 0.0005},
	"washing_line": {"pattern": 46, "a": "2c4a5c", "b": "93b4ac", "c": "d9d2ba", "deep": 0.0004},
	"catch": {"pattern": 47, "a": "2b4a56", "b": "9fb2b2", "c": "d8a04a", "deep": 0.0007},
	"lorry": {"pattern": 41, "a": "1c5a43", "b": "e2a93a", "c": "c33b2a", "deep": 0.0006},
	"monsoon": {"pattern": 48, "a": "6d8088", "b": "22343f", "c": "b9c8c9", "deep": 0.0008, "off": 0.0130},
	"tin_roof": {"pattern": 49, "a": "3f7f86", "b": "8a4526", "c": "5a2c18", "deep": -0.0004, "off": 0.0110, "moves": {"cock": ["kick", 1.0]}},
	"chilli": {"pattern": 50, "a": "2a1a14", "b": "a8301c", "c": "5f7a30", "deep": 0.0008},
	"chart": {"pattern": 51, "a": "cdbf98", "b": "6f8f8c", "c": "3c5f6a", "deep": -0.0004},
	"dusk": {"pattern": 42, "a": "3b2c4a", "b": "d07a4e", "c": "e6c27a", "deep": 0.0009, "off": 0.0130},
}
## tint: how much of colour a the steel and the wood take on. b: the cut, c: what is laid into it.
const CARVED := {
	"brass_waves": {"pattern": 29, "a": "23303a", "b": "0d1216", "c": "c89a4a", "tint": 0.55},
	"tiger_grain": {"pattern": 11, "a": "8a4f20", "b": "1c0f08", "c": "1c0f08", "tint": 0.60},
	"net": {"pattern": 30, "a": "3c4a44", "b": "12100c", "c": "b98a52", "tint": 0.45},
	"rope": {"pattern": 13, "a": "7a6040", "b": "1e1610", "c": "1e1610", "tint": 0.45},
	"fern": {"pattern": 31, "a": "2c3a2a", "b": "0f1610", "c": "b0a060", "tint": 0.50},
	"cracked_ice": {"pattern": 15, "a": "5a6f7a", "b": "141c22", "c": "d5dde0", "tint": 0.60},
	"compass_rose": {"pattern": 16, "a": "2a2420", "b": "0c0a08", "c": "cfa65a", "tint": 0.55},
	"tide_lines": {"pattern": 32, "a": "4a3a30", "b": "15100c", "c": "b9783e", "tint": 0.50},
}
## Somebody's trade: each belongs to one gun and brings small things of its own (tools/kv/machines/tales.py).
## moves: part of it, what drives it, how many turns or how far. says: its own sound of loading (KvGunTale.sound).
const TRADES := {
	"clockmaker": {"gun": "kestrel", "pattern": 21, "a": "2b3440", "b": "141a22", "c": "b98f48", "tint": 0.70, "deep": 0.0002,
		"moves": {"wheel_1": ["wound", 0.6], "wheel_2": ["wound", -1.2], "wheel_3": ["wound", -1.2], "wheel_4": ["wound", 2.9], "crown": ["wound", 1.5], "hand_1": ["age", 0.0014], "hand_2": ["age", 0.0167]},
		"says": {"open": "tick:9,3100,0.045", "shut": "tick:3,2300,0.05 ring:2100,9"}},
	"ferryman": {"gun": "revolver", "pattern": 10, "a": "35444a", "b": "10161a", "c": "a9b4b6", "tint": 0.55, "says": {"open": "ring:1850,3.4", "shut": "ring:1850,4.2 drop:240"}},
	"lightkeeper": {"gun": "rifle", "as": 1, "pattern": 3, "scale": 1.9, "a": "cfc8b6", "b": "96352a", "c": "96352a", "rough": 0.55,
		"moves": {"shutter": ["part bolt", 0.6667]}, "says": {"open": "rub:1500,0.016", "shut": "drop:520 ring:1250,8"}},
	"tailor": {"gun": "shikra", "as": 1, "pattern": 18, "a": "3c4a5e", "b": "26303f", "c": "c9b27c", "rough": 0.85,
		"moves": {"spool": ["left", 6.0], "thread": ["left", 6.0]}, "says": {"open": "rub:2600,0.012", "shut": "tick:2,1500,0.07"}},
	"fisher": {"gun": "bagula", "pattern": 12, "a": "33443f", "b": "0f1412", "c": "9c8358", "tint": 0.60, "says": {"open": "drop:310 tick:3,900,0.06", "shut": "drop:260"}},
	"lorry_driver": {"gun": "shotgun", "as": 1, "pattern": 7, "a": "174a5a", "b": "d99a38", "c": "b5382a", "rough": 0.42, "says": {"open": "tick:6,2600,0.03 ring:1450,6", "shut": "tick:4,2400,0.03"}},
	"tea_seller": {"gun": "breaker", "pattern": 6, "a": "7c4a30", "b": "2c1610", "c": "c98a5c", "tint": 0.80, "deep": 0.0004,
		"moves": {"lid": ["part pump", 1.0]}, "says": {"open": "ring:2650,7 ring:3010,7,0.07", "shut": "ring:2820,6"}},
	"tram_driver": {"gun": "winch", "as": 1, "pattern": 1, "a": "2f5a3e", "b": "d2c08c", "c": "8f3426", "rough": 0.42,
		"moves": {"wheel_1": ["left", 0.999], "clapper": ["kick", 1.0]}, "says": {"open": "ring:1120,2.6", "shut": "ring:1120,3.0 ring:1120,3.0,0.18"}},
	"bird_watcher": {"gun": "longshot", "pattern": 14, "a": "4a5a48", "b": "161c14", "c": "a8b08a", "tint": 0.50, "says": {"open": "rub:3400,0.010", "shut": "drop:420"}},
	"map_maker": {"gun": "longeye", "as": 1, "pattern": 17, "scale": 1.15, "a": "b9a883", "b": "8a7450", "c": "57452e", "rough": 0.75, "north": "needle", "says": {"open": "rub:2100,0.014", "shut": "tick:2,2900,0.05"}},
	"radio_mender": {"gun": "khatmal", "as": 1, "pattern": 22, "a": "31403a", "b": "b08a4a", "c": "c9bd98", "rough": 0.5,
		"moves": {"needle": ["kick", 0.9]}, "says": {"open": "rub:4200,0.008 ring:3150,14", "shut": "tick:1,1300,0.1 ring:3150,18"}},
	"projectionist": {"gun": "vesper", "as": 1, "pattern": 19, "a": "3a3430", "b": "b7a478", "c": "14110f", "rough": 0.45,
		"moves": {"reel_1": ["shots", 0.09], "reel_2": ["shots", 0.12]}, "says": {"open": "tick:14,2700,0.024", "shut": "tick:2,1800,0.05"}},
}
## Changes with what you do in this night. `by` is for whoever counts it.
const TURNING := {
	"salt_tide": {"turns": 1, "a": "4c5a5c", "tint": 0.50, "by": "falls"},
	"moss_garden": {"turns": 2, "a": "4a3f2e", "tint": 0.45, "by": "minutes"},
	"gold_seams": {"turns": 3, "a": "16191f", "tint": 0.85, "by": "wounds bound"},
	"cinder": {"turns": 4, "a": "1a1614", "tint": 0.60, "by": "shots"},
}
## Where a painted look ties its thing: m to the muzzle, up, half as wide and half as high as the barrel is there (0: no cord), how large, what it moves with.
const TIES := {
	"revolver": [0.125, 0.0455, 0.0084, 0.0100, 0.95], "vesper": [0.060, -0.0190, 0.0, 0.0, 0.95], "bagula": [0.334, 0.034, 0.0086, 0.0086, 1.20], "khatmal": [0.166, 0.030, 0.0104, 0.0104, 1.05],
	"kestrel": [0.405, 0.036, 0.0086, 0.0086, 1.40], "shikra": [0.405, 0.034, 0.0106, 0.0106, 1.40], "rifle": [0.480, 0.036, 0.0086, 0.0086, 1.55], "longeye": [0.480, 0.036, 0.0086, 0.0086, 1.55],
	"longshot": [0.400, 0.036, 0.0108, 0.0112, 1.50], "shotgun": [0.350, 0.0398, 0.0216, 0.0102, 1.35, "barrels"], "breaker": [0.372, 0.0265, 0.0126, 0.0262, 1.35], "winch": [0.505, 0.038, 0.0114, 0.0114, 1.55],
	"bow": [-0.005, -0.110, 0.0, 0.0, 1.35], "lamplighter": [0.130, 0.040, 0.0134, 0.0134, 0.95, "barrels"]}
## Where the composed pictures lie (look_pattern 40 and on), m: begins at (to the muzzle, up), ends at, how large (1: a stock 10 cm high);
## then the other faces' middle and half height, where the painted band on the barrel is, and 1 when the picture lies on steel.
const CANVAS := {
	"kestrel": [-0.093, 0.001, 0.140, 0.64, 0.037, 0.022, 0.400, 1.0], "shikra": [-0.378, -0.094, -0.165, 1.40, 0.010, 0.020, 0.400, 0.0],
	"rifle": [-0.345, -0.086, -0.060, 1.02, 0.026, 0.018, 0.500, 0.0], "longeye": [-0.345, -0.086, -0.060, 1.02, 0.026, 0.018, 0.500, 0.0],
	"longshot": [-0.350, -0.090, -0.100, 1.30, 0.023, 0.022, 0.560, 0.0], "shotgun": [-0.141, -0.090, -0.040, 0.95, 0.016, 0.016, 0.420, 0.0],
	"breaker": [-0.386, -0.094, -0.085, 1.00, 0.010, 0.016, 0.420, 0.0], "winch": [-0.342, -0.066, -0.180, 1.26, 0.035, 0.035, 0.560, 0.0],
	"bagula": [-0.090, 0.008, 0.150, 0.46, 0.010, 0.014, 0.340, 1.0], "khatmal": [-0.080, 0.005, 0.150, 0.50, 0.010, 0.030, 0.170, 0.0],
	"vesper": [-0.030, 0.020, 0.160, 0.28, -0.040, 0.050, 9.0, 1.0], "revolver": [-0.075, -0.068, -0.020, 0.80, 0.040, 0.020, 0.145, 0.0],
	"lamplighter": [0.028, 0.019, 0.200, 0.42, -0.030, 0.040, 9.0, 1.0], "bow": [9.0, 0.0, 9.0, 1.0, 0.0, 0.3, 9.0, 0.0]}
## Where a look's own sculpted part sits (tools/kv/machines/hung.py), m. wrap: to the muzzle, up, half as wide, half as high, how long.
## row: the same, but on the roofs of the town in dusk's picture. edge: from … to, along a lower edge. sides: to the muzzle, up, half as thick there, how long, both sides. Never on a hand, a sight or a magazine.
const OWN := {
	"kestrel": {"wrap": [0.322, 0.0385, 0.0220, 0.0240, 0.034], "edge": [-0.300, -0.057, -0.200, 0.003], "sides": [-0.245, 0.0430, 0.0122, 0.105], "row": [-0.245, 0.0430, 0.0122, 0.105]},
	"shikra": {"wrap": [0.354, 0.0320, 0.0200, 0.0330, 0.022], "edge": [-0.355, -0.092, -0.190, -0.026], "sides": [-0.275, 0.0240, 0.0200, 0.130], "row": [-0.278, -0.0500, 0.0200, 0.090]},
	"rifle": {"wrap": [0.345, 0.0285, 0.0163, 0.0165, 0.050], "edge": [-0.315, -0.083, -0.140, -0.023], "sides": [-0.281, -0.0010, 0.0202, 0.118], "row": [-0.276, -0.0540, 0.0202, 0.105]},
	"longshot": {"wrap": [0.308, 0.0250, 0.0200, 0.0225, 0.034], "edge": [-0.330, -0.088, -0.180, -0.043], "sides": [-0.265, 0.0240, 0.0202, 0.130], "row": [-0.275, -0.0600, 0.0202, 0.105]},
	"shotgun": {"wrap": [0.275, 0.0405, 0.0222, 0.0115, 0.046], "edge": [0.250, 0.027, 0.410, 0.028], "sides": [0.245, 0.0380, 0.0222, 0.085], "row": [0.245, 0.0380, 0.0222, 0.085]},
	"breaker": {"wrap": [0.352, 0.0265, 0.0125, 0.0260, 0.026], "edge": [-0.360, -0.091, -0.160, -0.027], "sides": [-0.305, -0.0050, 0.0202, 0.120], "row": [-0.306, -0.0560, 0.0202, 0.090]},
	"winch": {"wrap": [0.335, 0.0270, 0.0220, 0.0270, 0.032], "edge": [-0.325, -0.064, -0.205, -0.014], "sides": [-0.268, 0.0330, 0.0220, 0.120], "row": [-0.278, -0.0220, 0.0220, 0.100]},
	"bagula": {"wrap": [0.272, 0.0340, 0.0150, 0.0150, 0.040], "edge": [0.235, 0.017, 0.328, 0.017], "sides": [-0.030, 0.0330, 0.0175, 0.090], "row": [-0.030, 0.0330, 0.0175, 0.090]},
	"khatmal": {"wrap": [0.168, 0.0300, 0.0102, 0.0102, 0.022], "edge": [-0.235, 0.013, -0.100, 0.019], "sides": [0.000, 0.0300, 0.0218, 0.085], "row": [0.000, 0.0300, 0.0218, 0.085]},
	"vesper": {"wrap": [0, 0, 0, 0, 0], "edge": [0.088, 0.009, 0.145, 0.009], "sides": [0.075, 0.0350, 0.0128, 0.055], "row": [0.075, 0.0350, 0.0128, 0.055]},
	"revolver": {"wrap": [0.078, 0.0430, 0.0088, 0.0140, 0.030], "edge": [0.056, 0.028, 0.125, 0.031], "sides": [0.105, 0.0430, 0.0084, 0.050], "row": [0.105, 0.0430, 0.0084, 0.050]},
	"lamplighter": {"wrap": [0.155, 0.0400, 0.0175, 0.0170, 0.030], "edge": [0.118, 0.020, 0.190, 0.020], "sides": [0.155, 0.0390, 0.0178, 0.050], "row": [0.155, 0.0390, 0.0178, 0.050]}}
const SIGHTS := 0.014                                    ## m under the line of sight nothing is painted
const DEEP := 0.0006                                     ## m

static var _made := {}
static var _rest := {}
static var _signs := {}


static func table(id: String) -> Dictionary:
	for t: Dictionary in [PAINTED, CARVED, TRADES, TURNING]:
		if t.has(id):
			return t[id]
	return {}


## 0 plain, 1 painted, 2 carved, 3 a trade, 4 turning.
static func grade(id: String) -> int:
	return 1 if PAINTED.has(id) else 2 if CARVED.has(id) else 3 if TRADES.has(id) else 4 if TURNING.has(id) else 5 if KvLiving.KINDS.has(id) else 0


static func of(kind: String) -> Dictionary:
	return {1: PAINTED.keys(), 2: CARVED.keys(), 3: TRADES.keys().filter(func(s: String) -> bool: return TRADES[s].gun == kind), 4: TURNING.keys(), 5: KvLiving.KINDS.keys().filter(func(s: String) -> bool: return KvLiving.KINDS[s].gun == kind)}


static func dress(gun: KvGunShape, id: String) -> void:
	if gun.tale:
		gun.tale.queue_free()
		gun.tale = null
	var l := KvWakings.read(id)
	if l:                                    # a Living one: its powers and colours are in the word
		if KvLiving.KINDS[l.kind].gun == gun.kind and gun.living == null:
			KvLiving.on(gun, l.kind, l.powers, l.design)
		return
	put_on(gun.shape, id, gun.kind)
	if TRADES.has(id) or PAINTED.has(id):
		gun.tale = KvGunTale.give(gun, id, table(id))


## A Living gun (chapter 67): sculpted, over the shape of its own gun. powers: which of the nine woke. design 0, 1, 2: its colours.
static func on(gun: KvGunShape, kind: String, powers := KvLiving.POWERS, design := 0) -> KvLiving:
	return KvLiving.on(gun, kind, powers, design)


static func deed(gun: KvGunShape, much: float) -> void:
	gun.shape.look.set_instance_shader_parameter("deed", clampf(much, 0.0, 1.0))


static func put_on(m: KvMachine, id: String, kind := "rifle") -> void:
	m.wears = material(id) if id != "" else null
	m.set_level(m.level_now)
	if id == "":
		return
	var mouth := KvMachine._v(m.told.marks.muzzle[0].at).z
	m.look.set_instance_shader_parameter("reach", Vector3(mouth + float(m.told.long), mouth, KvMachine._v(m.told.marks.sight_back[0].at).y - SIGHTS))
	m.look.set_instance_shader_parameter("deed", 0.0)
	var c: Array = CANVAS.get(kind, CANVAS.rifle)
	m.look.set_instance_shader_parameter("canvas", Vector4(c[0], c[1], c[2], c[3]))
	m.look.set_instance_shader_parameter("canvas_more", Vector4(c[4], c[5], c[6], c[7]))


## One for all guns that wear it.
static func material(id: String) -> ShaderMaterial:
	if _made.has(id):
		return _made[id]
	var t := table(id)
	var g := grade(id)
	var m := KvMachine.steel().duplicate() as ShaderMaterial
	m.shader = KvShaders.with(m.shader, "#define KV_LOOK")
	m.set_shader_parameter("grain_tex", KvMachine.steel().get_shader_parameter("grain_tex"))
	KvFog.join(m)
	m.set_shader_parameter("look_grade", int(t.get("as", 2 if t.has("tint") else 1)) if g == 3 else g)
	m.set_shader_parameter("look_pattern", int(t.get("pattern", 0)))
	m.set_shader_parameter("look_turns", int(t.get("turns", 0)))
	for c: String in ["a", "b", "c"]:
		m.set_shader_parameter("look_" + c, Color(str(t.get(c, "202020"))))
	m.set_shader_parameter("look_scale", float(t.get("scale", 1.0)))
	m.set_shader_parameter("look_rough", float(t.get("tint", t.get("rough", 0.5))))      # painted: how dull. The others: how much of a
	m.set_shader_parameter("look_on", t.get("on", Vector3.ONE))
	m.set_shader_parameter("look_deep", float(t.get("deep", 0.0001 if g == 3 and int(t.get("as", 2)) == 1 else DEEP)))
	_made[id] = m
	return m


## The same shape, and with every corner its place at rest: a pattern must not swim when a slide moves.
static func with_rest(path: String) -> ArrayMesh:
	if not _rest.has(path):
		var from: ArrayMesh = load(path)
		var out := ArrayMesh.new()
		for i in from.get_surface_count():
			var a := from.surface_get_arrays(i)
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var r := PackedFloat32Array()
			r.resize(at.size() * 3)
			for k in at.size():
				r[k * 3] = at[k].x
				r[k * 3 + 1] = at[k].y
				r[k * 3 + 2] = at[k].z
			a[Mesh.ARRAY_CUSTOM1] = r
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
			out.surface_set_name(i, from.surface_get_name(i))
		_rest[path] = out
	return _rest[path]


## Where a round of a Living gun lands. Add it to the world; it goes by itself.
static func touch(kind: String, at: Vector3, normal: Vector3, design := 0) -> Node3D:
	return KvLivingTouch.make(kind, at, normal, design)


## Its white outline, 512 × 160, the muzzle to the right: what hangs under the wire.
static func sign(kind: String) -> Texture2D:
	if not _signs.has(kind):                 # held here: a picture nobody holds is gone before it is drawn
		_signs[kind] = load(KvSigns.DIR + kind + "_sign.webp")
	return _signs[kind]


## How the light goes over from lantern to lantern, drawn on the screen. k 0 … 1.
static func flame(kind: String, canvas: CanvasItem, from: Vector2, to: Vector2, k: float, a := 1.0, design := 0) -> void:
	KvLivingFlame.draw(kind, canvas, from, to, k, a, design)


## What the fallen leave when it was this gun: opens(k), empty().
static func nest(kind: String, design := 0) -> KvNest:
	return KvNest.make(kind, design)


## The power Soul: its creature over the lane for 2 s (`at` on the ground), or with size 6 over the water when a night begins.
static func soul(kind: String, at: Vector3, size := 1.0, design := 0) -> Node3D:
	return KvLivingLoose.soul(kind, at, size, design)


## The power Voice: a thin bolt from its mouth to where the round went, 0.1 s.
static func line(kind: String, from: Vector3, to: Vector3, design := 0) -> Node3D:
	return KvLivingLoose.line(kind, from, to, design)


## The gun in your own hand (null when the night ends): only this one is ever drawn from near, and there is never more than one.
static func mine(g: KvGunShape) -> void:
	KvLiving.is_mine(g.living if g else null)
