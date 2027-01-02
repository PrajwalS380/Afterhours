extends Node
## Where a night alone stands still (LB-10): builds one without a picture, plays it, and names the slowest ticks and pictures.
##   godot --headless --fixed-fps 30 --path . res://tests/tools/night_hitch.tscn -- --level 6 [--seed 2] [--seconds 300]
## You lie where you wake; the others live as they do on a phone.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var num := func(k: String, d: int) -> int: return int(a[a.find(k) + 1]) if a.has(k) else d
	KvGroundPlan.wanted = true
	KvSurviveNight.opening_wanted = false
	var level: int = num.call("--level", 6)
	KvSurviveNight.level = level
	var n := KvSurviveNight.new()
	n.seed_ = num.call("--seed", 2)
	seed(n.seed_)
	var t := Time.get_ticks_usec()
	add_child(n)
	var built := (Time.get_ticks_usec() - t) / 1000.0
	var clock := KvTickClock.new()
	add_child(clock)
	var news := []
	n.crates.opened.connect(func(_a: Vector3, w: String) -> void: news.append("%s opens a crate" % w))
	n.arms.taken.connect(func(w: String, k: String) -> void: news.append("%s holds %s" % [w, k]))
	n.clothes.taken.connect(func(w: String, k: String) -> void: news.append("%s wears %s" % [w, k]))
	var pictures := []
	var had := 0
	t = Time.get_ticks_usec()
	while n.rules.phase != "closed" and n.rules.t < num.call("--seconds", 300):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		pictures.append([(now - t) / 1000.0, snappedf(n.rules.t, 0.1), "; ".join(news)])
		if pictures[-1][0] > 60.0:
			print("PICTURE %.1f ms at %s s %s" % pictures[-1])
		news.clear()
		t = now
	# The first two pictures belong to building it: nobody has seen anything yet.
	var start := pictures.slice(0, 2)
	pictures = pictures.slice(2)
	var ticks := clock.ticks.slice(2)
	var worst_tick := 0
	for us in ticks:
		worst_tick = maxi(worst_tick, us)
	pictures.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	print("HITCH level %d seed %d: built in %.0f ms, first pictures %.0f and %.0f ms; then worst tick %.1f ms, worst picture %.1f ms, %d over 16 ms, half %.1f ms, of %d" % [level, n.seed_, built, start[0][0], start[1][0], worst_tick / 1000.0, pictures[0][0], pictures.filter(func(p: Array) -> bool: return p[0] > 16.0).size(), pictures[pictures.size() / 2][0], pictures.size()])
	for p: Array in pictures.slice(0, num.call("--many", 12)):
		print("HITCH   %.1f ms at %s s %s" % p)
	get_tree().quit()
