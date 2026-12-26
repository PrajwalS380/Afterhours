class_name KvLivingTouch
extends MeshInstance3D
## Where a round of a Living gun lands (K-51, the power Touch). Whoever calls adds it to the world; it goes by itself.
##   add_child(KvGunLook.touch("cloudburst", hit.at, hit.normal))

const LASTS := 0.55                                      ## s
const WIDE := 0.62                                       ## m

static var _quad: QuadMesh
static var _made := {}

var _age := 0.0
var _own := 0.0


static func make(kind: String, at: Vector3, normal: Vector3, design := 0) -> KvLivingTouch:
	var n := KvLivingTouch.new()
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(WIDE, WIDE)
	n.mesh = _quad
	n.material_override = material(kind, design)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 60.0
	var up := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	n.transform = Transform3D(Basis.looking_at(-up, Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT), at + up * 0.012)
	n._own = fposmod(at.x * 7.13 + at.y * 3.71 + at.z * 5.37, 1.0)
	n.set_instance_shader_parameter("told", Vector2(0.0, n._own))
	return n


static func material(kind: String, design: int) -> ShaderMaterial:
	var key := "%s %d" % [kind, design]
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(KvLiving.DIR + "kv_living_touch.gdshader")
		m.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
		var d: Dictionary = KvLiving.KINDS[kind].designs[design]
		m.set_shader_parameter("light_c", Color(str(d.light_c)))
		m.set_shader_parameter("who", int(KvLiving.KINDS[kind].get("who", 0)))
		if d.has("paint_c"):
			m.set_shader_parameter("one_c", Color(str(d.enamel_c)))
			m.set_shader_parameter("paint_c", Color(str(d.paint_c)))
			m.set_shader_parameter("drum_c", Color(str(d.storm_c)))
		KvFog.join(m)
		_made[key] = m
	return _made[key]


func _process(dt: float) -> void:
	_age += dt / LASTS
	if _age >= 1.0:
		queue_free()
	set_instance_shader_parameter("told", Vector2(minf(_age, 1.0), _own))
