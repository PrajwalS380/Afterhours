class_name KvGlass
extends ColorRect
## Looking through the glass of a rifle (D-1866). The gun comes up as always, with its glass before your eye. When that is
## near enough, this takes over in the same place and the same size, opens like a pupil, and grows with the lens.

const TAKES := 0.94                       ## of the way to the eye
const REAR := 0.0205                      ## m, the radius of the glass near the eye
const FULL := 0.86
const HOLDS := 0.80                       ## once it is open the ring stays this big: with the kick it grew and shrank at every shot (D-2021)

var opened := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = preload("res://game/kv/survive/kv_glass.gdshader")
	visible = false


## Is the picture the glass's now? Then the gun itself isn't drawn.
func takes() -> bool:
	return visible


## `far`: m from the eye to the glass, `fov`: the lens now, `aside`: how far the kick has thrown the eye out of its middle.
## `at`: where the glass is now, from the middle, in half heights: the last steps to the eye it's still a little beside it.
func look(on: bool, aim: float, far: float, fov: float, aside: Vector2, dt: float, at := Vector2.ZERO) -> void:
	visible = on and aim > TAKES
	if not visible:
		opened = 0.0
		return
	opened = move_toward(opened, 1.0, dt / 0.11)
	var r := lerpf(minf(radius(far, fov), FULL), HOLDS, smoothstep(0.0, 1.0, opened))
	material.set_shader_parameter("ring", r)
	material.set_shader_parameter("open", smoothstep(0.0, 1.0, opened) * smoothstep(TAKES - 0.01, 0.99, aim))      # and it closes before the gun goes down
	material.set_shader_parameter("centre", at.limit_length(0.8) * (1.0 - smoothstep(0.0, 1.0, opened)))
	material.set_shader_parameter("aside", aside.limit_length(0.5))
	material.set_shader_parameter("wide", size.x / maxf(size.y, 1.0))


## Of half the picture's height.
static func radius(far: float, fov: float) -> float:
	return REAR / maxf(far, 0.05) / tan(deg_to_rad(fov) / 2.0)
