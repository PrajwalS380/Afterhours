extends Node
## Close-up renders of one vehicle model for the realism pass: a studio with a soft key light, a city-dusk sky to
## reflect in the metal, and a damp concrete floor. Shots: three-quarter front and rear, both sides, and close-ups of
## the engine, front wheel, cockpit and tail.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/vehicle_render.tscn -- --out /tmp/veh --vehicle tez [--shots side_r,engine] [--tier high] [--hurt 0.7] [--off 1]

const Cmdline := preload("res://game/core/cmdline.gd")

const SHOTS := {   ## name: [camera position, look-at point, fov]
	"front34": [Vector3(-1.9, 1.15, -2.4), Vector3(0, 0.6, 0), 45.0],
	"rear34": [Vector3(1.9, 1.2, 2.4), Vector3(0, 0.6, 0), 45.0],
	"side_r": [Vector3(3.4, 0.8, 0.0), Vector3(0, 0.6, 0), 40.0],
	"side_l": [Vector3(-3.4, 0.8, 0.0), Vector3(0, 0.6, 0), 40.0],
	"engine": [Vector3(1.0, 0.6, -0.25), Vector3(0, 0.5, -0.1), 50.0],
	"engine_l": [Vector3(-1.0, 0.6, 0.1), Vector3(0, 0.5, 0.05), 50.0],
	"wheel": [Vector3(-0.9, 0.55, -1.4), Vector3(0, 0.35, -0.65), 48.0],
	"cockpit": [Vector3(0.0, 1.55, 0.45), Vector3(0, 0.95, -0.45), 60.0],
	"tail": [Vector3(0.8, 1.2, 1.8), Vector3(0, 0.75, 0.7), 48.0],
	# cars (realism pass): whole car, straight on, wheel and the driver's seat
	"car34": [Vector3(-3.4, 1.7, -4.3), Vector3(0, 0.7, 0), 40.0],
	"car_rear34": [Vector3(3.4, 1.8, 4.3), Vector3(0, 0.7, 0), 40.0],
	"car_front": [Vector3(0.0, 1.0, -5.4), Vector3(0, 0.7, 0), 32.0],
	"car_rear": [Vector3(0.0, 1.1, 5.4), Vector3(0, 0.7, 0), 32.0],
	"car_side": [Vector3(5.6, 1.0, 0.0), Vector3(0, 0.75, 0), 42.0],
	"car_wheel": [Vector3(-1.75, 0.6, -2.3), Vector3(-0.7, 0.35, -1.2), 40.0],
	"car_inside": [Vector3(0.36, 1.12, 0.05), Vector3(0.28, 0.98, -1.0), 72.0],
	"car_dash": [Vector3(-0.32, 1.16, 0.12), Vector3(0.16, 0.86, -0.75), 62.0],
	"car_seats": [Vector3(-0.1, 1.25, -0.72), Vector3(0.12, 0.72, 0.3), 78.0],
	"car_door": [Vector3(-0.05, 1.12, 0.1), Vector3(0.85, 0.66, -0.42), 66.0],
	"car_dials": [Vector3(0.38, 1.05, -0.32), Vector3(0.36, 0.95, -0.7), 34.0],
	"car_lamp": [Vector3(-1.25, 0.95, -2.75), Vector3(-0.55, 0.66, -1.95), 34.0],
	"car_low": [Vector3(-1.9, 0.12, -1.0), Vector3(0.3, 0.32, 0.4), 50.0],
	"car_window": [Vector3(-2.3, 1.45, -0.6), Vector3(0, 1.05, 0.0), 45.0],
	# boats (realism pass): whole boat, stern with the motor, the cockpit from above
	"boat34": [Vector3(-5.2, 2.6, -6.2), Vector3(0, 0.6, 0), 40.0],
	"boat_rear34": [Vector3(4.6, 2.3, 6.4), Vector3(0, 0.6, 0.4), 40.0],
	"boat_side": [Vector3(8.5, 1.3, 0.0), Vector3(0, 0.6, 0), 42.0],
	"boat_motor": [Vector3(1.9, 1.3, 5.2), Vector3(0, 0.5, 2.6), 40.0],
	"boat_top": [Vector3(0.0, 4.8, 4.2), Vector3(0, 0.5, -0.2), 50.0],
}


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://vehicle"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.set_value("graphics", "quality_tier", str(args.get("tier", "high")))
	Graphics.refresh()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.09, 0.12, 0.2)
	sky_mat.sky_horizon_color = Color(0.55, 0.42, 0.36)
	sky_mat.ground_horizon_color = Color(0.22, 0.2, 0.2)
	sky_mat.ground_bottom_color = Color(0.05, 0.05, 0.06)
	sky_mat.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.7
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	e.ssr_enabled = true
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.86, 0.7)
	key.light_energy = 1.6
	key.shadow_enabled = str(Cmdline.current().get("shadows", "1")) == "1"
	key.directional_shadow_max_distance = 20.0
	key.rotation_degrees = Vector3(-38, -50, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.7, 1.0)
	rim.light_energy = 0.5
	rim.rotation_degrees = Vector3(-20, 140, 0)
	add_child(rim)
	var fill := OmniLight3D.new()            # a soft studio fill so the shadow side still shows its parts
	fill.light_energy = 1.2
	fill.omni_range = 12.0
	fill.position = Vector3(-3.0, 2.5, -2.0)
	add_child(fill)
	var fill2 := OmniLight3D.new()
	fill2.light_energy = 1.0
	fill2.omni_range = 12.0
	fill2.position = Vector3(3.0, 2.0, 2.5)
	add_child(fill2)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.3, 0.3, 0.31)
	fm.roughness = 0.45
	fl.material_override = fm
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fl)
	if args.has("guns"):
		await _guns(out)
		return
	if args.has("props"):
		await _props(out)
	if args.has("parts"):
		await _parts(out)
		return
	if args.has("loot"):
		await _loot(out)
		return
	if args.has("armed"):
		await _armed(out, str(args.get("armed", "kestrel_ar")))
		return
	var id := str(args.get("vehicle", "tez"))
	var data: VehicleData = load("res://game/data/vehicles/%s.tres" % id)
	var look: Node3D = BoatLook.build(data) if data.kind == "boat" else VehicleLook.build(data)
	add_child(look)
	if look.has_method("set_engine"):
		look.call("set_engine", true)
	if look is CarLook and look._dials:   # D-1605: driving at 62, turning a little
		look._dials.set_instance_shader_parameter("kmh", 62.0)
		look._dials.set_instance_shader_parameter("revs", 0.46)
		look._dials.set_instance_shader_parameter("lit", 1.0)
		look._steering.rotation.y = float(args.get("steer", "0"))
	if args.has("hurt"):                  # C-16: how it looks with this share of its health gone (--hurt 0.7)
		for m: MeshInstance3D in look.find_children("*", "MeshInstance3D", true, false):
			m.set_instance_shader_parameter("hurt", float(args.hurt))
	if args.has("off") and look.has_method("set_engine"):
		look.call("set_engine", false)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var wanted := str(args.get("shots", ""))
	for name in SHOTS:
		if wanted != "" and not (name in wanted.split(",")):
			continue
		var s: Array = SHOTS[name]
		cam.position = s[0]
		cam.look_at(s[1])
		cam.fov = s[2]
		for f in 20:
			await get_tree().process_frame
		var path := out.path_join("%s_%s.png" % [id, name])
		get_viewport().get_texture().get_image().save_png(path)
		print("saved ", path)
	get_tree().quit()


## Every gun side by side (right side, then left), plus a close three-quarter of each.
func _guns(out: String) -> void:
	var ids := ["kestrel_ar", "mamba", "vesper9", "breaker", "longshot", "volt_t2"]
	# --atts optic_4x,muzzle_comp,... puts those attachments on every gun they fit (realism pass check)
	var atts := {}
	var ua := OS.get_cmdline_user_args()
	var ai := ua.find("--atts")
	if ai >= 0 and ai + 1 < ua.size():
		for a in ua[ai + 1].split(","):
			atts[str(ItemTable.ATTACHMENTS[a].slot)] = a
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var guns := []
	for i in ids.size():
		var g := GunLook.build(ids[i])
		add_child(g)
		g.position = Vector3(0, 1.62 - i * 0.25, 0.0)    # stacked, muzzles pointing to −z
		if not atts.is_empty():
			g.set_attachments(atts)
		guns.append(g)
	cam.fov = 36.0
	cam.position = Vector3(2.5, 1.0, -0.15)
	cam.look_at(Vector3(0.0, 1.0, -0.15))
	for f in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out.path_join("guns_all.png"))
	print("saved ", out.path_join("guns_all.png"))
	for i in ids.size():
		var g: Node3D = guns[i]
		var c := g.global_position + Vector3(0.0, 0.0, 0.0)
		cam.fov = 38.0
		cam.position = c + Vector3(0.62, 0.14, 0.18)
		cam.look_at(c + Vector3(0.0, -0.02, -0.15))
		for f in 12:
			await get_tree().process_frame
		var path := out.path_join("gun_%s.png" % ids[i])
		get_viewport().get_texture().get_image().save_png(path)
		print("saved ", path)
	get_tree().quit()


## A person holding a gun, aiming: from behind over the shoulder (the match view) and from the side.
func _armed(out: String, gun: String) -> void:
	var h := StandInHuman.new()
	h.armed = true
	h.gun_id = gun
	var gear := str(Cmdline.current().get("gear", "0,0")).split(",")     # --gear 2,3 = vest L2, helmet L3
	h.set_gear(int(gear[0]), int(gear[1]) if gear.size() > 1 else 0)
	add_child(h)
	h.rotation.y = 0.0
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var shots := {"over_shoulder": [Vector3(0.55, 1.75, 1.6), Vector3(0.1, 1.35, -2.0), 55.0],
		"side": [Vector3(2.0, 1.4, -0.3), Vector3(0, 1.3, -0.3), 40.0],
		"front": [Vector3(-0.8, 1.5, -2.2), Vector3(0, 1.35, 0), 40.0]}
	for name in shots:
		var s: Array = shots[name]
		cam.position = s[0]
		cam.look_at(s[1])
		cam.fov = s[2]
		for f in 25:
			await get_tree().process_frame
		var path := out.path_join("armed_%s_%s.png" % [gun, name])
		get_viewport().get_texture().get_image().save_png(path)
		print("saved ", path)
	get_tree().quit()


## Every ground item laid out on the floor (realism pass, D-1215): an overview, then a close look at each group.
func _loot(out: String) -> void:
	var groups := [["ammo_9mm", "ammo_rifle", "ammo_marksman", "ammo_shell"], ["bandage", "medkit", "adrenaline", "cash_small"],
		["frag", "smoke", "flash", "cash_bundle"], ["optic_reddot", "optic_2x", "optic_4x", "muzzle_comp"],
		["grip_vertical", "mag_ext", "tag", "kestrel_ar"], ["vest_2", "helmet_1", "helmet_2", "helmet_3"],
		["clue:document", "clue:phone", "clue:key", "clue:footage"], ["clue:witness", "vest_1", "vest_3", "mamba"]]
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for gi in groups.size():
		var row: Array = groups[gi]
		for i in row.size():
			var id := str(row[i])
			var ck := ""
			if id.begins_with("clue:"):
				ck = id.substr(5)
				id = "clue"
			var m := LootLook.build(id, str(ItemTable.item(id).get("kind", "")), ck)
			add_child(m)
			m.position = Vector3(-0.75 + i * 0.5, 0.0, -2.0 + gi * 0.55)
	cam.fov = 50.0
	cam.position = Vector3(0, 3.2, 2.4)
	cam.look_at(Vector3(0, 0, -0.2))
	for f in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out.path_join("loot_all.png"))
	print("saved ", out.path_join("loot_all.png"))
	for gi in groups.size():
		var z := -2.0 + gi * 0.55
		cam.fov = 40.0
		cam.position = Vector3(0.0, 0.42, z + 0.62)
		cam.look_at(Vector3(0.0, 0.02, z))
		cam.fov = 62.0
		for f in 12:
			await get_tree().process_frame
		var path := out.path_join("loot_%d.png" % gi)
		get_viewport().get_texture().get_image().save_png(path)
		print("saved ", path)
	get_tree().quit()


## The part-built street props in a row against a wall (realism pass, D-1217).
func _props(out: String) -> void:
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(16, 5, 0.3)
	wall.mesh = bm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.55, 0.5, 0.44)
	wall.material_override = wm
	wall.position = Vector3(0, 2.5, -0.75)
	add_child(wall)
	var ids := StreetProps.IDS
	for i in ids.size():
		var n := StreetProps.build(ids[i])
		n.position = Vector3(-6.0 + i * 2.5, 0, 0)
		add_child(n)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 60.0
	cam.position = Vector3(0, 2.2, 7.5)
	cam.look_at(Vector3(0, 1.4, 0))
	for f in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out.path_join("props_all.png"))
	print("saved props_all")
	for i in ids.size():
		var x := -6.0 + i * 2.5
		cam.fov = 45.0
		cam.position = Vector3(x + 1.2, 2.0, 2.6)
		cam.look_at(Vector3(x, 1.5 if StreetProps.is_wall(ids[i]) else 0.8, -0.2))
		for f in 12:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join("prop_%s.png" % ids[i]))
		print("saved ", ids[i])
	get_tree().quit()



## A small two-floor building made like HarbourMap's, dressed with BuildingParts, and a loose ramp with its stairs
## (realism pass, D-1218).
func _parts(out: String) -> void:
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.55, 0.52, 0.47)
	var box := func(pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		m.mesh = bm
		m.material_override = wm
		m.position = pos
		m.rotation_degrees = rot
		add_child(m)
	var c := Vector3.ZERO
	var w := 12.0
	var d := 8.0
	var openings := []
	var styles := {"s": "wall", "e": "warehouse"}
	for side in ["s", "e", "n", "w"]:
		var along_x: bool = side == "n" or side == "s"
		var length := w if along_x else d
		var offset := Vector3(0, 0, (-d if side == "n" else d) * 0.5) if along_x else Vector3((-w if side == "w" else w) * 0.5, 0, 0)
		for f in 2:
			var y0 := f * 3.0
			var door: bool = f == 0 and side in ["s", "e"]
			var gap := 2.2 if door else 1.6
			var gb := 0.0 if door else 1.0
			var gt := 2.4 if door else 2.2
			var seg := (length - gap) * 0.5
			for sgn in [-1.0, 1.0]:
				var al: float = sgn * (gap * 0.5 + seg * 0.5)
				box.call(c + offset + (Vector3(al, 0, 0) if along_x else Vector3(0, 0, al)) + Vector3(0, y0 + 1.5, 0),
					Vector3(seg, 3.0, 0.3) if along_x else Vector3(0.3, 3.0, seg))
			if gb > 0.0:
				box.call(c + offset + Vector3(0, y0 + gb * 0.5, 0), Vector3(gap, gb, 0.3) if along_x else Vector3(0.3, gb, gap))
			box.call(c + offset + Vector3(0, y0 + gt + (3.0 - gt) * 0.5, 0), Vector3(gap, 3.0 - gt, 0.3) if along_x else Vector3(0.3, 3.0 - gt, gap))
			var yaw: float = {"s": 0.0, "n": PI, "e": PI * 0.5, "w": -PI * 0.5}[side]
			openings.append({"sector": "apartments" if side != "e" else "market", "pos": c + offset + Vector3(0, y0 + gb, 0),
				"yaw": yaw, "door": door, "floor": f, "style": styles.get(side, "wall")})
	box.call(Vector3(0, 6.0 - 0.125, 0), Vector3(w, 0.25, d))
	box.call(Vector3(0, 3.0 - 0.125, -1.0), Vector3(w, 0.25, d - 2.0))
	# A loose ramp outside to show the stairs.
	var ramp_x := 11.0
	var z_low := 3.0
	var ang := rad_to_deg(atan2(3.0, 4.8))
	box.call(Vector3(ramp_x, 1.5 - 0.106, z_low - 2.4), Vector3(2.4, 0.25, sqrt(4.8 * 4.8 + 9.0)), Vector3(ang, 0, 0))
	var ramps := [{"sector": "apartments", "pos": Vector3(ramp_x, 0, z_low + 0.066), "side": 1.0}]
	var blds := [{"sector": "apartments", "c": c, "w": w, "d": d, "height": 6.0, "roof_access": false}]
	var holder := Node3D.new()
	add_child(holder)
	BuildingParts.add(holder, openings, ramps, blds)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var shots := [["parts_all", 60.0, Vector3(14, 4.0, 16), Vector3(2, 2.5, 0)],
		["parts_window", 40.0, Vector3(2.2, 4.6, 6.5), Vector3(0, 4.4, 4.0)],
		["parts_door", 45.0, Vector3(1.5, 1.7, 7.0), Vector3(0, 1.3, 4.0)],
		["parts_shutter", 45.0, Vector3(11.0, 1.8, 1.5), Vector3(6.0, 1.6, 0)],
		["parts_stairs", 50.0, Vector3(14.5, 3.0, 5.5), Vector3(11, 1.0, 0.5)],
		["parts_slide", 40.0, Vector3(10.5, 4.6, -2.0), Vector3(6, 4.2, 0)],
		["parts_room_n", 70.0, Vector3(2.5, 1.6, 3.2), Vector3(0, 2.0, -4)],
		["parts_room_w", 70.0, Vector3(3.0, 1.6, 0.5), Vector3(-6, 1.5, -1.2)],
		["parts_room_e", 70.0, Vector3(-3.0, 1.6, 0.5), Vector3(6, 1.6, -1.6)]]
	for sh in shots:
		cam.fov = sh[1]
		cam.position = sh[2]
		cam.look_at(sh[3])
		for f in 12:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join("%s.png" % sh[0]))
		print("saved ", sh[0])
	get_tree().quit()
