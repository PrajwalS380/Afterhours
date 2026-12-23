class_name CellLoader
extends Node3D
## World streaming (SYS-W3): keeps only the props near the player in memory and loads the rest in the background.
##   • `adopt(root)` takes the model instances (props) out of a built dressing and remembers them per cell; the
##     map's walls, ground, lights and glowing fixtures stay as they are. Props never collide, so streaming them
##     can't change what the server and the phone think is solid (AC3).
##   • Every frame: each cell gets the level CellGrid asks for. Going up, the cell's models load on background
##     threads (ResourceLoader.load_threaded_request) and the cell is swapped in only when all are ready, at most
##     one cell per frame and within FRAME_BUDGET_MS (AC1: no hitch). Going down waits GRACE_S, so walking along a
##     border doesn't thrash.
##   • Far cells show their baked impostor (game/world/cells/<area>/c_<x>_<z>.tres, made by
##     tests/tools/bake_impostors.gd) or nothing.
##   • Memory budget per tier (AC2): over it, the reduced ring shrinks by one until memory is back under (AC6).
##   • A jump (respawn, teleport; the screen fades) builds the new rings at once, like the match start.
## `focus` is the node to stream around (the camera or the player); without one, nothing changes.

const GRACE_S := 10.0
const FRAME_BUDGET_MS := 4.0
const JUMP_M := 60.0
const LOW_FREE_MB := 250               ## the phone's free memory below this: shrink the rings
const IMPOSTOR_M := 340.0              ## far silhouettes stop where the High tier's fog ends (far_fade)
const BIG_M := 1.2                     ## props at least this big stay in the reduced ring
## Without a screen (tests, servers) Godot's stand-in renderer hands out texture numbers without a lock, so two threads
## loading pictures at once can break it ("Parameter "t" is null", D-3007). There models load one at a time, on one thread.
static var one_at_a_time := DisplayServer.get_name() == "headless"
const MEMORY_MB := {0: 700.0, 1: 1200.0, 2: 1600.0}   ## static memory budget per tier (mid-range = 1.2 GB)

var area := "harbour"                  ## impostor folder under game/world/cells/
var focus: Node3D
var tier := 1
var cells := {}                        ## key → Cell (tests read it)
var last_frame_ms := 0.0               ## streaming work in the last frame (the streaming check reads it)
var builds := 0                        ## cells built so far (telemetry: cells loaded per minute)
var shrunk := 0                        ## reduced-ring cells given up for memory (telemetry: fallback triggers)
var _scenes := {}                      ## path → PackedScene (loaded)
var _requested := {}                   ## path → true while a background load runs
var _last_pos := Vector3.INF
var _vel := Vector3.ZERO
var _clock := 0.0
var _mem_check := 0


class Cell:
	extends RefCounted
	var cell: Vector2i
	var props: Array = []              ## {path, xform: Transform3D, big: bool}
	var level := -1                    ## what is shown now (-1 = nothing yet)
	var node: Node3D                   ## the props shown now
	var impostor: Node3D
	var leave_at := -1.0               ## when a lower level is due (after GRACE_S)


## Takes the props (model instances) out of `root` and remembers them per cell. Returns how many were taken.
func adopt(root: Node) -> int:
	var n := 0
	for child in root.get_children():
		var path := _path_of(child)
		if path != "":
			var look := _look_of(child)
			if look.is_empty():
				continue                 # a landmark drawn at any distance stays where it is
			var t := _xform(child)
			var c := _cell_for(t.origin)
			c.props.append({"path": path, "xform": t, "big": _size_of(child) >= BIG_M,
					"look": look})
			root.remove_child(child)
			child.free()
			n += 1
	return n


## What a streamed prop is made from: a scene file, or "ours:<id>:<variant>" for the ones built in code (DockProps).
static func _path_of(n: Node) -> String:
	if not n is Node3D:
		return ""
	return str(n.get_meta("dock_prop")) if n.has_meta("dock_prop") else n.scene_file_path


## One copy of it. Ours share the mesh that was built when the map was dressed, so a copy costs next to nothing.
static func make(path: String, scene: PackedScene) -> Node3D:
	if path.begins_with("ours:"):
		var id := path.split(":")
		return DockProps.build(id[1], int(id[2]))
	return scene.instantiate() if scene else null


func _cell_for(p: Vector3) -> Cell:
	var cc := CellGrid.cell_of(p)
	var k := CellGrid.cell_key(cc)
	if not cells.has(k):
		var c := Cell.new()
		c.cell = cc
		cells[k] = c
	return cells[k]


## The node's transform in the world, even before it is in the tree.
static func _xform(n: Node) -> Transform3D:
	var t := (n as Node3D).transform
	var p := n.get_parent()
	while p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


## How far the prop is drawn and whether it casts a shadow (the dressing sets these per prop); {} for a landmark.
static func _look_of(n: Node) -> Dictionary:
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.visibility_range_end <= 0.0:
			return {}
		return {"end": gi.visibility_range_end, "margin": gi.visibility_range_end_margin,
				"mode": gi.visibility_range_fade_mode, "shadow": gi.cast_shadow}
	return {}


static func _apply_look(n: Node, look: Dictionary) -> void:
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.visibility_range_end > 0.0 and gi.visibility_range_end < float(look.end):
			continue                       # a close-up layer keeps its own short distance
		gi.visibility_range_end = look.end
		gi.visibility_range_end_margin = look.margin
		gi.visibility_range_fade_mode = look.mode
		gi.cast_shadow = look.shadow


static func _size_of(n: Node) -> float:
	var biggest := 0.0
	for g in n.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		if mi.mesh:
			var s := mi.mesh.get_aabb().size * (n as Node3D).scale
			biggest = maxf(biggest, maxf(s.x, maxf(s.y, s.z)))
	return biggest


func _process(delta: float) -> void:
	step(delta)


## One streaming step (tests and the streaming check call it directly).
func step(delta: float) -> void:
	_clock += delta
	var f := focus
	if f == null or not is_instance_valid(f):
		f = get_viewport().get_camera_3d() if is_inside_tree() else null   # by default: whatever camera is drawing
	if f == null:
		return
	var t0 := Time.get_ticks_usec()
	var pos := f.global_position
	if _last_pos == Vector3.INF:
		warm(pos)                                       # the first frame: the rings around the start, at once
		last_frame_ms = (Time.get_ticks_usec() - t0) / 1000.0
		return
	if pos.distance_to(_last_pos) > JUMP_M:
		_vel = Vector3.ZERO
		warm(pos)                                       # a respawn or teleport: behind its fade, load it all now
		last_frame_ms = (Time.get_ticks_usec() - t0) / 1000.0
		_last_pos = pos
		return
	elif delta > 0.0:
		_vel = _vel.lerp((pos - _last_pos) / delta, 0.3)
	_last_pos = pos
	var rings := CellGrid.rings_for(tier)
	var full_r: int = rings[0]
	var reduced_r: int = maxi(int(rings[1]) - shrunk, full_r)
	if _over_memory() and reduced_r > full_r:
		shrunk += 1
		reduced_r -= 1
	var built := false
	for k in cells:
		var c: Cell = cells[k]
		var want := CellGrid.level_for(c.cell, pos, _vel, full_r, reduced_r)
		if want > c.level:
			c.leave_at = -1.0
			if not built and _ready_for(c, want) and (Time.get_ticks_usec() - t0) / 1000.0 < FRAME_BUDGET_MS:
				_build(c, want, false)
				built = true
		elif want < c.level:
			if c.leave_at < 0.0:
				c.leave_at = _clock + GRACE_S
			elif _clock >= c.leave_at:
				_build(c, want, false)
				c.leave_at = -1.0
		else:
			c.leave_at = -1.0
	last_frame_ms = (Time.get_ticks_usec() - t0) / 1000.0


## Over budget: the game's own memory (counted in debug builds) is past the tier's budget, or the phone is nearly
## out of free memory (release builds; Android kills apps that push it further).
func _over_memory() -> bool:
	_mem_check -= 1
	if _mem_check > 0:
		return false
	_mem_check = 30                                    # once a second at 30 fps
	if OS.get_static_memory_usage() / 1048576.0 > float(MEMORY_MB.get(tier, 1200.0)):
		return true
	var free_b: int = OS.get_memory_info().get("available", -1)
	return free_b >= 0 and free_b < LOW_FREE_MB * 1048576


## True when every model the level needs is loaded; starts background loads for the missing ones.
func _ready_for(c: Cell, level: int) -> bool:
	_collect()
	var ok := true
	for p: Dictionary in c.props:
		if level == CellGrid.REDUCED and not p.big:
			continue
		var path: String = p.path
		if _scenes.has(path) or path.begins_with("ours:"):
			continue
		ok = false
		if _requested.has(path) or (one_at_a_time and not _requested.is_empty()):
			continue
		if ResourceLoader.load_threaded_request(path, "PackedScene", not one_at_a_time) == OK:
			_requested[path] = true
	return ok


## Takes in the background loads that are done; `wait`: all of them, now.
func _collect(wait := false) -> void:
	for path: String in _requested.keys():
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED or (wait and st == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			_scenes[path] = ResourceLoader.load_threaded_get(path)
			_requested.erase(path)
		elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_requested.erase(path)
			_scenes[path] = null          # a missing asset is skipped, never an error


## Shows `level` for the cell. `now`: load what's missing right away (a jump; the screen fades meanwhile).
func _build(c: Cell, level: int, now: bool) -> void:
	if one_at_a_time:
		_collect(true)                       # this thread may load below: nobody else at the same moment
	if now:
		for p: Dictionary in c.props:
			if not _scenes.has(p.path) and not str(p.path).begins_with("ours:"):
				_scenes[p.path] = load(p.path) if ResourceLoader.exists(p.path) else null
	if c.node:
		c.node.queue_free()
		c.node = null
	if level >= CellGrid.REDUCED:
		c.node = Node3D.new()
		c.node.name = "cell_" + CellGrid.cell_key(c.cell)
		for p: Dictionary in c.props:
			if level == CellGrid.REDUCED and not p.big:
				continue
			var inst := make(p.path, _scenes.get(p.path))
			if inst == null:
				continue
			inst.transform = p.xform
			_apply_look(inst, p.look)
			c.node.add_child(inst)
		add_child(c.node)
	if level == CellGrid.IMPOSTOR:
		if c.impostor == null:
			var path := impostor_path(c.cell)
			if ResourceLoader.exists(path):
				var mi := MeshInstance3D.new()
				mi.mesh = load(path)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = IMPOSTOR_M
				mi.name = "impostor_" + CellGrid.cell_key(c.cell)
				c.impostor = mi
				add_child(mi)
	elif c.impostor:
		c.impostor.queue_free()
		c.impostor = null
	var dropped := level < c.level
	c.level = level
	builds += 1
	if dropped:
		_prune()


## Forgets the models no shown cell uses, so their meshes and textures leave memory.
func _prune() -> void:
	var used := {}
	for k in cells:
		var c: Cell = cells[k]
		for p: Dictionary in c.props:
			if c.level == CellGrid.FULL or (c.level == CellGrid.REDUCED and p.big):
				used[p.path] = true
	for path in _scenes.keys():
		if not used.has(path):
			_scenes.erase(path)


func impostor_path(cell: Vector2i) -> String:
	return "res://game/world/cells/%s/c_%s.tres" % [area, CellGrid.cell_key(cell)]


## Loads the player's rings right away (match start, behind the loading screen).
func warm(pos: Vector3) -> void:
	_last_pos = pos
	var rings := CellGrid.rings_for(tier)
	for k in cells:
		var c: Cell = cells[k]
		var want := CellGrid.level_for(c.cell, pos, Vector3.ZERO, rings[0], maxi(int(rings[1]) - shrunk, rings[0]))
		c.leave_at = -1.0
		if want != c.level:
			_build(c, want, true)


## How many props each level shows now (the streaming check and tests read it).
func shown_props() -> int:
	var n := 0
	for k in cells:
		var c: Cell = cells[k]
		if c.node:
			n += c.node.get_child_count()
	return n
