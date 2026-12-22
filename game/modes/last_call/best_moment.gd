class_name BestMoment
extends Node
## L-522 (D-1571): your best moment of the match, played back like a film. While you play it keeps a rolling record of
## the last few seconds: where you and the people near you were, how they stood and every shot. Taking somebody out
## scores the moment; only the best one is kept. After the match `play()` acts it out again with stand-ins in the same
## streets, a moving camera and slow motion on the hit. Looks only: nothing here changes the match, and nothing is
## saved or sent. Matches on this phone (vs bots) only for now: online, the phone does not see who took whom out.

signal finished

const HZ := 15.0
const PRE_S := 4.5                   ## kept before the hit
const POST_S := 1.8                  ## and after it
const NEAR_M := 75.0
const BODY_SCENE := preload("res://game/actors/player.tscn")

var player: PlayerBody
var bodies: Array = []
var best := {}                       ## {score, hits: [t], frames, shots, who, place, distance, count}
var playing := false

var _t := 0.0
var _next := 0.0
var _frames: Array = []              ## [{t, b: {index → pose}}]
var _shots: Array = []               ## [{t, i, r}]
var _hits: Array = []                ## [{t, i, d, place}] who you took out, newest last
var _pending := -1.0                 ## when the clip being recorded is complete
var _stand_ins := {}                 ## index → PlayerBody
var _cam: Camera3D
var _old_cam: Camera3D
var _layer: CanvasLayer
var _clock := 0.0
var _fired_to := 0
var _seen := {}


func watch(me: PlayerBody, everyone: Array) -> void:
	player = me
	bodies = everyone
	for i in bodies.size():
		var b: PlayerBody = bodies[i]
		b.shot_fired.connect(func(r: Dictionary) -> void: _on_shot(i, r))
		b.downed.connect(func(by: Node) -> void: _on_out(i, by))
		b.died.connect(func(by: Node) -> void: _on_out(i, by))


func _physics_process(dt: float) -> void:
	if playing or player == null:
		return
	_t += dt
	if _t >= _next:
		_next = _t + 1.0 / HZ
		_record()
	if _pending > 0.0 and _t >= _pending:
		_pending = -1.0
		_keep()


func _record() -> void:
	var f := {}
	for i in bodies.size():
		var b: PlayerBody = bodies[i]
		if not is_instance_valid(b) or b.extracted or (b != player and b.global_position.distance_to(player.global_position) > NEAR_M):
			continue
		f[i] = {"pos": b.global_position, "yaw": b.rotation.y, "pitch": b.pitch, "stance": int(b.stance), "life": int(b.vitals.life),
			"ads": b.is_ads, "sprint": b.is_sprinting, "ride": b.vehicle != null,
			"weapon": b.current_weapon().data.id if b.current_weapon() else "", "vest": b.inventory.vest_level, "helmet": b.inventory.helmet_level}
	_frames.append({"t": _t, "b": f})
	while _frames.size() > 2 and float(_frames[1].t) < _t - PRE_S - POST_S - 1.0:
		_frames.pop_front()
	while not _shots.is_empty() and float(_shots[0].t) < _t - PRE_S - POST_S - 1.0:
		_shots.pop_front()


func _on_shot(i: int, r: Dictionary) -> void:
	if playing or not r.get("hit", false) or not r.has("position"):
		return
	_shots.append({"t": _t, "i": i, "r": {"hit": true, "position": r.position, "normal": r.get("normal", Vector3.UP),
		"damage": float(r.get("damage", 0.0)), "weapon": str(r.get("weapon", ""))}})


## Knocked down and then finished counts once.
func _on_out(i: int, by: Node) -> void:
	if playing or by != player or bodies[i] == player or _seen.has(i):
		return
	_seen[i] = true
	if player.vehicle or (bodies[i] as PlayerBody).vehicle:
		return                                   # stand-ins have no car to sit in
	_hits.append({"t": _t, "i": i, "d": player.global_position.distance_to(bodies[i].global_position),
		"place": str(HarbourMap.SECTOR_NAMES.get(HarbourMap.sector_at(bodies[i].global_position), ""))})
	_pending = _t + POST_S                       # another one straight after makes the same clip longer and better


## The clip that just ended, if it beats the best so far.
func _keep() -> void:
	var inside := _hits.filter(func(h: Dictionary) -> bool: return float(h.t) >= _t - PRE_S - POST_S)
	if inside.is_empty():
		return
	var s := score(inside)
	if s <= float(best.get("score", 0.0)):
		return
	var from := float(inside[0].t) - PRE_S
	best = {"score": s, "hits": inside.duplicate(true), "place": inside[-1].place,
		"frames": _frames.filter(func(f: Dictionary) -> bool: return float(f.t) >= from).duplicate(true),
		"shots": _shots.filter(func(f: Dictionary) -> bool: return float(f.t) >= from).duplicate(true)}


## More people in one go counts most, then distance.
static func score(hits: Array) -> float:
	var s := 0.0
	for h: Dictionary in hits:
		s += 100.0 + minf(float(h.d), 120.0) * 0.5
	return s * (1.0 + 0.35 * (hits.size() - 1))


## If the match ends within a second or two of the hit, that is still a moment.
func close() -> void:
	if _pending > 0.0:
		_pending = -1.0
		_record()
		_keep()


func has_clip() -> bool:
	return not best.is_empty() and (best.frames as Array).size() > 8


func caption() -> String:
	if best.is_empty():
		return ""
	var n: int = best.hits.size()
	var far := 0.0
	for h: Dictionary in best.hits:
		far = maxf(far, float(h.d))
	var out := UiKit.t("%d eliminations in one go") % n if n > 1 else UiKit.t("One clean elimination")
	return "%s · %s · %s" % [out, UiKit.t("%d m") % roundi(far), str(best.place)] if str(best.place) != "" else "%s · %s" % [out, UiKit.t("%d m") % roundi(far)]


# ---------------------------------------------------------------- playing it back

func play() -> void:
	if playing or not has_clip():
		return
	playing = true
	_old_cam = get_viewport().get_camera_3d()
	for b: PlayerBody in bodies:
		if is_instance_valid(b):
			b.visible = false
	var first: Dictionary = best.frames[0]
	for f: Dictionary in best.frames:
		for i: int in f.b:
			if not _stand_ins.has(i) and is_instance_valid(bodies[i]):
				_stand_ins[i] = _stand_in(bodies[i], f.b[i])
	_clock = float(first.t)
	_fired_to = 0
	_cam = Camera3D.new()
	_cam.fov = 48.0
	_cam.far = 600.0
	add_child(_cam)
	_cam.current = true
	var key := SpotLight3D.new()                 # a film light over the camera, only while this plays: faces read at night
	key.light_color = Color(0.85, 0.9, 1.0)
	key.light_energy = 2.2
	key.spot_range = 9.0
	key.spot_angle = 38.0
	key.position = Vector3(-0.9, 0.8, 0)
	_cam.add_child(key)
	_build_frame()
	var fx := ShotFx.new() if DisplayServer.get_name() != "headless" else null
	if fx:
		_cam.add_sibling(fx)
		fx.watch(_stand_ins.values())
	_pose()
	_aim_camera(1.0)


func _stand_in(real: PlayerBody, pose: Dictionary) -> PlayerBody:
	var b: PlayerBody = BODY_SCENE.instantiate()
	b.avatar_code = real.avatar_code
	b.shows_face = real.shows_face
	b.display_name = real.display_name
	b.team = real.team
	b.shooter_id = real.shooter_id
	b.authority = false
	b.puppet = true
	add_child(b)
	b.collision_layer = 0
	b.collision_mask = 0
	b.set_visor_color(ColourMode.team(b.team))
	b.global_position = pose.pos
	return b


func _process(dt: float) -> void:
	if not playing:
		return
	_clock += dt * speed_at(_clock)
	if _clock >= float(best.frames[-1].t):
		stop()
		return
	_pose()
	while _fired_to < best.shots.size() and float(best.shots[_fired_to].t) <= _clock:
		var s: Dictionary = best.shots[_fired_to]
		if _stand_ins.has(s.i):
			(_stand_ins[s.i] as PlayerBody).shot_fired.emit(s.r)
		_fired_to += 1
	_aim_camera(dt)


## Real time, then a quarter speed from just before each hit to just after it.
func speed_at(t: float) -> float:
	var near := 99.0
	for h: Dictionary in best.hits:
		var d := t - float(h.t)
		near = minf(near, maxf(-0.35 - d, d - 0.45))
	return lerpf(0.25, 1.0, clampf(near / 0.3, 0.0, 1.0))


func _pose() -> void:
	var a: Dictionary = best.frames[0]
	var b: Dictionary = a
	for k in range(best.frames.size() - 1):
		if float(best.frames[k + 1].t) >= _clock:
			a = best.frames[k]
			b = best.frames[k + 1]
			break
	var t := clampf((_clock - float(a.t)) / maxf(float(b.t) - float(a.t), 0.001), 0.0, 1.0)
	for i: int in _stand_ins:
		var p: PlayerBody = _stand_ins[i]
		if not a.b.has(i) or not b.b.has(i):
			p.visible = false
			continue
		var pa: Dictionary = a.b[i]
		var pb: Dictionary = b.b[i]
		p.visible = not bool(pb.ride)
		# Someone taken out stays down where they fell; nobody vanishes in the middle of the shot.
		p.set_net_state(int(pb.stance), Vitals.Life.ALIVE if int(pb.life) == Vitals.Life.ALIVE else Vitals.Life.DOWNED, false)
		p.global_position = (pa.pos as Vector3).lerp(pb.pos, t)
		p.rotation.y = lerp_angle(float(pa.yaw), float(pb.yaw), t)
		p.pitch = lerpf(float(pa.pitch), float(pb.pitch), t)
		p.is_ads = pb.ads
		p.is_sprinting = pb.sprint
		p.inventory.vest_level = int(pb.vest)
		p.inventory.helmet_level = int(pb.helmet)
		if str(pb.weapon) != "" and NetProtocol.WEAPON_PATHS.has(pb.weapon) and (p.weapons.is_empty() or p.current_weapon().data.id != pb.weapon):
			p.weapons.clear()
			p.current_slot = 0
			p.give_weapon(load(NetProtocol.WEAPON_PATHS[pb.weapon]))


## Three shots, as a film would cut it: low over your shoulder, the hit from beside the other person, back to you.
func _aim_camera(dt: float) -> void:
	var me := _where(bodies.find(player))
	var hit: Dictionary = best.hits[0]
	for h: Dictionary in best.hits:
		if float(h.t) + 0.7 >= _clock:
			hit = h
			break
		hit = h
	var them := _where(int(hit.i))
	var line := (them - me) * Vector3(1, 0, 1)
	line = line.normalized() if line.length() > 0.5 else Vector3.FORWARD
	var side := line.cross(Vector3.UP)
	var since := _clock - float(hit.t)
	var at: Vector3
	var look: Vector3
	if since < -0.45:
		var push := clampf((since + PRE_S) / PRE_S, 0.0, 1.0)
		at = me - line * lerpf(3.6, 2.2, push) + side * lerpf(1.5, 0.8, push) + Vector3(0, lerpf(0.9, 1.5, push), 0)
		look = me.lerp(them, 0.35) + Vector3(0, 1.3, 0)
	elif since < 0.75:
		at = them - line * 2.6 + side * (1.7 + since * 0.5) + Vector3(0, 1.1, 0)
		look = them + Vector3(0, 1.0, 0)
	else:
		at = me + line * 2.4 + side * (1.2 + since * 0.3) + Vector3(0, 1.2, 0)
		look = me + Vector3(0, 1.4, 0)
	at = _clear(look, at)
	var cut := _cam.global_position.distance_to(at) > 4.0
	_cam.global_position = at if cut else _cam.global_position.lerp(at, clampf(dt * 6.0, 0.0, 1.0))
	if _cam.global_position.distance_to(look) > 0.1:
		_cam.look_at(look)


## Pulls the camera in front of a wall that would hide the people.
func _clear(from: Vector3, to: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := _cam.get_world_3d().direct_space_state.intersect_ray(q)
	return to if hit.is_empty() else (hit.position as Vector3).lerp(from, 0.12)


func _where(i: int) -> Vector3:
	return (_stand_ins[i] as PlayerBody).global_position if _stand_ins.has(i) else player.global_position


## Widescreen bars, what you are watching, and a way out that is always there.
func _build_frame() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 0.87
		bar.anchor_bottom = 0.13 if top else 1.0
		_layer.add_child(bar)
	var words := VBoxContainer.new()
	words.anchor_left = 0.05
	words.anchor_top = 0.875
	words.anchor_right = 0.95
	words.anchor_bottom = 0.99
	words.add_theme_constant_override("separation", 0)
	_layer.add_child(words)
	for l: Array in [[UiKit.t("YOUR BEST MOMENT"), 22, UiKit.CYAN], [caption(), 20, Color.WHITE]]:
		var label := Label.new()
		label.text = l[0]
		label.add_theme_font_size_override("font_size", l[1])
		label.add_theme_color_override("font_color", l[2])
		words.add_child(label)
	var out := UiKit.button(UiKit.t("Close"), 22)
	out.custom_minimum_size = Vector2(160, 64)
	out.anchor_left = 1.0
	out.anchor_right = 1.0
	out.offset_left = -200
	out.offset_right = -40
	out.offset_top = 14
	out.offset_bottom = 78
	out.pressed.connect(stop)
	_layer.add_child(out)


func stop() -> void:
	if not playing:
		return
	playing = false
	for n in get_children():
		n.queue_free()
	_stand_ins.clear()
	if is_instance_valid(_old_cam):
		_old_cam.current = true
	finished.emit()
