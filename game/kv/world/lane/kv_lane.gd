class_name KvLane
extends Node3D
## The first lane in grey (K-04): blocks to look at and to walk on, and its marks. Nothing here is beautiful on purpose.
##   var lane := KvLane.new(); add_child(lane)     lane.plan, lane.marks

## Houses you enter are warm, fronts are cool, everything else is plain.
const OUTSIDE := 1 << 11                ## the drawing layer of street and yards: the lights in the boat hall leave it out
const COLOURS := {"ground": Color(0.42, 0.43, 0.42), "neighbours": Color(0.25, 0.26, 0.28), "way": Color(0.95, 0.75, 0.3), "burnt": Color(0.4, 0.36, 0.34), "godown": Color(0.45, 0.5, 0.48)}
const ENTER := Color(0.72, 0.6, 0.46)
const FRONT := Color(0.46, 0.55, 0.62)
## 0–7 are the corners of a block, each bottom and top.
const FACES := [[1, 3, 5, 7], [6, 4, 2, 0], [0, 2, 3, 1], [2, 4, 5, 3], [4, 6, 7, 5], [6, 0, 1, 7]]
const WARM := Color(1.0, 0.8, 0.5)
const GROUNDS := ["ground", "quarter ground"]
const PIECE := 24                      ## metres of ground in one mesh: the engine gives each mesh only 8 lamps

signal planned(plan: KvLanePlan)       ## it is known where everything stands, nothing is built yet: helpers can begin

var plan: KvLanePlan
var marks: KvMarks
var quarter := false                   ## with the port quarter (chapter 63), from level 6 on
var ship := ""                          ## the stranded ship: "none", "comes", "lies". "": as it is on this level (KvShipPlan)
var last := "boat"                      ## which shelter is tonight's last: "boat", "ferry" or "ship"
var solid := true                      ## with bodies to walk on
var lamps := true
var dressed := false                   ## with real surfaces instead of grey
var dress: KvLaneDress
var lamp_nodes: Array[OmniLight3D] = []
var lights: KvLamps                    ## every lamp and its wire, when dressed (K-16)
var line: KvTramLine                   ## only when dressed. Give it the night's clock: line.minute
var machines: Array[KvMachine] = []    ## what stands about: hand carts, bicycles
static var _sticks_out := {}
var houses := {}                       ## id → KvHouse, when dressed: what you see of it. Bodies touch the plan's blocks
var doors: KvDoors                     ## leaves that open for people (D-1827)
var room: KvRoom                       ## 3-A, when dressed
var roofs: KvRoofs                     ## aerials, pipes, ladders, the plank, your dry corner, when dressed (K-18)
var clocks: KvClocks                   ## Baba Kale's sixty, when dressed (K-20)
var court: KvCourt                     ## Farid's tarpaulin and fire, when dressed (K-20)
var telephone: KvTelephone             ## in the stair hall of N3, when dressed (K-20)
var bare := false                       ## without the cover of O-4: the older nights, where strangers walk close to the walls
var street_things: KvStreetThings        ## what one hides behind, in the lane and in the port (O-4)
var quarter_look: KvQuarterLook          ## houses, quay and cranes of the port quarter, when dressed (K-37)
var wide_look: KvGroundLook             ## the big island's ground (chapter 70), when the plan has one
var back_rows: KvBackRows                ## the lane's neighbours as the hills see them, and the tram's sheds
var port_far: KvPortFar                  ## the whole port from the hills, in two draws
var towns: KvTownsLook                 ## … and its five streets with houses to fight in (K-55)
var growth: KvGrowth                   ## … and what grows on it
var passers: KvPassers                ## strangers who come and go, when dressed (K-26). Off until somebody says passers.on = true
var _lit := ""                         ## the house whose own lamps burn: the one you're in or stand before
var _house_lamps: Array[OmniLight3D] = []
var bulb := 1.0                        ## 0…1: how much power the bulbs of the house you're in get

const LIT := 5.0                       ## m from a house at which its own lamps are among the real ones
const STILL_BLOCKS := ["tarpaulin", "bamboo", "mat"]       ## of a house's blocks, those that no house maker makes


func _ready() -> void:
	name = "Lane"
	plan = KvLanePlan.make(quarter, last, ship if ship != "" else KvShipPlan.tonight(KvSurviveNight.level))
	if bare:
		plan.without_cover()
	planned.emit(plan)
	var wedges: Array[PackedVector3Array] = []
	var ramps := WorkerThreadPool.add_task(func() -> void: wedges.append_array(KvRamps.of(plan)), true, "ramps") if solid else -1
	marks = KvMarks.from_json(plan.marks)
	for p in marks.problems:
		push_error(p)
	if dressed and quarter and not KvQuarterLook.off:
		quarter_look = KvQuarterLook.new()
		quarter_look.begin(self)
	if dressed:
		dress = KvLaneDress.new(self)
		street_things = KvStreetThings.new()
		street_things.begin(self)
	var groups := {}
	for b in plan.blocks:
		if not groups.has(b.group):
			groups[b.group] = []
		groups[b.group].append(b)
	for g: String in groups:
		_show(g, groups[g])
	if plan.wide:
		if solid:
			add_child(plan.wide.body())
			add_child(KvGrowth.bodies())
			add_child(KvLandCover.bodies())
			KvLandCover.hiding()                       # reckoned now, not in the first fight
		if dressed:
			wide_look = KvGroundLook.new()
			add_child(wide_look)
			growth = KvGrowth.new()
			growth.ground = plan.level
			add_child(growth)
			towns = KvTownsLook.new()
			add_child(towns)
	if dressed:
		for id: String in plan.told:
			_house(id)
		if houses.has(KvRoom.HOUSE):
			room = KvRoom.make(houses[KvRoom.HOUSE])
		_machines()
		_picture_level(Graphics.tier)
		Graphics.tier_changed.connect(_picture_level)
		KvSeen.level = plan.level if quarter else Callable()
		KvSeen.rooms.assign(houses.values().map(func(h: KvHouse) -> Rect2: return h.ground()))
		KvSeen.spaces.clear()
		for id: String in houses:
			KvSeen.spaces.append_array((houses[id] as KvHouse).spaces(id))
		look_from(Vector3(0, 4, 0))
	if street_things:
		street_things.finish()
		add_child(street_things)
	if quarter_look:
		quarter_look.setup(self)
		add_child(quarter_look)
		if plan.wide:
			back_rows = KvBackRows.new()
			back_rows.setup(self)
			add_child(back_rows)
			port_far = KvPortFar.new()
			port_far.ground = plan.level
			port_far.setup([quarter_look, street_things, get_node("quarter ground")] as Array[Node])
			port_far.rows = back_rows
			add_child(port_far)
	if dressed:
		var shade := KvPortShade.new()
		var own: Array[Node] = []
		if quarter_look:
			own.assign([quarter_look.yard, quarter_look.halls] + quarter_look.houses.values())
		if back_rows:
			own.append(back_rows)
		shade.setup(plan, own, houses)
		add_child(shade)
		roofs = KvRoofs.new()
		roofs.setup(self)
		add_child(roofs)
		clocks = KvClocks.new()
		court = KvCourt.new()
		telephone = KvTelephone.new()
		passers = KvPassers.new()
		for n: Node in [clocks, court, telephone, passers]:
			n.setup(self)
			add_child(n)
	else:
		for h in plan.holds:
			_hold(h)
	doors = KvDoors.new()
	doors.setup(self)
	add_child(doors)
	if solid:
		WorkerThreadPool.wait_for_task_completion(ramps)
		_ramps(wedges)
	if lamps:
		_lamps()


## The houses draw as much as the picture setting of the phone allows.
func _picture_level(tier: int) -> void:
	KvHouse.level = ["weak", "middle", "strong"][clampi(tier, 0, 2)]


func _show(group: String, list: Array) -> void:
	var body := StaticBody3D.new()
	body.name = group
	body.set_meta("blocks", list)                 # shape number → block, for steps and bullets
	body.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)      # bodies and feet; ramps are for bodies only
	for b: KvLanePlan.Block in list:
		if solid:
			var s := CollisionShape3D.new()
			if b.leans():
				var hull := ConvexPolygonShape3D.new()
				hull.points = b.corners()
				s.shape = hull
			else:
				var box := BoxShape3D.new()
				box.size = b.hi - b.lo
				s.shape = box
				s.position = (b.lo + b.hi) * 0.5
			body.add_child(s)
	add_child(body)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/kv/world/lane/kv_lane_grey.gdshader")
	mat.set_shader_parameter("colour", COLOURS.get(group, ENTER if plan.plot(group).get("enter", false) else FRONT))
	var tiles: Array[Vector2i] = [Vector2i.ZERO]
	if group in GROUNDS:
		tiles.clear()
		for x in range(-24 if group == "ground" else -72, 144, PIECE):
			for z in [0] if group == "ground" else range(0, 240, PIECE):
				tiles.append(Vector2i(x, z))
	for t in tiles:
		var part := list
		if dressed and plan.told.has(group):
			part = list.filter(func(b: KvLanePlan.Block) -> bool: return b.name in STILL_BLOCKS)
		if group in GROUNDS:
			part = list.map(func(b: KvLanePlan.Block) -> KvLanePlan.Block: return _cut(b, t.x, t.x + PIECE)).filter(func(b: KvLanePlan.Block) -> bool: return b != null)
		if group == GROUNDS[1]:
			part = part.map(func(b: KvLanePlan.Block) -> KvLanePlan.Block: return _cut_z(b, t.y, t.y + PIECE)).filter(func(b: KvLanePlan.Block) -> bool: return b != null)
		if dressed:
			part = _made(part)
		if dressed and quarter:
			part = part.filter(func(b: KvLanePlan.Block) -> bool: return not KvQuarterLook.covers(b) and not (plan.wide and KvBackRows.ours(b)))
		if dressed and (group == "street things" or plan.wide and group.begins_with("street ") and KvTowns.owns(group.trim_prefix("street "))):      # they have looks of their own
			continue
		if part.is_empty():
			continue
		var m := MeshInstance3D.new()
		m.set_meta("group", group)
		if group in GROUNDS:
			m.layers = OUTSIDE
		m.mesh = dress.mesh(part) if dressed else _mesh(part)
		if not dressed:
			m.material_override = mat
		body.add_child(m)


## Blocks that a machine stands in for aren't drawn, and the walls at both ends of the tram street leave its gates open.
func _made(list: Array) -> Array:
	var out := []
	var gap := KvTramLine.opening()
	for b: KvLanePlan.Block in list:
		if b.name == "hand cart" or b.name in KvRoofs.STANDS_IN or b.name in KvCourt.STANDS_IN or KvCoverThings.covers(b):
			continue
		if b.name == "tram street end":
			out.append(_cut(b, -INF, gap.x))
			out.append(_cut(b, gap.y, INF))
		else:
			out.append(b)
	return out


## The tram line at the top, three hand carts at their stand, two bicycles (K-23).
func _machines() -> void:
	line = KvTramLine.new()
	line.setup(self)
	add_child(line)
	var n := 0
	for b in plan.blocks:
		if b.name == "hand cart":
			var c := KvMachine.make("hand_cart", "far")
			c.position = Vector3((b.lo.x + b.hi.x) * 0.5, plan.street((b.lo.x + b.hi.x) * 0.5), b.lo.z + 0.95)
			c.rotation.y = [0.02, -0.05, 0.03][n % 3]
			if n % 3 != 1:                                   # two are empty: their cloths lie at home
				c.show_part("cloth", false)
			if n % 3 == 2:
				c.move("tail_board", 1.0)
			_stand(c)
			n += 1
	for q: Array in [[Vector3(122.3, 0, -5.3), PI / 2 + 0.1, 0.0, 0.6], [Vector3(102.0, 0, 4.12), -PI / 2, 0.13, 0.35]]:
		var c := KvMachine.make("bicycle", "far")
		c.position = Vector3(q[0].x, plan.level(q[0].x, q[0].z), q[0].z)
		c.rotation = Vector3(0, q[1], 0)
		c.rotate_object_local(Vector3.BACK, q[2])            # it leans
		c.move("fork", q[3])
		c.move("stand", 0.0 if q[2] == 0.0 else 1.0)
		_stand(c)



func _stand(c: KvMachine) -> void:
	c.look.visibility_range_end = 46.0
	var shade := MeshInstance3D.new()                       # the simplest shape throws the shadow, whatever one sees of it (K-65)
	shade.mesh = c.look.mesh
	shade.skin = c.look.skin
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.visibility_range_end = 46.0
	c.skeleton.add_child(shade)
	shade.skeleton = NodePath("..")
	c.look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	c.wet(0.9)
	machines.append(c)


## The house as it looks. It stands on the plot, seen from the lane, and south houses are turned round.
func _house(id: String) -> void:
	var h := plan.plot(id)
	var house := KvHouse.read(KvLanePlan.HOUSES + id)
	if house == null:
		return
	house.position = KvLanePlan.in_lane(h, 0, 0, 0)
	house.rotation.y = 0.0 if h.side == "N" else PI
	house.shine(1.0, 0.5)
	add_child(house)
	houses[id] = house
	if _sticks_out.is_empty():
		_sticks_out = JSON.parse_string(FileAccess.get_file_as_string("res://game/kv/world/lane/eye_blocks.json"))
	var body := StaticBody3D.new()               # shutters, awnings, open doors: only the camera feels them
	body.name = "for the eye"
	body.collision_layer = KvEye.LAYER
	body.collision_mask = 0
	for b: Array in _sticks_out.get(id, []):
		var s := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var lo := Vector3(b[0], b[1], b[2])
		var hi := Vector3(b[3], b[4], b[5])
		if _in_a_door(id, AABB(lo, hi - lo)):  # there hangs a real leaf now (KvDoors), and people walk through
			s.free()
			continue
		box.size = hi - lo
		s.shape = box
		s.position = (lo + hi) * 0.5
		body.add_child(s)
	for p in panes(house.told.blocks):         # and the open windows: it doesn't slip over a counter into a shop (D-1823)
		var s := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = p.size
		s.shape = box
		s.position = p.get_center()
		body.add_child(s)
	house.add_child(body)


## Is more than half of this inside the opening of a door?
func _in_a_door(id: String, it: AABB) -> bool:
	for q: Dictionary in plan.told.get(id, {}).get("doors", []):
		var side := Vector3(0.25, 0, float(q.wide) * 0.5 + 0.05) if absf(float(q.out[0])) > 0.5 else Vector3(float(q.wide) * 0.5 + 0.05, 0, 0.25)
		var at := Vector3(q.at[0], q.at[1], q.at[2])
		if AABB(at - side, side * 2.0 + Vector3(0, float(q.high) + 0.5, 0)).intersection(it).get_volume() > it.get_volume() * 0.5:
			return true
	return false


## The openings of a front wall with something below them to stand behind: counters and windows, not doors.
static func panes(blocks: Array) -> Array[AABB]:
	var wall := blocks.filter(func(b: Array) -> bool: return b[6] == 0.0 and b[5] >= -0.35 and b[5] < 0.0 and b[4] > 0.3 and b[3] < 3.0)
	var xs := {}
	for b: Array in wall:
		xs[b[1]] = true
		xs[b[2]] = true
	var at := xs.keys()
	at.sort()
	var out: Array[AABB] = []
	for i in at.size() - 1:
		var x: float = (at[i] + at[i + 1]) * 0.5
		var here := wall.filter(func(b: Array) -> bool: return b[1] < x and b[2] > x)
		var top := 0.0
		for n in here.size():                    # how high the wall stands from the ground without a gap
			for b: Array in here:
				if b[3] <= top + 0.02:
					top = maxf(top, b[4])
		if top < 0.5 or top > 1.6:
			continue
		var over := 3.0
		for b: Array in here:
			if b[3] > top + 0.02:
				over = minf(over, b[3])
		out.append(AABB(Vector3(at[i], top, -0.16), Vector3(at[i + 1] - at[i], over - top, 0.06)))
	return out


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and not houses.is_empty():
		look_from(cam.global_position)


## Every house shows what somebody at `eye` can see of it.
func look_from(eye: Vector3) -> void:
	if wide_look:
		wide_look.see(eye)
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		towns.look_from(eye, clampi(Graphics.tier, 0, 2))
		growth.see(eye, Vector2(-cam.global_basis.z.x, -cam.global_basis.z.z) if cam else Vector2.ZERO)
	for c in machines:
		var gap := eye.distance_to(c.position)
		c.set_level_once("near" if gap < [0.0, 2.5, 5.0][clampi(Graphics.tier, 0, 2)] else "middle" if gap < 14.0 else "far")
	var near := ""
	var least := LIT
	var seen := KvSeen.from(eye, plan.level) if plan.wide or quarter else -1
	for id: String in houses:
		var house: KvHouse = houses[id]
		var at := house.to_local(eye) if house.is_inside_tree() else house.transform.affine_inverse() * eye
		house.look_from(at)
		if room and id == KvRoom.HOUSE:
			room.look_from(at)
		var out := house.away(at)
		if out > 0.0:
			house.leave_rooms(seen, id)
		if out < least - (0.0 if id == _lit else 0.4):     # it doesn't go to and fro between two houses
			least = out
			near = id
	if street_things and not street_things.pieces.is_empty() and not (port_far and port_far.far):
		street_things.look_from(eye, clampi(Graphics.tier, 0, 2))
	if port_far:
		port_far.see(eye)
		back_rows.look_from(eye, clampi(Graphics.tier, 0, 2))
	if quarter_look and quarter_look.quay and not (port_far and port_far.far):      # built already
		quarter_look.look_from(eye)
	if roofs:
		roofs.look_from(eye)
	if clocks:
		clocks.look_from(eye)
		court.look_from(eye)
		telephone.look_from(eye)
	if lamps:
		_light_house(near)


## The lamps of this house join those of the lane: KvLamps chooses.
func _light_house(id: String) -> void:
	if id == _lit or lights == null:
		return
	_lit = id
	for o in _house_lamps:
		o.queue_free()
	_house_lamps.clear()
	if id != "":
		_house_lamps.assign((houses[id] as KvHouse).lights(0))
	lights.enter(_house_lamps)
	lights._show_houses()


static func _mesh(list: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for b: KvLanePlan.Block in list:
		var c := b.corners()
		for f: Array in FACES:
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(c[f[i]])
	st.generate_normals()
	return st.commit()


## The part of a block between two z. Only for blocks that don't lean along z.
static func _cut_z(b: KvLanePlan.Block, z0: float, z1: float) -> KvLanePlan.Block:
	if b.hi.z <= z0 or b.lo.z >= z1:
		return null
	var c := KvLanePlan.Block.new()
	c.name = b.name
	c.group = b.group
	c.lo = Vector3(b.lo.x, b.lo.y, maxf(b.lo.z, z0))
	c.hi = Vector3(b.hi.x, b.hi.y, minf(b.hi.z, z1))
	c.dx = b.dx
	c.flat = b.flat
	return c


## The part of a block between two x. Null: nothing of it lies there.
static func _cut(b: KvLanePlan.Block, x0: float, x1: float) -> KvLanePlan.Block:
	var lo := maxf(b.lo.x, x0)
	var hi := minf(b.hi.x, x1)
	if hi - lo < 0.001:
		return null
	var c := KvLanePlan.Block.new()
	c.name = b.name
	c.group = b.group
	c.dx = b.dx
	c.dz = b.dz
	c.flat = b.flat
	c.lo = Vector3(lo, b.bottom(lo, b.lo.z), b.lo.z)
	c.hi = Vector3(hi, b.top(lo, b.lo.z), b.hi.z)
	return c


## Inside a house, below its roof? (The lane's own plan, not a ray: also right before the bodies are there.)
func under_roof(p: Vector3) -> bool:
	for h: Dictionary in plan.data.plots:
		if p.x > h.x0 and p.x < h.x1 and p.y < h.roof + 0.1:
			var deep := -p.z - KvLanePlan.HALF if h.side == "N" else p.z - KvLanePlan.HALF
			if deep > 0.0 and deep < h.depth:
				return true
	if p.x > 78.3 and p.x < 95.7 and p.z > KvLanePlan.HALF + 2.0 and p.z < KvLanePlan.HALF + 13.7 and p.y < plan.street(87) + KvLanePlan.HALL_HIGH + 0.1:
		return true                          # the boat hall
	for m: Dictionary in plan.marks:         # dry corners lie outside the houses
		if m.mark.kind == "dry":
			var gap := p - Vector3(m.at[0], m.at[1], m.at[2])
			var out := Vector3(m.out[0], m.out[1], m.out[2])
			if gap.y > -0.2 and gap.y < 2.15 and absf(gap.dot(out)) < m.mark.depth * 0.5 and absf(gap.dot(out.cross(Vector3.UP))) < m.mark.width * 0.5:
				return true
	return false


## Bodies slide up a stair on these, feet never see them.
func _ramps(wedges: Array[PackedVector3Array]) -> void:
	var body := StaticBody3D.new()
	body.name = "ramps"
	for points in wedges:
		if plan.ship == "comes" and points[0].x > -19.0 and points[0].x < -16.0 and points[0].z > 158.0 and points[0].z < 165.0:
			continue                                             # KvShip brings it with the ship
		var s := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		s.shape = hull
		body.add_child(s)
	add_child(body)


## A pipe, or a ladder with rungs.
func _hold(h: Dictionary) -> void:
	var tall: float = h.b.y - h.a.y
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.75, 0.3)
	var parts: Array[AABB] = []
	if h.wide < 0.2:
		parts.append(AABB(Vector3(-0.05, 0, -0.05), Vector3(0.1, tall, 0.1)))
	else:
		var along := Vector3(1, 0, 0) if h.a.z < 0 else Vector3(0, 0, 1)
		for s: float in [-0.5, 0.5]:
			parts.append(AABB(along * h.wide * s - Vector3(0.02, 0, 0.02), Vector3(0.04, tall, 0.04)))
		for i in int(tall / 0.28):
			parts.append(AABB(-along * h.wide * 0.5 + Vector3(-0.012, 0.25 + i * 0.28, -0.012), along * h.wide + Vector3(0.024, 0.024, 0.024)))
	for a in parts:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = a.size
		m.mesh = box
		m.material_override = mat
		m.position = h.a + a.position + a.size * 0.5
		add_child(m)


## Grey people of 1.7 m where the plan says somebody works, to judge sizes by.
func people() -> void:
	for m in marks.all:
		if m.data.kind != "life":
			continue
		var c := CapsuleMesh.new()
		c.radius = 0.2
		c.height = 1.7
		var i := MeshInstance3D.new()
		i.mesh = c
		i.position = m.at.origin + Vector3(0, 0.85, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.75, 0.3, 0.25)
		i.material_override = mat
		add_child(i)


## The grey lane has plain lamps at the places of the plan, only so that one can see.
func _lamps() -> void:
	if dressed:
		lights = KvLamps.new()
		lights.setup(self)
		add_child(lights)
		if towns:
			towns.setup(lights)
		return
	for l: Dictionary in plan.data.lamps:
		if not l.real:
			continue
		var o := OmniLight3D.new()
		o.omni_range = l.reach
		o.light_color = Color(0.6, 1.0, 0.8) if "reen" in l.what else WARM
		o.light_energy = 1.6
		o.position = Vector3(l.x, plan.street(l.x) + 3.0, -1.2 if l.side == "N" else 1.2)
		add_child(o)
		lamp_nodes.append(o)


## A soft, even light in which every size can be judged.
static func daylight(to: Node) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.62, 0.68)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.82, 0.9)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	to.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	to.add_child(sun)
