class_name Crowd
extends Node3D
## City life (SYS-W11, D-1164): ambient people walking a street, on the phone only (never on servers, never solid,
## never shootable: they can't be farmed and nobody can hurt them, AC1). They pick a spot (often a stall front),
## walk there at their own pace, browse a few seconds, and go on; about half carry an umbrella in the rain. They
## step around players and each other, and never stand in places the scene marks as kept clear (a fountain).
## `alarm(pos)` (gunfire, a crash) sends everyone near running out of the nearest end; they drift back later.
## Size by quality tier (D-65): Low 6, Medium 14, High 22. People far from the camera stop animating.
## They carry no name tag, which is how players tell them from real people in a social space.

const COUNT := {0: 6, 1: 14, 2: 22}
const WALK := Vector2(1.0, 1.45)        ## m/s range
const RUN := 4.2
const PERSONAL := 0.9                   ## m kept from players and each other
const ANIMATE_M := 35.0
const RETURN_S := Vector2(20.0, 40.0)   ## seconds before a frightened person comes back

var area := Rect2(-10, -22, 20, 44)     ## x / z where they walk
var exits: Array[Vector3] = []          ## the street's ends: where they leave and come back from
var keep_clear: Array = []              ## [[centre: Vector3, radius: float]]
var browse_spots: Array = []            ## [[pos: Vector3, facing yaw]] (stall fronts)
var avoid: Callable                     ## → Array of Vector3: real people to step around
var walkers: Array = []                 ## [{human, target, wait, speed, state: "walk"|"browse"|"fled", back_in}]
var _rng := RandomNumberGenerator.new()


## Adds `count` people (−1 = by quality tier). Same seed → same people in the same places.
func populate(seed_value: int, count := -1) -> void:
	_rng.seed = seed_value
	if count < 0:
		var g: Node = get_node_or_null("/root/Graphics")
		count = COUNT.get(int(g.get("tier")) if g else 1, 14)
	for i in count:
		var h := StandInHuman.new()
		h.driven = true
		var r := AvatarRecipe.random(_rng)
		r.apply_to(h)
		h.accent = h.jacket.darkened(0.3)             # no neon team strap on passers-by
		add_child(h)
		h.position = _free_point()
		h.rotation.y = _rng.randf_range(-PI, PI)
		if _rng.randf() < 0.5:
			h.add_child(_umbrella(_rng))
		walkers.append({"human": h, "target": h.position, "wait": _rng.randf_range(0.0, 4.0),
				"speed": _rng.randf_range(WALK.x, WALK.y), "state": "browse", "back_in": 0.0})


func _free_point() -> Vector3:
	for i in 20:
		var p := Vector3(_rng.randf_range(area.position.x, area.end.x), 0, _rng.randf_range(area.position.y, area.end.y))
		if not _in_kept_clear(p, 0.6):
			return p
	return Vector3(area.get_center().x, 0, area.get_center().y)


func _in_kept_clear(p: Vector3, margin: float) -> bool:
	for c: Array in keep_clear:
		if Vector2(p.x - c[0].x, p.z - c[0].z).length() < float(c[1]) + margin:
			return true
	return false


func _next_target(w: Dictionary) -> void:
	if not browse_spots.is_empty() and _rng.randf() < 0.45:
		var s: Array = browse_spots[_rng.randi() % browse_spots.size()]
		w.target = s[0] + Vector3(_rng.randf_range(-0.6, 0.6), 0, _rng.randf_range(-0.8, 0.8))
		w.face = float(s[1])
	else:
		w.target = _free_point()
		w.erase("face")
	w.state = "walk"


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var people: Array = avoid.call() if avoid.is_valid() else []
	for w: Dictionary in walkers:
		var h: StandInHuman = w.human
		if cam:
			h.animate = h.global_position.distance_to(cam.global_position) < ANIMATE_M
		match w.state:
			"fled":
				if not h.visible:
					w.back_in -= delta
					if w.back_in <= 0.0:
						h.global_position = exits[_rng.randi() % exits.size()] if not exits.is_empty() else _free_point()
						h.visible = true
						h.sprinting = false
						_next_target(w)
					continue
				if _step(h, w.target, RUN, delta, people):
					h.visible = false                  # out of the street
			"browse":
				w.wait -= delta
				if w.has("face"):
					h.rotation.y = lerp_angle(h.rotation.y, w.face, minf(delta * 4.0, 1.0))
				if w.wait <= 0.0:
					_next_target(w)
			"walk":
				if _step(h, w.target, w.speed, delta, people):
					w.state = "browse"
					w.wait = _rng.randf_range(2.0, 8.0)


## Moves one person toward `to`, around people and kept-clear places. True when there.
func _step(h: StandInHuman, to: Vector3, speed: float, delta: float, people: Array) -> bool:
	var p := h.global_position
	var flat := Vector3(to.x - p.x, 0, to.z - p.z)
	if flat.length() < 0.25:
		return true
	var dir := flat.normalized()
	var push := Vector3.ZERO
	var blocked := false
	for q: Vector3 in people:
		var d := Vector3(p.x - q.x, 0, p.z - q.z)
		var dist := d.length()
		if dist < PERSONAL * 1.6 and dist > 0.01:
			push += d / dist * (PERSONAL * 1.6 - dist) * 2.0
			if dist < PERSONAL and d.dot(dir) < 0.0:
				blocked = true                       # someone right in front: give way
	for c: Array in keep_clear:
		var d := Vector3(p.x - c[0].x, 0, p.z - c[0].z)
		var room := float(c[1]) + 0.7 - d.length()
		if room > -0.8 and d.length() > 0.01:
			push += d.normalized() * maxf(room + 0.8, 0.0) * 1.5
			push += Vector3(-d.z, 0, d.x).normalized() * signf(Vector3(-d.z, 0, d.x).dot(dir)) * 0.8   # go round
	var move := (dir + push).normalized() * speed * (0.25 if blocked else 1.0)
	h.global_position = p + move * delta
	if move.length() > 0.05:
		h.rotation.y = lerp_angle(h.rotation.y, atan2(-move.x, -move.z), minf(delta * 6.0, 1.0))
	return false


## Gunfire or a crash at `pos`: everyone within `radius` runs out of the street by the far exit and comes back later.
func alarm(pos: Vector3, radius := 30.0) -> int:
	var n := 0
	for w: Dictionary in walkers:
		var h: StandInHuman = w.human
		if not h.visible or h.global_position.distance_to(pos) > radius:
			continue
		var away := exits[0] if not exits.is_empty() else h.global_position + (h.global_position - pos).normalized() * 30.0
		var best := -INF
		for e: Vector3 in exits:
			var score := e.distance_to(pos) - e.distance_to(h.global_position) * 0.5
			if score > best:
				best = score
				away = e
		w.target = away
		w.state = "fled"
		w.back_in = _rng.randf_range(RETURN_S.x, RETURN_S.y)
		h.sprinting = true
		n += 1
	return n


## A black umbrella held over the right shoulder (canopy, ribs suggested by a darker rim, shaft).
static func _umbrella(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.name = "Umbrella"
	var colours := [Color(0.04, 0.04, 0.05), Color(0.05, 0.08, 0.16), Color(0.25, 0.05, 0.06), Color(0.06, 0.12, 0.08)]
	var m := StandardMaterial3D.new()
	m.albedo_color = colours[rng.randi() % colours.size()]
	m.roughness = 0.25                       # wet fabric shines under the bulbs
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = _umbrella_mesh()
	mi.material_override = m
	mi.position = Vector3(0.16, 1.12, 0.02)
	mi.rotation.z = -0.12
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return root


static var _umbrella_made: ArrayMesh

## Canopy, ferrule, shaft and hooked handle in one mesh, so one draw (D-1613: they were two). Eight panels, pulled in
## between the ribs along the edge. Origin at the hand.
static func _umbrella_mesh() -> ArrayMesh:
	if _umbrella_made:
		return _umbrella_made
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(a: float, u: float) -> Vector3:
		var bay := absf(sin(a * 4.0))                    # 0 on a rib … 1 mid panel
		var r := 0.54 * u * (1.0 - 0.07 * bay * u)
		return Vector3(cos(a) * r, 0.98 - 0.23 * u * u + 0.02 * bay * u * u, sin(a) * r)
	for i in 32:
		for k in 3:
			var a0 := TAU * i / 32.0
			var a1 := TAU * (i + 1) / 32.0
			var q := [at.call(a0, k / 3.0), at.call(a1, k / 3.0), at.call(a1, (k + 1) / 3.0), at.call(a0, (k + 1) / 3.0)]
			for v: int in ([0, 1, 2, 0, 2, 3] if k > 0 else [0, 2, 3]):
				st.add_vertex(q[v])
	var rod := func(a: Vector3, b: Vector3, r: float) -> void:
		var up := (b - a).normalized()
		var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized() * r
		var z := up.cross(x)
		for i in 5:
			var d0 := x * cos(TAU * i / 5.0) + z * sin(TAU * i / 5.0)
			var d1 := x * cos(TAU * (i + 1) / 5.0) + z * sin(TAU * (i + 1) / 5.0)
			for v: Vector3 in [a + d0, b + d0, b + d1, a + d0, b + d1, a + d1]:
				st.add_vertex(v)
	rod.call(Vector3(0, 0.0, 0), Vector3(0, 1.03, 0), 0.008)
	var last := Vector3.ZERO
	for i in 6:
		var a := PI * (i + 1) / 6.0
		var p := Vector3(0.035 - 0.035 * cos(a), -0.04 * sin(a) - 0.03, 0)
		rod.call(last, p, 0.012)
		last = p
	st.generate_normals()
	_umbrella_made = st.commit()
	return _umbrella_made
