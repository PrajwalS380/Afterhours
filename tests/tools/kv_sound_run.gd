extends Node
## What you hear when you run through the rain (D-1869): records the game's own sound, all of it or one part alone.
##   xvfb-run -a godot --path . --resolution 160x90 --fixed-fps 30 --write-movie DIR/x.png res://tests/tools/kv_sound_run.tscn -- [--level 4] [--only steps,patter,rain,wind,…] [--seconds 14] [--stand] [--storm]
##   godot --headless --path . res://tests/tools/kv_sound_run.tscn -- --bank DIR      every made step and rain sound as a file
## Then tools/kv/listen.py DIR/*.wav says where something rings.

var _n: KvSurviveNight
var _s := 0.0
var _long := 14.0
var _told := {}


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	if a.has("bank"):
		_bank(str(a.bank))
		return
	_long = float(a.get("seconds", 14.0))
	Graphics.force_tier(0)
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(a.get("level", 4))
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_n = KvSurviveNight.new()
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	_n._others_go(false)
	if "--storm" in OS.get_cmdline_user_args():      # the night says how much it rains, then we, then the sounds hear it
		process_priority = 100
		_n.sound.process_priority = 200
		_n.patter.process_priority = 200
	_n.walker.place(Vector3(20.0, _n.lane.plan.level(20.0, 0.0) + 0.05, 0.0), -PI / 2.0)
	if a.has("only"):
		var keep := str(a.only).split(",")
		for p: Node in _n.find_children("*", "", true, false):
			if (p is AudioStreamPlayer or p is AudioStreamPlayer3D) and not _part(p) in keep:
				p.set_script(null) if p.get_script() and false else p.set("bus", _off())


func _off() -> StringName:
	var i := KvSound.bus("KvOff")
	AudioServer.set_bus_mute(i, true)
	return "KvOff"


func _part(p: Node) -> String:
	if p.get_parent() is KvStepSound:
		return "steps"
	if p.get_parent() is KvRainSound:
		return "patter"
	if p.get_parent() is KvSound:
		return "rain"
	return "rest"


func _process(dt: float) -> void:
	if _n == null:
		return
	_s += dt
	for p: Node in _n.find_children("*", "", true, false):
		if (p is AudioStreamPlayer or p is AudioStreamPlayer3D) and p.playing and p.volume_db > -45.0 and p.bus != "KvOff":
			var name_ := "%s of %s" % [_part(p), p.get_parent().get_script().get_global_name() if p.get_parent().get_script() else p.get_parent().name]
			_told[name_] = maxf(_told.get(name_, -99.0), p.volume_db)
	if "--storm" in OS.get_cmdline_user_args():
		_n.sound.rain = 1.0
	var w := _n.walker
	w.screen.move = Vector2.ZERO if "--stand" in OS.get_cmdline_user_args() else Vector2(0, 1)
	w.body.pace.breath = 1.0
	if _s >= _long:
		print("HEARD at ", w.body.global_position, " rain ", _n.sound.rain, " ", _told)
		get_tree().quit()


func _bank(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for kind: String in KvStepSound.SOUND.keys() + KvStepSound.TOUCH.keys():
		KvStepSound.make(kind, 0).save_to_wav(dir.path_join("step_" + kind + ".wav"))
	for kind: String in KvRainSound.SOUND:
		KvRainSound.loop(kind).save_to_wav(dir.path_join("rain_" + kind + ".wav"))
	KvSurviveNight.make_wind().save_to_wav(dir.path_join("wind.wav"))
	SoundBank.rain_loop.save_to_wav(dir.path_join("rain_base.wav"))
	get_tree().quit()
