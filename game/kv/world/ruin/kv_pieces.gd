class_name KvPieces
extends Node3D
## Things that fall apart with weight (K-29): each shape is one drawing, however many of it lie about. They're made while the
## game loads and only let go later, so the moment something breaks costs nothing. They tumble, hit, slap down flat, lie on
## each other and stay. The engine's own bodies tremble for ever when they're as thin as a board and there are only 30 steps a
## second, so the few rules are written out here: one or two rays for each piece and step, and none once it lies.

signal hit(speed: float, at: Vector3)     ## metres a second, where (in metres of this node)

const NOWHERE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
const G := 9.8
const SLAP := 26.0                        ## rad/s²: how fast something that stands on its edge falls over
const NEAR := 0.34                        ## m: pieces that close lie on each other

class Piece:
	var place := 0                        ## which of its drawing's copies
	var drawn: MultiMesh
	var half := Vector3.ONE
	var at := Transform3D.IDENTITY        ## in the lane
	var was := Transform3D.IDENTITY
	var speed := Vector3.ZERO
	var spin := Vector3.ZERO
	var tilt := Vector3.UP                ## the way its flat side will look when it lies
	var free := false
	var lies := false
	var touched := false
	var over := 0.0                       ## rad/s with which it falls over
	var under := 0.0                      ## m of other pieces below it

var all: Array[Piece] = []
var _drawn := {}                          ## mesh → MultiMeshInstance3D
var _push := Vector3.ZERO                 ## wind on whatever flies
var _push_s := 0.0
var coloured := false                     ## each piece has a colour of its own: paint() (K-33). Say so before the first lay()
var seed_ := 1                            ## the same fall every time
var _rng := RandomNumberGenerator.new()


## A piece that isn't there yet, or already is (`seen`). `box`: its size. Returns its number.
func lay(mesh: Mesh, box: Vector3, where_: Transform3D, seen := false) -> int:
	if not _drawn.has(mesh):
		var d := MultiMeshInstance3D.new()
		d.multimesh = MultiMesh.new()
		d.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		d.multimesh.use_colors = coloured
		d.multimesh.mesh = mesh
		d.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # _process() goes between two steps itself
		d.custom_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 8, 18))
		d.set_meta("list", [])
		add_child(d)
		_drawn[mesh] = d
	var d: MultiMeshInstance3D = _drawn[mesh]
	var p := Piece.new()
	p.half = box * 0.5
	p.at = where_
	p.drawn = d.multimesh
	var list: Array = d.get_meta("list")
	p.place = list.size()
	list.append(where_ if seen else NOWHERE)
	d.multimesh.instance_count = list.size()               # making room forgets what was there
	for i in list.size():
		d.multimesh.set_instance_transform(i, list[i])
		if coloured:
			d.multimesh.set_instance_color(i, Color.WHITE)
	d.visible = d.visible and list.size() > 1 or seen      # nothing is drawn before one of them is somewhere (K-65)
	all.append(p)
	return all.size() - 1


## Moves a piece that isn't free yet: a sheet that flaps, a beam that sags. In metres of this node, as everything here.
func hold(i: int, where_: Transform3D) -> void:
	var p := all[i]
	if not p.free:
		p.at = where_
		p.drawn.set_instance_transform(p.place, where_)
		_there(p)


func let_go(i: int, speed: Vector3, spin := Vector3.ZERO) -> void:
	var p := all[i]
	if p.free:
		return
	p.free = true
	_there(p)
	p.at = global_transform * p.at
	p.was = p.at
	p.speed = global_basis * speed
	p.spin = global_basis * spin
	set_physics_process(true)
	set_process(true)


func _there(p: Piece) -> void:
	if p.at == NOWHERE:
		return
	for d: MultiMeshInstance3D in _drawn.values():
		if d.multimesh == p.drawn:
			d.visible = true


func paint(i: int, c: Color) -> void:
	all[i].drawn.set_instance_color(all[i].place, c)


## Out of sight again, to be let go somewhere else later (K-33). In metres of this node.
func take_back(i: int, where_ := NOWHERE) -> void:
	var p := all[i]
	p.free = false
	p.lies = false
	p.touched = false
	p.over = 0.0
	p.under = 0.0
	p.at = where_
	p.drawn.set_instance_transform(p.place, where_)


func is_free(i: int) -> bool:
	return all[i].free


func where(i: int) -> Transform3D:
	return global_transform.affine_inverse() * all[i].at if all[i].free else all[i].at


## Wind that drags at what flies, for `s` seconds.
func blow(force: Vector3, s: float) -> void:
	_push = global_basis * force
	_push_s = s


func resting() -> bool:
	return not is_physics_processing()


func _ready() -> void:
	_rng.seed = seed_
	set_physics_process(all.any(func(p: Piece) -> bool: return p.free))
	set_process(is_physics_processing())


func _process(_dt: float) -> void:
	var k := Engine.get_physics_interpolation_fraction()
	var back := global_transform.affine_inverse()
	var last := not is_physics_processing()
	for p in all:
		if p.free and (last or p.was != p.at):
			p.drawn.set_instance_transform(p.place, back * (p.at if last else p.was.interpolate_with(p.at, k)))
	if last:
		set_process(false)


func _physics_process(dt: float) -> void:
	_push_s -= dt
	var space := get_world_3d().direct_space_state
	var awake := false
	for p in all:
		if p.free:
			p.was = p.at
			if not p.lies:
				_step(p, dt, space)
				awake = true
	if not awake:
		set_physics_process(false)


## How far a box reaches along `n` from its middle.
static func _reach(p: Piece, n: Vector3) -> float:
	return absf(p.at.basis.x.dot(n)) * p.half.x + absf(p.at.basis.y.dot(n)) * p.half.y + absf(p.at.basis.z.dot(n)) * p.half.z


func _step(p: Piece, dt: float, space: PhysicsDirectSpaceState3D) -> void:
	p.speed.y -= G * dt
	if _push_s > 0.0 and not p.touched:
		p.speed += _push * dt
	p.speed *= 1.0 - 0.12 * dt
	var pos := p.at.origin
	var flat := Vector3(p.speed.x, 0, p.speed.z) * dt
	if flat.length() > 0.004:                              # a wall?
		var way := flat.normalized()
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos, pos + flat + way * minf(_reach(p, way), 0.3), 1))
		if wall and wall.normal.y < 0.5:
			var into: float = p.speed.dot(wall.normal)
			if into < 0.0:
				p.speed -= wall.normal * into * 1.25
				p.spin *= 0.6
				if into < -1.2:
					hit.emit(-into * 0.7, global_transform.affine_inverse() * pos)
			flat = Vector3.ZERO
	pos += flat + Vector3(0, p.speed.y * dt, 0)
	if p.spin.length() > 0.01 and not (p.touched and p.over > 0.0):
		p.at.basis = Basis(p.spin.normalized(), p.spin.length() * dt) * p.at.basis
	var up := Vector3.UP
	var low := _reach(p, up)
	var below := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(pos.x, maxf(pos.y, p.at.origin.y) + 0.12, pos.z), pos - Vector3(0, low + 0.05, 0), 1))
	if below and below.normal.y > 0.5 and pos.y - low - p.under <= below.position.y:
		up = below.normal
		var blow_ := -p.speed.y
		if not p.touched:
			p.touched = true
			for q in all:                                  # who lies here already?
				if q.lies and Vector2(q.at.origin.x - pos.x, q.at.origin.z - pos.z).length() < NEAR:
					p.under = minf(p.under + _thin(q) * 0.8, 0.24)
			var lean := 0.02 + minf(p.under * 1.6, 0.22)
			p.tilt = (up + Vector3(_rng.randf_range(-lean, lean), 0, _rng.randf_range(-lean, lean))).normalized()
		if blow_ > 0.8:
			hit.emit(blow_, global_transform.affine_inverse() * pos)
			p.speed = Vector3(p.speed.x * 0.62, blow_ * 0.20, p.speed.z * 0.62)
			p.spin = p.spin * 0.5 + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1, 1)) * blow_ * 0.7
		else:
			p.speed.y = 0.0
			p.speed.x *= exp(-7.0 * dt)
			p.speed.z *= exp(-7.0 * dt)
			_slap(p, dt)
		pos.y = below.position.y + _reach(p, Vector3.UP) + p.under * 0.9
		if p.over < 0.0 and Vector2(p.speed.x, p.speed.z).length() < 0.05:
			p.lies = true
	elif pos.y < -20.0:
		p.lies = true
	p.at.origin = pos


## Falls over onto its flat side, faster and faster. `over` is below zero once it lies.
func _slap(p: Piece, dt: float) -> void:
	var axis := 0
	for k in 3:
		if p.half[k] < p.half[axis]:
			axis = k
	var n: Vector3 = p.at.basis[axis].normalized()
	var goal := p.tilt if n.dot(p.tilt) >= 0.0 else -p.tilt
	var angle := n.angle_to(goal)
	if angle < 0.004:
		p.over = -1.0
		return
	p.over = maxf(p.over, 0.15) + SLAP * maxf(sin(angle), 0.12) * dt
	var turn := n.cross(goal)
	if turn.length() < 0.0001:
		turn = p.at.basis[(axis + 1) % 3]
	var step_ := minf(p.over * dt, angle)
	p.at.basis = (Basis(turn.normalized(), step_) * p.at.basis).orthonormalized()
	if step_ >= angle and p.over > 2.0:                    # the slap itself
		hit.emit(p.over * 0.4, global_transform.affine_inverse() * p.at.origin)
	if step_ >= angle:
		p.over = -1.0


static func _thin(p: Piece) -> float:
	return minf(p.half.x, minf(p.half.y, p.half.z)) * 2.0
