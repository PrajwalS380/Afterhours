class_name KvStoppedFigures
extends KvPasserFigures
## The Stopped from 8 m on, all with one call (K-34): KvPasserFigures with pictures of its own (tests/tools/kv_stopped_make).
## No dark below their feet and no walk to blend from another table: line 0 is the pose, 1 to 17 the walk.

const PICTURES := "res://game/kv/world/stopped/pictures/"
static var _facts := {}


static func facts() -> Dictionary:
	if _facts.is_empty():
		_facts = JSON.parse_string(FileAccess.get_file_as_string(PICTURES + "stopped.json"))
	return _facts


func _ready() -> void:
	var t := facts()
	var kinds := []
	var most := 0
	for k: Array in t.table:
		kinds.append(Vector3i(int(k[0]), int(k[1]), int(k[2])))
		most = maxi(most, int(k[1]))
	var many := kinds.size()
	kinds.resize(40)
	for i in range(many, 40):
		kinds[i] = Vector3i.ZERO
	skin.shader = FigureShader
	for q in ["poses", "corners", "looks", "order"]:
		skin.set_shader_parameter(q, load(PICTURES + q + ".res"))
	skin.set_shader_parameter("kinds", kinds)
	skin.set_shader_parameter("people", many)
	skin.set_shader_parameter("rows", int(t.rows))
	skin.set_shader_parameter("wet", 0.0)                    # rain doesn't reach them: the time around them stands
	KvFog.join(skin)
	var none := PackedVector3Array()
	none.resize(most)
	_draw_as(people, none, null, skin)
	var under := ShaderMaterial.new()
	under.shader = DarkShader
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	_draw_as(dark, none, flat, under)


## `phase` 0…1 of two steps, `walks` 0 the pose … 1 walking.
func one(i: int, at: Transform3D, phase: float, walks: float, shown := 1.0) -> void:
	if _n >= MOST or shown <= 0.0:
		return
	var line_ := 1.0 + fposmod(phase, 1.0) * int(facts().steps)
	_put(people.multimesh, _n, at, Color(i, line_, 0, 1.0 - walks), shown)
	_n += 1
	_put(dark.multimesh, count, at * Transform3D(Basis.from_scale(Vector3(0.62, 1.0, 0.87)), Vector3(0, 0.02, 0)), Color.WHITE, shown)
	count += 1


static func stride(i: int) -> float:
	return float(facts().strides[i])
