class_name PhotoFilter
extends RefCounted
## Photo mode filters (DATE-008, D-1062). A filter is a colour grade on the scene's Environment plus a soft tint
## over the picture, so the same photo looks the same when it's redrawn later from its recipe.

const ORDER := ["none", "warm", "noir", "neon", "film"]
const LABELS := {"none": "Natural", "warm": "Warm", "noir": "Noir", "neon": "Neon", "film": "Film"}
## brightness, contrast, saturation
const GRADE := {
	"none": Vector3(1.0, 1.0, 1.0),
	"warm": Vector3(1.06, 1.02, 1.08),
	"noir": Vector3(1.04, 1.25, 0.0),
	"neon": Vector3(1.0, 1.12, 1.45),
	"film": Vector3(1.03, 0.9, 0.78),
}
const TINT := {
	"none": Color(0, 0, 0, 0),
	"warm": Color(1.0, 0.62, 0.3, 0.1),
	"noir": Color(0, 0, 0, 0),
	"neon": Color(0.85, 0.2, 1.0, 0.08),
	"film": Color(0.95, 0.85, 0.6, 0.1),
}


static func valid(id: String) -> String:
	return id if ORDER.has(id) else "none"


static func apply(env: Environment, id: String) -> void:
	if env == null:
		return
	var g: Vector3 = GRADE[valid(id)]
	env.adjustment_enabled = valid(id) != "none"
	env.adjustment_brightness = g.x
	env.adjustment_contrast = g.y
	env.adjustment_saturation = g.z


static func tint(id: String) -> Color:
	return TINT[valid(id)]


## A full-screen tint plus a dark edge (vignette), drawn over the picture. Ignores touches.
static func overlay(id: String) -> Control:
	var root := Control.new()
	root.name = "PhotoOverlay"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wash := ColorRect.new()
	wash.name = "Tint"
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.color = tint(id)
	root.add_child(wash)
	var edge := ColorRect.new()
	edge.name = "Vignette"
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform float strength = 0.55;\nvoid fragment() {\n\tvec2 d = UV - vec2(0.5);\n\tCOLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.32, 0.75, length(d * vec2(1.1, 1.0))) * strength);\n}\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("strength", 0.7 if valid(id) == "noir" or valid(id) == "film" else 0.45)
	edge.material = mat
	root.add_child(edge)
	return root


static func set_overlay(overlay_root: Control, id: String) -> void:
	var wash := overlay_root.get_node_or_null("Tint") as ColorRect
	if wash:
		wash.color = tint(id)
	var edge := overlay_root.get_node_or_null("Vignette") as ColorRect
	if edge and edge.material:
		(edge.material as ShaderMaterial).set_shader_parameter("strength", 0.7 if valid(id) == "noir" or valid(id) == "film" else 0.45)
