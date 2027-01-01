class_name KvPack
extends Node3D
## The pack on somebody's back (chapter 74). It rocks on its straps, the tin mug knocks about on its cord and the end of the
## strap flaps: all three are only ever moved by how the back moves (KvBounce). Made by tools/kv/pack/pack.py in Blender.
## Guns stand at its two corners, beside the blanket.

const DIR := "res://game/kv/things/pack/"
const OFF := 0.012                       ## m it stands off what is worn
const LOW := 0.045                       ## m below the place the straps come from
const MUG := Vector3(0.075, -0.172, -0.180)      ## where the cord is tied, on the left buckle
const END := Vector3(-0.075, -0.180, -0.174)
const POCKET := Vector3(0.186, -0.330, -0.150)   ## the foot of a gun at the left corner

static var _look: ShaderMaterial
static var _meshes := {}

var body: KvBody
var home := Vector3.ZERO                 ## where its straps come from on the resting body
var sack := MeshInstance3D.new()
var mug := MeshInstance3D.new()
var end := MeshInstance3D.new()
var guns := Node3D.new()                 ## goes with the sack
var _rides := KvBounce.new(2.7, 0.17, 0.034)
var _swings := KvBounce.new(1.9, 0.05, 0.085)
var _flaps := KvBounce.new(2.9, 0.07, 0.070)


static func part(what: String) -> Mesh:
	if not _meshes.has(what):
		_meshes[what] = load(DIR + what + ".res")
	return _meshes[what]


static func material() -> ShaderMaterial:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = load(DIR + "kv_pack.gdshader")
		_look.set_shader_parameter("colour_tex", load(DIR + "pack_colour.webp"))
		_look.set_shader_parameter("form_tex", load(DIR + "pack_form.webp"))
	return _look


func setup(of: KvBody) -> void:
	body = of
	name = "pack"
	for p: Array in [[sack, "pack"], [mug, "mug"], [end, "end"]]:
		var n: MeshInstance3D = p[0]
		n.mesh = part(p[1])
		n.material_override = material()
		n.lod_bias = 2.0
	add_child(sack)
	sack.add_child(mug)
	sack.add_child(end)
	sack.add_child(guns)
	mug.position = MUG
	mug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	end.position = END
	end.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## It lies along the whole back, not along the shoulder blades: whoever leans far ahead bends in the middle.
func ride() -> void:
	var top := body.carried_by("spine02", home)
	var y := (top - body.carried_by("spine04", home + Vector3.DOWN * 0.42)).normalized()
	var x := y.cross(body.turn_of("spine02") * Vector3.BACK).normalized()
	transform = Transform3D(Basis(x, y, x.cross(y)), top)


func _process(dt: float) -> void:
	var k := body.loose_k
	mug.visible = k > 0.0
	end.visible = k > 0.0
	if k <= 0.0:
		sack.transform = Transform3D.IDENTITY
		return
	var mine := global_basis.orthonormalized()
	var o := mine.inverse() * _rides.step(dt, global_position) * k
	o.z = minf(o.z, 0.004)                   # never into the back: it knocks there and comes off again
	# it hangs from its straps: what swings is its foot
	sack.transform = Transform3D(Basis(Vector3.BACK, o.x * 3.4) * Basis(Vector3.RIGHT, clampf(-o.z * 3.6 - o.y * 1.1, -0.20, 0.03)), Vector3(o.x * 0.5, o.y, o.z * 0.4))
	_hang(mug, _swings, dt, 0.10, mine, k)
	_hang(end, _flaps, dt, 0.06, mine, k)


## Something on a cord: it hangs straight down, whatever the back does, and swings about that.
func _hang(n: Node3D, b: KvBounce, dt: float, long: float, mine: Basis, k: float) -> void:
	var o := b.step(dt, n.global_position)
	var down := (sack.global_basis.orthonormalized().inverse() * (Vector3.DOWN * long + o * k)).normalized()
	down.z = minf(down.z, 0.10)              # the sack is in the way
	n.basis = Basis(Quaternion(Vector3.DOWN, down.normalized()))
