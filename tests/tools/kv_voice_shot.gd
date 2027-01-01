extends Node
## The open list of voices: silent, reported, and a speaker whose line is cut (LB-6). No night behind it.
##   xvfb-run -a godot --path . --resolution 1280x576 res://tests/tools/kv_voice_shot.tscn -- --out <dir>


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var back := ColorRect.new()
	back.color = Color(0.20, 0.22, 0.26)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var s := KvScreen.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(s)
	var v := KvVoice.new()
	v.ask_phone = false
	add_child(v)
	var l := KvSurviveLink.new()              # not in the tree: its line is gone
	v.send = l.voice
	v.tell = func(_e: Dictionary) -> void: pass
	v.mic = KvVoice.TEAM
	for n: int in [3, 5, 7]:
		v._heard[n] = Time.get_ticks_msec() - n * 1000
	v.hush(5, true)
	v.report(7)
	s.voice = v
	s.voices_open = true
	s.name_of_num = func(n: int) -> String: return {3: "Nova", 5: "Dev", 7: "Loudmouth"}.get(n, "?")
	s.face_of_num = func(n: int) -> String: return {3: "meera", 5: "p_dev", 7: "farid"}.get(n, "")
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(a.out).path_join("voices.png"))
	print("DONE")
	OS.kill(OS.get_process_id())
