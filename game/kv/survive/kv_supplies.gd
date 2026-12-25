class_name KvSupplies
extends RefCounted
## What lies in the pockets of the roll (chapter 68): found in crates and in the trunks of the fallen, never handed out.
## Every number is here.

const KINDS := {
	"wrap": {"name": "Bandage", "most": 5, "takes": 2.0, "heals": 45.0},
	"kit": {"name": "Medkit", "most": 2, "takes": 5.0, "heals": 100.0},
	"tea": {"name": "Hot tea", "most": 2, "takes": 3.0, "warms": 55.0},
	"boom": {"name": "Tin Thunder", "most": 3, "throws": true, "fuse": 3.2, "far": 6.5, "hurt": 130.0, "from": 4},
	"fog": {"name": "Fog jar", "most": 2, "throws": true, "fuse": 1.4, "far": 4.2, "lasts": 15.0, "from": 3}}
const OFTEN := {"kit": 0.26, "tea": 0.40, "boom": 0.38, "fog": 0.26}      ## in a crate
const SPEED := 13.5                      ## m/s out of the hand
const DOWN := 9.8

static var _made := {}


static func throws(kind: String) -> bool:
	return KINDS.has(kind) and KINDS[kind].has("throws")


static func in_crate(level: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	for k: String in OFTEN:
		if rng.randf() < OFTEN[k] and level >= int(KINDS[k].get("from", 1)) and out.size() < 2:
			out.append(k)
	return out


static func make(kind: String) -> MeshInstance3D:
	if kind == "wrap":
		return KvThings.make("bandage")
	if not _made.has(kind):
		_made[kind] = _shape(kind)
	var n := MeshInstance3D.new()
	n.mesh = _made[kind]
	n.lod_bias = 4.0
	for i in n.mesh.get_surface_count():
		n.set_surface_override_material(i, KvThings.material())
	return n


static func _down(line: Array) -> Array:
	line.reverse()
	return line


## About as big as a hand, standing on its foot.
static func _shape(kind: String) -> ArrayMesh:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 0)
	var o := Transform3D.IDENTITY
	match kind:
		"kit":                               # a green enamel tin with a leather strap and a rolled bandage under it
			b.box(KvBuild.at(Vector3(0, 0.040, 0)), Vector3(0.170, 0.080, 0.110), Color(0.10, 0.27, 0.21, 0.35))
			b.box(KvBuild.at(Vector3(0, 0.086, 0)), Vector3(0.176, 0.018, 0.116), Color(0.13, 0.34, 0.26, 0.35))
			b.uv2 = Vector2.ZERO
			for x: float in [-0.045, 0.045]:
				b.box(KvBuild.at(Vector3(x, 0.049, 0)), Vector3(0.014, 0.100, 0.122), Color(0.26, 0.13, 0.06, 0.6))
			b.turned(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.040, 0.112, 0)), _down([[0.0, 0.0], [0.020, 0.0], [0.020, 0.080], [0.0, 0.080]]), Color(0.80, 0.77, 0.68, 0.9), 14)
			b.box(KvBuild.at(Vector3(0, 0.045, 0.056)), Vector3(0.030, 0.026, 0.008), Color(0.72, 0.52, 0.22, 0.3))
		"tea":                               # a steel flask, its cup on top
			b.turned(o, _down([[0.0, 0.0], [0.036, 0.0], [0.038, 0.006], [0.038, 0.150], [0.034, 0.166], [0.024, 0.176]]), Color(0.60, 0.16, 0.10, 0.35), 20)
			b.turned(o, _down([[0.039, 0.030], [0.040, 0.034], [0.040, 0.046], [0.039, 0.050]]), Color(0.80, 0.66, 0.38, 0.3), 20)
			b.turned(o, _down([[0.028, 0.170], [0.031, 0.176], [0.029, 0.226], [0.024, 0.232], [0.0, 0.233]]), Color(0.66, 0.67, 0.68, 0.25), 20)
		"boom":                              # what fireworks makers fill: a tin, twine round it, a short fuse
			b.turned(o, _down([[0.0, 0.0], [0.034, 0.0], [0.036, 0.004], [0.034, 0.008], [0.034, 0.094], [0.036, 0.098], [0.034, 0.102], [0.012, 0.106], [0.0, 0.106]]), Color(0.46, 0.45, 0.43, 0.35), 18)
			b.uv2 = Vector2.ZERO
			b.turned(o, _down([[0.0345, 0.018], [0.0355, 0.020], [0.0355, 0.082], [0.0345, 0.084]]), Color(0.62, 0.13, 0.07, 0.7), 18)
			for y: float in [0.034, 0.041, 0.060, 0.067]:
				b.turned(o, _down([[0.034, y - 0.003], [0.0385, y], [0.034, y + 0.003]]), Color(0.62, 0.48, 0.27, 0.9), 16)
			b.rod([Vector3(0, 0.104, 0), Vector3(0.004, 0.120, 0), Vector3(0.014, 0.134, 0.004), Vector3(0.022, 0.140, 0.010)], 0.0032, Color(0.72, 0.66, 0.50, 0.9), 6)
		"fog":                               # a jar with something white in it, a cork and wax
			b.turned(o, _down([[0.0, 0.0], [0.038, 0.0], [0.042, 0.010], [0.042, 0.080], [0.030, 0.100], [0.026, 0.106], [0.026, 0.118]]), Color(0.52, 0.62, 0.66, 0.18), 20)
			b.uv2 = Vector2.ZERO
			b.turned(o, _down([[0.028, 0.112], [0.030, 0.118], [0.026, 0.136], [0.0, 0.138]]), Color(0.44, 0.09, 0.07, 0.4), 16)
			b.turned(o, _down([[0.030, 0.098], [0.033, 0.102], [0.030, 0.106]]), Color(0.66, 0.53, 0.32, 0.9), 16)
	return b.mesh()


# ---------------------------------------------------------------- in a crate or a trunk: `d.more` = [{kind, node}]

static func lay(d: Dictionary, kinds: Array, at: Callable) -> void:
	d.more = []
	for i in kinds.size():
		var n: MeshInstance3D = make(kinds[i])
		n.position = at.call(i)
		n.rotation.y = 0.5 + i
		if d.node:
			d.node.add_child(n)
		else:
			n.free()
			n = null
		d.more.append({"kind": kinds[i], "node": n})


static func take(d: Dictionary, kind: String) -> bool:
	for m: Dictionary in d.get("more", []):
		if m.kind == kind:
			if m.node:
				m.node.queue_free()
			d.more.erase(m)
			return true
	return false


static func options(d: Dictionary, room: Callable) -> Array:
	var out := []
	for m: Dictionary in d.get("more", []):
		if m.node and room.call(m.kind):
			out.append({"id": "pick/%s/%s" % [d.id, m.kind], "at": m.node.global_position, "verb": m.kind + "_" if m.kind != "wrap" else "bandage", "reach": 1.9, "hold": 0.22, "first": 1, "piece": d, "kind": m.kind})
	return out
