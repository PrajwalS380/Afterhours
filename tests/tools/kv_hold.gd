extends Node
## How a gun is held while one goes about, seen from the game's own camera (owner, 1 January: "holding gun wrongly towards right").
##   xvfb-run -a godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tools/kv_hold.tscn -- [--kind khatmal] [--out a.png] [--only "stand,sprint"]
## Each move: where the barrel points against where the picture looks (+ left, + up), how much it swings, and how far the left hand is from
## the wood it should hold. --out: each move from behind and from the front, in the middle of it.

const MOVES := [["stand", Vector2.ZERO, false, 0.0], ["walk", Vector2(0, 0.45), false, 0.0], ["run", Vector2(0, 1), false, 0.0], ["sprint", Vector2(0, 1), true, 0.0],
	["sprint, turn left", Vector2(0, 1), true, 0.6], ["sprint, turn right", Vector2(0, 1), true, -0.6], ["ahead left", Vector2(-0.7, 0.7), false, 0.0], ["ahead right", Vector2(0.7, 0.7), false, 0.0],
	["fires standing", Vector2.ZERO, false, 0.0, "fire"], ["fires walking", Vector2(0, 0.45), false, 0.0, "fire"], ["fires running", Vector2(0, 1), false, 0.0, "fire"], ["fires going left", Vector2(-1, 0), false, 0.0, "fire"],
	["fires going right", Vector2(1, 0), false, 0.0, "fire"], ["fires going back", Vector2(0, -1), false, 0.0, "fire"], ["aims walking", Vector2(0, 0.45), false, 0.0, "aim"],
	["stairs up", Vector2(0, 1), false, 0.0], ["stairs down", Vector2(0, 1), false, 0.0], ["stairs up slowly", Vector2(0, 0.45), false, 0.0], ["stairs up, fires", Vector2(0, 1), false, 0.0, "fire"],
	["left", Vector2(-1, 0), false, 0.0], ["right", Vector2(1, 0), false, 0.0], ["back", Vector2(0, -1), false, 0.0]]
var _n := KvSurviveNight.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.level = 6
	KvGroundPlan.wanted = true
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	seed(7)
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n._others_go(false)
	_n.stopped.new_night(0, 0)
	var w := _n.walker
	w.screen.enabled = true
	w.hold_eye = false
	w.unseen = false
	w.rest = false
	_n._take_in_hand("me", str(a.get("kind", "khatmal")), 30, 90)
	w.look.wear([])
	var pic: bool = a.has("out")
	var from := KvShelters.world(Vector2(292, -34), _n.lane.plan) + Vector3(0, 0.05, 0)
	var wanted := str(a.get("only", "")).split(",", false)
	var moves := MOVES.filter(func(q: Array) -> bool: return wanted.is_empty() or wanted.has(q[0]))
	var c := Camera3D.new()
	add_child(c)
	c.fov = 30.0
	c.near = 1.5
	var lamp := OmniLight3D.new()
	lamp.light_energy = 3.5
	lamp.omni_range = 9.0
	add_child(lamp)
	var size := Vector2i(420, 420)
	var sheet: Image = Image.create(size.x * moves.size(), size.y * 2, false, Image.FORMAT_RGB8) if pic else null
	get_viewport().disable_3d = true
	for i in 60:
		await get_tree().process_frame
	w.screen.visible = false
	for m in moves.size():
		var p: Array = moves[m]
		w.screen.move = Vector2.ZERO
		w.screen.sprinting = false
		w.place(from, deg_to_rad(-90))
		if p[0].begins_with("stairs"):
			var ends := _stairs()
			var d: Vector3 = ends[1] - ends[0]
			d = -d if "down" in p[0] else d
			w.place((ends[1] if "down" in p[0] else ends[0]) - Vector3(d.x, 0, d.z).normalized() * 0.5 + Vector3.UP * 0.05, atan2(-d.x, -d.z))
		for i in 40:
			await get_tree().process_frame
		var yaws := []
		var ups := []
		var off := []
		var side := []
		var ahead := []
		for i in 100:
			_n.rules.people.me.life = 100.0
			w.screen.move = p[1]
			w.screen.sprinting = p[2]
			w.eye.yaw += float(p[3]) / 60.0
			var gun := _n.fists.gun
			gun.aiming = p.size() > 4 and p[4] == "aim"
			if p.size() > 4:
				gun.rounds = gun.holds()
				if p[4] == "fire" and gun._wait <= 0.0:
					_n._pull()
			await get_tree().process_frame
			if i == 70 and pic:
				get_viewport().disable_3d = false
				var mid: Vector3 = w.look.bone_at("spine01")
				var f := -w.eye.global_basis.z
				f = Vector3(f.x, 0, f.z).normalized()
				_n.process_mode = Node.PROCESS_MODE_DISABLED      # they stand still for both pictures
				for v in 2:
					c.look_at_from_position(mid + (-f if v == 0 else f.rotated(Vector3.UP, 0.35)) * 3.6 + Vector3.UP * 0.5, mid)
					c.make_current()
					lamp.position = c.position + Vector3.UP * 0.6
					for k in 3:
						await RenderingServer.frame_post_draw
					var g := get_viewport().get_texture().get_image()
					g.convert(Image.FORMAT_RGB8)
					var h := g.get_height()
					g = g.get_region(Rect2i((g.get_width() - h) / 2, 0, h, h))
					g.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
					sheet.blit_rect(g, Rect2i(Vector2i.ZERO, size), Vector2i(m * size.x, v * size.y))
				_n.process_mode = Node.PROCESS_MODE_INHERIT
				w.eye.make_current()
				get_viewport().disable_3d = true
			if i < 40:
				continue
			var d: Vector3 = w.look.held_way
			var to := -w.eye.global_basis.z
			yaws.append(rad_to_deg(wrapf(atan2(d.x, d.z) - atan2(to.x, to.z), -PI, PI)))
			ups.append(rad_to_deg(asin(clampf(d.normalized().y, -1.0, 1.0))))
			var hips: Vector3 = (w.look.bone_at("upperleg01_L") + w.look.bone_at("upperleg01_R")) * 0.5
			var tall: Vector3 = w.look.bone_at("head") - hips
			to = Vector3(to.x, 0, to.z).normalized()
			side.append(rad_to_deg(atan2(tall.dot(to.cross(Vector3.UP)), tall.y)))
			ahead.append(rad_to_deg(atan2(tall.dot(to), tall.y)))
			off.append(w.look.bone_at("wrist_L").distance_to(w.look.reach[0]))
		if p[0].begins_with("stairs"):
			print("  came to ", w.body.global_position.y)
		print("HOLD %-19s barrel %4.0f (%4.0f..%4.0f)  up %4.0f (%4.0f..%4.0f)  left wrist to wood %.2f..%.2f m  leans %3.0f right (%3.0f..%3.0f), %3.0f ahead" % [p[0], _mean(yaws), yaws.min(), yaws.max(), _mean(ups), ups.min(), ups.max(), off.min(), off.max(), _mean(side), side.min(), side.max(), _mean(ahead)])
	if pic:
		sheet.save_png(str(a.out))
	OS.kill(OS.get_process_id())


## The longest flight of the tram shed: [foot, head]
func _stairs() -> Array:
	var town: Dictionary = KvTowns.all().filter(func(t: Dictionary) -> bool: return t.kind == 2)[0]
	var ways := KvStreet.ways("tram_shed")
	var best := []
	for l: Array in ways.links:
		var a: Vector3 = ways.points[l[0]][0]
		var b: Vector3 = ways.points[l[1]][0]
		if l[2] == "stair" and (best.is_empty() or absf(a.y - b.y) > absf(best[0].y - best[1].y)):
			best = [a, b] if a.y < b.y else [b, a]
	print("STAIRS ", best)
	return best.map(func(q: Vector3) -> Vector3: return town.at * q)


func _mean(v: Array) -> float:
	var s := 0.0
	for x: float in v:
		s += x
	return s / v.size()
