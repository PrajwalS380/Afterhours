class_name DriftMemory
extends Node3D
## "Drift memory" (SYS-C1 AC4, D-1172): the Drift replayed offline for anyone, above all those who missed it. It
## stands in the Night Market at the south end of the lane and plays every step on a fast clock (DriftLook.replay),
## with the same captions, haze and dust columns players saw live. The recap from the server says which districts
## fell and whether you were there; without a connection it plays the whole script. No network play, no rewards.

const BOOT := "res://game/scenes/boot/boot.tscn"

var api = SocialApi.new()
var world_id := ""
var leave_to := BOOT                 ## tests set "" (stay)
var fetch := true                    ## tests set false (no network)
var drift: DriftLook
var camera: Camera3D
var recap := {}
var _t := 0.0
var _who: Label


func _ready() -> void:
	HubDistrict.build(self)
	if DisplayServer.get_name() != "headless":
		HubDistrict.add_street(self)
		HubDistrict.add_train(self)
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.current = true
	add_child(camera)
	Graphics.apply(self)
	var pl := PhaseLook.install(self)
	pl.clock = null
	pl.set_process(false)   # the replay owns the light; the live clock doesn't matter here
	drift = DriftLook.install(self, pl, null)
	drift.auto_poll = false
	_build_ui()
	var steps: Array = []
	if fetch:
		if world_id == "":
			var w = Settings.get_value("profile", "world_id")
			world_id = str(w) if w != null else ""
		if world_id != "":
			var r: Dictionary = await api.drift_recap(world_id)
			if not is_inside_tree():
				return
			if r.ok and r.data is Dictionary:
				recap = r.data
				steps = recap.get("steps", [])
	_who.text = who_line(recap)
	drift.replay(steps)


## The line under the title: where you were, or that you missed it.
static func who_line(r: Dictionary) -> String:
	if r.get("i_was_there", false) == true:
		return UiKit.t("You were there.")
	if r.is_empty():
		return UiKit.t("The Drift, as Kalapur saw it.")
	return UiKit.t("You missed it. This is how it went.")


func _process(delta: float) -> void:
	_t += delta
	# A slow walk up the lane, looking north through the arch at the skyline.
	var k := fmod(_t, 120.0) / 120.0
	var shake := float(drift.current.get("shake", 0.0)) if drift else 0.0
	var sway := Vector3(sin(_t * 7.3) * 0.6 + sin(_t * 12.1) * 0.4, sin(_t * 8.7) * 0.6 + sin(_t * 14.3) * 0.4, 0.0) * 0.07 * shake
	camera.position = Vector3(1.5 * sin(_t * 0.07), 2.2, lerpf(22.0, 4.0, k)) + sway
	camera.rotation = Vector3(deg_to_rad(9.0), deg_to_rad(4.0 * sin(_t * 0.05)), 0.0)
	if drift and drift.replay_done():
		drift.replay(recap.get("steps", []))   # play it again from the warning


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var box := VBoxContainer.new()
	box.position = Vector2(28, 92)
	layer.add_child(box)
	var title := Label.new()
	title.text = UiKit.t("DRIFT MEMORY")
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.72))
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	box.add_child(title)
	_who = Label.new()
	_who.add_theme_font_size_override("font_size", 18)
	_who.add_theme_constant_override("outline_size", 5)
	_who.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	box.add_child(_who)
	var back := UiKit.button(UiKit.t("‹ Back"), 20, _leave)
	back.name = "Back"
	back.position = Vector2(28, 24)
	layer.add_child(back)


func _leave() -> void:
	if leave_to != "":
		get_tree().change_scene_to_file(leave_to)
