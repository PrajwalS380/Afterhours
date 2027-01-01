class_name KvQuarterLook
extends Node3D
## How the port quarter looks (K-37): its houses from the house maker, seen as finely as somebody at `eye` can see them, and
## what stands on its streets and its quay. Only looks: bodies, rain and bullets touch the plan's blocks.
##   var q := KvQuarterLook.new(); q.setup(lane); lane.add_child(q); q.look_from(eye)
## Nobody lives in these houses, so they are slimmer than the lane's: one material and one or two draws for a whole house.

const HOUSES := "res://game/kv/world/quarter/houses/"       ## tools/kv/house/quarter.py built them, kv_quarter_pack.tscn packed them
const ROWS := {"BA": 33.8, "BB": 62.1, "BC": 999.0, "MA": 58.1, "MB": 999.0, "RA": 64.1, "RB": 999.0, "TA": 66.1, "TB": 999.0}      ## up to which x a house belongs to it
const LIT_ROOMS := 40                    ## of 100 rooms so many have their light on
const NOT_DRAWN := ["house", "house wall", "ceiling", "floor", "furniture", "door step"]      ## blocks of a plot that its house stands for
const NEAR := [4.0, 9.0, 16.0]           ## m, for each picture setting: from here on the middle version
const INSIDE := 5.0                      ## m from a workshop: every surface its own, and real shadows of its lamps
const THINGS := [4.0, 8.0, 16.0]         ## m to what stands behind a window
const FAR := 45.0                        ## m to the nearest house of a row: from here on the row is one mesh
const GLOW := 1.3                      ## how strongly a lit room shines
const TUBE := Color(0.72, 1.0, 0.86)
const BULB := Color(1.0, 0.64, 0.33)

static var off := false                  ## only for before-pictures: the grey blocks again

var lane: KvLane
var houses := {}                         ## id → KvHouse
var rows := {}                           ## name → {ids, meshes, far}
var quay: KvQuay
var yard: KvBoxYard
var halls: KvPortHalls
var ship: KvShipLook                     ## null on level 6: it isn't there yet
var _eye := Vector3(INF, 0, 0)
var _tier := -1


## The plots that this file dresses.
static func ids() -> Array:
	return KvQuarterPlan.data().plots.filter(func(p: Dictionary) -> bool: return p.kind == "house").map(func(p: Dictionary) -> String: return p.id)


static func workshops() -> Array:
	return KvQuarterPlan.data().plots.filter(func(p: Dictionary) -> bool: return p.kind == "house" and not p.doors.is_empty()).map(func(p: Dictionary) -> String: return p.id)


static func plot(id: String) -> Dictionary:
	for p: Dictionary in KvQuarterPlan.data().plots:
		if p.id == id:
			return p
	return {}


static func row_of(id: String) -> String:
	var p := plot(id)
	for r: String in ROWS:
		if r[0] == id[0] and p.x1 < ROWS[r]:
			return r
	return ""


## Where its front's left corner is on the ground floor. B and R look south to the street, M and T north.
static func stands(plan: KvLanePlan, id: String) -> Transform3D:
	var p := plot(id)
	var y := KvQuarterPlan.floor_of(plan, p)
	if id[0] in "MT":
		return Transform3D(Basis(Vector3.UP, PI), Vector3(p.x1, y, p.z0))
	return Transform3D(Basis.IDENTITY, Vector3(p.x0, y, p.z1))


## Is this block drawn by us?
static func covers(b: KvLanePlan.Block) -> bool:
	return not off and (b.name in NOT_DRAWN and plot(b.group).get("kind", "") == "house" or b.group == "quay things" or KvBoxYard.covers(b) or KvPortHalls.covers(b) or KvShipLook.covers(b))


## As early as the plan is there: helpers begin with the shapes of the yard and the halls. setup() must follow.
func begin(lane_: KvLane) -> void:
	lane = lane_
	yard = KvBoxYard.new()
	yard.begin(lane)
	halls = KvPortHalls.new()
	halls.begin(lane)
	if lane.plan.ship != "none":
		ship = KvShipLook.new()
		ship.begin(lane)


func setup(lane_: KvLane) -> void:
	if lane == null:
		begin(lane_)
	name = "Quarter"
	var shops := workshops()
	for id: String in ids():
		var h := KvHouse.read(HOUSES + id)
		if h == null:
			continue
		h.transform = stands(lane.plan, id)
		add_child(h)
		houses[id] = h
		if id in shops:                                      # what hides must begin above the room one goes into
			var box: BoxOccluder3D = h.hides.occluder
			box.size.y -= 3.0
			h.hides.position.y += 1.5
			_for_the_eye(h)
		var r := row_of(id)
		if not rows.has(r):
			rows[r] = {"ids": [], "meshes": [], "far": false}
		rows[r].ids.append(id)
	var far := KvPressedMesh.all(Array(ResourceLoader.list_directory(HOUSES)).filter(func(f: String) -> bool: return f.ends_with(".res")).map(func(f: String) -> String: return HOUSES + f))
	for path: String in far:
		var f := path.get_file()
		var m := MeshInstance3D.new()
		m.name = f.get_basename()
		m.mesh = far[path]
		m.set_surface_override_material(0, KvHouseSheet.material())
		m.set_instance_shader_parameter("under", Color(0.62, 0.58, 0.50, 0.25))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		rows[f.get_basename().get_slice("~", 0)].meshes.append(m)
	quay = KvQuay.new()
	quay.setup(lane)
	add_child(quay)
	yard.finish()
	add_child(yard)
	halls.finish()
	add_child(halls)
	if ship:
		ship.finish()
		add_child(ship)
	shine(1.0)
	look_from(Vector3(0, 4, 40))


## The city's wire: all windows go dark together.
func shine(power: float) -> void:
	for id: String in houses:
		(houses[id] as KvHouse).shine(power, GLOW * power, TUBE if hash(id) % 5 == 0 else BULB)
	for r: Dictionary in rows.values():
		for m: MeshInstance3D in r.meshes:
			m.set_instance_shader_parameter("room_light", Color(BULB, GLOW * power))
	quay.shine(power)
	halls.shine(power)


## Each house shows what somebody at `eye` can see of it.
func look_from(eye: Vector3) -> void:
	var tier := clampi(Graphics.tier, 0, 2)
	if eye.distance_squared_to(_eye) < 0.01 and tier == _tier:
		return
	_eye = eye
	_tier = tier
	yard.look_from(eye, tier)
	halls.look_from(eye, tier)
	if ship:
		ship.look_from(eye, tier)
	for r: Dictionary in rows.values():
		var gaps := {}
		var least := INF
		for id: String in r.ids:
			var h: KvHouse = houses[id]
			gaps[id] = h.away(h.transform.affine_inverse() * eye)
			least = minf(least, gaps[id])
		r.far = least > FAR - (2.0 if r.far else 0.0) and not r.meshes.is_empty()
		for m: MeshInstance3D in r.meshes:
			m.visible = r.far
		for id: String in r.ids:
			houses[id].visible = not r.far
			if not r.far:
				_show(houses[id], gaps[id], tier)
				(houses[id] as KvHouse).leave_out((houses[id] as KvHouse).transform.affine_inverse() * eye)


func _show(h: KvHouse, out: float, tier: int) -> void:
	var fine: bool = h.parts.has("house") and tier > 0
	var comes := clampf((out - INSIDE) / KvHouse.FADE + 1.0, 0.0, 1.0) if fine else 1.0      # how much of `near` is there already
	var goes := clampf((out - NEAR[tier]) / KvHouse.FADE + 1.0, 0.0, 1.0)                     # and how much of `middle`
	for n: String in h.parts:
		var part: MeshInstance3D = h.parts[n]
		match KvHouse.kind_of(n):
			"house":
				part.visible = fine and comes < 1.0
			"near":
				part.visible = comes > 0.0 and goes < 1.0
				h._fade(part, comes)
			"middle":
				part.visible = goes > 0.0
				h._fade(part, goes)
			"things":
				part.visible = out < THINGS[tier]
				h._fade(part, clampf((THINGS[tier] - out) / KvHouse.FADE, 0.0, 1.0))
			"outside":
				part.visible = out < 24.0
			"wear":
				part.visible = out < 14.0
	h.hides.visible = out > 0.3


## The open windows of a workshop, for the camera only: it doesn't slip through them.
func _for_the_eye(h: KvHouse) -> void:
	var body := StaticBody3D.new()
	body.name = "for the eye"
	body.collision_layer = KvEye.LAYER
	body.collision_mask = 0
	for p in KvLane.panes(h.told.blocks):
		var s := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = p.size
		s.shape = box
		s.position = p.get_center()
		body.add_child(s)
	h.add_child(body)
