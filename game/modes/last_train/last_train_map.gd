class_name LastTrainMap
extends Node3D
## LAST TRAIN's world (FUT-006, D-1204), built in code. The train stands still at the origin (its own frame, see
## LastTrainConfig); everything outside moves past it from the match clock (TrainLine): sleepers, overhead masts,
## the city's lit blocks, street lamps, bridges, tunnels and station platforms.
## The coaches: maroon-and-cream local-train livery (fictional, no railway's name), open doorways both sides,
## slatted benches (cover), barred windows you can see out of (TrainParts.inside, D-1583), poles, tube lights, a gangway between coaches, a ladder and roof hatch in each coach, a
## walkable roof with plates over the gaps. The strongbox's cage stands in the front coach.
## Scenery is TracksideParts: 40 m city sections moved whole, a station, a bridge, a tunnel (about 40 draw calls in all).

const C := preload("res://game/modes/last_train/last_train_config.gd")
const LOOP := 640.0                   ## m of city before it repeats
const SLEEPER := 0.75
const NEAR_SLEEPERS := 45.0            ## sleepers drawn with their clips this far each way (D-1414)
const MAST_EVERY := 45.0
const VIEW := 260.0                   ## how far along the line the scenery reaches each way

var line := TrainLine.new()
var time_source: Callable             ## () → match seconds; unset = 0
var with_environment := true
var platform_body: StaticBody3D       ## only solid while the train waits at a station
## Bots only (collision layer BOT_RAIL): a bar across every doorway so a strafing bot never falls out; the platform
## side's bars open while the train waits at a station. People can always step out.
const BOT_RAIL := 9
var rails := {}                       ## side (+1 / −1) → StaticBody3D
var ladders: Array[Ladder] = []
var case_node: Node3D                 ## the strongbox (moved by the scene to where it is)
var cage: Node3D
var env: Environment
var _static: StaticBody3D
var _sleepers: MultiMeshInstance3D
var _sleepers_far: MultiMeshInstance3D   ## plain blocks beyond NEAR_SLEEPERS m (D-1414)
var _masts: MultiMeshInstance3D
var _sections: Array[MeshInstance3D] = []     ## 40 m of city each, moved whole (D-1583)
var _mouths: Array[Node3D] = []               ## the tunnel's two ends
var _tunnel_lamps: MultiMeshInstance3D
const LAMP_ENERGY := 1.7
var _coach_lamps: Array[OmniLight3D] = []
var _station: Node3D
var _station_labels: Array[Label3D] = []
var _bridge: Node3D
var _tunnel: Node3D
var _lights: MeshInstance3D
var _ambient := 1.0
var _stops: Array = []                ## [dist of the stop, side, name] for each station


func build() -> void:
	NightKit.roofs(self, [{"c": Vector3.ZERO, "w": C.train_half() * 2.0, "d": C.WIDTH, "top": C.ROOF_Y + 0.1}])
	_static = StaticBody3D.new()
	_static.name = "Train"
	add_child(_static)
	var paint := _Mesh.new()              # the gaps and the cage
	var glow := _Mesh.new()
	for i in C.COACHES:
		var shell := _Mesh.new()             # a mesh per coach: the phone lights each mesh with at most 8 lamps
		_coach(i, shell, glow)
		var cm := MeshInstance3D.new()
		cm.name = "Coach%d" % i
		cm.mesh = shell.commit(false)
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cm)
		if with_environment and DisplayServer.get_name() != "headless":
			for lx: float in [-4.9, 4.9]:       # D-1583: the tubes really light the coach
				var lamp := OmniLight3D.new()
				lamp.light_color = Color(0.93, 0.98, 0.95)
				lamp.light_energy = LAMP_ENERGY
				lamp.omni_range = 7.5
				lamp.position = Vector3(C.coach_x(i) + lx, C.FLOOR_Y + C.INSIDE_H - 0.45, 0)
				add_child(lamp)
				_coach_lamps.append(lamp)
	_gaps(paint)
	_cage(paint, glow)
	for i in C.COACHES:   # D-1377: wheels, bogies, round poles, handle loops, caged fans, roof vents
		var d := Node3D.new()
		d.name = "CoachParts%d" % i
		d.position = Vector3(C.coach_x(i), 0, 0)
		add_child(d)
		var k := PartKit.new()
		if not PartKit.cached("train_coach"):
			TrainParts.coach(k, C.FLOOR_Y, C.FLOOR_Y + C.INSIDE_H, C.WIDTH * 0.5, C.COACH_L, C.DOORS_X, C.DOOR_W, C.DOOR_H)
		k.commit(d, "Look", 120.0, "train_coach")
		var ki := PartKit.new(false)
		if not PartKit.cached("train_inside"):
			TrainParts.inside(ki, C.FLOOR_Y, C.FLOOR_Y + C.INSIDE_H, C.WIDTH * 0.5, C.COACH_L, C.DOORS_X, C.DOOR_W, C.DOOR_H)
		ki.commit(d, "Inside", 70.0, "train_inside")
	var body := MeshInstance3D.new()
	body.name = "Coaches"
	body.mesh = paint.commit(false)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	_lights = MeshInstance3D.new()
	_lights.name = "CoachLights"
	_lights.mesh = glow.commit(true)
	_lights.material_override = _lights.mesh.surface_get_material(0)
	_lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lights)
	for i in C.COACHES:
		var l := Ladder.new()
		l.height = C.ROOF_Y - C.FLOOR_Y
		add_child(l)
		l.position = C.ladder_pos(i)
		l.basis = Basis.looking_at(Vector3(-1, 0, 0), Vector3.UP)   # +Z of the ladder points into the coach (+x)
		ladders.append(l)
	_platform_collider()
	_bot_rails()
	_track()
	_city()
	_bridge = _make_bridge()
	_tunnel = _make_tunnel()
	_station = _make_station()
	for i in C.SCHEDULE.size():
		if str(C.SCHEDULE[i][0]) == "station":
			_stops.append([line.dist_at(line.start_of(i)), int(C.SCHEDULE[i][3]), str(C.SCHEDULE[i][2])])
	if with_environment:
		_environment()
	update(0.0)


func now_s() -> float:
	return float(time_source.call()) if time_source.is_valid() else 0.0


func _process(_dt: float) -> void:
	update(now_s())


## Moves the outside world to match time t (the train itself never moves).
func update(t: float) -> void:
	var st := line.state_at(t)
	var d: float = st.dist
	_scroll(_sleepers, fposmod(d, SLEEPER), SLEEPER)
	_scroll(_sleepers_far, fposmod(d, SLEEPER), SLEEPER)
	_scroll(_masts, fposmod(d, MAST_EVERY), MAST_EVERY)
	for i in _sections.size():
		var sx := fposmod(i * TracksideParts.L - d + LOOP * 0.5, LOOP) - LOOP * 0.5
		_sections[i].position.x = sx
		_sections[i].visible = absf(sx) < VIEW + TracksideParts.L * 0.5
	# The station whose stop is nearest: slides in while braking, stands beside the doors, slides away.
	var best := INF
	var pick := []
	for s in _stops:
		var rel: float = s[0] - d
		if absf(rel) < absf(best):
			best = rel
			pick = s
	_station.visible = not pick.is_empty() and absf(best) < VIEW + 120.0
	if _station.visible:
		_station.position = Vector3(best, 0, 0)
		_station.rotation.y = 0.0 if int(pick[1]) > 0 else PI   # turned round onto the platform side
		for l in _station_labels:
			l.text = str(pick[2]).to_upper()
	for side in rails:
		for cs in (rails[side] as StaticBody3D).get_children():
			(cs as CollisionShape3D).disabled = st.kind == "station" and int(st.side) == int(side)
	var pcs := platform_body.get_child(0) as CollisionShape3D
	pcs.disabled = st.kind != "station"
	if st.kind == "station":
		pcs.position.z = absf(pcs.position.z) * (1.0 if int(st.side) > 0 else -1.0)
	# Bridges and tunnels sweep along the train (front first), the same moment the rules check the roof.
	var into := line.into(t)
	_bridge.visible = st.kind == "bridge" or (not st.next.is_empty() and st.next.kind == "bridge" and float(st.next.in_s) < 12.0)
	if _bridge.visible:
		var bx := C.train_half() - into * C.TOP_SPEED if st.kind == "bridge" else C.train_half() + float(st.next.in_s) * C.TOP_SPEED
		_bridge.position = Vector3(bx, 0, 0)
	var in_tunnel: bool = st.kind == "tunnel"
	_tunnel.visible = in_tunnel or (not st.next.is_empty() and st.next.kind == "tunnel" and float(st.next.in_s) < 12.0)
	if _tunnel.visible:
		var len_s := float(C.SCHEDULE[st.index][1]) if in_tunnel else float(C.SCHEDULE[st.index + 1][1]) if st.index + 1 < C.SCHEDULE.size() else 18.0
		var mouth := C.train_half() - into * C.TOP_SPEED if in_tunnel else C.train_half() + float(st.next.in_s) * C.TOP_SPEED
		var tail := mouth + len_s * C.TOP_SPEED
		_tunnel.position = Vector3((mouth + tail) * 0.5, 0, 0)
		_tunnel.scale = Vector3(tail - mouth, 1, 1)
		_tunnel_lamps.position.x = mouth
		_tunnel_lamps.multimesh.visible_instance_count = clampi(int((tail - mouth) / 9.0) * 2, 0, _tunnel_lamps.multimesh.instance_count)
		_mouths[0].position.x = mouth      # this end faces back down the line, the other forward
		_mouths[1].position.x = tail
	_tunnel_lamps.visible = _tunnel.visible
	for m in _mouths:
		m.visible = _tunnel.visible
	# Darker in a tunnel; the coach lights flicker a little at speed.
	if env:
		var want := 0.35 if in_tunnel and into > 2.0 and float(st.left) > 2.0 else 1.0
		_ambient = lerpf(_ambient, want, 0.08)
		env.ambient_light_energy = 2.4 * _ambient
	if _lights:
		var flick := 1.0 if st.speed < 1.0 or fposmod(d * 0.37, 11.0) > 0.25 else 0.55
		(_lights.material_override as StandardMaterial3D).albedo_color = Color(flick, flick, flick)
		for l in _coach_lamps:
			l.light_energy = LAMP_ENERGY * flick


## Is this point under a roof (inside a coach)? For rain and sound.
func is_indoors(p: Vector3) -> bool:
	return absf(p.x) < C.train_half() and absf(p.z) < C.WIDTH * 0.5 and p.y < C.ROOF_Y - 0.3 and p.y > C.FLOOR_Y - 0.5


# ---------------------------------------------------------------- the coaches

func _solid(center: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = center
	_static.add_child(cs)


const MAROON := Color(0.36, 0.06, 0.07)
const CREAM := Color(0.86, 0.8, 0.64)
const STEEL := Color(0.55, 0.57, 0.6)
const INSIDE := Color(0.62, 0.68, 0.64)
const FLOOR := Color(0.18, 0.18, 0.19)
const ROOF := Color(0.42, 0.43, 0.45)


func _coach(i: int, m: _Mesh, glow: _Mesh) -> void:
	var cx := C.coach_x(i)
	var x0 := cx - C.COACH_L * 0.5
	var x1 := cx + C.COACH_L * 0.5
	var f := C.FLOOR_Y
	var top := f + C.INSIDE_H
	var hw := C.WIDTH * 0.5
	# Floor and underframe.
	_solid(Vector3(cx, f - 0.1, 0), Vector3(C.COACH_L, 0.2, C.WIDTH))
	m.box(Vector3(cx, f - 0.1, 0), Vector3(C.COACH_L, 0.2, C.WIDTH), FLOOR)
	# the solebar and the underframe between the bogies (D-1377: bogies, wheels and gear are TrainParts.coach)
	m.box(Vector3(cx, f - 0.3, 0), Vector3(C.COACH_L - 0.4, 0.2, C.WIDTH - 0.2), Color(0.08, 0.08, 0.09))
	m.box(Vector3(cx, f - 0.55, 0), Vector3(C.COACH_L - 9.6, 0.3, C.WIDTH - 1.4), Color(0.07, 0.07, 0.08))
	# Roof (walkable) with the hatch over the ladder.
	var hz0 := C.ladder_pos(i).z - C.HATCH * 0.5
	var hz1 := C.ladder_pos(i).z + C.HATCH * 0.5
	var hx1 := x0 + 1.15
	_roof_box(m, Vector3((hx1 + x1) * 0.5, top + 0.1, 0), Vector3(x1 - hx1, 0.2, C.WIDTH))
	_roof_box(m, Vector3((x0 + hx1) * 0.5, top + 0.1, (-hw + hz0) * 0.5), Vector3(hx1 - x0, 0.2, hz0 + hw))
	_roof_box(m, Vector3((x0 + hx1) * 0.5, top + 0.1, (hz1 + hw) * 0.5), Vector3(hx1 - x0, 0.2, hw - hz1))
	m.box(Vector3(cx, top + 0.24, 0), Vector3(C.COACH_L - 0.6, 0.08, C.WIDTH - 1.2), ROOF.darkened(0.15))   # roof vents strip
	# Side walls with open doorways, the livery outside and the pale green inside.
	for side in [-1.0, 1.0]:
		var z: float = side * (hw - 0.04)
		var edges := [x0]
		for dx in C.DOORS_X:
			edges.append(cx + dx - C.DOOR_W * 0.5)
			edges.append(cx + dx + C.DOOR_W * 0.5)
		edges.append(x1)
		for k in range(0, edges.size(), 2):
			var a: float = edges[k]
			var b: float = edges[k + 1]
			var mid := (a + b) * 0.5
			var w := b - a
			_solid(Vector3(mid, f + C.INSIDE_H * 0.5, z), Vector3(w, C.INSIDE_H, 0.08))
			_wall_panel(m, glow, mid, w, z, side)
		for dx in C.DOORS_X:   # above each doorway
			var h := top - (f + C.DOOR_H)
			_solid(Vector3(cx + dx, f + C.DOOR_H + h * 0.5, z), Vector3(C.DOOR_W, h, 0.08))
			m.box(Vector3(cx + dx, f + C.DOOR_H + h * 0.5, z + side * 0.05), Vector3(C.DOOR_W, h, 0.02), CREAM)
			m.box(Vector3(cx + dx, f + C.DOOR_H + h * 0.5, z - side * 0.05), Vector3(C.DOOR_W, h, 0.02), INSIDE)
	# End walls with the gangway opening.
	for e in [-1.0, 1.0]:
		var ex: float = cx + e * (C.COACH_L * 0.5 - 0.04)
		if (i == 0 and e < 0.0) or (i == C.COACHES - 1 and e > 0.0):
			_solid(Vector3(ex, f + C.INSIDE_H * 0.5, 0), Vector3(0.08, C.INSIDE_H, C.WIDTH))   # the cab: no way out
			m.box(Vector3(ex, f + C.INSIDE_H * 0.5, 0), Vector3(0.1, C.INSIDE_H, C.WIDTH), INSIDE)
			continue
		var gw := C.GANGWAY_W * 0.5
		for zz in [-1.0, 1.0]:
			var zc: float = zz * (gw + (hw - gw) * 0.5)
			_solid(Vector3(ex, f + C.INSIDE_H * 0.5, zc), Vector3(0.08, C.INSIDE_H, hw - gw))
			m.box(Vector3(ex, f + C.INSIDE_H * 0.5, zc), Vector3(0.1, C.INSIDE_H, hw - gw), INSIDE)
		_solid(Vector3(ex, f + C.DOOR_H + (C.INSIDE_H - C.DOOR_H) * 0.5, 0), Vector3(0.08, C.INSIDE_H - C.DOOR_H, gw * 2.0))
		m.box(Vector3(ex, f + C.DOOR_H + (C.INSIDE_H - C.DOOR_H) * 0.5, 0), Vector3(0.1, C.INSIDE_H - C.DOOR_H, gw * 2.0), INSIDE)
	# Benches between the doorways (cover), poles down the middle, tube lights and fans on the ceiling.
	var bays := [[x0 + 0.9, cx + C.DOORS_X[0] - C.DOOR_W * 0.5 - 0.3], [cx + C.DOORS_X[0] + C.DOOR_W * 0.5 + 0.3, cx - C.DOOR_W * 0.5 - 0.3],
		[cx + C.DOOR_W * 0.5 + 0.3, cx + C.DOORS_X[2] - C.DOOR_W * 0.5 - 0.3], [cx + C.DOORS_X[2] + C.DOOR_W * 0.5 + 0.3, x1 - 0.9]]
	for bay in bays:
		var a: float = bay[0]
		var b: float = bay[1]
		for side in [-1.0, 1.0]:
			var bz: float = side * (hw - 0.34)
			_solid(Vector3((a + b) * 0.5, f + 0.22, bz), Vector3(b - a, 0.44, 0.5))
	var lx := x0 + 1.5
	while lx < x1 - 1.0:
		for lz in [-0.62, 0.62]:
			glow.box(Vector3(lx, top - 0.04, lz), Vector3(1.2, 0.04, 0.07), Color(0.95, 0.98, 1.0))
		lx += 2.5
	m.box(Vector3(cx, top - 0.02, 0), Vector3(C.COACH_L, 0.02, C.WIDTH - 0.2), Color(0.74, 0.76, 0.74))   # ceiling
	# The front and back of the train: a driving cab face with headlamps.
	if i == 0 or i == C.COACHES - 1:
		var fx := x1 + 0.06 if i == C.COACHES - 1 else x0 - 0.06
		var dir := 1.0 if i == C.COACHES - 1 else -1.0
		m.box(Vector3(fx, f + C.INSIDE_H * 0.5 - 0.3, 0), Vector3(0.1, C.INSIDE_H + 1.0, C.WIDTH), CREAM)
		m.box(Vector3(fx + dir * 0.02, f - 0.2, 0), Vector3(0.1, 0.9, C.WIDTH), MAROON)
		for lz in [-1.0, 1.0]:
			glow.box(Vector3(fx + dir * 0.08, f + 0.35, lz), Vector3(0.05, 0.22, 0.3), Color(1.0, 0.92, 0.7) if i == C.COACHES - 1 else Color(1.0, 0.15, 0.1))
		glow.box(Vector3(fx + dir * 0.08, f + 1.8, 0), Vector3(0.05, 0.5, 1.6), Color(0.25, 0.28, 0.35))   # cab glass


func _roof_box(m: _Mesh, center: Vector3, size: Vector3) -> void:
	if size.x <= 0.01 or size.z <= 0.01:
		return
	_solid(center, size)
	m.box(center, size, ROOF)


## A stretch of side wall between doorways: the maroon lower panel and cream band outside, pale green inside, open
## windows between them (D-1583; the frames, bars and glass are TrainParts.inside, the wall behind stays solid).
func _wall_panel(m: _Mesh, _glow: _Mesh, mid: float, w: float, z: float, side: float) -> void:
	var f := C.FLOOR_Y
	var out := z + side * 0.05
	var inn := z - side * 0.05
	var has_window := w > 1.2
	m.box(Vector3(mid, f + 0.4, out), Vector3(w, 1.2, 0.02), MAROON)
	m.box(Vector3(mid, f + 2.1, out), Vector3(w, 0.8, 0.02), CREAM)
	m.box(Vector3(mid, f + 1.02, out + side * 0.01), Vector3(w, 0.06, 0.02), CREAM)
	m.box(Vector3(mid, f + 0.5, inn), Vector3(w, 1.0, 0.02), INSIDE)
	m.box(Vector3(mid, f + 2.1, inn), Vector3(w, 0.8, 0.02), INSIDE)
	for e: float in [-1.0, 1.0]:                 # solid at both ends of the stretch
		var cap := 0.16 if has_window else w * 0.5
		m.box(Vector3(mid + e * (w * 0.5 - cap * 0.5), f + 1.35, out), Vector3(cap, 0.7, 0.02), CREAM)
		m.box(Vector3(mid + e * (w * 0.5 - cap * 0.5), f + 1.35, inn), Vector3(cap, 0.7, 0.02), INSIDE)


## Gangways between coaches (floor plate and bellows walls) and roof plates over the gaps, so the roof is one run.
func _gaps(m: _Mesh) -> void:
	var f := C.FLOOR_Y
	var top := f + C.INSIDE_H
	for i in C.COACHES - 1:
		var gx := C.coach_x(i) + (C.COACH_L + C.GAP) * 0.5
		_solid(Vector3(gx, f - 0.1, 0), Vector3(C.GAP + 0.2, 0.2, C.GANGWAY_W + 0.2))
		m.box(Vector3(gx, f - 0.1, 0), Vector3(C.GAP + 0.2, 0.2, C.GANGWAY_W + 0.2), FLOOR)
		for zz in [-1.0, 1.0]:
			_solid(Vector3(gx, f + C.DOOR_H * 0.5, zz * (C.GANGWAY_W * 0.5 + 0.06)), Vector3(C.GAP + 0.2, C.DOOR_H, 0.1))
			m.box(Vector3(gx, f + C.DOOR_H * 0.5, zz * (C.GANGWAY_W * 0.5 + 0.06)), Vector3(C.GAP + 0.2, C.DOOR_H, 0.1), Color(0.1, 0.1, 0.11))
		_solid(Vector3(gx, top + 0.1, 0), Vector3(C.GAP + 0.1, 0.2, C.WIDTH))
		m.box(Vector3(gx, top + 0.1, 0), Vector3(C.GAP + 0.1, 0.2, C.WIDTH), ROOF.darkened(0.25))
	# A short overhang at the back so the last coach's ladder steps off onto something.
	var bx := C.coach_x(0) - C.COACH_L * 0.5 - 0.5
	_solid(Vector3(bx, top + 0.1, 0), Vector3(1.0, 0.2, C.WIDTH))
	m.box(Vector3(bx, top + 0.1, 0), Vector3(1.0, 0.2, C.WIDTH), ROOF.darkened(0.25))


## The strongbox's cage in the front coach: steel bars round a heavy box.
func _cage(m: _Mesh, glow: _Mesh) -> void:
	var p := C.cage_pos()
	cage = Node3D.new()
	cage.name = "Cage"
	add_child(cage)
	cage.position = p
	for k in 9:
		var a := float(k) / 8.0
		m.box(p + Vector3(-0.55 + a * 1.1, 0.75, -0.55), Vector3(0.035, 1.5, 0.035), STEEL.darkened(0.2))
		m.box(p + Vector3(-0.55 + a * 1.1, 0.75, 0.55), Vector3(0.035, 1.5, 0.035), STEEL.darkened(0.2))
		m.box(p + Vector3(0.55, 0.75, -0.55 + a * 1.1), Vector3(0.035, 1.5, 0.035), STEEL.darkened(0.2))
	m.box(p + Vector3(0, 1.5, 0), Vector3(1.15, 0.05, 1.15), STEEL.darkened(0.3))
	glow.box(p + Vector3(-0.56, 1.2, 0.0), Vector3(0.02, 0.1, 0.1), Color(0.2, 1.0, 0.4))   # the lock's lamp
	case_node = Node3D.new()
	case_node.name = "Strongbox"
	add_child(case_node)
	var sk := PartKit.new()   # D-1377: a riveted steel trunk with a brass band and a padlock
	if not PartKit.cached("train_strongbox"):
		TrainParts.strongbox(sk)
	sk.commit(case_node, "Look", 60.0, "train_strongbox")
	case_node.position = p


func _platform_collider() -> void:
	platform_body = StaticBody3D.new()
	platform_body.name = "Platform"
	add_child(platform_body)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var pb := LastTrainRules.platform_box(1)
	box.size = Vector3(pb.size.x, 0.4, pb.size.z)
	cs.shape = box
	cs.position = Vector3(0, C.FLOOR_Y - 0.2, pb.position.z + pb.size.z * 0.5 + 0.05)
	platform_body.add_child(cs)


func _bot_rails() -> void:
	for side in [1, -1]:
		var sb := StaticBody3D.new()
		sb.name = "BotRails%d" % side
		sb.collision_layer = 1 << (BOT_RAIL - 1)
		sb.collision_mask = 0
		add_child(sb)
		rails[side] = sb
		for i in C.COACHES:
			for dx in C.DOORS_X:
				var cs := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(C.DOOR_W, C.DOOR_H, 0.1)
				cs.shape = box
				cs.position = Vector3(C.coach_x(i) + dx, C.FLOOR_Y + C.DOOR_H * 0.5, side * (C.WIDTH * 0.5 - 0.04))
				sb.add_child(cs)


# ---------------------------------------------------------------- outside

func _track() -> void:
	var m := _Mesh.new()
	m.box(Vector3(0, -0.2, 0), Vector3(VIEW * 2.0, 0.4, 4.4), Color(0.16, 0.15, 0.14))   # ballast
	for rz in [-0.72, 0.72]:
		m.box(Vector3(0, 0.08, rz), Vector3(VIEW * 2.0, 0.14, 0.08), Color(0.5, 0.5, 0.52))
	m.box(Vector3(0, -0.3, 6.5), Vector3(VIEW * 2.0, 0.4, 4.4), Color(0.15, 0.14, 0.13))   # the other line
	for rz in [5.78, 7.22]:
		m.box(Vector3(0, -0.02, rz), Vector3(VIEW * 2.0, 0.14, 0.08), Color(0.45, 0.45, 0.47))
	m.box(Vector3(0, -1.2, 1.8), Vector3(VIEW * 2.0, 1.6, 15.6), Color(0.07, 0.07, 0.08))   # the embankment
	for wz in [C.ROOF_Y + 1.2]:
		for zz in [0.0, 6.5]:
			m.box(Vector3(0, wz, zz), Vector3(VIEW * 2.0, 0.02, 0.02), Color(0.2, 0.2, 0.2))   # overhead wire
	var mi := MeshInstance3D.new()
	mi.mesh = m.commit(false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# D-1414: concrete sleepers with clips and real overhead-line masts (the rail-side one turned to face its track).
	var sk := PartKit.new(false)
	TrainParts.sleeper(sk)
	var near := int(NEAR_SLEEPERS * 2.0 / SLEEPER)
	_sleepers = _multi(sk.mesh(), Color.WHITE, false, near, func(k: int) -> Transform3D:
		return Transform3D(Basis(), Vector3(-NEAR_SLEEPERS + k * SLEEPER, 0.02, 0)))
	_sleepers.material_override = null
	var sleeper := BoxMesh.new()
	sleeper.size = Vector3(0.26, 0.12, 2.5)
	var far_each := int((VIEW - NEAR_SLEEPERS) / SLEEPER)
	_sleepers_far = _multi(sleeper, Color(0.25, 0.22, 0.2), false, far_each * 2, func(k: int) -> Transform3D:
		var x := -VIEW + k * SLEEPER if k < far_each else NEAR_SLEEPERS + (k - far_each) * SLEEPER
		return Transform3D(Basis(), Vector3(x, 0.02, 0)))
	var mk := PartKit.new(false)
	TrainParts.ohle_mast(mk)
	_masts = _multi(mk.mesh(), Color.WHITE, false, int(VIEW * 2.0 / MAST_EVERY) * 2, func(k: int) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, 0.0 if k % 2 == 0 else PI), Vector3(-VIEW + int(k / 2.0) * MAST_EVERY, 3.0, -3.0 if k % 2 == 0 else 9.6)))
	_masts.material_override = null


## The city both sides (D-1583): 16 sections of 40 m, each one mesh, moved whole. It was ~2,000 window squares placed one
## by one every frame. The game server never looks out of the window, so it doesn't build it.
func _city() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in int(LOOP / TracksideParts.L):
		var mi := MeshInstance3D.new()
		mi.name = "City%d" % i
		mi.mesh = TracksideParts.section(i)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_sections.append(mi)


func _look(node_name: String, key: String, build: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	add_child(root)
	if DisplayServer.get_name() != "headless":
		var k := PartKit.new(false)
		if not PartKit.cached(key):
			build.call(k)
		k.commit(root, "Look", 0.0, key)
	return root


func _make_bridge() -> Node3D:
	var root := _look("Bridge", "lt_bridge", func(k: PartKit) -> void:
		TracksideParts.bridge(k, C.ROOF_Y + 1.05))            # a crouch fits under it, standing doesn't
	root.visible = false
	return root


## The tunnel: a lining 1 m long along x (scaled to its length), lamps every 9 m, a stone mouth at each end.
func _make_tunnel() -> Node3D:
	var clear := C.ROOF_Y + 0.75            # lie flat and it clears you; crouching doesn't
	var root := _look("Tunnel", "lt_tunnel", func(k: PartKit) -> void: TracksideParts.tunnel_lining(k, clear))
	for i in 2:
		var mouth := _look("TunnelMouth%d" % i, "lt_tunnel_mouth", func(k: PartKit) -> void: TracksideParts.tunnel_mouth(k, clear))
		mouth.rotation.y = PI if i == 0 else 0.0
		mouth.visible = false
		_mouths.append(mouth)
	var lamp := BoxMesh.new()
	lamp.size = Vector3(0.5, 0.09, 0.08)
	_tunnel_lamps = _multi(lamp, Color(1.0, 0.68, 0.34) * 1.6, true, 80, func(k: int) -> Transform3D:
		return Transform3D(Basis(), Vector3(4.0 + int(k / 2.0) * 9.0, 2.7, -3.55 if k % 2 == 0 else 3.55)))
	_tunnel_lamps.visible = false
	root.visible = false
	return root


## One station, turned onto whichever side the platform is (+z by default): TracksideParts.station, the payphone
## (rescues), a tea cart and the name on both boards.
func _make_station() -> Node3D:
	var pb := LastTrainRules.platform_box(1)
	var z0 := pb.position.z + 0.05
	var root := _look("Station", "lt_station", func(k: PartKit) -> void:
		TracksideParts.station(k, pb.size.x, z0, pb.size.z, C.FLOOR_Y)
		k.push(Transform3D(Basis(Vector3.UP, PI), Vector3(-13.0, C.FLOOR_Y, z0 + pb.size.z - 1.3)))
		HubParts.food_cart(k, "chai")
		k.pop())
	var m := _Mesh.new()
	var g := _Mesh.new()
	var phone := LastTrainRules.payphone_pos(1)
	m.box(phone + Vector3(0, 0.8, 0.35), Vector3(0.5, 1.6, 0.3), Color(0.12, 0.25, 0.5))
	m.box(phone + Vector3(0, 1.66, 0.25), Vector3(0.7, 0.08, 0.6), Color(0.1, 0.2, 0.42))
	m.box(phone + Vector3(-0.12, 1.15, 0.17), Vector3(0.07, 0.24, 0.07), Color(0.03, 0.03, 0.03))
	g.box(phone + Vector3(0, 1.4, 0.19), Vector3(0.36, 0.18, 0.02), Color(0.4, 0.7, 1.0))
	for part in [m.commit(false), g.commit(true)]:
		var mi := MeshInstance3D.new()
		mi.mesh = part
		root.add_child(mi)
	for s: float in [-1.0, 1.0]:
		var l := Label3D.new()
		l.font_size = 96
		l.pixel_size = 0.0042
		l.modulate = Color(0.02, 0.02, 0.02)
		l.outline_size = 0
		l.position = Vector3(s * pb.size.x * 0.3, C.FLOOR_Y + 2.25, z0 + pb.size.z - 1.35)
		l.rotation_degrees = Vector3(0, 180, 0)
		root.add_child(l)
		_station_labels.append(l)
	for x: float in [-26.0, -9.0, 9.0, 26.0]:
		var light := OmniLight3D.new()
		light.light_color = Color(0.85, 0.95, 1.0)
		light.light_energy = 2.0
		light.omni_range = 11.0
		light.position = Vector3(x, C.FLOOR_Y + 3.5, z0 + 2.4)
		root.add_child(light)
	root.visible = false
	return root


func _environment() -> void:
	var g: Node = get_node_or_null("/root/Graphics")
	env = NightKit.environment("humid haze", g.call("profile") if g else {})
	env.ambient_light_energy = 2.4
	env.tonemap_exposure = 1.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("8fa3e8")
	moon.light_energy = 0.3
	moon.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(moon)


# ---------------------------------------------------------------- helpers

func _multi(mesh: Mesh, color: Color, emissive: bool, count: int, place: Callable) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var base: Array[Transform3D] = []
	for k in count:
		var t: Transform3D = place.call(k)
		base.append(t)
		mm.set_instance_transform(k, t)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if emissive:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("base", base)
	add_child(mi)
	return mi


## Repeating things (sleepers, masts, lamps): shifted back by `off` within their spacing.
func _scroll(mi: MultiMeshInstance3D, off: float, _spacing: float) -> void:
	var base: Array = mi.get_meta("base")
	var mm := mi.multimesh
	for k in base.size():
		var t: Transform3D = base[k]
		t.origin.x -= off
		mm.set_instance_transform(k, t)


## Boxes with a colour each, merged into one mesh (one draw call).
class _Mesh:
	var st := SurfaceTool.new()
	var n := 0

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func box(center: Vector3, size: Vector3, color: Color) -> void:
		var b := BoxMesh.new()
		b.size = size
		st.set_color(color)
		var arr := b.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in idx:
			st.set_color(color)
			st.set_normal(ns[i])
			st.add_vertex(center + vs[i])
		n += 1

	func commit(emissive: bool) -> ArrayMesh:
		var mesh := st.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		if emissive:
			mat.emission_enabled = true
			mat.emission_energy_multiplier = 2.2
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			mat.roughness = 0.6
			mat.metallic = 0.15
		if mesh.get_surface_count() > 0:
			mesh.surface_set_material(0, mat)
		return mesh
