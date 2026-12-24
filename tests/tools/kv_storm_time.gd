extends Node
## What the great storm costs next to steady rain (K-31): the same night, the same spots, the same pictures, first one, then the other.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 10 res://tests/tools/kv_storm_time.tscn -- [--tier 0]
## Prints ms of the graphics chip and draws. On a computer without one only the ratio between the two means something.

const SPOTS := [[14.0, 1.57], [26.0, -1.57], [45.0, -1.57], [64.0, -1.57]]
const WARM := 6
const COUNT := 10

var _n := KvSurviveNight.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	_n.seed_ = 4
	add_child(_n)
	Graphics.set_process(false)
	_n.set_physics_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	var port := get_viewport()
	RenderingServer.viewport_set_measure_render_time(port.get_viewport_rid(), true)
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	var all := {"second": 0.0, "storm": 0.0}
	for spot: Array in SPOTS:
		var line := "TIME x %d:" % spot[0]
		for phase: String in ["second", "storm"]:
			_n.rules.phase = phase
			_n._now.assign(KvSurviveNight.SKY[phase])
			_n._bolt_in = 999.0
			cam.position = Vector3(spot[0], _n.lane.plan.level(spot[0], 0.0) + 1.65, 0.1)
			cam.rotation.y = spot[1]
			cam.make_current()
			var ms: Array[float] = []
			for i in WARM + COUNT:
				await RenderingServer.frame_post_draw
				if i >= WARM:
					ms.append(RenderingServer.viewport_get_measured_render_time_gpu(port.get_viewport_rid()))
			ms.sort()
			var mid := ms[COUNT / 2]
			all[phase] += mid
			line += " %s %.0f ms, %d draws;" % [phase, mid, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
		print(line)
	print("TIME all: second %.0f, storm %.0f, storm / rain %.2f" % [all.second, all.storm, all.storm / all.second])
	get_tree().quit()
