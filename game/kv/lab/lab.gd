extends Control
## First screen of a test build for the phone: which test do you want? (K-01, K-04)

const TESTS := [["The first night, from the beginning", "res://game/kv/play/kv_night.tscn", true], ["Speed test, 10 minutes", "res://game/kv/lab/speed.tscn"], ["Walk in the grey lane", "res://game/kv/lab/lane_try.tscn"],
	["The lane at night, with its people", "res://game/kv/play/kv_night.tscn"],
	["The lane in a flood, to look at", "res://game/kv/play/kv_night.tscn", false, 3.2]]


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("191919")
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	add_child(box)
	for t: Array in TESTS:
		var b := Button.new()
		b.text = t[0]
		b.custom_minimum_size = Vector2(520, 110)
		b.pressed.connect(func() -> void:
			KvWake.wanted = t.size() == 3
			KvNight.water = t[3] if t.size() > 3 else 0.0
			get_tree().change_scene_to_file.call_deferred(t[1]))
		box.add_child(b)
	box.set_anchors_and_offsets_preset(PRESET_CENTER)
	EventBus.back_requested.connect(func() -> void: get_tree().quit())
