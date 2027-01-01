class_name KvShaders
extends RefCounted
## All drawing programs of the night, built before anything stands in the picture, and kept for as long as the game runs
## (D-1831). Why: the engine can lock itself up for ever when it starts building a new program while all its helpers are
## busy with others. That was seen as a frozen first picture, on a machine that had never drawn the night before.
## Two rules follow: a new .gdshader needs nothing, it is found here; one put together in code comes from `with()`.
## And nothing drawn is `free()`d while a world is being built (use `queue_free()`): that makes the engine finish at once.

const DIR := "res://game/kv/"
const NOT_FOR_NIGHTS := ["lab"]
## Those put together in code: [file, words put in front].
const MADE := [
	["things/kv_things.gdshader", "#define KV_FADE"],
	["things/kv_things.gdshader", "#define KV_FLOAT"],
	["world/surfaces/kv_surface.gdshader", HOLE],
	["world/surfaces/kv_surface_lit.gdshader", HOLE],
	["world/surfaces/kv_surface_glass.gdshader", HOLE],
	["world/houses/kv_coats.gdshader", HOLE],
	["world/houses/kv_wear.gdshader", HOLE],
	["world/houses/kv_house_sheet.gdshader", HOLE],
	["world/cover/kv_cover_marks.gdshader", "#define KV_PLATE"],
	["machines/kv_gun.gdshader", "#define KV_LOOK"],
	["world/island/kv_leaves.gdshader", "#define KV_GRASS"],
]
const HOLE := "#define KV_HOLE\n#include \"res://game/kv/world/houses/kv_hole.gdshaderinc\""

static var _kept: Array[ShaderMaterial] = []
static var _with := {}


## Once, before the first world is built. The second time it costs nothing.
static func warm() -> void:
	if not _kept.is_empty() or DisplayServer.get_name() == "headless":
		return
	for path in files():
		_keep(load(path))
	for m: Array in MADE:
		_keep(with(load(DIR + m[0]), m[1]))
	RenderingServer.free_rid(RenderingServer.instance_create())      # now, while no helper is busy with anything else


static func _keep(s: Shader) -> void:
	var m := ShaderMaterial.new()
	m.shader = s
	m.get_rid()
	_kept.append(m)


## The same program with other words in front. One for all who ask.
static func with(s: Shader, words: String) -> Shader:
	var key := s.resource_path + words
	if s.resource_path == "" or not _with.has(key):
		var made := Shader.new()
		made.code = s.code.replace("shader_type spatial;", "shader_type spatial;\n" + words)
		if s.resource_path == "":
			return made
		_with[key] = made
	return _with[key]


static func files(dir := DIR) -> PackedStringArray:
	var out := PackedStringArray()
	for n in ResourceLoader.list_directory(dir):
		if n.ends_with("/"):
			if not n.trim_suffix("/") in NOT_FOR_NIGHTS:
				out.append_array(files(dir + n))
		elif n.ends_with(".gdshader"):
			out.append(dir + n)
	return out


## Closing the app. Told to stop while pictures are still being built, the engine never comes to an end; so first the
## queue runs empty (one small task for each helper waits its turn behind all others), for WAIT_S at most. Is it stuck
## even so (the engine can forget its own queue), the app ends at once: whatever is saved is saved when it happens, not here.
const WAIT_S := 2.0

static func leave(tree: SceneTree) -> void:
	var last: Array[int] = []
	if DisplayServer.get_name() != "headless":
		for i in OS.get_processor_count():
			last.append(WorkerThreadPool.add_task(func() -> void: pass, false, "last one out"))
	var until := Time.get_ticks_msec() + int(WAIT_S * 1000.0)
	while not last.is_empty():
		if WorkerThreadPool.is_task_completed(last[0]):
			WorkerThreadPool.wait_for_task_completion(last.pop_front())
		elif Time.get_ticks_msec() > until:
			OS.kill(OS.get_process_id())
			return
		else:
			await tree.process_frame
	tree.quit()
