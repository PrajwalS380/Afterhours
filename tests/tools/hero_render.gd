extends Node
## Renders the Docks hero block (R3) from its named camera shots and saves PNGs.
## Usage (needs a display; in containers use xvfb-run + Mesa's software Vulkan):
##   xvfb-run -a godot --rendering-method forward_plus --resolution 1600x720 --path . \
##     res://tests/tools/hero_render.tscn -- --out /tmp/hero [--shots street,puddles] [--warm 90]

const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://hero"))
	DirAccess.make_dir_recursive_absolute(out)
	var scene: Node3D = load("res://game/scenes/hero_docks/hero_docks.tscn").instantiate()
	add_child(scene)
	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.far = 600.0
	scene.add_child(cam)
	cam.current = true
	var wanted := str(args.get("shots", ""))
	var warm := int(args.get("warm", 60))
	for name in scene.cameras:
		if wanted != "" and not (name in wanted.split(",")):
			continue
		var shot: Array = scene.cameras[name]
		cam.position = shot[0]
		cam.rotation_degrees = shot[1]
		for i in warm:   # let volumetric fog, SSR and particles settle
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		var path := out.path_join("docks_%s.png" % name)
		img.save_png(path)
		print("saved ", path)
	if str(args.get("match", "")) != "":
		await _match_shot(scene, cam, out)
	get_tree().quit()


## The real match screen: the player body, camera rig, CombatHud and TouchControls from the game.
func _match_shot(scene: Node3D, cam: Camera3D, out: String) -> void:
	cam.current = false
	var player: PlayerBody = load("res://game/actors/player.tscn").instantiate()
	player.position = Vector3(2.2, 0.0, -3.0)
	player.display_name = "You"
	scene.add_child(player)
	player.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	var rig: CameraRig = load("res://game/camera/camera_rig.tscn").instantiate()
	rig.view = CameraRig.View.TPP
	scene.add_child(rig)
	rig.target = player
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := CombatHud.new()
	layer.add_child(hud)
	hud.attach(player, rig)
	var touch := TouchControls.new()
	layer.add_child(touch)
	var yaw := deg_to_rad(-38.0)
	for i in 40:
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.yaw = yaw
		c.pitch = -0.05
		player.apply_command(c, 1.0 / 30.0)
		if "yaw" in rig:
			rig.yaw = yaw
		if "pitch" in rig:
			rig.pitch = -0.05
	for i in 40:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var path := out.path_join("docks_match.png")
	img.save_png(path)
	print("saved ", path)
