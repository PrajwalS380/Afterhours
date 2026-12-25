extends Node
## The three chests in the sand of your cove (K-49):
##   xvfb-run -a godot --path . --resolution 1280x576 [--fixed-fps 30 --write-movie film.avi] res://tests/tools/kv_chest_film.tscn -- [--kinds bronze,silver,gold] [--tier 1]
##   … -- --shots "gold,0.3,a;silver,1.3,b" --out <dir>       pictures of these moments
## Staged: which chest comes when, what lies in it, and the finger that holds.
const LIES := {"bronze": ["shikra", "night_bus"], "silver": ["revolver", "brass_waves"], "gold": ["kestrel", "clockmaker"]}
const AT := Vector2(-0.75, -4.0)

var _home := KvFireside.new()
var _c: KvChest
var _kinds: PackedStringArray
var _s := 0.0
var _at := -1


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	KvHomeFace._shown_once = true
	add_child(_home)
	_home.face.visible = false
	_home.you.visible = false
	_home.under("first_light")
	_kinds = str(a.get("kinds", "bronze,silver,gold")).split(",")
	if not a.has("shots"):
		return
	set_process(false)
	for q: String in str(a.shots).split(";"):
		_next(q.get_slice(",", 0))
		var to := float(q.get_slice(",", 1))
		while _c.at < to:
			_c.show_at(minf(_c.at + 1.0 / 30.0, to))
			_see()
			await get_tree().process_frame
		_c.set_process(false)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(a.out).path_join(q.get_slice(",", 2) + ".png"))
	print("DONE")
	OS.kill(OS.get_process_id())


func _next(kind: String) -> void:
	if _c:
		_c.queue_free()
	_c = KvChest.make(kind)
	_c.position = Vector3(AT.x, _home.land.ground(AT.x, AT.y) + 0.02, AT.y)
	_c.rotation.y = 0.16
	var g := KvGunShape.make(LIES[kind][0], "near")
	KvGunLook.dress(g, LIES[kind][1])
	g.load_with(6, true)
	add_child(_c)
	_c.lay(g)


## The lens comes a little nearer while the lock works, and looks into the chest when it's open.
func _see() -> void:
	var q := smoothstep(0.2, 3.4, _c.at)
	_home.set_process(false)
	_home.eye.position = Vector3(-0.20, 2.72, -0.35).lerp(Vector3(-0.46, 2.72, -1.05), q)
	_home.eye.look_at(_c.position + Vector3(0, 0.66 - 0.16 * q, 0))
	_home.eye.fov = lerpf(29.0, 21.0, q)


func _process(dt: float) -> void:
	_s += dt
	var i := int(_s / 6.2)
	if i >= _kinds.size():
		get_tree().quit()
		return
	if i != _at:
		_at = i
		_next(_kinds[i])
	if fmod(_s, 6.2) > 0.5:
		_c.hold(dt)
	_see()
