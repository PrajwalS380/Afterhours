extends Node
## How smooth is it to aim and fire (D-1865)? Behind you → over the sights → two shots → back, picture by picture.
##   … --fixed-fps 60 res://tests/tools/kv_aim_render.tscn -- --kind revolver --out DIR [--every 2] [--quiet]
## Prints the largest jump between two pictures, in steps: a jump that is not part of a movement is what the eye calls rough.

var _n := KvSurviveNight.new()
var _was := {}
var _v := {}
var _worst := {}


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(a.get("level", 4))
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n._wear("oilskin")
	_n._others_go(false)
	_n.stopped.new_night(0, 0)
	_n.walker.screen.enabled = true
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	_n.walker.eye.calm = true                # the breath isn't measured here
	var kind := str(a.get("kind", "revolver"))
	if a.has("look"):                        # --look tin_tiger: with all its powers
		_n.walker.look.looks[kind] = "%s|%s|0" % [a.look, ",".join(KvLiving.POWERS)]
	_n._take_in_hand("me", kind, 5, 5)
	var x := float(a.get("x", 20))
	_n.walker.place(Vector3(x, _n.lane.plan.level(x, 0.0) + 0.05, 0.0), -PI / 2.0)
	_n.walker.eye.yaw = -PI / 2.0
	_n.walker.eye.pitch = -0.03
	if a.has("far"):                         # stand somebody there
		var o: KvSurvivor = _n.others.p0
		o.place(Vector3(x + float(a.far), _n.lane.plan.level(x + float(a.far), 0.0) + 0.05, 0.0), 0.0)
		o.process_mode = Node.PROCESS_MODE_INHERIT
		o.visible = true
		o._hold = 99.0
		o._think_in = 99.0
	for i in 60:
		await get_tree().process_frame
	var out := str(a.get("out", ""))
	if out:
		DirAccess.make_dir_recursive_absolute(out)
	var every := int(a.get("every", 3))
	var g := _n.fists.gun
	var hz := float(a.get("hz", 60))
	for i in int(2.6 * hz):
		var s := i / hz
		_n.rules.people.me.life = 100.0
		if i == int(0.2 * hz) or i == int(1.9 * hz):
			g.aiming = not g.aiming
		if i in [int(0.8 * hz), int(1.3 * hz)]:
			_n._pull()
		await get_tree().process_frame
		_measure(s, 1.0 / hz)
		if out and i % every == 0 and (s > 0.15 and s < 0.62 or s > 0.76 and s < 1.1 or s > 1.86 and s < 2.3):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%04d.png" % int(s * 1000)))
	print("AIM %s at %d a second: %s" % [kind, int(hz), ", ".join(_worst.keys().map(func(k: String) -> String: return "%s %.2f at %.2f s" % [k, _worst[k][0], _worst[k][1]]))])
	get_tree().quit()


## The change of the speed between two pictures: a soft movement has little of it at any place.
func _measure(s: float, dt: float) -> void:
	var e := _n.walker.eye
	var inv := e.global_transform.affine_inverse()
	var palm: Vector3 = inv * _n.walker.look.held_at
	var now := {"camera cm": e.global_position * 100.0, "tilt deg": Vector3(rad_to_deg(e.global_rotation.x), rad_to_deg(e.global_rotation.y), 0), "zoom deg": Vector3(e.fov, 0, 0), "gun cm": palm * 100.0}
	for k: String in now:
		if _was.has(k):
			var v: Vector3 = now[k] - _was[k]
			if _v.has(k):
				var j: float = (v - _v[k]).length()
				if j > _worst.get(k, [0.0, 0.0])[0]:
					_worst[k] = [j, s]
			_v[k] = v
		_was[k] = now[k]
