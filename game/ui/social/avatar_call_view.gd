class_name AvatarCallView
extends AvatarPreview
## The picture in an avatar video call (PHN-005, D-1202): a person's avatar from the shoulders up, lit like a
## phone held at night, whose face follows the FaceFrames that arrive (mouth, smile, eyes, head turn).
## No frames for a second (bad network, or they switched it off) → the face eases back to neutral.

const HOLD_S := 1.0
const TURN_YAW := 0.45                ## radians at full head turn (whole-person turn; the camera is close)
const TURN_PITCH := 0.05            ## the whole person tips around the feet, so keep the nod small

var frames_seen := 0
var _since := 99.0
var _turn := Vector3.ZERO


func _init(size_px := Vector2i(560, 640)) -> void:
	super(size_px)
	turn_speed = 0.0


## Shows this person framed for a call. masked: below Reveal Level 1 (never the case at Level 4, kept for safety).
func show_person(code: String, masked := false) -> void:
	show_code(code, masked)
	_pivot.rotation.y = PI
	frame_face()


## Head-and-shoulders, slightly from below like a held phone, a warm key light and the city's pink rim behind.
func frame_face() -> void:
	var head := Vector3(0, 1.62, 0)
	if person and person._skel and person._bone.has("head"):
		head = person._skel.get_bone_global_rest(person._bone["head"]).origin
		head = Vector3(0, head.y + 0.07, 0)
	var eye := head + Vector3(0.0, -0.08, 1.15)
	_cam.fov = 30.0
	_cam.transform = Transform3D(Basis.looking_at(head + Vector3(0, -0.07, 0) - eye), eye)
	_add_city_bokeh(head)
	if not _viewport.has_node("CallKey"):
		var key := OmniLight3D.new()
		key.name = "CallKey"
		key.position = head + Vector3(0.35, 0.15, 0.7)
		key.light_color = Color("ffe3cc")
		key.light_energy = 0.55
		key.omni_range = 3.0
		_viewport.add_child(key)


## One face moment from the other phone.
func apply(frame: Dictionary) -> void:
	if not person or not is_instance_valid(person):
		return
	var f := {}
	for k in FaceFrame.SHAPES:
		f[k] = float(frame.get(k, 0.0))
	person.live_face = f
	_turn = Vector3(float(frame.get("pitch", 0.0)), float(frame.get("yaw", 0.0)), float(frame.get("roll", 0.0)))
	frames_seen += 1
	_since = 0.0


func _process(delta: float) -> void:
	_since += delta
	if _since > HOLD_S and person and is_instance_valid(person) and not person.live_face.is_empty():
		person.live_face = {"talk": 0.0}   # neutral, still "live" so emotes don't take over the call
		_turn = Vector3.ZERO
	var k := 1.0 - exp(-8.0 * delta)
	_pivot.rotation.y = lerpf(_pivot.rotation.y, PI + _turn.y * TURN_YAW, k)
	_pivot.rotation.x = lerpf(_pivot.rotation.x, -_turn.x * TURN_PITCH, k)


## Out-of-focus city lights behind them (a night street through a phone camera), and a soft far blur.
func _add_city_bokeh(head: Vector3) -> void:
	if _viewport.has_node("Bokeh"):
		return
	var root := Node3D.new()
	root.name = "Bokeh"
	_viewport.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var colors := [Color("ffb45c"), Color("ff3d7f"), Color("3dd6ff"), Color("ffe1a8"), Color("ff8a3d")]
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	mesh.radial_segments = 8
	mesh.rings = 4
	for i in 26:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var c: Color = colors[rng.randi() % colors.size()]
		m.albedo_color = Color(c, rng.randf_range(0.25, 0.6))
		var b := MeshInstance3D.new()
		b.mesh = mesh
		b.material_override = m
		b.position = Vector3(rng.randf_range(-3.2, 3.2), head.y + rng.randf_range(-1.4, 1.0), -rng.randf_range(3.5, 7.0))
		b.scale = Vector3.ONE * rng.randf_range(0.6, 1.8)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(b)
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 2.2
	attrs.dof_blur_far_transition = 2.0
	attrs.dof_blur_amount = 0.12
	_cam.attributes = attrs
