class_name GunLook
extends Node3D
## A gun built part by part (realism pass, D-1210), one per weapon id, all fictional designs:
##   kestrel_ar  — a gas-operated carbine: flat-top upper with ejection port (the bolt carrier, bolt head and
##                 extractor seen through it, D-1287), dust cover on its hinge rod, forward assist, brass deflector and
##                 charging handle; lower with magwell, pins, selector, bolt catch; slotted free-float handguard;
##                 top rail with its slots; folding sights; muzzle brake with ports; buffer tube and adjustable stock
##                 with buttpad; curved ribbed magazine; textured grip; trigger, guard, sling points.
##   mamba       — a compact SMG: boxy receiver, vented barrel shroud, side charging handle, straight magazine,
##                 folding wire stock, short rail with a low sight.
##   vesper9     — a striker pistol: slide with front and rear serrations, ejection port, sights, frame with an
##                 accessory rail, textured grip with a backstrap, magazine base, trigger with its safety blade.
##   breaker     — a pump shotgun: receiver with loading port, barrel over the tube magazine, ribbed pump, bead
##                 sight, stock with a recoil pad, a side saddle with four shells.
##   longshot    — a bolt-action rifle: heavy fluted barrel, a scope with turrets, rings and lens glass, bolt with
##                 a knob, a stock with cheek riser and buttpad, box magazine, a folded bipod.
##   volt_t2     — a stun gun: a yellow-and-black polymer body, cartridge bay, laser window, grip.
## Frame: forward = −z, up = +y, the origin where the old stand-in sat (the hands' bone); f = metres forward.
## One mesh (+ a close-up layer for pins, slots, texture ribs) per gun, built once per weapon and shared.

var weapon_id := ""

const EDGE_CHAMFER := 0.0016            ## metres bevelled off every block's edges (D-1283)
const EDGE_WEAR := 0.32                 ## how worn the finish is on those edges
const BLACK := Color(0.045, 0.045, 0.05)
const ANOD := Color(0.06, 0.06, 0.068)      ## anodised aluminium
const STEEL := Color(0.16, 0.16, 0.17)      ## blued/parkerised steel
const BRIGHT := Color(0.62, 0.62, 0.64)
const POLY := Color(0.05, 0.05, 0.052)
const TAN := Color(0.36, 0.28, 0.17)        ## the Kestrel's furniture
const OLIVE := Color(0.13, 0.15, 0.1)
const WALNUT := Color(0.13, 0.058, 0.027)    ## the Breaker's oiled wood
const RUBBER := Color(0.03, 0.03, 0.032)


## How each gun is held (hands' bone space, the bone sitting in the right shoulder pocket):
## at = where the gun's own origin goes (rifles: the butt in the shoulder; pistols: out at arm's length),
## grip / fore = where the right and left palms go, as P(f, y, x) in the gun's frame; blade = how far the upper body
## turns side-on to shoulder it (radians; the gun turns back so it still points at the aim).
const HOLDS := {
	"kestrel_ar": {"at": Vector3(0, -0.005, -0.33), "grip": [0.072, -0.087, 0.012], "fore": [0.24, -0.03, -0.02], "blade": 0.6},
	"mamba": {"at": Vector3(0, 0.0, -0.2), "grip": [0.021, -0.068, 0.012], "fore": [0.13, -0.07, -0.022], "blade": 0.5},
	"vesper9": {"at": Vector3(-0.12, 0.0, -0.34), "grip": [0.013, -0.057, 0.012], "fore": [0.02, -0.06, -0.022], "blade": 0.15},
	"breaker": {"at": Vector3(0, 0.04, -0.35), "grip": [-0.024, -0.071, 0.012], "fore": [0.30, -0.005, -0.022], "blade": 0.7},
	"longshot": {"at": Vector3(0, 0.03, -0.44), "grip": [-0.067, -0.082, 0.012], "fore": [0.17, -0.03, -0.02], "blade": 0.6},
	"volt_t2": {"at": Vector3(-0.12, 0.0, -0.34), "grip": [0.013, -0.06, 0.012], "fore": [0.02, -0.062, -0.022], "blade": 0.15},
}


## {at, grip, fore} for a weapon, the hand targets already in the hands' bone space.
static func hold(id: String) -> Dictionary:
	var h: Dictionary = HOLDS.get(id, HOLDS.kestrel_ar)
	var at: Vector3 = h.at
	var g: Array = h.grip
	var f: Array = h.fore
	return {"at": at, "grip": at + P(g[0], g[1], g[2]), "fore": at + P(f[0], f[1], f[2]), "blade": h.blade}


## Where the hand takes the magazine (or the pistol's base, the taser's battery, the shotgun's loading port): [f, y] (D-1609).
const MAG_AT := {"kestrel_ar": [0.185, -0.175], "mamba": [0.133, -0.155], "vesper9": [0.0, -0.105], "breaker": [0.085, -0.045],
	"longshot": [0.073, -0.09], "volt_t2": [0.0, -0.1], "volt_taser": [0.0, -0.1]}

var mag: Node3D                          ## the magazine as its own part (first person only: it comes out on a reload), or null
var _mk: PartKit                         ## where the magazine's pieces go while it is built loose


## `loose`: the magazine is a separate node, for the first-person gun. Everyone else's gun is one piece (fewer draws).
static func build(id: String, loose := false) -> GunLook:
	var g := GunLook.new()
	g.name = "Gun"
	g.weapon_id = id
	var k := PartKit.new(Greybox.use_realism() or OS.get_name() != "Android")
	k.chamfer = EDGE_CHAMFER      # machined edges that catch the light, the finish worn through on them (D-1283)
	k.edge_wear = EDGE_WEAR
	k.solid_mat = finish()
	var key := "gun:" + id + (":loose" if loose else "")
	if loose:
		g._mk = PartKit.new(true)
		g._mk.chamfer = EDGE_CHAMFER
		g._mk.solid_mat = finish()
	if not PartKit.cached(key):
		match id:
			"mamba":
				g._mamba(k)
			"vesper9":
				g._vesper(k)
			"breaker":
				g._breaker(k)
			"longshot":
				g._longshot(k)
			"volt_t2", "volt_taser":
				g._volt(k)
			_:
				g._kestrel(k)
	var made := k.commit(g, "Body", 80.0, key)
	if loose:
		g.mag = Node3D.new()
		g.mag.name = "Magazine"
		g.add_child(g.mag)
		made.append_array(g._mk.commit(g.mag, "Body", 80.0, key + ":mag"))
	if id == "kestrel_ar":
		var ki := PartKit.new(true)
		ki.chamfer = EDGE_CHAMFER
		ki.edge_wear = EDGE_WEAR
		ki.solid_mat = finish()
		if not PartKit.cached(key + ":irons"):
			g._kestrel_irons(ki)
		var irons := Node3D.new()
		irons.name = "Irons"
		g.add_child(irons)
		made.append_array(ki.commit(irons, "Body", 30.0, key + ":irons"))
	for m in made:
		if m:
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return g


static var _finish: ShaderMaterial


## The guns' own surface: worn edges, scratches, checkering, walnut, rain (D-3005). One for all of them.
static func finish() -> ShaderMaterial:
	if _finish == null:
		_finish = ShaderMaterial.new()
		_finish.shader = preload("res://game/art/shaders/gun_finish.gdshader")
		_finish.set_shader_parameter("grain_tex", PartKit.grain_texture())
	return _finish


## A weapon skin (store): the gun's own parts keep their shading, recoloured toward `c`.
func tint(c: Color) -> void:
	for m in find_children("*", "MeshInstance3D", false, false):
		(m as GeometryInstance3D).set_instance_shader_parameter("tint", Color(c.r, c.g, c.b, 0.85))


## Forward f, up y, right x → local.
static func P(f: float, y: float, x := 0.0) -> Vector3:
	return Vector3(x, y, -f)


static func FWD() -> Vector3:
	return Vector3(0, 0, -1)


# ------------------------------------------------------------------------------------------------ shared parts

## A picatinny-style rail from f0 to f1, on top at height y: a bar with real teeth standing on it (close-up), or a
## plain bar of the same height on the Low tier.
func _rail(k: PartKit, f0: float, f1: float, y: float, col := ANOD, w := 0.021) -> void:
	if not k.build_fine:
		k.box("metal_dark", col, P((f0 + f1) * 0.5, y + 0.0055), Vector3(w, 0.011, f1 - f0))
		return
	k.box("metal_dark", col, P((f0 + f1) * 0.5, y + 0.0029), Vector3(w * 0.74, 0.0058, f1 - f0))
	k.fine = true
	var n := int((f1 - f0) / 0.01)
	for i in n:
		var f := f0 + (i + 0.5) * (f1 - f0) / n
		k.box("metal_dark", col, P(f, y + 0.0083), Vector3(w, 0.0054, 0.0056))
	k.fine = false


## A magazine: lofted along a path (straight or curved), ribbed sides, a base plate.
func _mag(k: PartKit, top: Vector3, bottom: Vector3, bend: float, half_w: float, half_len: float, col: Color) -> void:
	if _mk:
		k = _mk
		k.blob("metal_dark", Color(0.03, 0.03, 0.03), top + Vector3(0, 0.002, 0), Vector3(half_w * 0.8, 0.004, half_len * 0.9), Basis(), 0.3)
		k.cyl("metal_bright", Color(0.72, 0.52, 0.22), top + Vector3(0, 0.005, half_len * 0.6), top + Vector3(0, 0.005, -half_len * 0.35), 0.0042, -1.0, 10)   # the top round
	var path := PackedVector3Array()
	var secs := []
	for i in 9:
		var t := i / 8.0
		var p := top.lerp(bottom, t) + FWD() * (bend * sin(t * PI * 0.5) * 1.0) * t
		path.append(p)
		secs.append(Vector4(half_w, half_len * (1.0 + 0.06 * t), 0.25, 0.0))
	k.loft("polymer", col, path, secs, Vector3.RIGHT, 14)
	# base plate
	var end := path[path.size() - 1]
	k.blob("polymer", col.lightened(0.04), end + Vector3(0, -0.004, 0), Vector3(half_w * 1.25, 0.007, half_len * 1.2),
		Basis(), 0.25, 12, 6)
	# side ribs, a rib across the front every so often, a gritty lower half where you pull it (close-up)
	k.fine = true
	for sx: float in [0.0, PI]:
		k.patch("checkered", col.lightened(0.02), path.slice(5, 9), secs.slice(5, 9), sx - 0.7, sx + 0.7)
	for i in range(3, 8):
		k.box("polymer", col.lightened(0.05), path[i] + FWD() * (half_len * (1.0 + 0.06 * i / 8.0)), Vector3(half_w * 1.5, 0.003, 0.0022))
	for side: float in [-1.0, 1.0]:
		for j in 3:
			var rib := PackedVector3Array()
			for i in range(2, 8):
				rib.append(path[i] + Vector3(side * half_w * 1.0, 0, 0) + FWD() * (half_len * (0.5 - j * 0.5)))
			k.tube("polymer", col.lightened(0.05), rib, 0.0016, 4, false)
	k.fine = false


## A pistol grip: a lofted, slightly flared handle swept back, checkered where the palm closes, with finger swells
## down the front and a cap screwed on underneath. `wood` = walnut instead of polymer.
func _grip(k: PartKit, top: Vector3, length: float, rake_deg: float, half_w: float, half_len: float, col: Color, wood := false) -> void:
	var r := deg_to_rad(rake_deg)
	var dir := Vector3(0, -cos(r), sin(r))           # down and back
	var path := PackedVector3Array()
	var secs := []
	for i in 13:
		var t := i / 12.0
		var ripple := 0.0 if t < 0.2 or t > 0.9 else sin((t - 0.2) / 0.7 * TAU * 3.0 - PI * 0.5) * 0.0007
		path.append(top + dir * length * t)
		secs.append(Vector4(half_w * (1.0 + 0.12 * sin(t * PI)), half_len * (1.0 + 0.08 * t) + ripple, 0.55, 0.0))
	k.loft("walnut" if wood else "polymer", col, path, secs, Vector3.RIGHT, 22)
	k.fine = true
	for sx: float in [0.0, PI]:
		k.patch("checkered_wood" if wood else "checkered", col.darkened(0.12), path.slice(3, 12), secs.slice(3, 12), sx - 0.85, sx + 0.85)
	var end := path[12]
	k.blob("polymer", BLACK, end + dir * 0.0008, Vector3(half_w * 1.0, 0.0022, half_len * 1.06), Basis(Vector3.RIGHT, -r), 0.5, 18, 6)
	_screw(k, end + dir * 0.0028, dir, 0.0032, 0.5)
	k.fine = false


## A trigger guard bent from flat strip, and a curved trigger with grooves on its face.
func _trigger(k: PartKit, f_trig: float, y_top: float, depth := 0.035, guard_len := 0.06) -> void:
	var a := f_trig + guard_len * 0.55
	var b := f_trig - guard_len * 0.55
	var loop := PartKit.smooth(PackedVector3Array([P(a, y_top + 0.002), P(a - 0.001, y_top - depth * 0.55), P(a - guard_len * 0.2, y_top - depth * 0.96), P(f_trig, y_top - depth),
		P(b + guard_len * 0.15, y_top - depth * 0.97), P(b, y_top - depth * 0.6), P(b - 0.003, y_top)]), 5)
	k.loft("metal_dark", BLACK, loop, _spread([Vector4(0.0052, 0.0016, 0.4, 0), Vector4(0.0044, 0.0015, 0.4, 0), Vector4(0.0052, 0.0016, 0.4, 0)], loop.size()), Vector3.RIGHT, 10)
	var blade := PartKit.smooth(PackedVector3Array([P(f_trig + 0.002, y_top + 0.002), P(f_trig + 0.0045, y_top - depth * 0.3), P(f_trig + 0.001, y_top - depth * 0.62), P(f_trig + 0.004, y_top - depth * 0.84)]), 4)
	k.loft("metal", STEEL.lightened(0.06), blade, _spread([Vector4(0.0038, 0.0032, 0.5, 0), Vector4(0.0036, 0.0022, 0.5, 0), Vector4(0.003, 0.0013, 0.5, 0)], blade.size()), Vector3.RIGHT, 10)
	k.fine = true
	for x: float in [-0.0016, 0.0, 0.0016]:
		var line := PackedVector3Array()
		for i in range(3, blade.size() - 1):
			line.append(blade[i] + Vector3(x, 0, -0.0021))
		k.tube("metal_dark", Color(0.03, 0.03, 0.03), line, 0.0003, 4, false)
	k.fine = false


## A pin through the receiver, its head showing on both sides (close-up).
func _pin(k: PartKit, f: float, y: float, half_w: float, r := 0.0028) -> void:
	k.fine = true
	for side: float in [-1.0, 1.0]:
		k.lathe("metal", STEEL, P(f, y, side * half_w), Vector3(side, 0, 0), PackedVector2Array([Vector2(r, 0.0),
			Vector2(r, 0.0008), Vector2(0.0, 0.0012)]), 10)
	k.fine = false


## A muzzle device: a crowned tube with ports cut through both sides, and flats for a spanner.
func _brake(k: PartKit, f0: float, f1: float, y: float, r: float) -> void:
	var len := f1 - f0
	k.lathe("metal_dark", STEEL, P(f0, y), FWD(), PackedVector2Array([Vector2(r * 0.8, 0.0), Vector2(r * 0.96, 0.002), Vector2(r * 0.96, len * 0.2)]), 20, 0.0, false)
	k.cyl("metal_dark", Color(0.03, 0.03, 0.031), P(f0, y), P(f1 - 0.001, y), r * 0.52, -1.0, 14, false)
	var ports := []
	for i in 3:
		var a := 0.27 + i * 0.21
		ports.append({"pts": PartKit.window(f0 + len * a, f0 + len * (a + 0.12), y - r * 0.5, y + r * 0.5, 0.0018)})
	for sx: float in [-1.0, 1.0]:
		k.slab("metal_dark", STEEL, P(0, 0, sx * r * 0.78), FWD(), Vector3.UP, [Vector3(f0 + len * 0.2, y - r * 0.72, 0.0004), Vector3(f0 + len * 0.2, y + r * 0.72, 0.0004), Vector3(f1 - len * 0.1, y + r * 0.72, 0.0004), Vector3(f1 - len * 0.1, y - r * 0.72, 0.0004)], r * 0.2, ports)
		k.box("metal_dark", STEEL, P(f0 + len * 0.55, y + sx * r * 0.8), Vector3(r * 1.5, r * 0.36, len * 0.7))
	k.lathe("metal_dark", STEEL, P(f1 - len * 0.11, y), FWD(), PackedVector2Array([Vector2(r * 0.9, 0.0), Vector2(r, 0.0012), Vector2(r, len * 0.09), Vector2(r * 0.9, len * 0.11), Vector2(r * 0.55, len * 0.11), Vector2(r * 0.5, len * 0.06)]), 20, 0.0, false)


## Sling point: a small loop.
func _sling(k: PartKit, p: Vector3, axis := Vector3.RIGHT) -> void:
	k.fine = true
	k.torus("metal", STEEL, p, axis, 0.008, 0.0018, 14, 5)
	k.fine = false


## The Mamba's own low reflex sight: a thin window frame at the front of a flat body, so from behind you see the target
## through the glass and not the back of a box (C-04). The eye line is 0.036 above the rail top.
func _reflex(k: PartKit, f: float, y: float) -> void:
	k.slab("metal_dark", ANOD, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(f - 0.03, y + 0.001, 0.0008), Vector3(f - 0.03, y + 0.0095, 0.0018), Vector3(f - 0.024, y + 0.0125, 0.0018), Vector3(f + 0.006, y + 0.0135, 0.0018), Vector3(f + 0.012, y + 0.017, 0.001),
		Vector3(f + 0.024, y + 0.017, 0.001), Vector3(f + 0.026, y + 0.001, 0.0008)], 0.0155)
	k.slab("metal_dark", ANOD, P(f + 0.018, y), Vector3.RIGHT, Vector3.UP, [Vector3(-0.0178, 0.012, 0.0005), Vector3(0.0178, 0.012, 0.0005), Vector3(0.0186, 0.046, 0.0005), Vector3(0.0165, 0.0525, 0.0005), Vector3(0.012, 0.0552, 0.0005),
		Vector3(-0.012, 0.0552, 0.0005), Vector3(-0.0165, 0.0525, 0.0005), Vector3(-0.0186, 0.046, 0.0005)], 0.0045, [{"pts": PartKit.window(-0.0158, 0.0158, 0.0195, 0.0525, 0.005, 5)}])
	k.box("glass", Color(0.6, 0.78, 0.74, 0.03), P(f + 0.018, y + 0.036), Vector3(0.0312, 0.0325, 0.0012), Basis(Vector3.RIGHT, -0.06))
	k.cyl("serrated", ANOD.lightened(0.04), P(f - 0.008, y + 0.007, 0.0155), P(f - 0.008, y + 0.007, 0.0205), 0.0056, -1.0, 18)     # brightness drum
	k.cyl("metal_dark", ANOD.lightened(0.03), P(f - 0.008, y + 0.007, -0.0155), P(f - 0.008, y + 0.007, -0.0185), 0.0072, -1.0, 18)  # battery cap
	k.fine = true
	k.box("metal_dark", Color(0.006, 0.006, 0.007), P(f - 0.008, y + 0.007, -0.0186), Vector3(0.0006, 0.0014, 0.009))
	k.blob("glass", Color(0.5, 0.08, 0.06, 0.8), P(f - 0.012, y + 0.0132), Vector3(0.0028, 0.0014, 0.0028), Basis(), 0.8, 10, 6)      # the emitter's lens
	for df: float in [-0.022, 0.018]:
		k.bolt(P(f + df, y + 0.0045, 0.0157), Vector3.RIGHT, 0.0021, STEEL)
	_mark(k, "R3", f + 0.007, y + 0.0055, 0.0156, 1.0, 0.0034)
	k.fine = false


# ======================================================================================================= Kestrel

## D-3005: machined upper and lower with a real ejection port, a slotted handguard with the barrel and gas tube
## showing inside it, a skeleton stock on its tube, thin folding sights.
func _kestrel(k: PartKit) -> void:
	var by := 0.022                                            # bore line height
	var fde := TAN.darkened(0.12)
	# --- buffer tube, castle nut and end plate, and the stock clamped on it
	k.cyl("metal_dark", ANOD, P(-0.3, by), P(-0.02, by), 0.0155, -1.0, 20)
	k.lathe("metal_dark", ANOD.lightened(0.03), P(-0.036, by), FWD(), PackedVector2Array([Vector2(0.0155, 0.0), Vector2(0.02, 0.0005), Vector2(0.02, 0.0085), Vector2(0.0155, 0.009)]), 24, 0.0, false)
	k.box("metal", STEEL, P(-0.0245, by - 0.002), Vector3(0.036, 0.043, 0.003))
	k.fine = true
	for i in 6:
		k.box("metal_dark", Color(0.01, 0.01, 0.012), P(-0.0315, by + sin(i * TAU / 6.0) * 0.0195, cos(i * TAU / 6.0) * 0.0195), Vector3(0.0036, 0.0036, 0.0045), Basis(Vector3.FORWARD, i * TAU / 6.0))
	for i in 5:                                                    # position holes under the tube
		k.cyl("metal_dark", Color(0.008, 0.008, 0.009), P(-0.06 - i * 0.014, by - 0.0148), P(-0.06 - i * 0.014, by - 0.0157), 0.003, -1.0, 10)
	k.fine = false
	k.slab("polymer", TAN, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.314, 0.048, 0.006), Vector3(-0.306, 0.0525, 0.0085), Vector3(-0.2, 0.0475, 0.0085), Vector3(-0.146, 0.0425, 0.007), Vector3(-0.13, 0.036, 0.005),
		Vector3(-0.128, 0.006, 0.004), Vector3(-0.14, -0.002, 0.004), Vector3(-0.185, -0.0085, 0.004), Vector3(-0.202, -0.018, 0.004), Vector3(-0.268, -0.062, 0.004), Vector3(-0.282, -0.0685, 0.004), Vector3(-0.314, -0.0685, 0.004)], 0.0185,
		[{"pts": PackedVector2Array([Vector2(-0.296, -0.003), Vector2(-0.222, -0.003), Vector2(-0.216, -0.008), Vector2(-0.221, -0.014), Vector2(-0.274, -0.05), Vector2(-0.29, -0.054), Vector2(-0.299, -0.048), Vector2(-0.3, -0.008)])}])
	k.fine = true
	for sx: float in [-1.0, 1.0]:
		k.slab("polymer", TAN.lightened(0.03), P(0, 0, sx * 0.0186), FWD(), Vector3.UP, [Vector3(-0.3, 0.008, 0.0006), Vector3(-0.3, 0.034, 0.0006), Vector3(-0.165, 0.031, 0.0006), Vector3(-0.15, 0.02, 0.0006), Vector3(-0.165, 0.009, 0.0006)], 0.0013)
		for i in 7:                                                # grip ribs let into the cheek
			k.box("polymer", TAN.darkened(0.5), P(-0.285 + i * 0.008, 0.021, sx * 0.02), Vector3(0.0006, 0.019, 0.0022), Basis(Vector3.RIGHT, 0.35))
		k.cyl("metal", STEEL, P(-0.178, 0.0205, sx * 0.0194), P(-0.178, 0.0205, sx * 0.0208), 0.0068, -1.0, 16)   # QD cup
		k.cyl("metal_dark", Color(0.008, 0.008, 0.009), P(-0.178, 0.0205, sx * 0.0207), P(-0.178, 0.0205, sx * 0.02095), 0.0046, -1.0, 14)
	k.fine = false
	k.slab("polymer", POLY, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.2, -0.0135, 0.001), Vector3(-0.15, -0.006, 0.001), Vector3(-0.143, -0.0095, 0.001), Vector3(-0.15, -0.0165, 0.001), Vector3(-0.196, -0.0235, 0.001)], 0.0065)   # adjuster lever
	k.blob("rubber", RUBBER, P(-0.319, by - 0.03), Vector3(0.0195, 0.0605, 0.0075), Basis(), 0.24, 18, 12)
	k.fine = true
	for i in 8:
		k.box("rubber", Color(0.006, 0.006, 0.006), P(-0.3255, by - 0.076 + i * 0.013), Vector3(0.032, 0.0028, 0.0022))
	k.fine = false
	_sling(k, P(-0.3, -0.0745))
	# --- upper receiver: flat top, a real port with the carrier in it, the cover hanging open
	k.slab("metal_dark", ANOD, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.02, 0.0045, 0.0012), Vector3(-0.02, 0.043, 0.0022), Vector3(-0.012, 0.0525, 0.0055), Vector3(0.2, 0.0525, 0.0055), Vector3(0.203, 0.049, 0.004), Vector3(0.203, 0.0045, 0.0012)],
		0.0208, [{"pts": PartKit.window(0.042, 0.114, 0.0205, 0.0405, 0.003), "side": 1, "depth": 0.018, "floor": Color(0.01, 0.01, 0.011)}], Vector2(0.4, 1.0))
	_kestrel_port(k)
	k.fine = true
	k.slab("metal_dark", ANOD.lightened(0.025), P(0, 0, -0.0209), FWD(), Vector3.UP, [Vector3(0.004, 0.014, 0.0005), Vector3(0.012, 0.0225, 0.0005), Vector3(0.196, 0.0225, 0.0005), Vector3(0.196, 0.0105, 0.0005), Vector3(0.008, 0.0105, 0.0005)], 0.0011)
	k.box("metal_dark", Color(0.012, 0.012, 0.013), P(0.1, 0.0365, -0.0209), Vector3(0.0008, 0.0016, 0.17))
	k.fine = false
	# --- lower receiver and magwell, one forging with a flared mouth
	k.slab("metal_dark", ANOD.lightened(0.012), Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.024, 0.0038, 0.001), Vector3(0.176, 0.0038, 0.001), Vector3(0.184, -0.002, 0.0014), Vector3(0.187, -0.012, 0.0016), Vector3(0.1905, -0.068, 0.0012),
		Vector3(0.1185, -0.0745, 0.0012), Vector3(0.1135, -0.046, 0.0016), Vector3(0.108, -0.041, 0.0012), Vector3(0.046, -0.041, 0.0012), Vector3(0.03, -0.034, 0.0016), Vector3(-0.012, -0.018, 0.0016), Vector3(-0.022, -0.012, 0.0014)], 0.0195)
	k.slab("metal_dark", ANOD.lightened(0.012), Vector3.ZERO, FWD(), Vector3.UP, [Vector3(0.191, -0.0615, 0.0014), Vector3(0.193, -0.071, 0.0012), Vector3(0.1165, -0.0785, 0.0012), Vector3(0.1165, -0.0685, 0.0014)], 0.0225)
	k.fine = true
	for sx: float in [-1.0, 1.0]:                                  # pressed panels on the magwell, with its ribs
		k.slab("metal_dark", ANOD.lightened(0.03), P(0, 0, sx * 0.0196), FWD(), Vector3.UP, [Vector3(0.128, -0.014, 0.0005), Vector3(0.178, -0.014, 0.0005), Vector3(0.1815, -0.057, 0.0005), Vector3(0.1275, -0.062, 0.0005)], 0.0011)
		k.slab("metal_dark", ANOD.lightened(0.02), P(0, 0, sx * 0.0196), FWD(), Vector3.UP, [Vector3(-0.012, -0.0005, 0.0004), Vector3(0.03, -0.0005, 0.0004), Vector3(0.044, -0.026, 0.0004), Vector3(0.032, -0.0285, 0.0004), Vector3(-0.012, -0.0125, 0.0004)], 0.0008)
	_mark(k, "KESTREL", 0.154, -0.029, 0.0211, 1.0, 0.0056)
	_mark(k, "CAL 5.56", 0.154, -0.0365, 0.0211, 1.0, 0.003)
	_mark(k, "SAGARKOT ARMS CO.", 0.1545, -0.027, 0.0211, -1.0, 0.0034)
	_mark(k, "KALAPUR", 0.1545, -0.0325, 0.0211, -1.0, 0.0028)
	_mark(k, "KS 21876", 0.1545, -0.0395, 0.0211, -1.0, 0.0034)
	k.fine = false
	# --- charging handle: a T with grooved wings, its latch on the left
	k.slab("metal_dark", ANOD.lightened(0.02), P(-0.0225, 0.0485), Vector3.RIGHT, FWD(), [Vector3(-0.0235, -0.007, 0.0008), Vector3(0.0235, -0.007, 0.0008), Vector3(0.0245, 0.001, 0.0008), Vector3(0.0075, 0.006, 0.0008), Vector3(0.0065, 0.022, 0.0008), Vector3(-0.0065, 0.022, 0.0008),
		Vector3(-0.0075, 0.006, 0.0008), Vector3(-0.0245, 0.001, 0.0008)], 0.0038)
	for sx: float in [-1.0, 1.0]:
		k.box("serrated", ANOD.lightened(0.05), P(-0.0225, 0.0485, sx * 0.0195), Vector3(0.0105, 0.0088, 0.0072))
	# --- rail along the top; the handguard: side walls cut through with slots, a floor, slanted corners
	_rail(k, -0.01, 0.53, 0.052)
	var slots := []
	for i in 6:
		slots.append({"pts": PartKit.window(0.232 + i * 0.049, 0.268 + i * 0.049, 0.0175, 0.0265, 0.0044, 4)})
	for sx: float in [-1.0, 1.0]:
		k.slab("metal_dark", fde, P(0, 0, sx * 0.0232), FWD(), Vector3.UP, [Vector3(0.204, 0.009, 0.0004), Vector3(0.204, 0.0365, 0.0004), Vector3(0.525, 0.0365, 0.0004), Vector3(0.531, 0.033, 0.0004), Vector3(0.531, 0.0125, 0.0004), Vector3(0.525, 0.009, 0.0004)], 0.0013, slots)
		k.box("metal_dark", fde, P(0.366, 0.0445, sx * 0.0172), Vector3(0.0022, 0.0205, 0.325), Basis(Vector3.BACK, sx * 0.68))
		k.box("metal_dark", fde, P(0.366, 0.0037, sx * 0.0186), Vector3(0.0022, 0.0145, 0.325), Basis(Vector3.BACK, -sx * 0.76))
	k.slab("metal_dark", fde, P(0, -0.0012), FWD(), Vector3.RIGHT, [Vector3(0.204, -0.0142, 0.0004), Vector3(0.204, 0.0142, 0.0004), Vector3(0.528, 0.0142, 0.0004), Vector3(0.528, -0.0142, 0.0004)], 0.0013,
		[{"pts": PartKit.window(0.232, 0.268, -0.0044, 0.0044, 0.004, 3)}, {"pts": PartKit.window(0.281, 0.317, -0.0044, 0.0044, 0.004, 3)}, {"pts": PartKit.window(0.33, 0.366, -0.0044, 0.0044, 0.004, 3)}])
	k.lathe("metal_dark", ANOD, P(0.198, by), FWD(), PackedVector2Array([Vector2(0.0245, 0.0), Vector2(0.0245, 0.008), Vector2(0.0205, 0.012)]), 24, 0.0, false)      # barrel nut
	k.fine = true
	for sx: float in [-1.0, 1.0]:
		for f: float in [0.213, 0.223]:
			_screw(k, P(f, 0.0225, sx * 0.0245), Vector3(sx, 0, 0), 0.0026, f * 40.0)
	k.fine = false
	# --- barrel, gas block and tube, muzzle brake
	k.cyl("metal_dark", STEEL, P(0.2, by), P(0.635, by), 0.0088, -1.0, 18)
	k.cyl("metal", STEEL.lightened(0.18), P(0.2, by + 0.0175), P(0.46, by + 0.0175), 0.0028, -1.0, 10)
	k.box("metal_dark", STEEL, P(0.462, by + 0.006), Vector3(0.021, 0.034, 0.024))
	_brake(k, 0.63, 0.69, by, 0.0125)
	# --- front sight: a slim post between two wings that lean away from it, on a low folding base
	k.slab("metal_dark", BLACK, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(0.484, 0.0615, 0.0008), Vector3(0.484, 0.067, 0.0008), Vector3(0.492, 0.0705, 0.0008), Vector3(0.508, 0.0705, 0.0008), Vector3(0.516, 0.067, 0.0008), Vector3(0.516, 0.0615, 0.0008)], 0.0105)
	for sx: float in [-1.0, 1.0]:
		k.tube("metal_dark", BLACK, PartKit.smooth(PackedVector3Array([P(0.5, 0.069, sx * 0.0065), P(0.5, 0.079, sx * 0.0088), P(0.5, 0.089, sx * 0.0085), P(0.5, 0.0975, sx * 0.0062)]), 4), 0.0013, 8)
	k.cyl("metal_dark", BLACK, P(0.5, 0.07), P(0.5, 0.0805), 0.0021, -1.0, 12)
	k.cyl("metal_dark", BLACK, P(0.5, 0.0805), P(0.5, 0.0902), 0.00095, -1.0, 10)
	k.fine = true
	k.cyl("plastic_gloss", Color(0.75, 0.9, 0.7), P(0.5, 0.0882), P(0.5, 0.0903), 0.001, -1.0, 10)                                        # night-sight tip
	k.bolt(P(0.5, 0.0655, 0.0105), Vector3.RIGHT, 0.0022, STEEL)
	k.fine = false
	# --- magazine, grip, trigger
	_mag(k, P(0.15, -0.065), P(0.19, -0.22), 0.04, 0.012, 0.03, POLY)
	_grip(k, P(0.09, -0.04), 0.105, 20.0, 0.014, 0.022, TAN)
	_trigger(k, 0.12, -0.041, 0.035, 0.056)
	# --- controls: selector with its marks, bolt catch, magazine release in its fence, pins
	k.fine = true
	for sx: float in [-1.0, 1.0]:
		k.cyl("metal", STEEL, P(0.062, -0.0125, sx * 0.0195), P(0.062, -0.0125, sx * 0.0222), 0.0048, -1.0, 16)
		k.box("metal", STEEL, P(0.0555, -0.0125, sx * 0.0228), Vector3(0.0024, 0.0044, 0.017))
	k.words("polymer", Color(0.75, 0.75, 0.72), "S", P(0.049, -0.006, -0.0208), FWD() * -1.0, Vector3.UP, 0.0032)
	k.words("polymer", Color(0.75, 0.16, 0.12), "F", P(0.072, -0.0065, -0.0208), FWD() * -1.0, Vector3.UP, 0.0032)
	k.slab("metal", STEEL, P(0, 0, -0.0208), FWD(), Vector3.UP, [Vector3(0.128, -0.0125, 0.0005), Vector3(0.139, -0.0125, 0.0005), Vector3(0.137, 0.004, 0.0005), Vector3(0.141, 0.0115, 0.0005), Vector3(0.127, 0.0115, 0.0005), Vector3(0.131, 0.004, 0.0005)], 0.0016)
	k.torus("metal_dark", ANOD.lightened(0.03), P(0.117, -0.0185, 0.0197), Vector3.RIGHT, 0.0062, 0.0013, 20, 6)
	k.cyl("serrated", STEEL, P(0.117, -0.0185, 0.0195), P(0.117, -0.0185, 0.0228), 0.0046, -1.0, 14)
	k.fine = false
	_pin(k, -0.008, -0.003, 0.0197, 0.0036)
	_pin(k, 0.17, -0.004, 0.0197, 0.0036)
	_pin(k, 0.083, -0.0165, 0.0197, 0.0022)
	_pin(k, 0.1, -0.026, 0.0197, 0.0022)
	_sling(k, P(0.51, -0.01))


## What shows in the Kestrel's port and round it: the carrier with its machined flat and gas key, the bolt head with
## lugs and extractor, a chambered round's brass; the cover hanging open on its spring rod; deflector and assist.
func _kestrel_port(k: PartKit) -> void:
	var phos := Color(0.24, 0.24, 0.235)
	k.cyl("metal", phos, P(0.04, 0.0305, 0.0085), P(0.086, 0.0305, 0.0085), 0.0098, -1.0, 18)
	k.cyl("metal_bright", Color(0.55, 0.55, 0.54), P(0.086, 0.0305, 0.0085), P(0.095, 0.0305, 0.0085), 0.0064, -1.0, 14)
	k.fine = true
	k.box("metal_bright", Color(0.6, 0.6, 0.58), P(0.064, 0.0305, 0.0179), Vector3(0.0008, 0.0062, 0.036))
	for i in 5:
		k.box("metal_dark", Color(0.03, 0.03, 0.03), P(0.05 + i * 0.0035, 0.0245, 0.0162), Vector3(0.0022, 0.0034, 0.0014))
	for i in 5:
		var a := -0.9 + i * 0.6
		k.box("metal_bright", Color(0.5, 0.5, 0.48), P(0.0965, 0.0305 + sin(a) * 0.006, 0.0085 + cos(a) * 0.006), Vector3(0.0026, 0.0026, 0.0045), Basis(Vector3.FORWARD, -a))
	k.cyl("metal_dark", Color(0.78, 0.55, 0.22), P(0.099, 0.0305, 0.0085), P(0.113, 0.0305, 0.0085), 0.0047, -1.0, 12)
	# the open cover
	k.slab("metal_dark", ANOD.lightened(0.05), P(0, 0, 0.0236), FWD(), Vector3.UP, [Vector3(0.043, 0.0035, 0.0003), Vector3(0.043, 0.0175, 0.0003), Vector3(0.113, 0.0175, 0.0003), Vector3(0.113, 0.0035, 0.0003)], 0.0006)
	for f: float in [0.056, 0.1]:
		k.box("metal_dark", ANOD.lightened(0.09), P(f, 0.0105, 0.0243), Vector3(0.0008, 0.0115, 0.0022))
	k.box("metal", STEEL.lightened(0.1), P(0.078, 0.0062, 0.0246), Vector3(0.0016, 0.0035, 0.0065))
	k.cyl("metal", STEEL.lightened(0.15), P(0.038, 0.0188, 0.0224), P(0.118, 0.0188, 0.0224), 0.0011, -1.0, 8)
	k.spring("metal_bright", Color(0.5, 0.5, 0.5), P(0.073, 0.0188, 0.0224), P(0.084, 0.0188, 0.0224), 0.0018, 0.0004, 7.0, 4)
	k.fine = false
	# brass deflector: a wedge behind the port; the forward assist behind that
	k.slab("metal_dark", ANOD, P(0, 0.031), FWD(), Vector3.RIGHT, [Vector3(0.022, 0.02, 0.0008), Vector3(0.038, 0.02, 0.0008), Vector3(0.036, 0.0265, 0.0008), Vector3(0.031, 0.0285, 0.0008)], 0.0085)
	var fa := P(0.012, 0.034, 0.018)
	var out := Vector3(0.75, 0.0, 0.66).normalized()       # out to the right and back
	k.cyl("metal_dark", ANOD, fa, fa + out * 0.0125, 0.0068, -1.0, 16)
	k.cyl("metal", STEEL, fa + out * 0.0125, fa + out * 0.0175, 0.0054, -1.0, 16)
	k.cyl("checkered", BLACK, fa + out * 0.0175, fa + out * 0.0192, 0.0064, 0.0056, 16)


## The Kestrel's rear peep: its own small part, folded flat when an optic is fitted (as on a real flip-up sight). A thin
## ring you look through, not at, on a narrow stem between two low ears; a windage drum on the right.
func _kestrel_irons(k: PartKit) -> void:
	k.slab("metal_dark", BLACK, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.01, 0.0615, 0.0008), Vector3(-0.01, 0.0665, 0.0008), Vector3(-0.002, 0.0705, 0.0008), Vector3(0.012, 0.0705, 0.0008), Vector3(0.021, 0.0665, 0.0008), Vector3(0.021, 0.0615, 0.0008)], 0.0105)
	for sx: float in [-1.0, 1.0]:
		k.slab("metal_dark", BLACK, P(0, 0, sx * 0.0092), FWD(), Vector3.UP, [Vector3(-0.002, 0.069, 0.0004), Vector3(0.0, 0.0775, 0.0004), Vector3(0.004, 0.0795, 0.0004), Vector3(0.0095, 0.0775, 0.0004), Vector3(0.012, 0.069, 0.0004)], 0.0009)
	k.cyl("serrated", STEEL, P(0.005, 0.0735, 0.0098), P(0.005, 0.0735, 0.0136), 0.0038, -1.0, 16)
	k.annulus("metal_dark", BLACK, P(0.005, 0.09), FWD(), 0.0038, 0.0053, 0.003, 28)
	k.slab("metal_dark", BLACK, P(0.005, 0.0), Vector3.RIGHT, Vector3.UP, [Vector3(-0.0052, 0.0695, 0.0004), Vector3(0.0052, 0.0695, 0.0004), Vector3(0.0022, 0.0775, 0.0004), Vector3(0.0018, 0.0854, 0.0004), Vector3(-0.0018, 0.0854, 0.0004), Vector3(-0.0022, 0.0775, 0.0004)], 0.0014)


# ========================================================================================================= Mamba

## D-3005: a pressed-steel receiver, rounded along the top, with weld lines and a deep port; a barrel jacket of six drilled
## faces with the barrel inside; the wire stock folded along the right.
func _mamba(k: PartKit) -> void:
	var by := 0.018
	var hw := 0.0205
	# --- receiver: port on the right with the bolt in it, the cocking slot cut into the left
	k.slab("metal_dark", BLACK, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.03, -0.021, 0.0012), Vector3(-0.03, 0.022, 0.0016), Vector3(-0.03, 0.0465, 0.0115), Vector3(0.228, 0.0465, 0.0115), Vector3(0.232, 0.022, 0.0016), Vector3(0.232, -0.002, 0.0014),
		Vector3(0.222, -0.0215, 0.0014)], hw, [{"pts": PartKit.window(0.072, 0.128, 0.0125, 0.0305, 0.003), "side": 1, "depth": 0.017, "floor": Color(0.008, 0.008, 0.009)},
		{"pts": PartKit.window(0.13, 0.205, 0.0255, 0.0325, 0.0034), "side": -1, "depth": 0.011, "floor": Color(0.008, 0.008, 0.009)}], Vector2(0.2, 1.0))
	k.cyl("metal", Color(0.3, 0.3, 0.3), P(0.072, 0.0215, 0.0085), P(0.112, 0.0215, 0.0085), 0.0098, -1.0, 18)
	k.cyl("metal_dark", Color(0.78, 0.55, 0.22), P(0.113, 0.0205, 0.0085), P(0.128, 0.0205, 0.0085), 0.0049, -1.0, 12)
	k.fine = true
	k.box("metal_bright", Color(0.55, 0.55, 0.54), P(0.092, 0.0215, 0.0181), Vector3(0.0007, 0.0068, 0.034))
	k.box("metal", STEEL.lightened(0.1), P(0.108, 0.0262, 0.0174), Vector3(0.0018, 0.0028, 0.013))
	# the seam where the two pressings meet, its spot welds; long stiffening ribs with rounded ends
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", BLACK.lightened(0.05), P(0.097, -0.0085, sx * (hw + 0.0002)), Vector3(0.0008, 0.0014, 0.25))
		for i in 9:
			k.cyl("metal_dark", BLACK.lightened(0.02), P(-0.018 + i * 0.029, -0.0145, sx * (hw - 0.0004)), P(-0.018 + i * 0.029, -0.0145, sx * (hw + 0.0004)), 0.0021, 0.0017, 10)
		k.slab("metal_dark", BLACK.lightened(0.02), P(0, 0, sx * hw), FWD(), Vector3.UP, [Vector3(0.142, 0.0025, 0.0005), Vector3(0.142, 0.0095, 0.0005), Vector3(0.217, 0.0095, 0.0005), Vector3(0.22, 0.006, 0.0005), Vector3(0.217, 0.0025, 0.0005)], 0.0013)
		k.slab("metal_dark", BLACK.lightened(0.02), P(0, 0, sx * hw), FWD(), Vector3.UP, [Vector3(-0.02, 0.0025, 0.0005), Vector3(-0.023, 0.006, 0.0005), Vector3(-0.02, 0.0095, 0.0005), Vector3(0.058, 0.0095, 0.0005), Vector3(0.058, 0.0025, 0.0005)], 0.0013)
	k.slab("metal_dark", BLACK.lightened(0.03), P(0, 0, hw), FWD(), Vector3.UP, [Vector3(0.05, 0.0135, 0.0004), Vector3(0.05, 0.0325, 0.0004), Vector3(0.0665, 0.031, 0.0004), Vector3(0.0665, 0.0145, 0.0004)], 0.0032)      # brass deflector
	_mark(k, "MAMBA", 0.178, 0.0195, hw + 0.0002, 1.0, 0.0056)
	_mark(k, "CAL 9 mm", 0.178, 0.0128, hw + 0.0002, 1.0, 0.0029)
	_mark(k, "SAGARKOT ARMS CO.  KALAPUR", 0.097, 0.0172, hw + 0.0002, -1.0, 0.0031)
	_mark(k, "MB 30952", 0.097, 0.0122, hw + 0.0002, -1.0, 0.0029)
	k.fine = false
	# cocking handle
	k.cyl("metal", STEEL, P(0.15, 0.029, -0.012), P(0.15, 0.029, -0.0285), 0.0032, -1.0, 12)
	k.lathe("checkered", BLACK, P(0.15, 0.029, -0.0265), Vector3.LEFT, PackedVector2Array([Vector2(0.0042, 0.0), Vector2(0.0056, 0.001), Vector2(0.005, 0.009), Vector2(0.0058, 0.0145), Vector2(0.0045, 0.0165), Vector2(0.0, 0.0165)]), 16)
	# --- barrel jacket: six drilled plates round the barrel
	var rr := 0.0158
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		var out := Vector3(cos(a), sin(a), 0)
		var holes := []
		for h in 4:
			holes.append({"pts": PartKit.window(0.2445 + h * 0.024, 0.2585 + h * 0.024, -0.0042, 0.0042, 0.0041, 4)})
		k.slab("metal_dark", BLACK.lightened(0.01), P(0, by) + out * rr, FWD(), FWD().cross(out), [Vector3(0.23, -0.0094, 0.0003), Vector3(0.23, 0.0094, 0.0003), Vector3(0.342, 0.0094, 0.0003), Vector3(0.342, -0.0094, 0.0003)], 0.0009, holes)
	for f: float in [0.231, 0.339]:
		k.lathe("metal_dark", BLACK, P(f, by), FWD(), PackedVector2Array([Vector2(0.0165, 0.0), Vector2(0.0188, 0.0004), Vector2(0.0188, 0.0056), Vector2(0.0165, 0.006), Vector2(0.008, 0.006)]), 24, 0.0, false)
	k.cyl("metal", STEEL, P(0.23, by), P(0.372, by), 0.0078, -1.0, 18)
	_brake(k, 0.37, 0.4, by, 0.011)
	# --- rail and the open sight
	_rail(k, 0.02, 0.2, 0.046, BLACK)
	_reflex(k, 0.075, 0.0565)
	# --- magwell with a flared mouth, magazine, grip, trigger
	k.slab("metal_dark", BLACK, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(0.101, -0.018, 0.0012), Vector3(0.163, -0.018, 0.0012), Vector3(0.161, -0.045, 0.0012), Vector3(0.164, -0.0525, 0.001), Vector3(0.0985, -0.0525, 0.001), Vector3(0.1015, -0.045, 0.0012)], 0.0178)
	k.fine = true
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			k.box("metal_dark", BLACK.lightened(0.04), P(0.117 + i * 0.0145, -0.034, sx * 0.0178), Vector3(0.0014, 0.018, 0.003))
		k.cyl("checkered", BLACK.lightened(0.05), P(0.0945, -0.0265, sx * 0.0145), P(0.0945, -0.0265, sx * 0.0185), 0.0048, -1.0, 14)     # magazine release
	k.fine = false
	_mag(k, P(0.13, -0.045), P(0.135, -0.2), 0.0, 0.011, 0.022, POLY)
	_grip(k, P(0.035, -0.02), 0.1, 16.0, 0.014, 0.021, POLY)
	_trigger(k, 0.065, -0.0215)
	# --- selector with its marks over the grip
	k.fine = true
	k.cyl("metal", STEEL, P(0.022, -0.0015, -hw), P(0.022, -0.0015, -hw - 0.003), 0.0044, -1.0, 16)
	k.slab("metal", STEEL, P(0, 0, -hw - 0.0032), FWD(), Vector3.UP, [Vector3(0.02, -0.0036, 0.0004), Vector3(0.02, 0.0006, 0.0004), Vector3(0.04, 0.002, 0.0004), Vector3(0.0425, -0.0005, 0.0004), Vector3(0.04, -0.0036, 0.0004)], 0.0012)
	k.words("polymer", Color(0.8, 0.8, 0.77), "S", P(0.047, 0.0065, -hw - 0.0015), FWD() * -1.0, Vector3.UP, 0.003)
	k.words("polymer", Color(0.75, 0.16, 0.12), "F", P(0.049, -0.0035, -hw - 0.0004), FWD() * -1.0, Vector3.UP, 0.003)
	k.fine = false
	# --- the back: a screwed end cap with grooves and a latch
	k.lathe("serrated", STEEL.darkened(0.2), P(-0.03, 0.0125), Vector3.BACK, PackedVector2Array([Vector2(0.0188, 0.0), Vector2(0.0188, 0.006), Vector2(0.0165, 0.0085), Vector2(0.0085, 0.0085), Vector2(0.0078, 0.0068), Vector2(0.0, 0.0068)]), 26)
	k.fine = true
	k.box("metal", STEEL, P(-0.0395, 0.0335), Vector3(0.011, 0.006, 0.004))
	k.box("metal_dark", Color(0.01, 0.01, 0.01), P(-0.0372, 0.0125), Vector3(0.0125, 0.0022, 0.001))
	k.fine = false
	# --- folding wire stock on its hinge, butt plate turned forward
	k.slab("metal_dark", STEEL, P(0, 0, hw + 0.0035), FWD(), Vector3.UP, [Vector3(-0.036, -0.014, 0.0006), Vector3(-0.036, 0.034, 0.0006), Vector3(-0.016, 0.034, 0.0006), Vector3(-0.012, 0.028, 0.0006), Vector3(-0.012, -0.009, 0.0006), Vector3(-0.016, -0.014, 0.0006)], 0.0024)
	k.cyl("metal", STEEL, P(-0.0385, 0.037, hw + 0.004), P(-0.0385, -0.017, hw + 0.004), 0.0048, -1.0, 14)
	for y: float in [0.026, -0.006]:
		k.tube("metal_dark", BLACK.lightened(0.02), PartKit.smooth(PackedVector3Array([P(-0.0385, y, hw + 0.004), P(-0.05, y, hw + 0.0115), P(-0.07, y, hw + 0.0135), P(-0.27, y, hw + 0.0135)]), 4), 0.0042, 12)
	k.slab("metal_dark", BLACK, P(0, 0, hw + 0.0135), FWD(), Vector3.UP, [Vector3(-0.268, 0.044, 0.0008), Vector3(-0.268, -0.026, 0.0008), Vector3(-0.275, -0.03, 0.0008), Vector3(-0.279, -0.03, 0.0008), Vector3(-0.279, 0.048, 0.0008), Vector3(-0.274, 0.048, 0.0008)], 0.011)
	k.blob("rubber", RUBBER, P(-0.2825, 0.009, hw + 0.0135), Vector3(0.0118, 0.0405, 0.0055), Basis(), 0.26, 14, 10)
	_pin(k, 0.0, -0.0015, hw, 0.0034)
	_pin(k, 0.205, -0.0135, hw, 0.0034)
	_sling(k, P(0.2, -0.0265))
	_sling(k, P(-0.0445, -0.004), Vector3.FORWARD)


# ======================================================================================================= Vesper

## D-3005: a slide cut from one bar (the barrel's hood and the round show through its port), grooved at both ends, a square
## notch and post with three dots; under it a polymer frame with an accessory rail and a checkered grip.
func _vesper(k: PartKit) -> void:
	var by := 0.026
	var hw := 0.0132
	var slide := STEEL.darkened(0.25)
	k.slab("metal_dark", slide, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.006, 0.0085, 0.0008), Vector3(-0.0065, 0.03, 0.001), Vector3(-0.004, 0.0385, 0.0032), Vector3(0.176, 0.0385, 0.0032), Vector3(0.1855, 0.0345, 0.0026), Vector3(0.1855, 0.0085, 0.0008)],
		hw, [{"pts": PartKit.window(0.082, 0.119, 0.0265, 0.0352, 0.0015), "side": 1, "depth": 0.0105, "floor": Color(0.01, 0.01, 0.011)}], Vector2(0.4, 1.0))
	k.box("metal", Color(0.42, 0.42, 0.41), P(0.1015, 0.0312, 0.0072), Vector3(0.0095, 0.0086, 0.0265))         # barrel hood
	k.box("metal", Color(0.42, 0.42, 0.41), P(0.1005, 0.0386), Vector3(0.0125, 0.0014, 0.0355))                 # its top, level with the slide
	k.fine = true
	k.box("metal_dark", Color(0.01, 0.01, 0.011), P(0.0823, 0.0388), Vector3(0.0136, 0.0012, 0.0012))
	k.box("metal_dark", Color(0.78, 0.55, 0.22), P(0.0868, 0.0305, 0.0112), Vector3(0.0022, 0.0062, 0.003))     # cartridge rim
	k.box("metal", STEEL.lightened(0.15), P(0.077, 0.0322, hw), Vector3(0.0012, 0.003, 0.0105))                  # extractor
	for sx: float in [-1.0, 1.0]:                                  # grip grooves, leaning forward, cut as proud bars
		for i in 7:
			k.box("metal_dark", slide.lightened(0.035), P(0.006 + i * 0.0052, 0.0225, sx * hw), Vector3(0.0014, 0.0235, 0.0026), Basis(Vector3.RIGHT, 0.2))
		for i in 5:
			k.box("metal_dark", slide.lightened(0.035), P(0.148 + i * 0.0052, 0.0225, sx * hw), Vector3(0.0014, 0.0235, 0.0026), Basis(Vector3.RIGHT, 0.2))
		k.box("metal_dark", Color(0.012, 0.012, 0.013), P(0.11, 0.0128, sx * hw), Vector3(0.0006, 0.0009, 0.14))
	_mark(k, "VESPER 9", 0.122, 0.0188, hw + 0.0001, 1.0, 0.0044)
	_mark(k, "CAL 9 mm", 0.088, 0.0192, hw + 0.0001, 1.0, 0.003)
	_mark(k, "SAGARKOT ARMS CO.", 0.0985, 0.0245, hw + 0.0001, -1.0, 0.0034)
	_mark(k, "KALAPUR", 0.0985, 0.0186, hw + 0.0001, -1.0, 0.0026)
	# back of the slide: cover plate and the striker's end
	k.box("polymer", BLACK, P(-0.0066, 0.0215), Vector3(0.0155, 0.0205, 0.0012))
	k.cyl("metal", STEEL.lightened(0.2), P(-0.0068, 0.0235), P(-0.0077, 0.0235), 0.0022, -1.0, 12)
	k.box("serrated", slide, P(0.03, 0.0388), Vector3(0.0075, 0.0008, 0.046))                                     # glare grooves on top
	k.box("serrated", slide, P(0.141, 0.0388), Vector3(0.0075, 0.0008, 0.042))
	k.fine = false
	# barrel at the muzzle, crowned; guide rod under it
	k.lathe("metal", Color(0.36, 0.36, 0.36), P(0.18, by), FWD(), PackedVector2Array([Vector2(0.0068, 0.0), Vector2(0.0068, 0.0078), Vector2(0.0062, 0.0088), Vector2(0.0048, 0.0088), Vector2(0.0045, 0.0076)]), 20, 0.0, false)
	k.cyl("metal_dark", Color(0.004, 0.004, 0.005), P(0.182, by), P(0.186, by), 0.0046, -1.0, 16)
	k.cyl("metal", STEEL, P(0.184, 0.0135), P(0.1868, 0.0135), 0.0036, 0.0031, 14)
	# --- sights: a square notch between two dots, a slim post with one
	k.slab("metal_dark", BLACK, P(0.009, 0), Vector3.RIGHT, Vector3.UP, [Vector3(-0.0105, 0.038, 0.0004), Vector3(0.0105, 0.038, 0.0004), Vector3(0.0098, 0.0474, 0.0004), Vector3(0.0024, 0.0474, 0.0002), Vector3(0.0024, 0.0422, 0.0002),
		Vector3(-0.0024, 0.0422, 0.0002), Vector3(-0.0024, 0.0474, 0.0002), Vector3(-0.0098, 0.0474, 0.0004)], 0.0042)
	k.slab("metal_dark", BLACK, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(0.163, 0.038, 0.0003), Vector3(0.165, 0.0475, 0.0003), Vector3(0.17, 0.0475, 0.0003), Vector3(0.1755, 0.0395, 0.0003), Vector3(0.1755, 0.038, 0.0003)], 0.0017)
	k.fine = true
	for x: float in [-0.006, 0.006]:
		k.cyl("plastic_gloss", Color(0.8, 0.95, 0.75), P(0.0052, 0.0446, x), P(0.0044, 0.0446, x), 0.0011, -1.0, 12)
	k.cyl("plastic_gloss", Color(0.8, 0.95, 0.75), P(0.1648, 0.0456), P(0.1636, 0.0456), 0.0012, -1.0, 12)
	k.fine = false
	# --- frame: dust cover with rail grooves, a beavertail over the hand
	k.slab("polymer", POLY, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.0095, 0.0005, 0.0018), Vector3(-0.0115, 0.0055, 0.0018), Vector3(-0.0085, 0.0082, 0.001), Vector3(0.182, 0.0082, 0.001), Vector3(0.183, -0.0068, 0.0012), Vector3(0.108, -0.0085, 0.0012), Vector3(0.1, -0.0105, 0.0012),
		Vector3(0.036, -0.0115, 0.0015), Vector3(0.004, -0.008, 0.0018)], 0.0122)
	k.fine = true
	for i in 3:
		k.box("polymer", Color(0.012, 0.012, 0.013), P(0.128 + i * 0.0145, -0.0068), Vector3(0.0252, 0.0032, 0.0048))
	for sx: float in [-1.0, 1.0]:
		k.box("polymer", Color(0.014, 0.014, 0.015), P(0.145, -0.0018, sx * 0.0122), Vector3(0.0009, 0.002, 0.066))
		k.slab("metal", STEEL, P(0, 0, sx * 0.0126), FWD(), Vector3.UP, [Vector3(0.117, 0.0015, 0.0003), Vector3(0.117, 0.0055, 0.0003), Vector3(0.1275, 0.0055, 0.0003), Vector3(0.1275, 0.0015, 0.0003)], 0.0011)   # takedown
	k.box("metal", STEEL.lightened(0.05), P(0.152, -0.0084), Vector3(0.0125, 0.0008, 0.018))                      # serial plate
	k.words("polymer", Color(0.02, 0.02, 0.02), "VS 60218", P(0.152, -0.0089), FWD(), Vector3.LEFT, 0.0024)
	k.slab("metal", STEEL, P(0, 0, -0.0131), FWD(), Vector3.UP, [Vector3(0.056, 0.002, 0.0003), Vector3(0.0555, 0.0075, 0.0003), Vector3(0.066, 0.0085, 0.0003), Vector3(0.07, 0.006, 0.0003), Vector3(0.096, 0.006, 0.0003), Vector3(0.096, 0.002, 0.0003)], 0.0013)
	k.cyl("checkered", BLACK.lightened(0.04), P(0.0485, -0.0165, -0.0125), P(0.0485, -0.0165, -0.0155), 0.0046, -1.0, 14)      # magazine release
	k.fine = false
	_grip(k, P(0.034, -0.005), 0.11, 18.0, 0.0145, 0.0245, POLY)   # D-1336: slimmer, closer to the guard
	k.blob("polymer", POLY.lightened(0.04), P(0.005, -0.06) + Vector3(0, 0, 0.0), Vector3(0.012, 0.045, 0.008),
		Basis(Vector3.RIGHT, -deg_to_rad(18.0)), 0.3)
	if _mk:                              # the whole magazine, up inside the grip
		_mag(k, P(0.026, -0.012), P(0.002, -0.106), 0.0, 0.0095, 0.019, POLY)
	(_mk if _mk else k).blob("polymer", POLY.lightened(0.05), P(0.0, -0.112), Vector3(0.015, 0.006, 0.032), Basis(), 0.3)
	_trigger(k, 0.07, -0.0095, 0.03, 0.05)
	k.fine = true
	k.box("polymer", Color(0.1, 0.1, 0.1), P(0.0745, -0.021), Vector3(0.0018, 0.011, 0.002))   # trigger safety blade
	k.fine = false
	_pin(k, 0.1, -0.003, 0.0122, 0.0021)
	_pin(k, 0.06, -0.004, 0.0122, 0.0021)


# ====================================================================================================== Breaker

## D-3005: a walnut-and-steel pump gun. The receiver is one machined block with a round top falling away to the tang,
## an open ejection port with the bolt in it, and a ribbed sighting strip that runs into the vent rib and the bead.
func _breaker(k: PartKit) -> void:
	var by := 0.02
	var ty := by - 0.026                 # the tube magazine
	if _mk:                              # one shell, carried up to the loading port
		_shell(_mk, P(0.056, -0.034), P(0.118, -0.034))
	# --- receiver
	var hw := 0.0185
	var port := PartKit.window(0.032, 0.104, 0.007, 0.026, 0.004)
	k.slab("metal_dark", STEEL, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(0.158, -0.0275, 0.0012), Vector3(0.158, 0.025, 0.0014),
		Vector3(0.158, 0.0365, 0.0105), Vector3(0.1, 0.0365, 0.0105), Vector3(0.03, 0.0365, 0.0105), Vector3(0.008, 0.0345, 0.01), Vector3(-0.014, 0.0265, 0.0085),
		Vector3(-0.034, 0.0135, 0.006), Vector3(-0.038, 0.006, 0.003), Vector3(-0.034, -0.02, 0.0012), Vector3(-0.02, -0.027, 0.0012), Vector3(0.05, -0.0275, 0.0012)],
		hw, [{"pts": port, "side": 1, "depth": 0.017, "floor": Color(0.012, 0.012, 0.013)}], Vector2(0.15, 1.0))
	# in the port: the round bolt with its rail, the extractor's claw, a shell on the lifter
	k.cyl("metal_bright", Color(0.5, 0.5, 0.49), P(0.032, 0.018, 0.0095), P(0.082, 0.018, 0.0095), 0.0078, -1.0, 16)
	k.fine = true
	k.box("metal", Color(0.2, 0.2, 0.2), P(0.056, 0.0205, 0.0168), Vector3(0.0022, 0.0034, 0.046))
	k.box("metal_bright", Color(0.62, 0.6, 0.56), P(0.079, 0.0125, 0.0163), Vector3(0.0016, 0.003, 0.009))
	for i in 3:
		k.box("metal_dark", Color(0.03, 0.03, 0.03), P(0.038 + i * 0.004, 0.0125, 0.0162), Vector3(0.002, 0.004, 0.0014))
	k.fine = false
	_shell(k, P(0.0835, 0.0165, 0.007), P(0.104, 0.0165, 0.007))
	# the sighting strip on top, grooved against glare, stepping down over the hump to the tang
	k.box("serrated", STEEL, P(0.088, 0.0368), Vector3(0.0085, 0.0022, 0.13))
	k.box("serrated", STEEL, P(0.004, 0.0318), Vector3(0.0085, 0.0022, 0.04), Basis(Vector3.RIGHT, 0.25))
	# a proud flat on the left with the maker's mark; the serial number under the port
	k.fine = true
	for sx: float in [-1.0, 1.0]:
		k.slab("metal_dark", STEEL.lightened(0.02), P(0, 0, sx * hw), FWD(), Vector3.UP, [Vector3(-0.018, -0.0245, 0.0003), Vector3(0.146, -0.0245, 0.0003),
			Vector3(0.15, -0.0215, 0.0003), Vector3(0.15, -0.0105, 0.0003), Vector3(0.143, -0.0075, 0.0003), Vector3(-0.012, -0.0075, 0.0003), Vector3(-0.022, -0.013, 0.0003)], 0.0009)
		for q: Array in [[-0.012, -0.0165], [0.128, -0.016]]:
			_screw(k, P(q[0], q[1], sx * (hw + 0.0009)), Vector3(sx, 0, 0), 0.0034, 0.7 * sx)
		k.lathe("metal", STEEL.lightened(0.1), P(0.024, -0.016, sx * (hw + 0.0009)), Vector3(sx, 0, 0), PackedVector2Array([Vector2(0.0024, 0.0),
			Vector2(0.0024, 0.0006), Vector2(0.0, 0.001)]), 12)
	_mark(k, "BREAKER  12 GA", 0.075, -0.0145, hw + 0.001, 1.0, 0.0034)
	_mark(k, "BR 04417", 0.075, -0.0205, hw + 0.001, 1.0, 0.0026)
	k.fine = false
	# loading port underneath: a recess with rounded lips, the lifter and a shell stop
	k.box("metal_dark", Color(0.012, 0.012, 0.013), P(0.092, -0.0272), Vector3(0.021, 0.0016, 0.082))
	k.fine = true
	for sx: float in [-1.0, 1.0]:
		k.cyl("metal", STEEL.lightened(0.08), P(0.052, -0.0276, sx * 0.0112), P(0.132, -0.0276, sx * 0.0112), 0.0011, -1.0, 8)
	k.plate("metal_bright", Color(0.45, 0.45, 0.45), P(0.088, -0.0278), Vector3.RIGHT, FWD(), PackedVector2Array([Vector2(-0.008, -0.034), Vector2(0.008, -0.034),
		Vector2(0.008, 0.03), Vector2(0.004, 0.036), Vector2(0.004, 0.026), Vector2(-0.004, 0.026), Vector2(-0.004, 0.036), Vector2(-0.008, 0.03)]), 0.0012)
	k.fine = false
	# --- barrel: a collar, a gentle taper, a crowned muzzle you can look into
	k.lathe("metal_dark", STEEL, P(0.15, by), FWD(), PackedVector2Array([Vector2(0.0155, 0.0), Vector2(0.0155, 0.02), Vector2(0.0142, 0.026), Vector2(0.0128, 0.05),
		Vector2(0.0116, 0.3), Vector2(0.0114, 0.5), Vector2(0.0121, 0.503), Vector2(0.0121, 0.5085), Vector2(0.0112, 0.51), Vector2(0.0096, 0.51), Vector2(0.0092, 0.507)]), 22, 0.0, false)
	k.lathe("metal", Color(0.05, 0.05, 0.052), P(0.6, by), FWD(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0092, 0.0), Vector2(0.0092, 0.057)]), 18, 0.0, false)
	# vent rib: a thin grooved strip on little posts, daylight between them
	k.box("serrated", STEEL, P(0.408, 0.0363), Vector3(0.0072, 0.0018, 0.504))
	for i in 11:
		k.box("metal_dark", STEEL, P(0.172 + i * 0.0475, 0.0333), Vector3(0.0042, 0.006, 0.0075))
	k.fine = true
	k.cyl("metal_bright", Color(0.7, 0.55, 0.28), P(0.652, 0.0368), P(0.652, 0.0388), 0.0019, 0.0013, 10)
	k.blob("plastic_gloss", Color(0.95, 0.92, 0.82), P(0.652, 0.0407), Vector3(0.0025, 0.0025, 0.0025), Basis(), 1.0, 12, 8)      # bead
	k.fine = false
	# --- tube magazine, its cap with a knurled skirt, the clamp that ties it to the barrel
	k.cyl("metal_dark", STEEL.lightened(0.02), P(0.155, ty), P(0.555, ty), 0.0108, -1.0, 18)
	k.lathe("serrated", STEEL, P(0.555, ty), FWD(), PackedVector2Array([Vector2(0.0108, 0.0), Vector2(0.0128, 0.001), Vector2(0.0128, 0.013), Vector2(0.0118, 0.0145)]), 20, 0.0, false)
	k.lathe("metal_dark", STEEL, P(0.569, ty), FWD(), PackedVector2Array([Vector2(0.0121, 0.0), Vector2(0.0112, 0.004), Vector2(0.007, 0.0065), Vector2(0.0066, 0.0052), Vector2(0.0, 0.0052)]), 20)
	for y: float in [by, ty]:
		k.annulus("metal_dark", STEEL, P(0.54, y), FWD(), 0.0105, 0.0142, 0.014, 22)
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", STEEL, P(0.54, by - 0.013, sx * 0.0085), Vector3(0.006, 0.012, 0.014))
		k.bolt(P(0.54, by - 0.013, sx * 0.0115), Vector3(sx, 0, 0), 0.0026, STEEL.lightened(0.2))
	_sling(k, P(0.556, ty - 0.017), Vector3.RIGHT)
	k.cyl("metal", STEEL, P(0.556, ty - 0.012), P(0.556, ty - 0.0085), 0.0025, -1.0, 8)
	# --- pump: turned walnut with deep grooves on a steel sleeve, twin action bars running back into the receiver
	var pump := PackedVector2Array([Vector2(0.0125, 0.0), Vector2(0.0215, 0.0008), Vector2(0.0232, 0.003), Vector2(0.0236, 0.018)])
	for i in 11:
		var x := 0.022 + i * 0.0105
		for q: Array in [[0.0238, 0.0], [0.0212, 0.0016], [0.0212, 0.0036], [0.0238, 0.0052]]:
			pump.append(Vector2(q[0], x + q[1]))
	pump.append_array(PackedVector2Array([Vector2(0.0236, 0.142), Vector2(0.0226, 0.154), Vector2(0.0195, 0.1595), Vector2(0.0125, 0.16)]))
	k.lathe("walnut", WALNUT, P(0.26, by - 0.021), FWD(), pump, 24)
	k.cyl("metal", STEEL.lightened(0.1), P(0.42, ty), P(0.426, ty), 0.0142, 0.0136, 18)
	k.fine = true
	for sx: float in [-1.0, 1.0]:
		k.box("metal", STEEL.lightened(0.16), P(0.208, ty - 0.003, sx * 0.0126), Vector3(0.0018, 0.0062, 0.108))
		k.box("metal_dark", Color(0.012, 0.012, 0.013), P(0.1582, ty - 0.003, sx * 0.0126), Vector3(0.003, 0.0078, 0.0008))     # where it goes in
	k.fine = false
	# --- stock: walnut, thin at the wrist, checkered where the hand closes; spacer and recoil pad
	var st := PartKit.smooth(PackedVector3Array([P(-0.026, -0.007), P(-0.055, -0.0165), P(-0.11, -0.027), P(-0.19, -0.036), P(-0.27, -0.0445), P(-0.3225, -0.047)]), 4)
	var keys := [Vector4(0.0178, 0.0185, 0.42, 0), Vector4(0.0152, 0.0195, 0.55, 0.002), Vector4(0.0172, 0.027, 0.5, 0.004), Vector4(0.0195, 0.0365, 0.46, 0.007),
		Vector4(0.021, 0.046, 0.42, 0.01), Vector4(0.0216, 0.051, 0.4, 0.011)]
	var secs := _spread(keys, st.size())
	k.loft("walnut", WALNUT, st, secs, Vector3.RIGHT, 26)
	k.fine = true
	for sx: float in [0.0, PI]:
		k.patch("checkered_wood", WALNUT.darkened(0.12), st.slice(2, 8), secs.slice(2, 8), sx - 0.72, sx + 0.72)
	k.words("polymer", Color(0.5, 0.38, 0.17), "SAGARKOT ARMS CO.", P(-0.215, -0.047, 0.0212), FWD(), Vector3.UP, 0.0042)
	k.fine = false
	k.box("polymer", Color(0.62, 0.6, 0.54), P(-0.3235, -0.058), Vector3(0.0432, 0.1015, 0.0016))         # thin white line spacer
	k.box("polymer", BLACK, P(-0.3265, -0.058), Vector3(0.0436, 0.102, 0.0045))
	k.blob("rubber", RUBBER, P(-0.338, -0.058), Vector3(0.0218, 0.0525, 0.0105), Basis(), 0.24, 20, 12)
	k.fine = true
	for i in 6:                                                                                   # the pad's cooling slots
		k.box("rubber", Color(0.008, 0.008, 0.008), P(-0.3365, -0.095 + i * 0.0148), Vector3(0.0442, 0.0032, 0.0095))
	k.fine = false
	k.cyl("metal_dark", STEEL, P(-0.25, -0.094), P(-0.25, -0.104), 0.0042, 0.003, 10)                # sling stud
	_sling(k, P(-0.25, -0.107))
	_grip(k, P(-0.005, -0.026), 0.094, 25.0, 0.014, 0.022, WALNUT, true)
	_trigger(k, 0.03, -0.0265)
	# --- side saddle on the left: a screwed-down plate, four shells in elastic loops
	k.slab("metal_dark", ANOD, P(0, 0, -hw - 0.0035), FWD(), Vector3.UP, [Vector3(0.012, -0.004, 0.0008), Vector3(0.108, -0.004, 0.0008), Vector3(0.112, 0.0, 0.0008),
		Vector3(0.112, 0.017, 0.0008), Vector3(0.108, 0.021, 0.0008), Vector3(0.012, 0.021, 0.0008), Vector3(0.008, 0.017, 0.0008), Vector3(0.008, 0.0, 0.0008)], 0.0018)
	for i in 4:
		var f := 0.0275 + i * 0.0215
		_shell(k, P(f, -0.032, -hw - 0.0155), P(f, 0.027, -hw - 0.0155))
		k.lathe("fabric", Color(0.028, 0.028, 0.03), P(f, -0.0025, -hw - 0.0155), Vector3.UP, PackedVector2Array([Vector2(0.0099, 0.0), Vector2(0.0108, 0.0008), Vector2(0.0108, 0.0142), Vector2(0.0099, 0.015)]), 14, 0.0, false)
	k.fine = true
	for i in 5:
		k.box("fabric", Color(0.028, 0.028, 0.03), P(0.0168 + i * 0.0215, 0.0075, -hw - 0.0064), Vector3(0.0024, 0.015, 0.0045))
	_screw(k, P(0.0125, 0.0165, -hw - 0.0053), Vector3.LEFT, 0.0024, 0.4)
	_screw(k, P(0.1075, 0.0165, -hw - 0.0053), Vector3.LEFT, 0.0024, 1.1)
	k.fine = false
	# --- tang safety with its red dot, the action release behind the guard
	k.slab("serrated", STEEL.lightened(0.06), P(-0.019, 0.0247), Basis(Vector3.RIGHT, 0.6) * FWD(), Vector3.RIGHT, [Vector3(-0.0065, -0.004, 0.0005), Vector3(0.0065, -0.004, 0.0005),
		Vector3(0.0065, 0.004, 0.0005), Vector3(-0.0065, 0.004, 0.0005)], 0.0016)
	k.fine = true
	k.blob("plastic_gloss", Color(0.75, 0.12, 0.08), P(-0.0098, 0.0312), Vector3(0.0013, 0.0008, 0.0013), Basis(Vector3.RIGHT, 0.6), 1.0, 8, 5)
	k.box("metal", STEEL, P(-0.002, -0.0305, -0.0098), Vector3(0.0024, 0.0065, 0.0125))
	k.fine = false


## `n` loft sections spread evenly over a few key ones.
static func _spread(keys: Array, n: int) -> Array:
	var out := []
	for i in n:
		var t := i / float(n - 1) * (keys.size() - 1)
		var j := mini(int(t), keys.size() - 2)
		out.append((keys[j] as Vector4).lerp(keys[j + 1], t - j))
	return out


## A 12-gauge shell from its brass head at `a` to its crimped mouth at `b`: rim, primer, ribbed plastic hull.
func _shell(k: PartKit, a: Vector3, b: Vector3) -> void:
	var len := a.distance_to(b)
	var ax := (b - a) / len
	var brass := Color(0.78, 0.55, 0.22)
	k.lathe("metal_dark", brass, a, ax, PackedVector2Array([Vector2(0.0032, 0.0), Vector2(0.0108, 0.0), Vector2(0.0108, 0.0014), Vector2(0.0098, 0.0019), Vector2(0.0098, minf(0.014, len * 0.4))]), 14, 0.0, false)
	k.lathe("metal", Color(0.45, 0.42, 0.36), a + ax * 0.0003, ax, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0033, 0.0)]), 10, 0.0, false)
	k.lathe("plastic_gloss", Color(0.32, 0.035, 0.03), a + ax * minf(0.014, len * 0.4), ax, PackedVector2Array([Vector2(0.0097, 0.0), Vector2(0.0096, len * 0.6 - 0.0012 if len < 0.035 else len - 0.0155),
		Vector2(0.0082, len - minf(0.014, len * 0.4)), Vector2(0.006, len - minf(0.014, len * 0.4) - 0.001), Vector2(0.0, len - minf(0.014, len * 0.4) - 0.0018)]), 14)


## A slotted screw head let into a face.
func _screw(k: PartKit, p: Vector3, n: Vector3, r: float, turn := 0.0) -> void:
	k.lathe("metal", STEEL.lightened(0.12), p, n, PackedVector2Array([Vector2(r, -0.0004), Vector2(r, 0.0004), Vector2(r * 0.8, 0.0008), Vector2(0.0, 0.0008)]), 14)
	k.box("metal_dark", Color(0.008, 0.008, 0.009), p + n * 0.0007, Vector3(0.0005, r * 1.7, r * 0.3), Basis(n, turn))


## Engraving on a side of the gun, readable from that side (1 = right, -1 = left).
func _mark(k: PartKit, text: String, f: float, y: float, x: float, side: float, height: float, col := Color(0.42, 0.42, 0.4)) -> void:
	k.words("polymer", col, text, P(f, y, side * x), FWD() * side, Vector3.UP, height)


# ===================================================================================================== Longshot

## D-3005: a heavy fluted barrel in a long steel action, a chassis-style stock with a thumbhole and an adjustable cheek
## piece, a full-size scope with grooved turrets and a zoom ring, a folded bipod.
func _longshot(k: PartKit) -> void:
	var by := 0.02
	# --- barrel: plain at the breech, six flutes ground along it, plain again at the muzzle
	var rows := []
	for i in 24:
		var t := i / 23.0
		var f := lerpf(0.165, 0.722, t)
		var deep := smoothstep(0.16, 0.2, t) * (1.0 - smoothstep(0.86, 0.9, t)) * 0.0021
		var r := lerpf(0.0142, 0.0112, t)
		var row := []
		for u in 36:
			var a := TAU * u / 36.0
			row.append(P(f, by) + Vector3(cos(a), sin(a), 0) * (r - deep * pow(0.5 + 0.5 * cos(a * 6.0), 2.0)))
		rows.append(row)
	k.grid("metal_dark", STEEL, rows)
	k.lathe("metal_dark", STEEL, P(0.158, by), FWD(), PackedVector2Array([Vector2(0.0142, 0.0), Vector2(0.0172, 0.0008), Vector2(0.0172, 0.012), Vector2(0.0142, 0.0165)]), 24, 0.0, false)
	_brake(k, 0.72, 0.79, by, 0.0155)
	# --- action: flat-sided, the ejection port open on the right with the bright bolt in it
	k.slab("metal_dark", STEEL, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.058, 0.0, 0.001), Vector3(-0.058, 0.0375, 0.011), Vector3(0.165, 0.0375, 0.011), Vector3(0.165, 0.0, 0.001)], 0.0178,
		[{"pts": PartKit.window(0.03, 0.112, 0.0135, 0.0325, 0.004), "side": 1, "depth": 0.022, "floor": Color(0.01, 0.01, 0.011)}], Vector2(0.15, 1.0))
	k.cyl("metal", Color(0.55, 0.55, 0.56), P(0.03, by + 0.002, 0.004), P(0.1, by + 0.002, 0.004), 0.0092, -1.0, 20)
	k.fine = true
	for i in 4:                                                    # spiral grooves on the bolt
		k.torus("metal_dark", Color(0.12, 0.12, 0.12), P(0.042 + i * 0.013, by + 0.002, 0.004), Basis(Vector3.UP, 0.35) * FWD(), 0.0092, 0.0005, 20, 4)
	_mark(k, "LONGSHOT", 0.139, 0.0205, 0.018, 1.0, 0.0046)
	_mark(k, "CAL 7.62", 0.139, 0.0145, 0.018, 1.0, 0.0028)
	_mark(k, "SAGARKOT ARMS CO.  KALAPUR", 0.075, 0.0225, 0.018, -1.0, 0.0038)
	_mark(k, "LS 00863", 0.075, 0.0165, 0.018, -1.0, 0.0032)
	k.fine = false
	# bolt shroud, its handle swept back and down, a checkered knob; the safety beside it
	k.lathe("metal_dark", STEEL, P(-0.058, by), Vector3.BACK, PackedVector2Array([Vector2(0.0165, 0.0), Vector2(0.0165, 0.012), Vector2(0.0135, 0.022), Vector2(0.0075, 0.0265), Vector2(0.0045, 0.0265), Vector2(0.0042, 0.0245), Vector2(0.0, 0.0245)]), 24)
	k.cyl("metal_bright", BRIGHT, P(-0.0805, by), P(-0.0865, by), 0.003, -1.0, 12)
	var arm := PartKit.smooth(PackedVector3Array([P(-0.012, by, 0.0165), P(-0.0135, by - 0.003, 0.027), P(-0.019, by - 0.014, 0.041), P(-0.026, by - 0.026, 0.0485)]), 4)
	k.tube("metal", STEEL.lightened(0.12), arm, 0.0037, 12)
	k.lathe("checkered", BLACK, arm[arm.size() - 1] - (P(-0.026, by - 0.026, 0.0485) - P(-0.019, by - 0.014, 0.041)).normalized() * 0.002, P(-0.026, by - 0.026, 0.0485) - P(-0.019, by - 0.014, 0.041), PackedVector2Array([Vector2(0.004, 0.0), Vector2(0.0085, 0.004), Vector2(0.0105, 0.012), Vector2(0.0105, 0.018), Vector2(0.008, 0.024), Vector2(0.0, 0.0258)]), 18)
	k.box("metal", STEEL.lightened(0.05), P(-0.062, by + 0.0085, 0.0168), Vector3(0.0035, 0.0045, 0.015), Basis(Vector3.RIGHT, 0.3))
	# --- scope
	_rail(k, -0.03, 0.17, 0.0365, STEEL, 0.019)
	_longshot_scope(k, by + 0.06)
	# --- stock: fore-end, then the butt with a thumbhole behind the grip and a cut-out you can see through
	k.slab("polymer", OLIVE, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.0495, 0.0035, 0.004), Vector3(0.4, 0.0035, 0.0045), Vector3(0.414, -0.004, 0.005), Vector3(0.412, -0.018, 0.005), Vector3(0.38, -0.0262, 0.0055), Vector3(0.17, -0.034, 0.0055), Vector3(0.125, -0.039, 0.0045),
		Vector3(-0.036, -0.041, 0.0045), Vector3(-0.0495, -0.037, 0.004)], 0.0222)
	k.slab("polymer", OLIVE, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.045, 0.0034, 0.004), Vector3(-0.045, -0.038, 0.004), Vector3(-0.092, -0.0405, 0.0055), Vector3(-0.115, -0.047, 0.0065), Vector3(-0.2, -0.0765, 0.0065), Vector3(-0.35, -0.0895, 0.0065), Vector3(-0.421, -0.0905, 0.005),
		Vector3(-0.421, 0.0095, 0.005), Vector3(-0.402, 0.0135, 0.0075), Vector3(-0.21, 0.0085, 0.0085), Vector3(-0.15, 0.001, 0.0085), Vector3(-0.098, -0.004, 0.0065), Vector3(-0.07, 0.0, 0.005)], 0.0192,
		[{"pts": PackedVector2Array([Vector2(-0.205, -0.026), Vector2(-0.21, -0.031), Vector2(-0.21, -0.061), Vector2(-0.216, -0.0655), Vector2(-0.34, -0.0745), Vector2(-0.346, -0.07), Vector2(-0.346, -0.042), Vector2(-0.34, -0.036), Vector2(-0.215, -0.026)])}])
	k.slab("polymer", OLIVE.darkened(0.15), Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.375, 0.0145, 0.004), Vector3(-0.38, 0.021, 0.0075), Vector3(-0.37, 0.0265, 0.0085), Vector3(-0.235, 0.0255, 0.0085), Vector3(-0.222, 0.02, 0.0075), Vector3(-0.226, 0.0125, 0.004)], 0.0168)   # cheek piece
	for f: float in [-0.262, -0.342]:
		k.cyl("metal", STEEL.lightened(0.1), P(f, 0.004), P(f, 0.018), 0.0042, -1.0, 12)
		k.lathe("checkered", BLACK, P(f, -0.004, -0.0188), Vector3.LEFT, PackedVector2Array([Vector2(0.0082, 0.0), Vector2(0.0082, 0.0065), Vector2(0.0066, 0.0085), Vector2(0.0, 0.0085)]), 18)
	k.fine = true
	for sx: float in [-1.0, 1.0]:
		k.slab("checkered", OLIVE.darkened(0.2), P(0, 0, sx * 0.0221), FWD(), Vector3.UP, [Vector3(0.185, -0.0265, 0.0004), Vector3(0.182, -0.008, 0.0004), Vector3(0.19, -0.002, 0.0004), Vector3(0.31, -0.002, 0.0004), Vector3(0.316, -0.008, 0.0004), Vector3(0.31, -0.0225, 0.0004)], 0.0008)
		k.cyl("metal", STEEL, P(-0.388, -0.028, sx * 0.019), P(-0.388, -0.028, sx * 0.0202), 0.0072, -1.0, 18)   # sling cups
		k.cyl("metal_dark", Color(0.008, 0.008, 0.009), P(-0.388, -0.028, sx * 0.0201), P(-0.388, -0.028, sx * 0.0204), 0.0048, -1.0, 16)
		k.cyl("metal", STEEL, P(0.35, -0.012, sx * 0.022), P(0.35, -0.012, sx * 0.0232), 0.0072, -1.0, 18)
		k.cyl("metal_dark", Color(0.008, 0.008, 0.009), P(0.35, -0.012, sx * 0.0231), P(0.35, -0.012, sx * 0.0234), 0.0048, -1.0, 16)
		for f: float in [0.0, 0.14]:
			_screw(k, P(f, -0.02, sx * 0.0222), Vector3(sx, 0, 0), 0.0042, f * 9.0 + 0.4)
		k.box("polymer", Color(0.012, 0.012, 0.012), P(0.055, 0.0036, sx * 0.0195), Vector3(0.004, 0.0009, 0.2))           # bedding line
	k.fine = false
	for i in 3:                                                    # length spacers, then the pad
		k.slab("polymer", BLACK if i % 2 == 0 else OLIVE.darkened(0.25), Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.4215 - i * 0.0042, -0.092, 0.0005), Vector3(-0.4215 - i * 0.0042, 0.0105, 0.0005), Vector3(-0.4253 - i * 0.0042, 0.0105, 0.0005), Vector3(-0.4253 - i * 0.0042, -0.092, 0.0005)], 0.0196)
	k.blob("rubber", RUBBER, P(-0.4415, -0.0408), Vector3(0.0198, 0.053, 0.0095), Basis(), 0.24, 20, 12)
	k.fine = true
	for i in 6:
		k.box("rubber", Color(0.007, 0.007, 0.007), P(-0.4405, -0.078 + i * 0.0148), Vector3(0.0404, 0.0032, 0.0085))
	k.fine = false
	k.cyl("metal_dark", BLACK, P(-0.395, -0.089), P(-0.395, -0.104), 0.0045, -1.0, 12)                # rear monopod
	k.lathe("checkered", BLACK, P(-0.395, -0.095), Vector3.DOWN, PackedVector2Array([Vector2(0.0045, 0.0), Vector2(0.009, 0.0008), Vector2(0.009, 0.006), Vector2(0.0045, 0.0068)]), 18)
	k.cyl("rubber", RUBBER, P(-0.395, -0.104), P(-0.395, -0.11), 0.0072, 0.008, 14)
	_grip(k, P(-0.05, -0.04), 0.09, 22.0, 0.015, 0.022, OLIVE)
	_trigger(k, -0.0, -0.0405)
	_mag(k, P(0.07, -0.04), P(0.075, -0.1), 0.0, 0.016, 0.03, POLY)
	# --- folded bipod: a yoke under the tip, legs with leaf springs and rubber feet, lying forward along the barrel
	k.slab("metal_dark", BLACK, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(0.372, -0.0255, 0.001), Vector3(0.405, -0.0225, 0.001), Vector3(0.408, -0.036, 0.001), Vector3(0.398, -0.0405, 0.001), Vector3(0.378, -0.0405, 0.001)], 0.0145)
	k.cyl("metal", STEEL, P(0.398, -0.034, -0.0225), P(0.398, -0.034, 0.0225), 0.0034, -1.0, 12)
	for sx: float in [-1.0, 1.0]:
		k.cyl("metal_dark", BLACK, P(0.394, -0.034, sx * 0.018), P(0.53, -0.027, sx * 0.018), 0.0058, -1.0, 14)
		k.cyl("metal", STEEL.lightened(0.14), P(0.528, -0.0271, sx * 0.018), P(0.596, -0.0236, sx * 0.018), 0.004, -1.0, 12)
		k.lathe("serrated", BLACK.lightened(0.04), P(0.519, -0.0276, sx * 0.018), FWD(), PackedVector2Array([Vector2(0.0058, 0.0), Vector2(0.0074, 0.001), Vector2(0.0074, 0.011), Vector2(0.0045, 0.0125)]), 16)
		k.blob("rubber", RUBBER, P(0.601, -0.0233, sx * 0.018), Vector3(0.0072, 0.0072, 0.0095), Basis(), 0.6, 12, 8)
		k.fine = true
		k.spring("metal", STEEL.lightened(0.2), P(0.4, -0.043, sx * 0.0175), P(0.44, -0.0405, sx * 0.0175), 0.0024, 0.0005, 14.0, 4)
		k.fine = false
	_sling(k, P(-0.33, -0.095))


## The Longshot's scope along height `sy`: one turned tube with both bells, rings with paired screws, a zoom ring,
## turrets with grooved caps and their scales, coated glass, a sunshade.
func _longshot_scope(k: PartKit, sy: float) -> void:
	k.lathe("metal_dark", ANOD, P(0.08, sy), FWD(), PackedVector2Array([Vector2(0.0182, -0.13), Vector2(0.0212, -0.129), Vector2(0.0214, -0.098), Vector2(0.0205, -0.096), Vector2(0.0205, -0.0935), Vector2(0.0172, -0.07),
		Vector2(0.015, -0.062), Vector2(0.015, 0.105), Vector2(0.0175, 0.125), Vector2(0.024, 0.16), Vector2(0.0248, 0.165), Vector2(0.0248, 0.2), Vector2(0.0242, 0.2015), Vector2(0.0242, 0.2035), Vector2(0.0254, 0.205), Vector2(0.0254, 0.238), Vector2(0.0236, 0.239), Vector2(0.0232, 0.206)]), 32, 0.0, false)
	k.lathe("serrated", ANOD.lightened(0.03), P(0.0135, sy), FWD(), PackedVector2Array([Vector2(0.0172, 0.0), Vector2(0.0196, 0.0008), Vector2(0.0196, 0.0115), Vector2(0.016, 0.0125)]), 28, 0.0, false)       # zoom ring
	k.blob("metal_dark", ANOD, P(0.074, sy), Vector3(0.0188, 0.0188, 0.0175), Basis(), 0.42, 24, 14)                                                                           # turret block
	for t: Array in [[Vector3.UP, 0.0115], [Vector3.RIGHT, 0.0105]]:
		var ax: Vector3 = t[0]
		k.lathe("metal_dark", ANOD, P(0.074, sy) + ax * 0.0165, ax, PackedVector2Array([Vector2(t[1] * 1.05, 0.0), Vector2(t[1] * 1.05, 0.0045), Vector2(t[1] * 0.92, 0.005), Vector2(t[1] * 0.92, 0.0065)]), 26, 0.0, false)
		k.lathe("checkered", BLACK, P(0.074, sy) + ax * 0.0225, ax, PackedVector2Array([Vector2(t[1] * 0.92, 0.0), Vector2(t[1], 0.0006), Vector2(t[1], 0.0095), Vector2(t[1] * 0.85, 0.0112), Vector2(0.0, 0.0112)]), 26)
		k.fine = true
		var fr := PartKit.frame_for(ax)
		for i in 20:
			var a := TAU * i / 20.0
			var out: Vector3 = fr[0] * cos(a) + fr[1] * sin(a)
			k.box("polymer", Color(0.75, 0.75, 0.72), P(0.074, sy) + ax * 0.0192 + out * t[1] * 1.052, Vector3(0.0004, 0.0004, 0.0022 if i % 5 == 0 else 0.0013) if ax.y < 0.5 else Vector3(0.0004, 0.0022 if i % 5 == 0 else 0.0013, 0.0004))
		k.fine = false
	k.lathe("serrated", ANOD.lightened(0.02), P(0.074, sy) + Vector3.LEFT * 0.0165, Vector3.LEFT, PackedVector2Array([Vector2(0.0125, 0.0), Vector2(0.0125, 0.009), Vector2(0.011, 0.0105), Vector2(0.0, 0.0105)]), 26)   # focus drum
	k.fine = true
	k.words("polymer", Color(0.75, 0.75, 0.72), "SK 6-24", P(0.1065, sy, 0.01525), FWD(), Vector3.UP, 0.0042)
	k.fine = false
	k.blob("glass", Color(0.2, 0.32, 0.5, 0.22), P(0.288, sy), Vector3(0.0232, 0.0232, 0.0022), Basis(), 1.0, 24, 8)
	k.blob("glass", Color(0.25, 0.4, 0.45, 0.2), P(-0.046, sy), Vector3(0.0184, 0.0184, 0.0014), Basis(), 1.0, 20, 6)
	for f: float in [0.028, 0.128]:                                # rings: a lower saddle on the rail, a cap over the tube
		k.annulus("metal_dark", BLACK, P(f, sy), FWD(), 0.0149, 0.0192, 0.0135, 28)
		k.slab("metal_dark", BLACK, P(f, 0), Vector3.RIGHT, Vector3.UP, [Vector3(-0.0135, 0.0425, 0.0008), Vector3(0.0135, 0.0425, 0.0008), Vector3(0.0135, 0.0505, 0.0008), Vector3(0.0105, sy - 0.0145, 0.0008), Vector3(-0.0105, sy - 0.0145, 0.0008), Vector3(-0.0135, 0.0505, 0.0008)], 0.0068)
		for sx: float in [-1.0, 1.0]:
			k.box("metal_dark", BLACK, P(f, sy, sx * 0.0202), Vector3(0.006, 0.0085, 0.0135))
			for d: float in [-0.0036, 0.0036]:
				k.bolt(P(f + d, sy + 0.0042, sx * 0.0208), Vector3.UP, 0.0016, STEEL.lightened(0.2))
		k.bolt(P(f, 0.0465, 0.0135), Vector3.RIGHT, 0.0032, STEEL.lightened(0.15))


# ========================================================================================================= Volt

func _volt(k: PartKit) -> void:
	# D-1309: part by part — a yellow upper housing on a black lower frame with the seam between them; a cartridge
	# with gripping ridges, a dark face plate round its two probe doors and a release button each side; an
	# ambidextrous safety at the back, the arc switch on top, low sights; an LED and a laser in the frame's nose;
	# a small display on the back face; and the battery pack forming the grip's base, with its latch.
	# C-04: the housing is one moulded shell with soft edges, vents and a warning label; screws hold its halves together.
	var yel := Color(0.72, 0.52, 0.03)
	k.slab("polymer", yel, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(0.0, 0.0105, 0.002), Vector3(-0.001, 0.039, 0.004), Vector3(0.006, 0.0462, 0.0055), Vector3(0.12, 0.0468, 0.0055), Vector3(0.146, 0.0455, 0.005), Vector3(0.1465, 0.0105, 0.002)], 0.0166,
		[{"pts": PartKit.window(0.112, 0.116, 0.02, 0.038, 0.0018), "side": 0}, {"pts": PartKit.window(0.12, 0.124, 0.02, 0.038, 0.0018), "side": 0}, {"pts": PartKit.window(0.128, 0.132, 0.02, 0.038, 0.0018), "side": 0}], Vector2(0.5, 1.0))
	k.box("polymer", Color(0.01, 0.01, 0.011), P(0.122, 0.029), Vector3(0.026, 0.024, 0.03))                    # what the vents show
	k.slab("polymer", POLY, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.0045, 0.0015, 0.002), Vector3(-0.0045, 0.0112, 0.0014), Vector3(0.156, 0.0112, 0.0012), Vector3(0.157, -0.0095, 0.002), Vector3(0.108, -0.0112, 0.002), Vector3(0.03, -0.0105, 0.002), Vector3(0.004, -0.006, 0.002)], 0.0158)
	k.slab("polymer", BLACK, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(0.147, -0.0085, 0.0015), Vector3(0.147, 0.0455, 0.003), Vector3(0.189, 0.0455, 0.003), Vector3(0.1935, 0.0415, 0.002), Vector3(0.1935, -0.0045, 0.002), Vector3(0.189, -0.0085, 0.0015)], 0.0186)   # cartridge
	k.slab("plastic_gloss", Color(0.02, 0.02, 0.022), P(0.1945, 0), Vector3.RIGHT, Vector3.UP, [Vector3(-0.0148, -0.0045, 0.0003), Vector3(0.0148, -0.0045, 0.0003), Vector3(0.0148, 0.0408, 0.0003), Vector3(-0.0148, 0.0408, 0.0003)], 0.0011)   # face plate
	k.fine = true
	for side: float in [-1.0, 1.0]:
		k.box("polymer", Color(0.008, 0.008, 0.009), P(0.073, 0.0109, side * 0.0162), Vector3(0.0008, 0.0009, 0.146))   # seam
		for i in 5:                                    # cartridge ridges
			k.box("polymer", Color(0.075, 0.075, 0.08), P(0.1545 + i * 0.0075, 0.0185, side * 0.0187), Vector3(0.0018, 0.042, 0.0026))
		k.cyl("checkered", Color(0.09, 0.09, 0.095), P(0.1385, 0.0145, side * 0.0158), P(0.1385, 0.0145, side * 0.0184), 0.0042, -1.0, 14)  # release
		k.box("polymer", BLACK, P(0.0135, 0.034, side * 0.0172), Vector3(0.0024, 0.0052, 0.0165), Basis(Vector3.RIGHT, 0.25))     # safety lever
		k.cyl("polymer", BLACK, P(0.02, 0.0325, side * 0.0166), P(0.02, 0.0325, side * 0.0188), 0.0042, -1.0, 14)
		for q: Array in [[0.006, 0.017], [0.103, 0.041], [0.103, 0.0155]]:
			_screw(k, P(q[0], q[1], side * 0.0165), Vector3(side, 0, 0), 0.0022, q[0] * 30.0)
		# warning label with hazard stripes, raised frame round it
		k.slab("polymer", Color(0.025, 0.025, 0.027), P(0, 0, side * 0.0166), FWD(), Vector3.UP, [Vector3(0.0295, 0.0165, 0.0003), Vector3(0.0295, 0.0375, 0.0003), Vector3(0.0945, 0.0375, 0.0003), Vector3(0.0945, 0.0165, 0.0003)], 0.0005)
		for i in 9:
			k.plate("polymer", yel.lightened(0.1), P(0.0325 + i * 0.0072, 0.0185, side * 0.0172), FWD(), Vector3.UP, PackedVector2Array([Vector2(-0.0012, 0.0), Vector2(0.0016, 0.0), Vector2(0.0036, 0.0032), Vector2(0.0008, 0.0032)]), 0.0003)
		_mark(k, "VOLT T2", 0.062, 0.0312, 0.01735, side, 0.0056, Color(0.85, 0.66, 0.08))
		_mark(k, "50 000 V   VT 0719", 0.062, 0.0245, 0.01735, side, 0.0023, Color(0.75, 0.75, 0.72))
	k.box("polymer", Color(0.45, 0.45, 0.47), P(0.169, 0.0458), Vector3(0.022, 0.0006, 0.03))       # cartridge label
	k.words("polymer", Color(0.02, 0.02, 0.02), "7.6 m", P(0.169, 0.04625), Vector3.RIGHT, FWD(), 0.0052)
	for y: float in [0.03, 0.006]:
		k.box("polymer", Color(0.005, 0.005, 0.006), P(0.1955, y), Vector3(0.016, 0.009, 0.0015))   # probe door
		k.cyl("metal_bright", BRIGHT, P(0.193, y), P(0.1962, y), 0.0035, -1.0, 8)
	# nose of the frame: an LED behind clear glass and the laser's red window
	k.blob("glass", Color(0.92, 0.94, 1.0, 0.8), P(0.1575, 0.001, 0.0065), Vector3(0.004, 0.004, 0.0012), Basis(), 1.0)
	k.blob("glass", Color(0.7, 0.08, 0.08, 0.8), P(0.1575, 0.001, -0.0065), Vector3(0.0028, 0.0028, 0.0012), Basis(), 1.0)
	# the display on the back face: dark glass in a rubber frame, green segments
	k.box("rubber", BLACK, P(-0.001, 0.029), Vector3(0.0235, 0.0165, 0.0016))
	k.box("plastic_gloss", Color(0.01, 0.015, 0.012), P(-0.0018, 0.029), Vector3(0.02, 0.013, 0.0008))
	for i in 4:
		k.box("plastic_gloss", Color(0.2, 0.85, 0.35), P(-0.0024, 0.0265, -0.006 + i * 0.004), Vector3(0.0028, 0.0044, 0.0004))
	k.words("plastic_gloss", Color(0.2, 0.85, 0.35), "T2", P(-0.0025, 0.0325), Vector3.RIGHT, Vector3.UP, 0.0034)
	# sights: a notch at the back, a post at the front
	for x: float in [-0.0052, 0.0052]:
		k.box("polymer", BLACK, P(0.012, 0.048, x), Vector3(0.0058, 0.0056, 0.007))
		k.cyl("plastic_gloss", Color(0.8, 0.95, 0.75), P(0.0084, 0.0488, x), P(0.008, 0.0488, x), 0.0009, -1.0, 10)
	k.box("polymer", BLACK, P(0.14, 0.048), Vector3(0.0028, 0.0058, 0.006))
	k.cyl("plastic_gloss", Color(0.8, 0.95, 0.75), P(0.1368, 0.0492), P(0.1364, 0.0492), 0.0009, -1.0, 10)
	k.fine = false
	_grip(k, P(0.034, -0.004), 0.1, 18.0, 0.015, 0.0245, POLY)   # D-1336
	_trigger(k, 0.07, -0.006, 0.03, 0.05)
	k.blob("polymer", BLACK, P(0.03, 0.048), Vector3(0.008, 0.004, 0.014), Basis(), 0.3)   # arc switch
	# battery pack: the grip's base, a grey block with a latch at its front
	if _mk:                              # the battery's stem, up inside the grip
		_mk.box("polymer", Color(0.1, 0.1, 0.105), P(0.01, -0.06), Vector3(0.02, 0.085, 0.034), Basis(Vector3.RIGHT, -deg_to_rad(18.0)))
	(_mk if _mk else k).blob("polymer", Color(0.16, 0.16, 0.17), P(-0.002, -0.104), Vector3(0.0165, 0.009, 0.033), Basis(), 0.3)
	k.fine = true
	(_mk if _mk else k).box("polymer", Color(0.06, 0.06, 0.065), P(0.03, -0.1), Vector3(0.012, 0.005, 0.003))
	k.fine = false


# ================================================================================================== Attachments
# Each attachment is its own small part-built model, built once and shared, placed at the gun's real mount:
# optics on the top rail (or the pistol's slide), the compensator over the muzzle, the vertical grip under the
# handguard, the extended magazine below the magazine's base. A gun with a built-in sight (Mamba's red dot,
# Longshot's scope) keeps it and takes no other optic; the taser takes none.

## Mount points per gun, in the gun's frame: [f, y] (and for a mag, its half width and half length).
const MOUNTS := {
	"kestrel_ar": {"optic": [0.07, 0.062], "muzzle": [0.63, 0.022, 0.0125], "grip": [0.42, -0.004], "mag": [0.233, -0.229, 0.012, 0.032]},
	"mamba": {"muzzle": [0.37, 0.018, 0.011], "grip": [0.27, 0.001], "mag": [0.135, -0.207, 0.011, 0.023]},
	"vesper9": {"optic": [0.055, 0.038], "muzzle": [0.185, 0.026, 0.0], "mag": [0.0, -0.118, 0.015, 0.032]},
	"breaker": {"optic": [0.2, 0.041], "muzzle": [0.62, 0.02, 0.012], "grip": [0.34, -0.026], "mag": [0.56, 0.02, 0.0, 0.0]},
	"longshot": {"muzzle": [0.72, 0.02, 0.015], "grip": [0.3, -0.029], "mag": [0.075, -0.104, 0.016, 0.03]},
}

var _att := {}          ## slot → attachment id now shown


## Where the eye line passes through an optic, from its rail mount (the window, or a scope's eyepiece).
static func optic_eye(id: String) -> Vector3:
	match id:
		"optic_reddot":
			return P(0.0, 0.031)
		"optic_2x":
			return P(-0.055, 0.032 + 0.019 * 0.4)
		"optic_4x":
			return P(-0.1, 0.032 + 0.024 * 0.4)
	return Vector3.ZERO


## Shows the attachments in `slots` (slot → id, as `WeaponState.attachments`); others are taken off.
func set_attachments(slots: Dictionary) -> void:
	if slots == _att:
		return
	_att = slots.duplicate()
	for c in get_children():
		if str(c.name).begins_with("Att_"):
			remove_child(c)
			c.queue_free()
	var m: Dictionary = MOUNTS.get(weapon_id, {})
	var irons := get_node_or_null("Irons") as Node3D
	if irons:                                         # folded flat under an optic (hidden), up otherwise
		irons.visible = not (m.has("optic") and str(slots.get("optic", "")).begins_with("optic_"))
	for slot: String in slots:
		var id := str(slots[slot])
		if not m.has(slot) or (slot == "optic" and not id.begins_with("optic_")):
			continue
		var at: Array = m[slot]
		var variant := ""
		if slot == "muzzle" and weapon_id == "vesper9":
			variant = "pistol"
		elif slot == "mag":
			variant = "tube" if weapon_id == "breaker" else "%d_%d" % [int(at[2] * 1000), int(at[3] * 1000)]
		elif slot == "optic" and weapon_id == "vesper9":
			if id != "optic_reddot":
				continue
			variant = "slide"
		var node := Node3D.new()
		node.name = "Att_" + slot
		node.position = P(at[0], at[1])
		add_child(node)
		var k := PartKit.new(Greybox.use_realism() or OS.get_name() != "Android")
		k.solid_mat = finish()
		var key := "att:%s:%s" % [id, variant]
		if not PartKit.cached(key):
			_build_attachment(k, id, variant, at)
		for mi in k.commit(node, "Body", 60.0, key):
			if mi:
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## The attachments now shown (slot → id).
func attachments_shown() -> Dictionary:
	var out := {}
	for c in get_children():
		if str(c.name).begins_with("Att_"):
			out[str(c.name).substr(4)] = _att.get(str(c.name).substr(4), "")
	return out


func _build_attachment(k: PartKit, id: String, variant: String, at: Array) -> void:
	match id:
		"optic_reddot":
			if variant == "slide":
				_mini_dot(k)
			else:
				_red_dot(k)
		"optic_2x":
			_scope(k, 0.11, 0.016, 0.019)
		"optic_4x":
			_scope(k, 0.2, 0.015, 0.024)
		"muzzle_comp":
			_comp(k, variant, float(at[2]))
		"grip_vertical":
			_vgrip(k)
		"mag_ext":
			_mag_ext(k, variant, float(at[2]), float(at[3]))


## A rail clamp: a base on the rail with a cross bolt and a throw nut on the left.
func _clamp(k: PartKit, f: float, len: float, w := 0.026) -> void:
	k.blob("metal_dark", ANOD, P(f, 0.006), Vector3(w * 0.5, 0.006, len * 0.5), Basis(), 0.2)
	k.box("metal_dark", ANOD, P(f, 0.001, -w * 0.48), Vector3(0.004, 0.01, len * 0.8))
	k.box("metal_dark", ANOD, P(f, 0.001, w * 0.48), Vector3(0.004, 0.01, len * 0.8))
	k.fine = true
	k.lathe("metal", STEEL, P(f, 0.002, -w * 0.5), Vector3.LEFT, PackedVector2Array([Vector2(0.0045, 0.0),
		Vector2(0.0045, 0.004), Vector2(0.0, 0.005)]), 6)                                       # throw nut (hex)
	k.bolt(P(f, 0.002, w * 0.5), Vector3.RIGHT, 0.0025, STEEL)
	k.fine = false


## An open reflex sight: housing, a hood round the angled window, the emitter, a brightness knob and a battery cap.
func _red_dot(k: PartKit) -> void:
	_clamp(k, 0.0, 0.045)
	k.blob("metal_dark", ANOD, P(-0.004, 0.019), Vector3(0.015, 0.008, 0.026), Basis(), 0.22)        # body
	var hood := PackedVector3Array()
	for i in 13:
		var a := PI * i / 12.0
		hood.append(P(0.012, 0.022 + sin(a) * 0.02, cos(a) * 0.017))
	k.tube("metal_dark", ANOD, hood, 0.0028, 6, true)                                               # hood
	k.box("metal_dark", ANOD, P(0.012, 0.022), Vector3(0.037, 0.004, 0.008))
	k.blob("glass", Color(0.6, 0.78, 0.74, 0.05), P(0.012, 0.031), Vector3(0.015, 0.016, 0.0012),
		Basis(Vector3.RIGHT, -0.12), 0.5)                                                           # window
	k.blob("metal_dark", BLACK, P(-0.02, 0.027), Vector3(0.004, 0.004, 0.003), Basis(), 0.4)          # emitter
	k.cyl("metal_dark", ANOD, P(-0.01, 0.019, 0.016), P(-0.01, 0.019, 0.022), 0.006, -1.0, 12)        # knob
	k.cyl("metal_dark", ANOD, P(0.0, 0.019, -0.016), P(0.0, 0.019, -0.02), 0.007, -1.0, 12)           # battery cap
	k.fine = true
	for i in 12:
		var a := TAU * i / 12.0
		k.box("metal_dark", BLACK, P(-0.01 + cos(a) * 0.006, 0.019 + sin(a) * 0.006, 0.019), Vector3(0.0012, 0.0012, 0.006))
	k.blob("plastic_gloss", Color(1.0, 0.1, 0.08), P(0.012, 0.03), Vector3(0.0009, 0.0009, 0.0005), Basis(), 1.0, 6, 4)
	k.fine = false


## A pistol slide dot: a low body screwed to the slide and a thin upright frame you look through. The window's middle is
## on `optic_eye()`, where the eye goes.
func _mini_dot(k: PartKit) -> void:
	k.slab("metal_dark", ANOD, Vector3.ZERO, FWD(), Vector3.UP, [Vector3(-0.022, -0.001, 0.0008), Vector3(-0.022, 0.0065, 0.0015), Vector3(-0.012, 0.0105, 0.0015), Vector3(0.006, 0.0115, 0.0015), Vector3(0.018, 0.0155, 0.001), Vector3(0.021, 0.0155, 0.001), Vector3(0.022, -0.001, 0.0008)], 0.0128)
	k.slab("metal_dark", ANOD, P(0.0155, 0.0), Vector3.RIGHT, Vector3.UP, [Vector3(-0.0132, 0.01, 0.0004), Vector3(0.0132, 0.01, 0.0004), Vector3(0.0145, 0.04, 0.0004), Vector3(0.0125, 0.045, 0.0004), Vector3(0.0085, 0.0468, 0.0004), Vector3(-0.0085, 0.0468, 0.0004),
		Vector3(-0.0125, 0.045, 0.0004), Vector3(-0.0145, 0.04, 0.0004)], 0.0035, [{"pts": PartKit.window(-0.0118, 0.0118, 0.0172, 0.0445, 0.004, 5)}])
	k.box("glass", Color(0.6, 0.78, 0.74, 0.05), P(0.0155, 0.031), Vector3(0.0234, 0.027, 0.001), Basis(Vector3.RIGHT, -0.06))
	k.fine = true
	k.blob("glass", Color(0.5, 0.08, 0.06, 0.8), P(-0.004, 0.0112), Vector3(0.0022, 0.0011, 0.0022), Basis(), 0.8, 10, 6)       # emitter
	for sx: float in [-1.0, 1.0]:
		k.cyl("checkered", BLACK, P(-0.002, 0.005, sx * 0.0126), P(-0.002, 0.005, sx * 0.0142), 0.0034, -1.0, 14)                # brighter, dimmer
	for x: float in [-0.007, 0.007]:
		k.bolt(P(-0.016, 0.0082, x), Vector3(0, 1, 0.35), 0.0016, STEEL)
	k.fine = false


## A magnified scope: a tube with eye and objective bells, windage and elevation turrets with caps, two rings on
## a cantilever mount, lens glass at both ends.
func _scope(k: PartKit, length: float, tube_r: float, bell_r: float) -> void:
	var y := 0.032 + bell_r * 0.4
	_clamp(k, 0.0, length * 0.55)
	var half := length * 0.5
	var prof := PackedVector2Array([Vector2(bell_r * 0.82, 0.0), Vector2(bell_r * 0.9, 0.0), Vector2(bell_r, 0.006),
		Vector2(bell_r, length * 0.18), Vector2(tube_r, length * 0.3), Vector2(tube_r, length * 0.68),
		Vector2(bell_r * 1.05, length * 0.84), Vector2(bell_r * 1.05, length), Vector2(bell_r * 0.9, length)])
	k.lathe("metal_dark", ANOD, P(-half, y), FWD(), prof, 20, 0.0, false)
	k.blob("glass", Color(0.2, 0.3, 0.5, 0.18), P(-half + 0.003, y), Vector3(bell_r * 0.82, bell_r * 0.82, 0.0015), Basis(), 1.0, 14, 6)
	k.blob("glass", Color(0.2, 0.3, 0.5, 0.18), P(half - 0.003, y), Vector3(bell_r * 0.9, bell_r * 0.9, 0.0015), Basis(), 1.0, 14, 6)
	for f: float in [-length * 0.2, length * 0.2]:                                                    # rings
		k.annulus("metal_dark", ANOD, P(f, y), FWD(), tube_r, tube_r + 0.004, 0.012, 16, 0, 0.0)
		k.box("metal_dark", ANOD, P(f, (y - tube_r + 0.008) * 0.5), Vector3(0.016, y - tube_r - 0.004, 0.012))
		k.fine = true
		for s: float in [-1.0, 1.0]:
			k.bolt(P(f + s * 0.003, y + tube_r + 0.003, 0.0), Vector3.UP, 0.0018, STEEL)
		k.fine = false
	k.cyl("metal_dark", ANOD, P(0.0, y + tube_r), P(0.0, y + tube_r + 0.012), 0.009, -1.0, 16)         # elevation
	k.cyl("metal_dark", ANOD, P(0.0, y, tube_r), P(0.0, y, tube_r + 0.012), 0.009, -1.0, 16)           # windage
	k.cyl("metal_dark", ANOD, P(0.012, y, -tube_r), P(0.012, y, -tube_r - 0.008), 0.007, -1.0, 14)     # parallax
	k.fine = true
	for i in 16:
		var a := TAU * i / 16.0
		k.box("metal_dark", BLACK, P(cos(a) * 0.009, y + tube_r + 0.008, sin(a) * 0.009), Vector3(0.0012, 0.008, 0.0012))
		k.box("metal_dark", BLACK, P(cos(a) * 0.009, y + sin(a) * 0.009, tube_r + 0.008), Vector3(0.0012, 0.0012, 0.008))
	for i in 10:                                                                                      # turret marks
		k.box("plastic_gloss", Color(0.8, 0.8, 0.75), P(0.009, y + tube_r + 0.004 + i * 0.0008, 0.0), Vector3(0.0006, 0.0003, 0.002))
	k.fine = false


## A compensator: a turned body with top ports (pushes the muzzle down) and side cuts; a pistol one is a block.
func _comp(k: PartKit, variant: String, r: float) -> void:
	if variant == "pistol":
		k.blob("metal_dark", STEEL, P(0.022, 0.0), Vector3(0.0135, 0.013, 0.022), Basis(), 0.15)
		k.fine = true
		for i in 2:
			k.box("metal_dark", BLACK, P(0.015 + i * 0.012, 0.013), Vector3(0.008, 0.003, 0.005))
		k.fine = false
		return
	var rr := r * 1.28
	k.lathe("metal_dark", STEEL, P(0.0, 0.0), FWD(), PackedVector2Array([Vector2(rr * 0.9, 0.0), Vector2(rr, 0.004),
		Vector2(rr, 0.07), Vector2(rr * 0.85, 0.076), Vector2(rr * 0.4, 0.076), Vector2(rr * 0.4, 0.07)]), 16)
	k.fine = true
	for i in 4:
		var f := 0.016 + i * 0.013
		k.box("metal_dark", Color(0.01, 0.01, 0.012), P(f, rr * 0.92), Vector3(rr * 0.9, 0.003, 0.006))
		for side: float in [-1.0, 1.0]:
			k.box("metal_dark", Color(0.01, 0.01, 0.012), P(f, -rr * 0.2, side * rr * 0.92), Vector3(0.003, rr * 0.7, 0.005))
	for i in 6:                                                                                       # wrench flats
		var a := TAU * i / 6.0
		k.box("metal_dark", STEEL.lightened(0.05), P(0.003, sin(a) * rr, cos(a) * rr), Vector3(0.0015, 0.004, 0.004))
	k.fine = false


## A vertical foregrip: a clamp under the rail, a lofted grip with finger ribs and an end cap.
func _vgrip(k: PartKit) -> void:
	var clamp := Transform3D(Basis(Vector3.FORWARD, PI), Vector3.ZERO)       # the clamp's top faces down
	k.push(clamp)
	_clamp(k, 0.0, 0.04, 0.024)
	k.pop()
	k.box("metal_dark", ANOD, P(0.0, -0.001), Vector3(0.02, 0.003, 0.056))       # rail section bolted to the slots
	k.fine = true
	for f: float in [-0.02, 0.02]:
		k.bolt(P(f, -0.0026), Vector3.DOWN, 0.002, STEEL)
	k.fine = false
	var path := PackedVector3Array()
	var secs := []
	for i in 7:
		var t := i / 6.0
		path.append(P(-0.004 * t, -0.012 - 0.075 * t))
		secs.append(Vector4(0.0125 * (1.0 + 0.06 * sin(t * PI)), 0.0145, 0.5, 0.0))
	k.loft("polymer", POLY, path, secs, Vector3.RIGHT, 16)
	k.cyl("polymer", POLY.lightened(0.04), P(-0.004, -0.087), P(-0.004, -0.092), 0.014, 0.012, 16)
	k.fine = true
	for i in 4:
		k.torus("polymer", POLY.darkened(0.3), P(-0.001 - 0.0006 * i, -0.03 - i * 0.012), Vector3.UP, 0.0134, 0.0016, 16, 4)
	k.fine = false


## An extended magazine: a longer body below the original's base, a wider base pad; on the shotgun, a tube
## extension clamped to the barrel.
func _mag_ext(k: PartKit, variant: String, hw: float, hl: float) -> void:
	if variant == "tube":
		k.cyl("metal_dark", STEEL, P(0.0, -0.026), P(0.09, -0.026), 0.011, -1.0, 14)
		k.lathe("metal_dark", STEEL, P(0.09, -0.026), FWD(), PackedVector2Array([Vector2(0.012, 0.0),
			Vector2(0.012, 0.012), Vector2(0.006, 0.016), Vector2(0.0, 0.016)]), 14)
		k.blob("metal_dark", STEEL, P(0.07, -0.012), Vector3(0.013, 0.022, 0.006), Basis(), 0.3)       # barrel clamp
		k.fine = true
		k.bolt(P(0.07, -0.012, 0.013), Vector3.RIGHT, 0.0022, STEEL)
		k.fine = false
		return
	k.blob("polymer", POLY, P(0.0, -0.022), Vector3(hw, 0.024, hl), Basis(), 0.22)
	k.blob("polymer", POLY.lightened(0.05), P(0.0, -0.05), Vector3(hw * 1.3, 0.007, hl * 1.2), Basis(), 0.25)
	k.fine = true
	for side: float in [-1.0, 1.0]:
		for j in 2:
			k.box("polymer", POLY.lightened(0.06), P(hl * (0.5 - j), -0.022, side * hw), Vector3(0.002, 0.036, 0.003))
	k.box("plastic_gloss", Color(0.85, 0.8, 0.2), P(0.0, -0.05, hw * 1.3), Vector3(0.0015, 0.006, hl * 0.5))   # hi-cap band
	k.fine = false
