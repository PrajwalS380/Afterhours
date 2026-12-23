class_name HallFront
extends RefCounted
## The outsides of LAST CALL's main buildings (C-08, D-3012). They were flat painted boxes with windows. Each kind now has
## the wall its work gave it: a godown's stone corners, piers, tie-rod plates, bay numbers and loading beam; a station's
## steel ribs, granite foot and lit adverts; a home block's pilasters, dishes and cables; an office's fins and raised
## name; the club's ribs with light in them; the fish hall's tiled foot. And every plain door gets a surround, a hood, a
## house plate and a lamp that lights the wall round it.
## Looks only: at most 13 cm off the wall below 2.6 m, nothing collides, nothing crosses a door or a window. The pieces
## are built once and stamped, one mesh (one draw) per sector and one more for the lamps' light.
##
## A piece's own frame: x along the wall, y up from the street, z out of the wall's face.

const SHADER := preload("res://game/art/shaders/hall_front.gdshader")
const FAR_M := 260.0                  ## from the sector's middle
const STONE := Color(0.4, 0.37, 0.31)
const LIME := Color(0.46, 0.44, 0.39)
const STEEL := Color(0.34, 0.36, 0.38)
const IRON := Color(0.07, 0.075, 0.08)
const DARK := Color(0.03, 0.022, 0.035)
const GOLD := Color(0.42, 0.29, 0.1)
const NAMES := ["SAGAR KUNJ", "MAHIM COURT", "HARBOUR VIEW", "MANGO HOUSE", "SEAFACE", "NARIAL VILLA", "LIGHTHOUSE CT", "BANYAN COURT", "MONSOON HOUSE"]
const LAMP := Vector3(0, 2.66, 0.34)

static var _cache := {}


static func kind_of(bd: Dictionary) -> String:
	match HallLining.style_of(bd):
		HallLining.Style.GODOWN: return "godown"
		HallLining.Style.STATION: return "station"
		HallLining.Style.CLUB: return "club"
		HallLining.Style.FISH: return "fish"
		HallLining.Style.HOME: return "home"
	return "office"


## The four walls: [frame at the foot of the outer face, length].
static func walls(bd: Dictionary) -> Array:
	var out := []
	for s: Array in [[Vector3.BACK, bd.d, bd.w], [Vector3.FORWARD, bd.d, bd.w], [Vector3.RIGHT, bd.w, bd.d], [Vector3.LEFT, bd.w, bd.d]]:
		var n: Vector3 = s[0]
		out.append([Transform3D(Basis(Vector3.UP, atan2(n.x, n.z)), (bd.c as Vector3) + n * (float(s[1]) * 0.5 + HarbourMap.WALL * 0.5)), float(s[2])])
	return out


## How far along a wall its piers stand: midway between the windows (HarbourMap._facade's own spacing upstairs).
static func piers(length: float) -> Array[float]:
	var out: Array[float] = []
	var inner := 2.5
	var room := length * 0.5 - 1.25 - inner
	if room < 0.0:
		return out
	var count := int(floor(room / 3.2)) + 1
	var step := room / maxf(1.0, count - 1.0)
	for i in count - 1:
		for s: float in [-1.0, 1.0]:
			out.append(s * (inner + step * (i + 0.5)))
	return out


## Paper goes between the piers of a wall that has them down to the ground, never across one (WallWear asks).
static func between(bd: Dictionary, length: float, t: float, half: float) -> float:
	if not kind_of(bd) in ["godown", "station"] or bd.get("shop", false):
		return t
	for p in piers(length):
		var gap := t - p
		if absf(gap) < half + 0.2:
			return p + (half + 0.2) * (1.0 if gap >= 0.0 else -1.0)
	return t


static func add(root: Node3D, buildings: Array, openings: Array, wash_mat: Callable, mat_for: Callable) -> Array:
	var acc := {}
	var glow := {}
	var number := 0
	for bd: Dictionary in buildings:
		if bd.get("shop", false):
			continue
		if not acc.has(bd.sector):
			acc[bd.sector] = ShopFace._empty() + [PackedFloat32Array()]
			glow[bd.sector] = ShopFace._empty()
		_dress(acc[bd.sector], glow[bd.sector], bd, openings, number)
		number += 1
	var added := []
	for sector: String in acc:
		var a := ShopFace._arrays(acc[sector])
		a[Mesh.ARRAY_CUSTOM0] = acc[sector][5]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var mi := MeshInstance3D.new()
		mi.name = "HallFront_" + sector
		mi.mesh = mesh
		mi.material_override = mat_for.call(sector)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = FAR_M
		root.add_child(mi)
		added.append(mi)
		if not (glow[sector][0] as PackedVector3Array).is_empty():
			added.append(ShopFace._node(root, "HallDoorLight_" + sector, glow[sector], wash_mat.call(sector), 150.0))
	return added


static func material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("grain_tex", PartKit.grain_texture())
	return m


static func _put(acc: Array, id: String, build: Callable, xf: Transform3D, lamp: Vector4) -> void:
	if not _cache.has(id):
		var k := PartKit.new(true)
		build.call(k)
		var out := ShopFace._empty()
		for layer in [false, true]:
			var mesh := k._mesh_for(layer, false)
			if mesh:
				var a := BuildingParts._flat(mesh.surface_get_arrays(0))
				for i in 5:
					out[i].append_array(a[[Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2][i]])
		_cache[id] = out
	var part: Array = _cache[id]
	ShopFace._stamp(acc, part, xf)
	acc[5].append_array(HallFit._same([lamp.x, lamp.y, lamp.z, lamp.w], (part[0] as PackedVector3Array).size()))


static func _dress(acc: Array, glow: Array, bd: Dictionary, openings: Array, number: int) -> void:
	var kind := kind_of(bd)
	var h: float = bd.height
	var floors := roundi(h / HarbourMap.FLOOR_H)
	var top := h + (1.0 if bd.roof_access else 0.0)
	var c: Vector3 = bd.c
	var ground := absf(c.y) < 0.5
	var wall_no := 0
	for wl: Array in walls(bd):
		var xf: Transform3D = wl[0]
		var length: float = wl[1]
		var door := false
		var style := ""
		for o: Dictionary in openings:
			if o.door and (o.pos as Vector3).distance_to(xf.origin) < 0.6:
				door = true
				style = BuildingParts.door_style(o)
		var own_porch: bool = kind == "club" or kind == "station" and xf.basis.z.z > 0.5            # ClubFront, MetroFront
		var board: bool = style == "door_shutter" and bd.sector in BuildingParts.SIGN_SECTORS and kind != "godown"
		var lamp := Vector4(0, 0, 0, -1)
		if door and not own_porch:
			var at := xf * LAMP
			lamp = Vector4(at.x, at.y, at.z, 1.0 if kind in ["home", "godown"] else 0.0)
		var put := func(id: String, build: Callable, at: Vector3, stretch := Vector3.ONE) -> void:
			_put(acc, id, build, xf * Transform3D(Basis.from_scale(stretch), at), lamp)
		# --- the foot of the wall, the corners, the cornice
		var foot_h: float = {"godown": 0.55, "station": 1.05, "fish": 0.85, "home": 0.5, "office": 0.6, "club": 0.4}[kind]
		var sides := [[-length * 0.5 - 0.15, length * 0.5 + 0.15]]
		if door:
			sides = [[-length * 0.5 - 0.15, -1.34], [1.34, length * 0.5 + 0.15]]
		if ground:
			for s: Array in sides:
				var w: float = s[1] - s[0]
				var bits := maxi(1, roundi(w / 1.2))
				for i in bits:
					put.call("foot|%s|%d" % [kind, i % 3], func(k: PartKit) -> void: _foot(k, kind, foot_h, i % 3),
						Vector3(s[0] + (i + 0.5) * w / bits, 0, 0), Vector3(w / bits / 1.2, 1, 1))
		for s: float in [-1.0, 1.0]:
			if kind != "club":
				put.call("corner|%s|%.1f" % [kind, top], func(k: PartKit) -> void: _corner(k, kind, foot_h, top), Vector3(s * (length * 0.5 + 0.15), 0, 0), Vector3(-s, 1, 1))
		var teeth := maxi(2, roundi(length / 2.4))
		for i in teeth:
			put.call("cornice|" + kind, func(k: PartKit) -> void: _cornice(k, kind), Vector3(-length * 0.5 + (i + 0.5) * length / teeth, h, 0), Vector3(length / teeth / 2.4, 1, 1))
		# --- the piers between the windows
		var ps := piers(length)
		for i in ps.size():
			put.call("pier|%s|%d" % [kind, floors], func(k: PartKit) -> void: _pier(k, kind, foot_h, h), Vector3(ps[i], 0, 0))
		var bay := (absf(ps[0] - ps[2]) if ps.size() > 2 else 3.2)
		for i in ps.size():                                                    # the blank ground floors of godowns and stations
			var at := Vector3(ps[i] + signf(ps[i]) * bay * 0.5, 0, 0)
			if absf(at.x) > length * 0.5 - 1.2 or not ground:
				continue
			if kind == "godown":
				var n := (i + wall_no * 3) % 8 + 1
				if i % 4 < 2:
					put.call("vent", _vent, at)
				put.call("number|%d" % n, func(k: PartKit) -> void: _number(k, n), at)
			elif kind == "station" and i % 4 >= 2:
				var v := int(i / 2.0) % 2
				put.call("ad|%d" % v, func(k: PartKit) -> void: _ad(k, v), at)
		# --- upstairs
		if kind in ["home", "office"] and floors > 1 and ps.size() > 0:
			var p: float = ps[(wall_no + number) % ps.size()]
			put.call("cables|%d" % floors, func(k: PartKit) -> void: _cables(k, h), Vector3(p + 0.3, 0, 0))
			if kind == "home" or wall_no % 2 == 1:
				put.call("dish", _dish, Vector3(ps[(wall_no * 2 + number + 1) % ps.size()], h - 1.2, 0))
		# --- the door
		if door and ground and not own_porch:
			var title: String = "KALAPUR METRO" if kind == "station" else ("GODOWN %d" % (number % 7 + 1) if kind == "godown" else NAMES[number % NAMES.size()])
			if kind == "station":
				title = "WAY IN"
			if kind == "office" and bd.sector == "docks":
				title = "PORT OFFICE"
			put.call("door|" + kind, func(k: PartKit) -> void: _door(k, kind), Vector3.ZERO)
			if not board:
				put.call("hood|" + kind, func(k: PartKit) -> void: _hood(k, kind), Vector3.ZERO)
				put.call("title|" + title, func(k: PartKit) -> void: _title(k, kind, title), Vector3.ZERO)
				put.call("lamp", _lamp, Vector3.ZERO)
				_wash(glow, xf, lamp.w > 0.5, fposmod(number * 0.37 + wall_no * 0.13, 1.0))
			if kind == "godown" and floors > 1:
				put.call("hoist", _hoist, Vector3(0, h, 0))
		elif bd.roof_access and kind == "office" and wall_no == 0:
			put.call("roofname|%d" % number, func(k: PartKit) -> void: _roof_name(k, NAMES[number % NAMES.size()]), Vector3(0, h, 0))
		wall_no += 1


## The lamp's light: down the wall on both sides of the doorway and out over the ground. Nothing hangs in the doorway.
static func _wash(acc: Array, xf: Transform3D, warm: bool, id: float) -> void:
	var part := ShopFace._empty()
	var col := ShopFace.TUBE_WARM if warm else ShopFace.TUBE_COOL
	var bright := func(x: float, y: float) -> float:
		var d := Vector2(x, y - LAMP.y).length()
		return 0.42 * LAMP.z / 0.34 / (0.6 + d * d) * smoothstep(3.6, 1.6, d)
	for s: float in [-1.0, 1.0]:
		for i in 5:
			for j in 7:
				var x0 := 1.12 + i * 0.5
				var y0 := 0.02 + j * 0.45
				var q := [Vector3(s * x0, y0 + 0.45, 0.012), Vector3(s * (x0 + 0.5), y0 + 0.45, 0.012), Vector3(s * (x0 + 0.5), y0, 0.012), Vector3(s * x0, y0, 0.012)]
				var b := []
				for p: Vector3 in q:
					b.append(bright.call(p.x, p.y))
				ShopFace._quad(part, col, q, b)
	for i in 8:
		for j in 4:
			var x := -2.4 + i * 0.6
			var z := 0.05 + j * 0.75
			var q := [Vector3(x, 0.05, z), Vector3(x + 0.6, 0.05, z), Vector3(x + 0.6, 0.05, z + 0.75), Vector3(x, 0.05, z + 0.75)]
			var b := []
			for p: Vector3 in q:
				b.append(0.16 * smoothstep(2.35, 0.2, Vector2(p.x, p.z - 0.5).length()))
			ShopFace._quad(part, col, q, b)
	var ids := PackedVector2Array()
	ids.resize((part[0] as PackedVector3Array).size())
	ids.fill(Vector2(id, 0))
	part[4] = ids
	ShopFace._stamp(acc, part, xf)


# ---------------------------------------------------------------- the pieces

const PAINT := {"godown": STONE, "station": Color(0.3, 0.32, 0.34), "home": Color(0.44, 0.42, 0.37), "office": LIME, "club": DARK, "fish": LIME}


## 1.2 m of the wall's foot.
static func _foot(k: PartKit, kind: String, h: float, v: int) -> void:
	var col: Color = PAINT[kind]
	match kind:
		"station", "fish":                                                    # granite slabs, or the fish hall's tiles
			var tile := Color(0.33, 0.33, 0.34) if kind == "station" else Color(0.42, 0.47, 0.48)
			var n := 2 if kind == "station" else 6
			var rows := 2 if kind == "station" else 4
			k.box("polymer", tile * 0.35, Vector3(0, h * 0.5, 0.01), Vector3(1.2, h, 0.02))
			for i in n:
				for r in rows:
					var t := tile * (0.8 + 0.09 * float((i * 5 + r * 3 + v * 7) % 5))
					if kind == "fish" and r == rows - 1:
						t = Color(0.05, 0.2, 0.32)
					_tile(k, t, -0.6 + (i + 0.5) * 1.2 / n, (r + 0.5) * h / rows, 1.2 / n - 0.012, h / rows - 0.012)
			k.box("metal", STEEL, Vector3(0, h + 0.012, 0.015), Vector3(1.2, 0.024, 0.04))
		"godown":                                                             # dressed stone, two courses
			for r in 2:
				for i in 2:
					var w := 0.6
					var x := -0.6 + (i + 0.5) * w
					k.box("plaster", col * (0.8 + 0.08 * float((i * 3 + r * 5 + v * 2) % 5)), Vector3(x, (r + 0.5) * h * 0.5, 0.025), Vector3(w - 0.014, h * 0.5 - 0.014, 0.05 + 0.006 * ((i + r + v) % 3)))
			k.box("plaster", col * 0.4, Vector3(0, h * 0.5, 0.012), Vector3(1.2, h, 0.024))
			k.box("plaster", col, Vector3(0, h + 0.03, 0.035), Vector3(1.2, 0.06, 0.07))
		"club":
			k.box("polymer", DARK, Vector3(0, h * 0.5, 0.02), Vector3(1.2, h, 0.04))
			k.box("metal", GOLD, Vector3(0, h, 0.022), Vector3(1.2, 0.02, 0.05))
		_:
			k.box("plaster", col * 0.72, Vector3(0, h * 0.5, 0.02), Vector3(1.2, h, 0.04))
			k.box("plaster", col, Vector3(0, h + 0.02, 0.03), Vector3(1.2, 0.05, 0.06))


## Only its face: a hall has four thousand of them.
static func _tile(k: PartKit, col: Color, x: float, y: float, w: float, h: float) -> void:
	k.grid("plastic_gloss", col, [[Vector3(x - w * 0.5, y + h * 0.5, 0.026), Vector3(x + w * 0.5, y + h * 0.5, 0.026)],
		[Vector3(x - w * 0.5, y - h * 0.5, 0.026), Vector3(x + w * 0.5, y - h * 0.5, 0.026)]], false)


## A corner: its edge at x = 0, the wall toward +x.
static func _corner(k: PartKit, kind: String, foot_h: float, top: float) -> void:
	var col: Color = PAINT[kind]
	if kind == "godown":                                                      # long and short stones
		var y := foot_h + 0.06
		var i := 0
		while y < top - 0.3:
			var w := 0.52 if i % 2 == 0 else 0.32
			k.box("plaster", col * (0.82 + 0.07 * float((i * 3) % 5)), Vector3(w * 0.5 - 0.03, y + 0.15, 0.02), Vector3(w + 0.06, 0.285, 0.05))
			y += 0.3
			i += 1
		return
	if kind == "station":
		k.box("metal", STEEL, Vector3(0.05, (foot_h + top) * 0.5, 0.03), Vector3(0.2, top - foot_h, 0.07))
		return
	k.box("plaster", col, Vector3(0.14, (foot_h + top) * 0.5 - 0.1, 0.02), Vector3(0.38, top - foot_h - 0.2, 0.05))
	for f in range(1, int(top / 3.0) + 1):
		k.box("plaster", col * 1.08, Vector3(0.14, f * 3.0 - 0.3, 0.035), Vector3(0.44, 0.08, 0.08))


## 2.4 m of the top of the wall; y = 0 is the roof line.
static func _cornice(k: PartKit, kind: String) -> void:
	var col: Color = PAINT[kind]
	if kind == "station":
		k.box("metal", STEEL, Vector3(0, -0.24, 0.05), Vector3(2.4, 0.3, 0.1))
		k.box("lit", Color(0.0, 0.16, 0.2), Vector3(0, -0.42, 0.06), Vector3(2.4, 0.03, 0.02))
		return
	if kind == "club":
		k.box("polymer", DARK, Vector3(0, -0.2, 0.05), Vector3(2.4, 0.24, 0.1))
		k.box("metal", GOLD, Vector3(0, -0.33, 0.055), Vector3(2.4, 0.02, 0.11))
		return
	k.box("plaster", col, Vector3(0, -0.12, 0.09), Vector3(2.4, 0.09, 0.18))
	k.box("plaster", col * 0.92, Vector3(0, -0.2, 0.05), Vector3(2.4, 0.08, 0.1))
	k.box("plaster", col * 0.85, Vector3(0, -0.4, 0.015), Vector3(2.4, 0.05, 0.03))
	for i in 6 if kind != "office" else 8:
		var n := 6 if kind != "office" else 8
		k.box("plaster", col * 0.95, Vector3(-1.2 + (i + 0.5) * 2.4 / n, -0.28, 0.045), Vector3(0.11, 0.1, 0.09))


static func _pier(k: PartKit, kind: String, foot_h: float, h: float) -> void:
	var col: Color = PAINT[kind]
	match kind:
		"godown":
			k.box("plaster", col * 0.78, Vector3(0, (foot_h + h) * 0.5 - 0.2, 0.03), Vector3(0.3, h - foot_h - 0.4, 0.06))
			for y: float in [foot_h + 0.1, h - 0.52]:
				k.box("plaster", col, Vector3(0, y, 0.045), Vector3(0.38, 0.12, 0.09))
			# the plate of the tie rod that holds the front to the floor beams
			k.cyl("metal_dark", Color(0.09, 0.055, 0.04), Vector3(0, 2.86, 0.06), Vector3(0, 2.86, 0.085), 0.15, 0.135, 14)
			for a in 4:
				k.box("metal_dark", Color(0.075, 0.045, 0.035), Vector3(0, 2.86, 0.088), Vector3(0.27, 0.03, 0.014), Basis(Vector3.BACK, a * PI * 0.25))
			k.bolt(Vector3(0, 2.86, 0.09), Vector3.BACK, 0.035)
		"station":
			for s: float in [-1.0, 1.0]:
				k.box("metal", STEEL, Vector3(s * 0.06, (foot_h + h) * 0.5 - 0.2, 0.05), Vector3(0.02, h - foot_h - 0.4, 0.1))
			k.box("metal", STEEL * 0.8, Vector3(0, (foot_h + h) * 0.5 - 0.2, 0.02), Vector3(0.14, h - foot_h - 0.4, 0.04))
			for y: float in [2.95, 1.2]:
				k.bolt(Vector3(0, y, 0.04), Vector3.BACK, 0.018)
		"club":
			k.box("polymer", DARK * 1.4, Vector3(0, h * 0.5 + 1.35, 0.05), Vector3(0.24, h - 3.1, 0.1))
			k.box("lit", Color(0.5, 0.03, 0.26), Vector3(0, h * 0.5 + 1.35, 0.102), Vector3(0.025, h - 3.3, 0.006))
			for s: float in [-1.0, 1.0]:
				k.box("metal", GOLD, Vector3(s * 0.12, h * 0.5 + 1.35, 0.052), Vector3(0.012, h - 3.1, 0.106))
		"fish":
			k.box("plaster", col, Vector3(0, 1.6, 0.03), Vector3(0.26, 1.7, 0.06))
		"office":                                                             # three fins, Deco
			for x: float in [-0.09, 0.0, 0.09]:
				k.box("plaster", col * (1.05 if x == 0.0 else 0.9), Vector3(x, h * 0.5 + 1.35, 0.05 if x == 0.0 else 0.035), Vector3(0.05, h - 3.5, 0.1 if x == 0.0 else 0.07))
			k.box("plaster", col * 0.95, Vector3(0, 3.12, 0.045), Vector3(0.3, 0.07, 0.09))
		_:
			k.box("plaster", col, Vector3(0, h * 0.5 + 1.35, 0.02), Vector3(0.2, h - 3.3, 0.04))
			k.box("plaster", col * 1.06, Vector3(0, h - 0.5, 0.03), Vector3(0.26, 0.07, 0.06))
			k.box("plaster", col * 1.06, Vector3(0, 3.12, 0.03), Vector3(0.26, 0.07, 0.06))


static func _vent(k: PartKit) -> void:
	k.box("polymer", Color(0.012, 0.012, 0.012), Vector3(0, 2.25, 0.004), Vector3(0.9, 0.42, 0.008))
	for y: float in [2.03, 2.47]:
		k.box("plaster", STONE, Vector3(0, y, 0.03), Vector3(1.06, 0.07, 0.06))
	for s: float in [-1.0, 1.0]:
		k.box("plaster", STONE, Vector3(s * 0.49, 2.25, 0.025), Vector3(0.08, 0.4, 0.05))
	for i in 6:
		k.box("metal_dark", Color(0.1, 0.085, 0.07), Vector3(0, 2.08 + i * 0.068, 0.022), Vector3(0.9, 0.05, 0.006), Basis(Vector3.RIGHT, 0.6))


## A bay's number, stencilled on whitewash.
static func _number(k: PartKit, n: int) -> void:
	k.box("plaster", Color(0.5, 0.48, 0.42), Vector3(0, 1.36, 0.004), Vector3(0.62, 0.62, 0.008))
	k.words("paint_matte", Color(0.05, 0.05, 0.055), str(n), Vector3(0, 1.36, 0.0095), Vector3.RIGHT, Vector3.UP, 0.4)


static func _ad(k: PartKit, v: int) -> void:
	k.push(Transform3D(Basis(), Vector3(0, 0.36, 0)))
	HallFit._s_ad(k, v)
	k.pop()


## TV and broadband cables tied down the wall from the roof to a junction box, one slack loop.
static func _cables(k: PartKit, h: float) -> void:
	for i in 3:
		var x := i * 0.025
		k.tube("polymer", [Color(0.02, 0.02, 0.02), Color(0.3, 0.3, 0.28), Color(0.02, 0.02, 0.02)][i], PackedVector3Array([Vector3(x, h + 0.05, 0.02), Vector3(x, 3.3, 0.02), Vector3(x + 0.03 * i, 2.75, 0.03)]), 0.006, 4)
	k.tube("polymer", Color(0.02, 0.02, 0.02), PartKit.smooth(PackedVector3Array([Vector3(0.02, h - 0.9, 0.03), Vector3(0.18, h - 1.4, 0.05), Vector3(0.12, h - 1.9, 0.05), Vector3(0.02, h - 1.7, 0.03)]), 4), 0.005, 4)
	k.box("plastic_gloss", Color(0.36, 0.36, 0.33), Vector3(0.04, 2.66, 0.05), Vector3(0.24, 0.3, 0.1))
	k.box("metal", STEEL, Vector3(0.04, 2.83, 0.055), Vector3(0.28, 0.015, 0.13))


static func _dish(k: PartKit) -> void:
	k.tube("metal", STEEL, PackedVector3Array([Vector3(0, -0.2, 0.0), Vector3(0, -0.2, 0.22), Vector3(0, 0.0, 0.26)]), 0.018, 6)
	var aim := Vector3(0.35, 0.55, 0.75).normalized()
	var c := Vector3(0, 0.02, 0.27)
	k.lathe("paint_matte", Color(0.45, 0.46, 0.46), c, aim, PackedVector2Array([Vector2(0, 0), Vector2(0.15, 0.02), Vector2(0.3, 0.085), Vector2(0.305, 0.09), Vector2(0.15, 0.03), Vector2(0, 0.012)]), 18)
	var focus := c + aim * 0.32
	k.tube("metal", STEEL, PackedVector3Array([c + Vector3(0, -0.26, 0.16), focus]), 0.008, 4)
	k.cyl("plastic_gloss", Color(0.5, 0.5, 0.48), focus - aim * 0.05, focus + aim * 0.05, 0.028, -1.0, 8)


static func _door(k: PartKit, kind: String) -> void:
	var col: Color = PAINT[kind]
	var bucket := "metal" if kind == "station" else "plaster"
	for s: float in [-1.0, 1.0]:
		k.box(bucket, col * 1.05, Vector3(s * 1.24, 1.2, 0.04), Vector3(0.2, 2.4, 0.08))
		if kind == "godown":                                                  # lorries have hit these: striped guards
			for i in 6:
				k.box("paint_matte", Color(0.42, 0.3, 0.02) if i % 2 else Color(0.03, 0.03, 0.03), Vector3(s * 1.25, 0.1 + i * 0.18, 0.07), Vector3(0.2, 0.18, 0.1))
		else:
			k.box(bucket, col * 0.85, Vector3(s * 1.24, 0.12, 0.05), Vector3(0.26, 0.24, 0.1))
	# the plate with the house number, the letter boxes or the shift bell
	k.box("paint", Color(0.02, 0.08, 0.2), Vector3(1.55, 1.85, 0.012), Vector3(0.24, 0.17, 0.024))
	k.words("paint_matte", Color(0.55, 0.55, 0.5), "14" if kind == "home" else ("7A" if kind == "office" else "3"), Vector3(1.55, 1.85, 0.026), Vector3.RIGHT, Vector3.UP, 0.1)
	if kind == "home":
		for i in 6:
			var at := Vector3(1.47 + 0.17 * (i % 2), 1.6 - 0.15 * int(i / 2.0), 0.05)
			k.box("paint", [Color(0.18, 0.2, 0.2), Color(0.26, 0.06, 0.04), Color(0.05, 0.13, 0.1)][i % 3], at, Vector3(0.16, 0.14, 0.1))
			k.box("polymer", Color(0.01, 0.01, 0.01), at + Vector3(0, 0.035, 0.051), Vector3(0.11, 0.012, 0.002))
	else:
		k.box("plastic_gloss", Color(0.3, 0.3, 0.28), Vector3(1.5, 1.4, 0.02), Vector3(0.09, 0.14, 0.04))
		k.cyl("plastic_gloss", Color(0.4, 0.03, 0.02), Vector3(1.5, 1.4, 0.04), Vector3(1.5, 1.4, 0.052), 0.02, -1.0, 8)


## The slab over the door, with what holds it up.
static func _hood(k: PartKit, kind: String) -> void:
	var col: Color = PAINT[kind]
	if kind in ["godown", "station"]:                                         # a sheet of tin on angle brackets
		for s: float in [-1.0, 1.0]:
			k.tube("metal_dark", IRON, PackedVector3Array([Vector3(s * 1.3, 2.92, 0.0), Vector3(s * 1.3, 2.84, 0.95)]), 0.02, 5)
			k.tube("metal_dark", IRON, PackedVector3Array([Vector3(s * 1.3, 2.5, 0.0), Vector3(s * 1.3, 2.84, 0.8)]), 0.016, 5)
		for i in 15:
			k.box("metal", Color(0.24, 0.25, 0.26) * (0.85 + 0.12 * (i % 3)), Vector3(-1.47 + i * 0.21, 2.915 + (0.012 if i % 2 else 0.0), 0.5), Vector3(0.212, 0.012, 1.02), Basis(Vector3.RIGHT, 0.085))
		return
	k.box("plaster", col, Vector3(0, 2.9, 0.42), Vector3(3.0, 0.1, 0.84))
	k.box("plaster", col * 1.08, Vector3(0, 2.92, 0.845), Vector3(3.04, 0.14, 0.03))
	k.box("plaster", col * 0.9, Vector3(0, 2.83, 0.35), Vector3(2.86, 0.04, 0.68))
	for s: float in [-1.0, 1.0]:
		k.plate("plaster", col * 0.95, Vector3(s * 1.24, 2.82, 0.0), Vector3.BACK, Vector3.UP, PackedVector2Array([Vector2(0, 0), Vector2(0.6, 0), Vector2(0.52, -0.1), Vector2(0.2, -0.16), Vector2(0.12, -0.36), Vector2(0, -0.4)]), 0.14)


static func _title(k: PartKit, kind: String, title: String) -> void:
	var w := 2.5
	if kind == "godown":
		k.box("wood", Color(0.05, 0.1, 0.13), Vector3(0, 3.3, 0.05), Vector3(w, 0.44, 0.04))
		k.box("paint_matte", Color(0.5, 0.48, 0.4), Vector3(0, 3.3, 0.071), Vector3(w - 0.08, 0.36, 0.002))
		k.box("paint_matte", Color(0.05, 0.1, 0.13), Vector3(0, 3.3, 0.073), Vector3(w - 0.11, 0.33, 0.002))
		k.words("paint_matte", Color(0.55, 0.53, 0.45), title, Vector3(0, 3.3, 0.0755), Vector3.RIGHT, Vector3.UP, 0.24)
	elif kind == "station":
		k.box("metal_dark", IRON, Vector3(0, 3.32, 0.06), Vector3(1.9, 0.4, 0.1))
		k.box("lit", Color(0.0, 0.1, 0.14), Vector3(0, 3.32, 0.112), Vector3(1.82, 0.32, 0.004))
		k.words("lit", Color(0.5, 0.55, 0.52), title, Vector3(0, 3.32, 0.116), Vector3.RIGHT, Vector3.UP, 0.2)
	else:                                                                     # raised letters: a shadow line behind the face
		k.box("plaster", Color(0.1, 0.11, 0.1), Vector3(0, 3.28, 0.02), Vector3(w, 0.42, 0.04))
		for y: float in [3.05, 3.51]:
			k.box("plaster", LIME, Vector3(0, y, 0.035), Vector3(w + 0.08, 0.045, 0.07))
		k.words("plaster", Color(0.05, 0.045, 0.04), title, Vector3(0.012, 3.268, 0.0415), Vector3.RIGHT, Vector3.UP, 0.21)
		k.words("paint_matte", Color(0.66, 0.58, 0.4), title, Vector3(0, 3.28, 0.056), Vector3.RIGHT, Vector3.UP, 0.21)


static func _roof_name(k: PartKit, title: String) -> void:
	k.box("plaster", Color(0.1, 0.11, 0.1), Vector3(0, 0.5, 0.02), Vector3(5.2, 0.74, 0.04))
	for y: float in [0.1, 0.9]:
		k.box("plaster", LIME, Vector3(0, y, 0.035), Vector3(5.3, 0.06, 0.07))
	k.words("plaster", Color(0.05, 0.045, 0.04), title, Vector3(0.02, 0.48, 0.0415), Vector3.RIGHT, Vector3.UP, 0.44)
	k.words("paint_matte", Color(0.66, 0.58, 0.4), title, Vector3(0, 0.5, 0.06), Vector3.RIGHT, Vector3.UP, 0.44)


## A tube in a tin reflector under the hood.
static func _lamp(k: PartKit) -> void:
	k.box("metal", Color(0.4, 0.41, 0.4), LAMP + Vector3(0, 0.07, 0), Vector3(1.24, 0.05, 0.12))
	k.box("lit", Color(0.56, 0.56, 0.5), LAMP + Vector3(0, 0.03, 0), Vector3(1.16, 0.03, 0.03))
	for s: float in [-0.5, 0.5]:
		k.box("metal_dark", IRON, LAMP + Vector3(s, 0.13, 0), Vector3(0.02, 0.1, 0.02))


## The godown's beam over the loading door, with its pulley, hook and rope tied back.
static func _hoist(k: PartKit) -> void:
	var y := -0.62
	for z: Array in [[0.07, 0.014], [-0.07, 0.014]]:
		k.box("metal_dark", Color(0.13, 0.08, 0.055), Vector3(0, y + float(z[0]), 0.75), Vector3(0.12, 0.016, 1.5))
	k.box("metal_dark", Color(0.11, 0.07, 0.05), Vector3(0, y, 0.75), Vector3(0.012, 0.13, 1.5))
	k.tube("metal_dark", Color(0.11, 0.07, 0.05), PackedVector3Array([Vector3(0, y + 0.45, 0.02), Vector3(0, y + 0.08, 1.2)]), 0.016, 6)
	k.torus("metal", STEEL * 0.7, Vector3(0, y - 0.2, 1.36), Vector3.RIGHT, 0.09, 0.025, 14, 6)
	k.box("metal_dark", IRON, Vector3(0, y - 0.13, 1.36), Vector3(0.09, 0.2, 0.04))
	for s: float in [-1.0, 1.0]:
		k.tube("fabric", Color(0.4, 0.32, 0.2), PartKit.smooth(PackedVector3Array([Vector3(0, y - 0.2, 1.36 + s * 0.1), Vector3(0, y - 0.85, 1.36 + s * 0.05)]), 2), 0.012, 5)
	k.tube("metal", STEEL * 0.6, PartKit.smooth(PackedVector3Array([Vector3(0, y - 0.85, 1.36), Vector3(0, y - 0.95, 1.36), Vector3(0, y - 1.02, 1.42), Vector3(0, y - 1.1, 1.36), Vector3(0, y - 1.03, 1.3)]), 3), 0.018, 6)
