extends Node
## Close-up renders of one vehicle model for the realism pass: a studio with a soft key light, a city-dusk sky to
## reflect in the metal, and a damp concrete floor. Shots: three-quarter front and rear, both sides, and close-ups of
## the engine, front wheel, cockpit and tail.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/vehicle_render.tscn -- --out /tmp/veh --vehicle tez [--shots side_r,engine] [--tier high]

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
	var id := str(args.get("vehicle", "tez"))
	var data: VehicleData = load("res://game/data/vehicles/%s.tres" % id)
	var look: Node3D = BoatLook.build(data) if data.kind == "boat" else VehicleLook.build(data)
	add_child(look)
	if look.has_method("set_engine"):
		look.call("set_engine", true)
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
