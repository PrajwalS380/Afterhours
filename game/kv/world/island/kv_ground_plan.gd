class_name KvGroundPlan
extends RefCounted
## The ground of the big island (chapter 70), as tools/kv/island/ground.py makes it: 640 × 640 m, one height each 2 m.
## Phone and server read the same file, so nobody stands on other ground than the server thinks.
##   KvGroundPlan.wanted = false         # before a plan is made: only the lane and the port, as up to build 457
##   KvGroundPlan.the().level(x, z)      # x east, z south

const FILE := "res://game/kv/world/island/ground.bin"
const N := 321
const STEP := 2.0
const X0 := -36.0
const Z0 := -320.0
const SIZE := (N - 1) * STEP
const BED := -0.6
const BLOCKS := [Rect2(-4.2, -17.6, 133.2, 35.2), Rect2(-18, 17.6, 125, 211.4)]      ## the lane and the port: their own blocks are the ground
enum { GRASS, STRAW, RED, SAND, PEBBLES, ROCK, PANS, MUD }
const UNDER_FOOT := ["mud", "mud", "stone", "mud", "stone", "stone", "stone", "mud"]      ## for the sound of steps

static var wanted := not "--narrow" in OS.get_cmdline_user_args()
static var _the: KvGroundPlan

var high := PackedFloat32Array()
var lean: PackedByteArray
var first: PackedByteArray               ## weights of the first four grounds …
var second: PackedByteArray              ## … and of the other four
var water: PackedByteArray               ## m to the water's edge, + out in the sea
var free: PackedByteArray                ## can one walk there? One bit for each metre
var cost: PackedByteArray                ## the same for each 4 m: 0 no, 10 plain ground, more where it's steep or wet


static func the() -> KvGroundPlan:
	if _the == null:
		_the = KvGroundPlan.new()
		_the._read()
	return _the


func _read() -> void:
	var f := FileAccess.get_file_as_bytes(FILE)
	var n := N * N
	high = f.slice(0, n * 4).to_float32_array()
	lean = f.slice(n * 4, n * 6)
	first = f.slice(n * 6, n * 10)
	second = f.slice(n * 10, n * 14)
	water = f.slice(n * 14, n * 15)
	free = f.slice(n * 15, n * 15 + 640 * 80)
	cost = f.slice(n * 15 + 640 * 80)


## The ground's height, on the same triangles as its body and its picture.
func level(x: float, z: float) -> float:
	var u := clampf((x - X0) / STEP, 0.0, N - 1.001)
	var v := clampf((z - Z0) / STEP, 0.0, N - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * N + i
	var b := high[k + 1]
	var c := high[k + N]
	if u + v <= 1.0:
		return high[k] + (b - high[k]) * u + (c - high[k]) * v
	var d := high[k + N + 1]
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


## Is this place the lane's or the port's own ground?
static func beyond(x: float, z: float) -> bool:
	return not BLOCKS.any(func(r: Rect2) -> bool: return r.has_point(Vector2(x, z)))


## Room to stand, as far as ground, trees and stones go? Houses are KvLandWays' business.
func is_free(x: float, z: float) -> bool:
	var i := floori(x - X0)
	var j := floori(z - Z0)
	return i >= 0 and j >= 0 and i < 640 and j < 640 and (free[j * 80 + (i >> 3)] >> (i & 7)) & 1 == 1


## m out in the sea; below 0 on land.
func off_shore(x: float, z: float) -> float:
	var u := clampf((x - X0) / STEP, 0.0, N - 1.001)
	var v := clampf((z - Z0) / STEP, 0.0, N - 1.001)
	var k := int(v) * N + int(u)
	var over := Vector2(x, z).distance_to(Vector2(clampf(x, X0, X0 + SIZE), clampf(z, Z0, Z0 + SIZE)))
	return lerpf(lerpf(water.decode_s8(k), water.decode_s8(k + 1), fmod(u, 1.0)), lerpf(water.decode_s8(k + N), water.decode_s8(k + N + 1), fmod(u, 1.0)), fmod(v, 1.0)) + over


## [m out in the sea, the way back]
func out(x: float, z: float) -> Array:
	var d := off_shore(x, z)
	if d <= 0.0:
		return [0.0, Vector3.ZERO]
	var way := Vector3(off_shore(x - 3.0, z) - off_shore(x + 3.0, z), 0, off_shore(x, z - 3.0) - off_shore(x, z + 3.0))
	if way.length_squared() < 0.01:
		way = Vector3(X0 + SIZE * 0.5 - x, 0, Z0 + SIZE * 0.5 - z)
	return [d, way.normalized()]


## How steep: 1 flat, 0 a wall.
func up(x: float, z: float) -> float:
	return Vector3(level(x - 0.5, z) - level(x + 0.5, z), 1.0, level(x, z - 0.5) - level(x, z + 0.5)).normalized().y


## Which of the eight grounds lies here.
func kind(x: float, z: float) -> int:
	var k := clampi(roundi((z - Z0) / STEP), 0, N - 1) * N + clampi(roundi((x - X0) / STEP), 0, N - 1)
	var best := 0
	for i in 8:
		if _much(k, i) > _much(k, best):
			best = i
	return best


func _much(k: int, i: int) -> int:
	return first[k * 4 + i] if i < 4 else second[k * 4 + i - 4]


## What one walks on and what stops bullets.
func body() -> StaticBody3D:
	var half := high.duplicate()
	for i in half.size():
		half[i] *= 1.0 / STEP
	var shape := HeightMapShape3D.new()
	shape.map_width = N
	shape.map_depth = N
	shape.map_data = half
	var c := CollisionShape3D.new()
	c.shape = shape
	c.scale = Vector3.ONE * STEP                # the same in all directions: the engine wants that
	c.position = Vector3(X0 + SIZE * 0.5, 0, Z0 + SIZE * 0.5)
	var b := StaticBody3D.new()
	b.name = "wide ground"
	b.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	b.set_meta("wide", true)
	b.add_child(c)
	return b
