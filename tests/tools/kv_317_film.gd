extends Node3D
## The film of 3:17 (K-22): 15 seconds of rain at the clock stall, the minute in which all stands, and the fall. With sound:
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_317_film.tscn -- [--tier 1] [--only 14,17,40]
## --only draws only from the first to the last of these seconds and leaves out the rest, for a quick look: --out <dir> writes pictures there.

const BEFORE := 15.0
const LONG := 90.0
## [second, x, z, yaw, pitch]: where you are and where you look. Between them you walk.
const WAY := [[0.0, 52.4, 0.9, -0.9, 0.05], [6.0, 55.0, 0.55, -0.35, 0.09], [12.0, 55.6, 0.35, 0.0, 0.10], [21.0, 55.6, 0.35, 0.05, 0.10], [26.0, 55.7, 0.4, -1.3, 0.22], [31.0, 56.0, 0.3, -1.57, 0.55],
	[37.0, 56.4, 0.2, -1.65, 0.12], [50.0, 64.5, -0.2, -1.5, 0.06], [66.0, 70.0, 0.1, -1.6, 0.12]]
const TURNS := 68.0                      ## then you turn round: he stands there

var night: KvNight
var stand: KvStandstill
var _t := 0.0
var _shots: Array = []
var _out := ""


func _ready() -> void:
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	Graphics.force_tier(int(a[a.find("--tier") + 1]) if a.has("--tier") else 1)
	if a.has("--only"):
		_shots = Array(a[a.find("--only") + 1].split(",")).map(func(s: String) -> float: return float(s))
		_out = a[a.find("--out") + 1]
	KvWake.wanted = false
	night = KvNight.new()
	add_child(night)
	Graphics.set_process(false)
	night.minute = KvNight.THREE_17 - BEFORE / 60.0
	night.walker.place(Vector3(WAY[0][1], night.lane.plan.street(WAY[0][1]) + 0.05, WAY[0][2]), WAY[0][3])
	night.walker.eye.first_person = true
	stand = KvStandstill.new()
	stand.setup(night.lane, night.rain, night.wet, night.far, night._air)
	add_child(stand)
	night.moment.began.connect(func() -> void:
		stand.begin()
		night.moment._look_in = 44.0)           # he comes late, so the film can walk through the drops first
	stand.began.connect(func() -> void: print("STANDS at %.2f s" % _t))
	stand.ended.connect(func() -> void: print("FALLS at %.2f s" % _t))
	night.moment.seen.connect(func() -> void: print("SEEN at %.2f s" % _t))
	night.moment.ended.connect(func() -> void: print("MOMENT OVER at %.2f s" % _t))


func _physics_process(dt: float) -> void:
	_t += dt
	var i := 0
	while i < WAY.size() - 2 and WAY[i + 1][0] <= _t:
		i += 1
	var k := smoothstep(0.0, 1.0, clampf((_t - WAY[i][0]) / (WAY[i + 1][0] - WAY[i][0]), 0.0, 1.0))
	var eye := night.walker.eye
	var yaw := lerp_angle(WAY[i][3], WAY[i + 1][3], k)
	var pitch: float = lerpf(WAY[i][4], WAY[i + 1][4], k)
	if _t > TURNS and night.moment.man:
		var to: Vector3 = night.moment._at - night.walker.body.global_position
		yaw = atan2(-to.x, -to.z)
		pitch = 0.0
	eye.yaw = lerp_angle(eye.yaw, yaw, 1.0 - exp(-dt * 2.6))
	eye.pitch = lerpf(eye.pitch, pitch, 1.0 - exp(-dt * 2.6))
	# the thumb: towards where the way is now, seen from where you look
	var gap := Vector3(lerpf(WAY[i][1], WAY[i + 1][1], k), 0, lerpf(WAY[i][2], WAY[i + 1][2], k)) - night.walker.body.global_position * Vector3(1, 0, 1)
	var local := Basis(Vector3.UP, -eye.yaw) * gap
	night.walker.screen.move = Vector2(local.x, -local.z).limit_length(1.0) * clampf(gap.length() * 2.0, 0.0, 0.5) if gap.length() > 0.06 else Vector2.ZERO
	if _shots.is_empty():
		if _t >= LONG:
			get_tree().quit()
		return
	RenderingServer.render_loop_enabled = _t >= _shots[0] - 0.1
	if _t >= _shots[0]:
		_picture(_shots.pop_front())


func _picture(at: float) -> void:
	get_viewport().get_texture().get_image().save_png(_out.path_join("%05.1f.png" % at))
	print("at %.1f s: %s, draws %d" % [at, night.walker.body.global_position, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	if _shots.is_empty():
		RenderingServer.render_loop_enabled = true
		for i in 60:
			await RenderingServer.frame_post_draw
		get_tree().quit()
