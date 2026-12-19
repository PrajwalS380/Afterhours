extends Node
## Picture of any scene (menus, lobby, results) for review without a phone.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/scene_render.tscn -- --scene res://game/scenes/boot/boot.tscn --out /tmp/ui [--frames 90] [--name boot]
##     [--control res://game/ui/settings_panel.gd]   (a screen built in code: its script is made with new())
##     [--set profile/intro_seen=true,profile/tutorial_done=true]   (written to this machine's settings file)

const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://ui"))
	DirAccess.make_dir_recursive_absolute(out)
	for pair in str(args.get("set", "")).split(",", false):
		var kv := pair.split("=")
		var key := kv[0].split("/")
		Settings.set_value(key[0], key[1], str_to_var(kv[1]) if kv.size() > 1 else true)
	var path := str(args.get("scene", "res://game/scenes/boot/boot.tscn"))
	if args.has("control"):
		path = str(args.control)
		var layer := CanvasLayer.new()
		add_child(layer)
		layer.add_child((load(path) as GDScript).new())
	else:
		add_child((load(path) as PackedScene).instantiate())
	for i in int(args.get("frames", 90)):
		await get_tree().process_frame
	var file := out.path_join(str(args.get("name", path.get_file().get_basename())) + ".png")
	get_viewport().get_texture().get_image().save_png(file)
	print("saved ", file)
	get_tree().quit()
