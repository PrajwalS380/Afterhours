class_name BuildingParts
extends RefCounted
## The parts that make a Harbour building read as a real Indian building (realism pass, D-1218), built once with
## PartKit and stamped into every opening, ramp and wall:
##   • win_case: a painted wooden window frame with a centre post, two glazed casement leaves standing open on
##     their hinges (stiles, rails, a glazing bar, a handle), a cast sill and a concrete sunshade (chajja) above,
##     a curtain on a rod inside;
##   • win_slide: an aluminium sliding window, both glass sashes pushed to one side (handles, tracks), with the
##     same sill and sunshade and no curtain;
##   • door_wood: a door frame with two panelled leaves swung open into the room (hinges, knob, tower bolt), a
##     marble threshold, a wall lamp and a doorbell beside it;
##   • door_shutter: a shop's rolling steel shutter, rolled up into its housing over the door, its last slats and
##     bottom bar with handles and a lock hasp showing, guide channels down both sides;
##   • door_shutter_down: the same shutter pulled down for the night over a closed shop (D-1280): corrugated slats
##     to the ground, a bottom bar with a padlock through the hasp, a strip of rust along the foot;
##   • stair_l / stair_r: concrete steps with dark nosings laid over a ramp, a steel handrail on posts on the open
##     side (l = rail on −x);
##   • pipe_seg / pipe_top / pipe_shoe: a rainwater pipe, one floor long with a clamp, its roof outlet and the
##     bend at the bottom; band: a concrete string course along each floor line and the roof edge.
## Unit frame: origin at the bottom centre of the opening on the wall's centre line, +z out of the building, y up.
## Looks only: nothing collides (the openings, ramps and walls do), so play, bots and the sims are unchanged.
## Windows, doors and stairs are drawn instanced (one MultiMesh per sector and unit: the mesh is stored once); the
## pipes and bands are merged into one mesh per sector. All drawn within FAR_M, no shadows.

const FAR_M := 110.0
const NOBODY_LIVES := ["metro", "nightclub", "warehouses", "docks", "fish_market"]
const WALL_T := 0.3
const FACE := WALL_T * 0.5             ## outer face of the wall in unit space
const WIN_W := 1.6
const WIN_H := 1.2
const DOOR_W := 2.2
const DOOR_H := 2.4
const RISE := 3.0 / 17.0
const RUN := 4.8 / 17.0
const STAIR_W := 2.4
const UNITS := ["win_case", "win_slide", "win_blind", "door_wood", "door_shutter", "door_shutter_down", "stair_l", "stair_r", "pipe_seg", "pipe_top",
	"pipe_shoe", "band"]
const SHUTTER_SECTORS := ["market", "fish_market", "docks", "warehouses", "metro"]
const SIGN_SECTORS := ["market", "fish_market", "docks"]

const TEAL := Color(0.16, 0.38, 0.36)
const CREAM := Color(0.8, 0.77, 0.68)
const CONCRETE := Color(0.5, 0.49, 0.46)
const ALU := Color(0.7, 0.71, 0.72)
const STEEL := Color(0.3, 0.31, 0.32)
const GLASS := Color(0.08, 0.11, 0.13, 0.55)
const WOOD := Color(0.36, 0.2, 0.1)
const PVC := Color(0.34, 0.35, 0.36)

## Small parts merged into one mesh per sector; the rest are drawn instanced (one copy in memory per unit).
## Light parts merged into each shop-row group's mesh instead of instanced (D-1280): a few draws saved per group.
const SHOP_MERGED := ["win_blind", "win_grille", "win_ac", "door_shutter", "door_wood"]
const MERGED := ["pipe_seg", "pipe_top", "pipe_shoe", "band", "platform_edge"]

static var _units := {}
static var _meshes := {}


## Unit `id` as one mesh (solid and glass surfaces, with LODs), shared by every copy.
static func unit_mesh(id: String) -> ArrayMesh:
	if _meshes.has(id):
		return _meshes[id]
	if ParkedCars.is_car(id):
		_meshes[id] = ParkedCars.mesh(id)                    # parked cars (D-1235)
		return _meshes[id]
	var k := PartKit.new(false)
	match id:
		"win_case":
			_win_case(k)
		"win_slide":
			_win_slide(k)
		"win_blind":
			_win_blind(k)
		"win_pane":
			_win_pane(k)
		"door_wood":
			_door_wood(k)
		"door_shutter":
			_door_shutter(k)
		"door_shutter_down":
			_door_shutter_down(k)
		"stair_l":
			_stair(k, -1.0)
		"stair_r":
			_stair(k, 1.0)
		"pipe_seg":
			_pipe_seg(k)
		"pipe_top":
			_pipe_top(k)
		"pipe_shoe":
			_pipe_shoe(k)
		"band":
			k.box("paint_matte", CONCRETE.lightened(0.15), Vector3(0, 0, 0), Vector3(1.0, 0.12, WALL_T + 0.1))
		_:
			if id in MarketParts.IDS:
				MarketParts.build(k, id)                      # market stalls (D-1233)
			elif id in CargoParts.IDS:
				CargoParts.build(k, id)                       # loaded pallets (D-1234)
			elif CargoParts.is_container(id):
				CargoParts.container_frame(k, id)             # container frames and doors (D-1241)
			elif id in BazaarParts.IDS:
				BazaarParts.build(k, id)                      # the bazaar and its banyan (D-1572)
			elif id in YardParts.IDS:
				YardParts.build(k, id)                        # what stands outside the buildings (D-1573)
			elif id in PortParts.IDS:
				PortParts.build(k, id)                        # lorries, forklifts, flood masts (L-518)
			elif id in HeistParts.IDS:
				HeistParts.build(k, id)                       # payphones and vaults (D-1243)
			elif FixtureParts.is_fixture(id):
				FixtureParts.build(k, id)                     # fountain, bar counter, kiosks (D-1244)
			elif id in MetroTrain.IDS:
				MetroTrain.build_part(k, id)                  # the station's platform (D-1239)
			else:
				RoomParts.build(k, id)                        # fans, tubes and wall parts inside the rooms (D-1219)
	var tmp := Node3D.new()
	var mi: MeshInstance3D = k.commit(tmp, "U", FAR_M)[0]
	var mesh := mi.mesh as ArrayMesh
	tmp.free()
	if id == "fan":
		for i in mesh.get_surface_count():
			if mesh.surface_get_name(i) == "solid":
				mesh.surface_set_material(i, RoomParts.fan_material())   # fans turn (D-1222)
	_meshes[id] = mesh
	return mesh


## Unit `id` as flat (unindexed) arrays per surface name, for merging: {"solid": arrays, "glass": arrays}.
static func unit(id: String) -> Dictionary:
	if _units.has(id):
		return _units[id]
	var mesh := unit_mesh(id)
	var out := {}
	for s in mesh.get_surface_count():
		out[mesh.surface_get_name(s)] = _flat(mesh.surface_get_arrays(s))
	_units[id] = out
	return out


static func _flat(a: Array) -> Array:
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		var src = a[slot]
		if src == null:
			continue
		if idx.is_empty():
			out[slot] = src
			continue
		var dst = src.duplicate()
		dst.resize(idx.size())
		for i in idx.size():
			dst[i] = src[idx[i]]
		out[slot] = dst
	return out


## Collects placed copies: small parts merged into one mesh per sector, the rest as one MultiMesh per sector and unit.
class Batch:
	var _parts := {}                   ## sector → surface name → [verts, normals, colors, uv, uv2]
	var _inst := {}                    ## sector → unit id → Array[Transform3D]

	func put(sector: String, id: String, xf: Transform3D) -> void:
		# (Shop signs stay instanced: their lit letters have their own materials, lost when merged.)
		var shop_merge := sector.begins_with("shops_") and id in BuildingParts.SHOP_MERGED
		if not (shop_merge or id in BuildingParts.MERGED or id in RoomParts.MERGED):
			if not _inst.has(sector):
				_inst[sector] = {}
			if not _inst[sector].has(id):
				_inst[sector][id] = []
			_inst[sector][id].append(xf)
			return
		var u := BuildingParts.unit(id)
		if not _parts.has(sector):
			_parts[sector] = {}
		var nb := Transform3D(xf.basis.orthonormalized(), Vector3.ZERO)
		for surf: String in u:
			if surf == "pane":
				# D-1554: the glass with a room behind it reads its own window's place, so it cannot be merged: merged, every
				# upstairs window of the shop streets was a blank white board. The panes of a block are one instanced draw.
				if not _inst.has(sector):
					_inst[sector] = {}
				if not _inst[sector].has("win_pane"):
					_inst[sector]["win_pane"] = []
				_inst[sector]["win_pane"].append(xf)
				continue
			var a: Array = u[surf]
			if not _parts[sector].has(surf):
				_parts[sector][surf] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(),
					PackedVector2Array(), PackedVector2Array()]
			var acc: Array = _parts[sector][surf]
			acc[0].append_array(xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
			acc[1].append_array(nb * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			acc[2].append_array(a[Mesh.ARRAY_COLOR])
			acc[3].append_array(a[Mesh.ARRAY_TEX_UV])
			acc[4].append_array(a[Mesh.ARRAY_TEX_UV2])

	## One flat-shaded triangle merged into `sector`'s mesh, front face toward `n` (wall wear, D-1221).
	func tri(sector: String, a: Vector3, bb: Vector3, cc: Vector3, n: Vector3, col: Color) -> void:
		if not _parts.has(sector):
			_parts[sector] = {}
		if not _parts[sector].has("solid"):
			_parts[sector]["solid"] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(),
				PackedVector2Array(), PackedVector2Array()]
		var acc: Array = _parts[sector]["solid"]
		var pts := [a, cc, bb] if (bb - a).cross(cc - a).dot(n) > 0.0 else [a, bb, cc]
		for p: Vector3 in pts:
			acc[0].append(p)
			acc[1].append(n)
			acc[2].append(col)
			acc[3].append(Vector2(0.0, 0.3))
			acc[4].append(Vector2(0.0, 0.7))

	## A sheet of paper or paint on a wall (C-07), merged with its block's others: `at` = its middle, `u` to the right and
	## `n` out of the wall, `uv` its place on StreetPrint's sheet, `mark` = COLOR for street_print.gdshader. `curl`: how far
	## its corner (0–3: top left, top right, bottom right, bottom left) has come away, in metres.
	func paper(sector: String, at: Vector3, u: Vector3, n: Vector3, size: Vector2, uv: Rect2, mark: Color, curl := 0.0, corner := 1) -> void:
		if not _parts.has(sector):
			_parts[sector] = {}
		if not _parts[sector].has("print"):
			_parts[sector]["print"] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]
		var acc: Array = _parts[sector]["print"]
		var steps := 5 if curl > 0.0 else 1
		var from := Vector2(1.0 if corner in [1, 2] else 0.0, 1.0 if corner > 1 else 0.0)
		var out := func(q: Vector2) -> float: return curl * pow(clampf(1.0 - (absf(q.x - from.x) + absf(q.y - from.y)) / 0.75, 0.0, 1.0), 1.7)
		for iy in steps:
			for ix in steps:
				var c := []
				for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					var q := (Vector2(ix, iy) + d) / steps
					var z: float = out.call(q)
					var nx := (float(out.call(q + Vector2(0.02, 0))) - z) / (0.02 * size.x)
					var ny := (float(out.call(q + Vector2(0, 0.02))) - z) / (0.02 * size.y)
					var pull := z * 0.5                     # curling draws the corner in
					var p := at + u * ((q.x - 0.5) * size.x + pull * (1.0 - 2.0 * from.x)) + Vector3.UP * ((0.5 - q.y) * size.y - pull * (1.0 - 2.0 * from.y)) + n * z
					c.append([p, (n - u * nx + Vector3.UP * ny).normalized(), q])
				for i: int in [0, 1, 2, 0, 2, 3]:
					acc[0].append(c[i][0])
					acc[1].append(c[i][1])
					acc[2].append(mark)
					acc[3].append(uv.position + uv.size * (c[i][2] as Vector2))
					acc[4].append(c[i][2])

	func finish(root: Node3D) -> Array:
		var added := []
		var sectors: Array = _parts.keys()
		sectors.sort()
		for sector: String in sectors:
			var mesh := ArrayMesh.new()
			var names: Array = _parts[sector].keys()
			names.sort()
			for surf: String in names:
				var acc: Array = _parts[sector][surf]
				var arrays := []
				arrays.resize(Mesh.ARRAY_MAX)
				arrays[Mesh.ARRAY_VERTEX] = acc[0]
				arrays[Mesh.ARRAY_NORMAL] = acc[1]
				arrays[Mesh.ARRAY_COLOR] = acc[2]
				arrays[Mesh.ARRAY_TEX_UV] = acc[3]
				arrays[Mesh.ARRAY_TEX_UV2] = acc[4]
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				mesh.surface_set_name(mesh.get_surface_count() - 1, surf)
				mesh.surface_set_material(mesh.get_surface_count() - 1, StreetPrint.material() if surf == "print" else PartKit.shared(surf))
			var mi := MeshInstance3D.new()
			mi.name = "BuildingParts_" + sector
			mi.mesh = mesh
			_far(mi)
			if sector == WallWear.PAPER:             # spread over the whole map, so a distance to its middle says nothing
				mi.visibility_range_end = 0.0
			root.add_child(mi)
			added.append(mi)
		sectors = _inst.keys()
		sectors.sort()
		for sector: String in sectors:
			var ids: Array = _inst[sector].keys()
			ids.sort()
			for id: String in ids:
				var xfs: Array = _inst[sector][id]
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = BuildingParts.unit_mesh(id)
				mm.instance_count = xfs.size()
				for i in xfs.size():
					mm.set_instance_transform(i, xfs[i])
				var mmi := MultiMeshInstance3D.new()
				mmi.name = "BuildingParts_%s_%s" % [sector, id]
				mmi.multimesh = mm
				_far(mmi)
				root.add_child(mmi)
				added.append(mmi)
		return added

	func _far(g: GeometryInstance3D) -> void:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visibility_range_end = BuildingParts.FAR_M
		g.visibility_range_end_margin = 10.0


## The whole map. `openings`: {sector, pos, yaw, door, style} from HarbourMap._facade; `ramps`: {sector, pos, side};
## `buildings`: {sector, c, w, d, height, roof_access}. Returns the nodes added.
## Which extra a window gets (D-1252, D-1261): "win_ac" for about three in ten, "win_grille" for about two in ten
## blind windows and a box grille ("win_box" plants, "win_box_b" washing) for another two in ten (`real` = a window
## you can see through: never a grille or box), else "". Fixed by where the window is.
static func window_extra(pos: Vector3, real: bool) -> String:
	var h := absi(int(round(pos.x * 7.0)) * 31 + int(round(pos.z * 7.0)) * 17 + int(round(pos.y)) * 5) % 10
	if h < 3:
		return "win_ac"
	if h < 5 and not real:
		return "win_grille"
	if h < 7 and not real:   # a box grille out over the window, with plants or the washing (D-1261) — upstairs only:
		if pos.y < 2.0:       # on the ground floor people walk past at its height, so a flat grille there
			return "win_grille"
		return "win_box" if h == 5 else "win_box_b"
	return ""


## D-1553: a first-floor AC unit hangs at a shop board's height. True when the one under the window at `pos` would be in
## front of a board (it hid half the name). The shop rows of the lanes had this rule (D-1504); these fronts did not.
static func _over_board(pos: Vector3, boards: Array[Transform3D]) -> bool:
	for t in boards:
		var p := t.affine_inverse() * pos
		if p.y > 2.0 and p.y < 5.0 and absf(p.z) < 0.6 and absf(p.x + 0.38) < (DOOR_W + 0.9) * 0.5 + 0.42:
			return true
	return false


static func add(root: Node3D, openings: Array, ramps: Array, buildings: Array, blinds: Array = [], models: Array = []) -> Array:
	var b := Batch.new()
	for o: Dictionary in models:
		b.put(o.get("group", o.sector), o.id, o.xf)
	for o: Dictionary in openings:
		var xf := Transform3D(Basis(Vector3.UP, o.yaw), o.pos)
		b.put(o.get("group", o.sector), window_style(o) if not o.door else door_style(o), xf)
	var boards: Array[Transform3D] = []
	# A backlit name board over most shop shutters in the Market, Fish Market and Docks (D-1256).
	for o: Dictionary in openings:
		var style: String = o.get("style", "")
		var shop_row := style == "shop" or style == "shop_shut"   # the shop-house rows always have boards (D-1280)
		if o.door and (shop_row or door_style(o) == "door_shutter" and o.sector in SIGN_SECTORS and style not in ["warehouse", "station"]):
			var n := FixtureParts.sign_for(o.pos, o.sector if not o.get("style", "").begins_with("shop") else "")
			if n >= 0:
				b.put(o.get("group", o.sector), "shop_sign_%d" % n, Transform3D(Basis(Vector3.UP, o.yaw), o.pos))
				boards.append(Transform3D(Basis(Vector3.UP, o.yaw), o.pos))
	for o: Dictionary in blinds:
		b.put(o.get("group", o.sector), "win_blind", Transform3D(Basis(Vector3.UP, o.yaw), o.pos))
	# Outdoor AC units under some windows, grilles over some blind ones (D-1252). Never a grille over a window you
	# can see or shoot through: it would look solid and stop nothing.
	for o: Dictionary in openings + blinds:
		if o.get("door", false) or o.get("balcony", false):   # a balcony takes the AC unit's and the grille's place
			continue
		var pick := window_extra(o.pos, o.has("door"))
		if pick == "win_ac" and _over_board(o.pos, boards):
			continue
		if pick.begins_with("win_box") and o.sector in NOBODY_LIVES:   # no washing on a station or a godown (C-08)
			pick = "win_grille"
		if pick != "":
			b.put(o.get("group", o.sector), pick, Transform3D(Basis(Vector3.UP, o.yaw), o.pos))
	for r: Dictionary in ramps:
		b.put(r.sector, "stair_l" if r.side > 0.0 else "stair_r", Transform3D(Basis(), r.pos))
	var doors := {}
	for o: Dictionary in openings:
		if o.door:
			doors[Vector3i((o.pos as Vector3).round())] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var gaps := {}                       # a shop block's doors and ground-floor windows: no paper over them
	for o: Dictionary in openings:
		if str(o.get("style", "")).begins_with("shop"):
			if not gaps.has(o.group):
				gaps[o.group] = []
			gaps[o.group].append(o.pos)
	var ends := ShopFace.row_ends(buildings)
	for bd: Dictionary in buildings:
		_walls(b, bd)
		RoomParts.place(b.put, bd)
		WallWear.add(b, bd, doors, rng, gaps.get(bd.get("group", bd.sector), []) if bd.get("shop", false) else [], ends)
	var added := b.finish(root)
	var far := far_windows(openings, blinds)
	if far:
		root.add_child(far)
		added.append(far)
	return added


static var _far_mat: ShaderMaterial


## Window cards for the far view (D-1477): for every window on a solid wall a frame, a sill and a pane (dark glass,
## or a lit room: warm bulb, cool tube, a television's blue), for every real opening only its frame (nobody standing
## in an open window is ever hidden behind a card). One mesh for the map, drawn by far_windows.gdshader, which shows
## each pixel only past ~60 m. 7 cm proud of the wall: in front of the detailed frames, which it replaces out there.
static func far_windows(openings: Array, blinds: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	var frame := Color(0.05, 0.05, 0.048)
	var quad := func(xf: Transform3D, x0: float, y0: float, x1: float, y1: float, z: float, col: Color) -> void:
		var n := xf.basis * Vector3.BACK
		var p := [xf * Vector3(x0, y0, z), xf * Vector3(x1, y0, z), xf * Vector3(x1, y1, z), xf * Vector3(x0, y1, z)]
		for i: int in [0, 2, 1, 0, 3, 2]:
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(p[i])
	var z := FACE + 0.07
	var w := WIN_W * 0.5
	var h := WIN_H
	for o: Dictionary in blinds + openings:
		if o.get("door", false):
			continue
		var xf := Transform3D(Basis(Vector3.UP, o.yaw), o.pos)
		var bar := 0.08
		quad.call(xf, -w, 0.0, w, bar, z, frame)                  # the frame's four sides
		quad.call(xf, -w, h - bar, w, h, z, frame)
		quad.call(xf, -w, bar, -w + bar, h - bar, z, frame)
		quad.call(xf, w - bar, bar, w, h - bar, z, frame)
		quad.call(xf, -w - 0.06, -0.06, w + 0.06, 0.0, z + 0.01, Color(0.11, 0.11, 0.1))   # sill
		if not o.has("door"):                                    # a window on a solid wall: its pane too
			var hsh := absi(int(round((o.pos as Vector3).x * 7.0)) * 73 + int(round((o.pos as Vector3).z * 7.0)) * 151 +
				int(round((o.pos as Vector3).y)) * 17) % 100
			var pane := Color(0.012, 0.014, 0.018)
			if hsh < 26:
				pane = Color(0.62, 0.36, 0.13) * (0.75 + 0.01 * (hsh % 25))       # a warm bulb
			elif hsh < 34:
				pane = Color(0.45, 0.52, 0.55)                                    # a tube light
			elif hsh < 38:
				pane = Color(0.06, 0.1, 0.22)                                     # a television
			quad.call(xf, -w + bar, bar, w - bar, h - bar, z - 0.005, pane)
			quad.call(xf, -0.02, bar, 0.02, h - bar, z, frame)                     # the mullion
		count += 1
	if count == 0:
		return null
	if _far_mat == null:
		_far_mat = ShaderMaterial.new()
		_far_mat.shader = preload("res://game/art/shaders/far_windows.gdshader")
	var mi := MeshInstance3D.new()
	mi.name = "FarWindows"
	mi.mesh = st.commit()
	mi.material_override = _far_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("count", count)
	return mi


## A shop house's lane front (D-1386), from the Harbour's parts: the shop's rolling shutter pulled down for the night
## with its name board over it, concrete bands at the floor lines and roof, an AC box under some upstairs windows (on
## the brick shader's window grid), a rainwater pipe at one corner and a water tank on some roofs (no roof parts when
## `roof_h` is 0). `at` = the wall's outer face at ground level, `basis` turns +z out of the wall; `w` = its width;
## `open`: the shutter rolled up into its housing (a shop still trading).
static func shop_front(b: Batch, sector: String, at: Vector3, basis: Basis, w: float, n: int, roof_h := 12.0, open := false) -> void:
	var out := basis * Vector3.BACK
	var along := basis * Vector3.RIGHT
	var centre := at - out * FACE           # units sit on the wall's centre line
	var off := (0.4 if n % 2 == 0 else -0.4) if w < 5.0 else 0.0
	var door := Transform3D(basis, centre + along * off)
	b.put(sector, "door_shutter" if open else "door_shutter_down", door)
	var sign_n := (n * 7 + int(n / 3.0) + 3) % FixtureParts.SIGNS.size()
	if sign_n == 0:
		sign_n = 4                                        # no fish shop in a fruit lane: the tea shop
	b.put(sector, "shop_sign_%d" % sign_n, door)
	for y in [2.95, 5.95, 8.95, 11.95]:
		if roof_h > 0.0 and y > roof_h - 0.5:
			break
		b.put(sector, "band", Transform3D(basis * Basis.from_scale(Vector3(w, 1, 1)), centre + Vector3(0, y, 0)))
	if roof_h > 0.0:
		b.put(sector, "band", Transform3D(basis * Basis.from_scale(Vector3(w, 0.7, 1)), centre + Vector3(0, roof_h + 0.06, 0)))
		if n % 3 == 0:
			b.put(sector, "roof_tank" if n % 2 == 0 else "roof_tank_b", Transform3D(basis, centre - out * 2.2 + along * 0.8 + Vector3(0, roof_h, 0)))
		var pipe := centre + along * (w * 0.5 - 0.3) * (1.0 if n % 2 == 0 else -1.0)
		b.put(sector, "pipe_shoe", Transform3D(basis, pipe))
		var f := 0
		while f * 3.0 + 0.3 < roof_h - 0.4:
			var seg_h := minf(3.0, roof_h - 0.4 - (f * 3.0 + 0.3))
			b.put(sector, "pipe_seg", Transform3D(basis * Basis.from_scale(Vector3(1, seg_h / 3.0, 1)), pipe + Vector3(0, f * 3.0 + 0.3, 0)))
			f += 1
		b.put(sector, "pipe_top", Transform3D(basis, pipe + Vector3(0, roof_h - 0.4, 0)))
	# The brick shader draws windows every 2.6 m along the face (world z or x), sills 0.9 m over each floor line.
	var axis_pos := at.z if absf(out.x) > 0.5 else at.x
	for level in [1, 2, 3]:
		for col in range(int(floor((axis_pos - w * 0.5) / 2.6)), int(ceil((axis_pos + w * 0.5) / 2.6)) + 1):
			var wc := (col + 0.5) * 2.6
			if absf(wc - axis_pos) > w * 0.5 - 0.9 or (col * 5 + level * 3 + n) % 4 != 0:
				continue
			var p := centre + along * (wc - axis_pos) * signf(along.z if absf(out.x) > 0.5 else along.x) + Vector3(0, level * 3.0 + 0.9, 0)
			# D-1504: a first-floor unit hangs 3.1–3.7 m up, the shop sign's height (2.9–3.6 m): none in front of it
			# (one was drawn through the middle of the board).
			if level == 1 and absf((p - centre).dot(along) + 0.38 - off) < (DOOR_W + 0.9) * 0.5 + 0.42:
				continue
			b.put(sector, "win_ac", Transform3D(basis, p))


static func window_style(o: Dictionary) -> String:
	var p: Vector3 = o.pos
	var h := absi(int(floor(p.x * 0.37)) * 7 + int(floor(p.z * 0.29)) * 13 + int(o.get("floor", 0)) * 5)
	return "win_case" if h % 3 != 0 else "win_slide"


static func door_style(o: Dictionary) -> String:
	var style: String = o.get("style", "")
	if style == "shop_back":   # the shop-house's back door is the family's (D-1280)
		return "door_wood"
	if style == "shop_shut":   # a shop closed for the night (D-1280)
		return "door_shutter_down"
	return "door_shutter" if o.sector in SHUTTER_SECTORS or style in ["warehouse", "station", "shop"] else "door_wood"


## String courses at each floor line and the roof edge, and two rainwater pipes at opposite corners.
static func _walls(b: Batch, bd: Dictionary) -> void:
	var c: Vector3 = bd.c
	var w: float = bd.w
	var d: float = bd.d
	var h: float = bd.height
	var floors := int(round(h / 3.0))
	var top := h + (1.0 if bd.roof_access else 0.0)
	var lines: Array[float] = []
	for f in range(1, floors):
		lines.append(f * 3.0 - 0.05)
	lines.append(top + 0.06)
	for y in lines:
		for s in 4:
			var along_x := s < 2
			var span := (w if along_x else d) + WALL_T + 0.1
			var yaw: float = [0.0, PI, PI * 0.5, -PI * 0.5][s]
			var off: Vector3 = [Vector3(0, 0, d * 0.5), Vector3(0, 0, -d * 0.5), Vector3(w * 0.5, 0, 0), Vector3(-w * 0.5, 0, 0)][s]
			var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(span, 1.0 if y != top + 0.06 else 0.7, 1.0))
			b.put(bd.get("group", bd.sector), "band", Transform3D(basis, c + off + Vector3(0, y, 0)))
	# Pipes: on the south face near the east corner and the north face near the west corner.
	for p in [[Vector3(w * 0.5 - 0.45, 0, d * 0.5), 0.0], [Vector3(-w * 0.5 + 0.45, 0, -d * 0.5), PI]]:
		var base: Vector3 = c + (p[0] as Vector3)
		var rot := Basis(Vector3.UP, p[1])
		b.put(bd.get("group", bd.sector), "pipe_shoe", Transform3D(rot, base))
		for f in range(0, int(ceil(top / 3.0))):
			if f * 3.0 + 0.3 < top - 0.4:
				var seg_h := minf(3.0, top - 0.4 - (f * 3.0 + 0.3))
				b.put(bd.get("group", bd.sector), "pipe_seg", Transform3D(rot * Basis.from_scale(Vector3(1, seg_h / 3.0, 1)),
					base + Vector3(0, f * 3.0 + 0.3, 0)))
		b.put(bd.get("group", bd.sector), "pipe_top", Transform3D(rot, base + Vector3(0, top - 0.4, 0)))


# ---------------------------------------------------------------- windows

static func _sill_and_shade(k: PartKit, w: float, h: float) -> void:
	k.box("paint_matte", CONCRETE.lightened(0.1), Vector3(0, -0.035, FACE - 0.02 + 0.06), Vector3(w + 0.2, 0.07, 0.2))
	k.box("paint_matte", CONCRETE, Vector3(0, -0.075, FACE + 0.11), Vector3(w + 0.2, 0.012, 0.02))   # drip edge
	# Sunshade (chajja): a tapered concrete slab out of the wall, its top falling away from the wall.
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 0.14), Vector2(0.58, 0.07), Vector2(0.58, 0.02)])
	k.plate("paint_matte", CONCRETE.lightened(0.05), Vector3(0, h + 0.12, FACE), Vector3.BACK, Vector3.UP, prof, w + 0.6)
	k.box("paint_matte", CONCRETE.darkened(0.2), Vector3(0, h + 0.135, FACE + 0.57), Vector3(w + 0.6, 0.012, 0.012))


static func _frame(k: PartKit, bucket: String, col: Color, w: float, h: float, bar: float, depth: float, z: float,
		cx := 0.0) -> void:
	k.box(bucket, col, Vector3(cx - w * 0.5 + bar * 0.5, h * 0.5, z), Vector3(bar, h, depth))
	k.box(bucket, col, Vector3(cx + w * 0.5 - bar * 0.5, h * 0.5, z), Vector3(bar, h, depth))
	k.box(bucket, col, Vector3(cx, h - bar * 0.5, z), Vector3(w - bar * 2.0, bar, depth))
	k.box(bucket, col, Vector3(cx, bar * 0.5, z), Vector3(w - bar * 2.0, bar, depth))


## A glazed leaf `lw` × `lh` lying in the plane of `along` (from the hinge) and up, hinge foot at `at`.
static func _leaf(k: PartKit, at: Vector3, along: Vector3, lw: float, lh: float, col: Color) -> void:
	var n := along.cross(Vector3.UP).normalized()
	var basis := Basis(along, Vector3.UP, n)
	k.push(Transform3D(basis, at))
	_frame(k, "paint", col, lw, lh, 0.05, 0.04, 0.0, lw * 0.5)
	k.box("paint", col, Vector3(lw * 0.5, lh * 0.5, 0), Vector3(lw - 0.1, 0.03, 0.03))       # glazing bar
	k.box("glass", GLASS, Vector3(lw * 0.5, lh * 0.5, 0), Vector3(lw - 0.1, lh - 0.1, 0.006))
	k.box("metal_bright", ALU, Vector3(lw - 0.03, lh * 0.45, 0.03), Vector3(0.015, 0.12, 0.015))  # handle
	k.pop()
	for y in [0.15, lh - 0.15]:
		k.cyl("metal", STEEL, at + Vector3(0, y - 0.05, 0), at + Vector3(0, y + 0.05, 0), 0.008, -1.0, 6)


static func _win_case(k: PartKit) -> void:
	var w := WIN_W
	var h := WIN_H
	_frame(k, "paint", TEAL, w, h, 0.07, 0.1, 0.05)
	k.box("paint", TEAL, Vector3(0, h * 0.5, 0.05), Vector3(0.05, h - 0.14, 0.1))       # centre post
	var lw := w * 0.5 - 0.07
	for sx: float in [-1.0, 1.0]:
		var hinge := Vector3(sx * (w * 0.5 - 0.07), 0.04, FACE + 0.02)
		var along := Vector3(sx * cos(deg_to_rad(28.0)), 0, sin(deg_to_rad(28.0)))   # opened out, 28° off the wall
		_leaf(k, hinge, along, lw, h - 0.08, TEAL)
	_sill_and_shade(k, w, h)
	# Curtain on a rod inside, drawn to one side: folds as a zig-zag of cloth.
	k.cyl("metal", STEEL, Vector3(-w * 0.5 - 0.1, h + 0.1, -FACE - 0.08), Vector3(w * 0.5 + 0.1, h + 0.1, -FACE - 0.08), 0.01, -1.0, 6)
	var cloth := Color(0.45, 0.12, 0.14)
	for i in 7:
		var x := -w * 0.5 - 0.02 + i * 0.085
		var a := 0.55 if i % 2 == 0 else -0.55
		k.box("fabric", cloth if i % 2 == 0 else cloth.darkened(0.25), Vector3(x, h * 0.5 - 0.05, -FACE - 0.1),
			Vector3(0.1, h + 0.25, 0.01), Basis(Vector3.UP, a))


## A window on a solid stretch of wall (D-1232): a frame standing proud of the face with glazing bars, the sill and
## sunshade, and a pane whose shader lights some rooms and leaves others dark. Looks only: there is no hole.
static func _win_blind(k: PartKit) -> void:
	var w := WIN_W
	var h := WIN_H
	_win_pane(k)
	_frame(k, "paint", CREAM.darkened(0.1), w, h, 0.07, 0.06, FACE + 0.03)
	k.box("paint", CREAM.darkened(0.1), Vector3(0, h * 0.5, FACE + 0.035), Vector3(0.045, h - 0.14, 0.04))      # mullion
	k.box("paint", CREAM.darkened(0.1), Vector3(0, h * 0.72, FACE + 0.035), Vector3(w - 0.14, 0.04, 0.04))    # transom
	_sill_and_shade(k, w, h)


static var _pane_mat: ShaderMaterial


## The glass of a blind window on its own, with the room drawn behind it (D-1232).
static func _win_pane(k: PartKit) -> void:
	var w := WIN_W
	var h := WIN_H
	if _pane_mat == null:
		_pane_mat = ShaderMaterial.new()
		_pane_mat.shader = preload("res://game/art/shaders/window_pane.gdshader")
		_pane_mat.set_shader_parameter("pane", Vector2(w - 0.14, h - 0.14))
		_pane_mat.set_shader_parameter("origin", Vector2(-(w - 0.14) * 0.5, 0.07))
		_pane_mat.set_shader_parameter("face_z", FACE + 0.014)   # the room behind the glass (D-1265)
		_pane_mat.set_shader_parameter("transom", (h * 0.72 - 0.07) / (h - 0.14))
		_pane_mat.set_shader_parameter("floor_y", -0.95)        # a 3 m storey: sill 0.95 above the floor,
		_pane_mat.set_shader_parameter("ceil_y", 1.85)          # the slab 0.2 thick above
		_pane_mat.set_shader_parameter("room_depth", 3.4)
	k.custom_mats["pane"] = _pane_mat
	k.box("pane", Color.WHITE, Vector3(0, h * 0.5, FACE + 0.012), Vector3(w - 0.14, h - 0.14, 0.004))


static func _win_slide(k: PartKit) -> void:
	var w := WIN_W
	var h := WIN_H
	_frame(k, "metal", ALU, w, h, 0.05, 0.1, 0.06)
	k.box("metal", ALU.darkened(0.2), Vector3(0, 0.055, 0.06), Vector3(w - 0.1, 0.012, 0.08))   # track
	for i in 2:
		var z := 0.04 + i * 0.04
		var x := -w * 0.25 + 0.02 - i * 0.03
		k.push(Transform3D(Basis(), Vector3(x, 0.05, z)))
		var sw := w * 0.5
		var sh := h - 0.1
		k.box("metal", ALU, Vector3(-sw * 0.5 + 0.0175, sh * 0.5, 0), Vector3(0.035, sh, 0.03))
		k.box("metal", ALU, Vector3(sw * 0.5 - 0.0175, sh * 0.5, 0), Vector3(0.035, sh, 0.03))
		k.box("metal", ALU, Vector3(0, sh - 0.0175, 0), Vector3(sw - 0.07, 0.035, 0.03))
		k.box("metal", ALU, Vector3(0, 0.0175, 0), Vector3(sw - 0.07, 0.035, 0.03))
		k.box("glass", Color(0.1, 0.14, 0.16, 0.5), Vector3(0, sh * 0.5, 0), Vector3(sw - 0.07, sh - 0.07, 0.005))
		k.box("polymer", Color(0.1, 0.1, 0.1), Vector3(sw * 0.5 - 0.02, sh * 0.5, 0.02), Vector3(0.02, 0.1, 0.012))
		k.pop()
	_sill_and_shade(k, w, h)


# ---------------------------------------------------------------- doors

static func _door_wood(k: PartKit) -> void:
	var w := DOOR_W
	var h := DOOR_H
	for sx: float in [-1.0, 1.0]:
		k.box("wood", WOOD.darkened(0.15), Vector3(sx * (w * 0.5 - 0.05), h * 0.5, 0.0), Vector3(0.1, h, 0.14))
	k.box("wood", WOOD.darkened(0.15), Vector3(0, h - 0.05, 0.0), Vector3(w - 0.2, 0.1, 0.14))
	k.box("paint_matte", Color(0.78, 0.76, 0.72), Vector3(0, 0.012, 0.05), Vector3(w + 0.1, 0.024, 0.5))   # marble threshold
	var lw := w * 0.5 - 0.1
	for sx: float in [-1.0, 1.0]:
		var hinge := Vector3(sx * (w * 0.5 - 0.1), 0.03, -0.07)
		var along := Vector3(sx * sin(deg_to_rad(8.0)), 0, -cos(deg_to_rad(8.0)))   # swung into the room
		var n := along.cross(Vector3.UP).normalized()
		k.push(Transform3D(Basis(along, Vector3.UP, n), hinge))
		var lh := h - 0.14
		_frame(k, "wood", WOOD, lw, lh, 0.11, 0.045, 0.0, lw * 0.5)
		k.box("wood", WOOD, Vector3(lw * 0.5, lh * 0.5, 0), Vector3(lw - 0.2, 0.12, 0.045))      # lock rail
		k.box("wood", WOOD, Vector3(lw * 0.5, lh * 0.5, 0), Vector3(0.09, lh - 0.2, 0.045))      # muntin
		for px: float in [0.27, 0.73]:
			for py: float in [0.27, 0.75]:
				k.box("wood", WOOD.lightened(0.06), Vector3(lw * px, lh * py, 0), Vector3(lw * 0.32, lh * 0.36, 0.05))
		k.box("metal_bright", Color(0.75, 0.62, 0.3), Vector3(lw - 0.07, lh * 0.48, 0.035), Vector3(0.03, 0.2, 0.012))
		k.cyl("metal_bright", Color(0.75, 0.62, 0.3), Vector3(lw - 0.07, lh * 0.48, 0.04), Vector3(lw - 0.07, lh * 0.48, 0.08), 0.022, -1.0, 10)
		k.box("metal", STEEL, Vector3(lw - 0.1, lh - 0.08, 0.03), Vector3(0.14, 0.025, 0.015))   # tower bolt
		k.pop()
		for y in [0.25, h * 0.5, h - 0.35]:
			k.cyl("metal", STEEL, hinge + Vector3(0, y - 0.06, 0), hinge + Vector3(0, y + 0.06, 0), 0.011, -1.0, 6)
	# Wall lamp and doorbell outside.
	var lamp := Vector3(w * 0.5 + 0.35, h + 0.25, FACE)
	k.box("metal_dark", STEEL, lamp + Vector3(0, 0, 0.01), Vector3(0.1, 0.16, 0.02))
	k.cyl("metal_dark", STEEL, lamp + Vector3(0, 0, 0.02), lamp + Vector3(0, 0.02, 0.16), 0.012, -1.0, 6)
	k.lathe("glass", Color(0.9, 0.85, 0.7, 0.7), lamp + Vector3(0, -0.02, 0.16), Vector3.DOWN,
		PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.06, 0.06), Vector2(0.03, 0.12), Vector2(0.0, 0.13)]), 12)
	var bell := Vector3(w * 0.5 + 0.25, 1.35, FACE + 0.008)
	k.box("plastic_gloss", Color(0.9, 0.9, 0.88), bell, Vector3(0.08, 0.1, 0.016))
	k.cyl("plastic_gloss", Color(0.85, 0.2, 0.15), bell, bell + Vector3(0, 0, 0.014), 0.014, -1.0, 10)


static func _door_shutter(k: PartKit) -> void:
	var w := DOOR_W
	var h := DOOR_H
	var z := FACE + 0.05
	for sx: float in [-1.0, 1.0]:                               # guide channels
		var x := sx * (w * 0.5 + 0.03)
		k.box("metal_dark", STEEL, Vector3(x, h * 0.5, z - 0.02), Vector3(0.07, h, 0.01))
		k.box("metal_dark", STEEL, Vector3(x - sx * 0.03, h * 0.5, z + 0.01), Vector3(0.01, h, 0.06))
		k.box("metal_dark", STEEL, Vector3(x + sx * 0.03, h * 0.5, z + 0.01), Vector3(0.01, h, 0.06))
	# Housing: a steel hood over the roll.
	var hy := h + 0.27
	k.loft("metal_dark", Color(0.36, 0.37, 0.36), PackedVector3Array([Vector3(-w * 0.5 - 0.1, hy, FACE + 0.17),
		Vector3(w * 0.5 + 0.1, hy, FACE + 0.17)]), [Vector4(0.2, 0.17, 3.0, 0.0), Vector4(0.2, 0.17, 3.0, 0.0)], Vector3.UP, 16)
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", STEEL, Vector3(sx * (w * 0.5 + 0.1), hy, FACE + 0.17), Vector3(0.012, 0.36, 0.36))
	# The last slats hanging below the housing and the bottom bar.
	var bottom := h - 0.32
	for i in 7:
		var y := bottom + 0.06 + i * 0.045
		k.box("metal", Color(0.5, 0.52, 0.5), Vector3(0, y, z + (0.006 if i % 2 == 0 else 0.0)), Vector3(w, 0.04, 0.012))
	k.box("metal_dark", STEEL, Vector3(0, bottom + 0.03, z), Vector3(w, 0.06, 0.03))
	for sx: float in [-0.6, 0.6]:
		k.tube("metal", STEEL, PackedVector3Array([Vector3(sx - 0.06, bottom + 0.03, z + 0.015), Vector3(sx - 0.06, bottom - 0.02, z + 0.05),
			Vector3(sx + 0.06, bottom - 0.02, z + 0.05), Vector3(sx + 0.06, bottom + 0.03, z + 0.015)]), 0.008, 6)
	k.box("metal", STEEL, Vector3(0, bottom + 0.0, z + 0.02), Vector3(0.05, 0.08, 0.01))     # lock hasp
	k.box("paint_matte", Color(0.4, 0.4, 0.38), Vector3(0, 0.012, 0.05), Vector3(w + 0.2, 0.024, 0.5))


## A rolling shutter pulled down and locked (D-1280, D-3010): the housing and guides as above, the curtain down to the
## ground, a heavier bottom bar with handles and a padlock through the hasp at the foot. Its material draws the rest.
static func _door_shutter_down(k: PartKit) -> void:
	k.solid_mat = shutter_material()
	var w := DOOR_W
	var h := DOOR_H
	var z := FACE + 0.05
	for sx: float in [-1.0, 1.0]:                               # guide channels
		var x := sx * (w * 0.5 + 0.03)
		k.box("metal_dark", STEEL, Vector3(x, h * 0.5, z - 0.02), Vector3(0.07, h, 0.01))
		k.box("metal_dark", STEEL, Vector3(x - sx * 0.03, h * 0.5, z + 0.01), Vector3(0.01, h, 0.06))
		k.box("metal_dark", STEEL, Vector3(x + sx * 0.03, h * 0.5, z + 0.01), Vector3(0.01, h, 0.06))
	var hy := h + 0.27
	k.loft("metal_dark", Color(0.36, 0.37, 0.36), PackedVector3Array([Vector3(-w * 0.5 - 0.1, hy, FACE + 0.17),
		Vector3(w * 0.5 + 0.1, hy, FACE + 0.17)]), [Vector4(0.2, 0.17, 3.0, 0.0), Vector4(0.2, 0.17, 3.0, 0.0)], Vector3.UP, 16)
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", STEEL, Vector3(sx * (w * 0.5 + 0.1), hy, FACE + 0.17), Vector3(0.012, 0.36, 0.36))
	# The curtain is one sheet: shutter.gdshader draws its slats, dents, paint, rust and name (C-07, D-3010).
	var rows := []
	for i in 5:
		rows.append([Vector3(-w * 0.5, 0.06 + i * (h + 0.06) * 0.25, z), Vector3(w * 0.5, 0.06 + i * (h + 0.06) * 0.25, z)])
	k.grid("shutter_curtain", Color.WHITE, rows, false, false, func(_p: Vector3) -> Vector3: return Vector3.BACK)
	k.grid("shutter_gap", Color.WHITE, [[Vector3(-w * 0.5, 0, FACE + 0.01), Vector3(w * 0.5, 0, FACE + 0.01)],
		[Vector3(-w * 0.5, 0.6, FACE + 0.01), Vector3(w * 0.5, 0.6, FACE + 0.01)]], false, false, func(_p: Vector3) -> Vector3: return Vector3.BACK)
	# Bottom bar: an angle iron with a rubber foot, two bent-rod handles, the hasp and a brass padlock.
	k.box("shutter_bar", STEEL, Vector3(0, 0.055, z + 0.006), Vector3(w - 0.02, 0.09, 0.014))
	k.box("shutter_bar", STEEL.lightened(0.05), Vector3(0, 0.02, z + 0.024), Vector3(w - 0.02, 0.012, 0.05))
	k.box("shutter_bar", Color(0.05, 0.05, 0.05), Vector3(0, 0.006, z + 0.008), Vector3(w - 0.03, 0.012, 0.03))
	for sx: float in [-0.6, 0.6]:
		k.tube("shutter_bar", STEEL.lightened(0.15), PackedVector3Array([Vector3(sx - 0.07, 0.06, z + 0.012), Vector3(sx - 0.07, 0.085, z + 0.06),
			Vector3(sx + 0.07, 0.085, z + 0.06), Vector3(sx + 0.07, 0.06, z + 0.012)]), 0.008, 6)
	k.box("shutter_bar", STEEL.lightened(0.1), Vector3(0, 0.12, z + 0.022), Vector3(0.05, 0.13, 0.01))
	k.box("shutter_bar", Color(0.62, 0.52, 0.26), Vector3(0, 0.085, z + 0.045), Vector3(0.065, 0.06, 0.026))
	k.tube("shutter_bar", ALU, PackedVector3Array([Vector3(-0.02, 0.11, z + 0.045), Vector3(-0.02, 0.15, z + 0.045),
		Vector3(0, 0.162, z + 0.045), Vector3(0.02, 0.15, z + 0.045), Vector3(0.02, 0.11, z + 0.045)]), 0.0055, 6)
	k.box("shutter_step", Color(0.4, 0.4, 0.38), Vector3(0, 0.012, 0.05), Vector3(w + 0.2, 0.024, 0.5))


static var _shutter_mat: ShaderMaterial


static func shutter_material() -> ShaderMaterial:
	if _shutter_mat == null:
		_shutter_mat = ShaderMaterial.new()
		_shutter_mat.shader = preload("res://game/art/shaders/shutter.gdshader")
		_shutter_mat.set_shader_parameter("sheet", StreetPrint.texture())
		_shutter_mat.set_shader_parameter("grain_tex", PartKit.grain_texture())
	return _shutter_mat


# ---------------------------------------------------------------- stairs

## Steps over a ramp that rises toward −z: 17 risers of 0.176 m on 0.282 m treads. `rail` is the open side.
static func _stair(k: PartKit, rail: float) -> void:
	for i in 17:
		var top := (i + 1) * RISE - 0.02
		var z0 := -i * RUN
		k.box("paint_matte", CONCRETE.lightened(0.08 if i % 2 == 0 else 0.04), Vector3(0, top - 0.11, z0 - RUN * 0.5),
			Vector3(STAIR_W, 0.22, RUN))
		k.box("metal_dark", Color(0.12, 0.12, 0.12), Vector3(0, top - 0.004, z0 - 0.025), Vector3(STAIR_W - 0.02, 0.01, 0.05))
	var x := rail * (STAIR_W * 0.5 - 0.06)
	var path := PackedVector3Array()
	for i in [0, 4, 8, 12, 16]:
		var z: float = -(i + 0.5) * RUN
		var y: float = (i + 1) * RISE
		k.cyl("metal_dark", STEEL, Vector3(x, y, z), Vector3(x, y + 0.9, z), 0.02, -1.0, 8)
		path.append(Vector3(x, y + 0.9, z))
	path.insert(0, Vector3(x, 0.9, 0.15))
	k.tube("metal", STEEL, path, 0.025, 8)
	var mid := PackedVector3Array()
	for p in path:
		mid.append(p - Vector3(0, 0.45, 0))
	k.tube("metal_dark", STEEL, mid, 0.012, 6)
	# Stringer along the open side.
	var outline := PackedVector2Array([Vector2(0.0, -0.25), Vector2(0.0, 0.05), Vector2(-4.8, 3.05), Vector2(-4.8, 2.75)])
	k.plate("paint_matte", CONCRETE.darkened(0.1), Vector3(rail * (STAIR_W * 0.5 + 0.03), 0, 0), Vector3.FORWARD * -1.0,
		Vector3.UP, outline, 0.06)


# ---------------------------------------------------------------- rainwater pipes

const PIPE_Z := FACE + 0.08


static func _pipe_seg(k: PartKit) -> void:
	k.cyl("polymer", PVC, Vector3(0, 0, PIPE_Z), Vector3(0, 3.0, PIPE_Z), 0.05, -1.0, 6, false)
	k.box("metal", STEEL, Vector3(0, 1.5, PIPE_Z), Vector3(0.115, 0.03, 0.115))                    # clamp
	k.box("metal", STEEL, Vector3(0, 1.5, (FACE + PIPE_Z) * 0.5), Vector3(0.05, 0.02, PIPE_Z - FACE))   # bracket
	k.cyl("polymer", PVC.darkened(0.15), Vector3(0, 2.92, PIPE_Z), Vector3(0, 3.0, PIPE_Z), 0.058, -1.0, 6, false)   # socket


static func _pipe_top(k: PartKit) -> void:
	k.cyl("polymer", PVC, Vector3(0, 0, PIPE_Z), Vector3(0, 0.25, PIPE_Z), 0.05, -1.0, 6, false)
	k.lathe("polymer", PVC.darkened(0.1), Vector3(0, 0.25, PIPE_Z), Vector3.UP,
		PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.12, 0.14), Vector2(0.12, 0.24)]), 6, 0.0, false)
	k.tube("polymer", PVC, PackedVector3Array([Vector3(0, 0.4, PIPE_Z), Vector3(0, 0.46, FACE + 0.01), Vector3(0, 0.46, -0.05)]), 0.04, 6)


static func _pipe_shoe(k: PartKit) -> void:
	k.tube("polymer", PVC, PackedVector3Array([Vector3(0, 0.32, PIPE_Z), Vector3(0, 0.12, PIPE_Z), Vector3(0, 0.06, PIPE_Z + 0.2)]), 0.05, 6)
	k.box("paint_matte", CONCRETE.darkened(0.15), Vector3(0, 0.015, PIPE_Z + 0.25), Vector3(0.3, 0.03, 0.3))   # splash slab
