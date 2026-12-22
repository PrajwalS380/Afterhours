class_name ClimbPose
extends RefCounted
## Hands and feet on the thing being climbed (D-1612, L-517). Looks only: the way over is PlayerBody's (T-19).
##   • "climb" (over a wall, crate or ledge): both palms on its edge, a foot up onto it, then a push and through.
##   • "ladder": hand over hand on the real rungs, each hand moving with the opposite foot; still when the climber is.
## Everything is worked out from where the edge or ladder is in the world, so nothing slides as the body moves.

const CYCLE := 0.6                     ## m climbed per full round of hands and feet: two rungs
const SWING := 0.35                    ## the part of a round a hand spends moving to its next rung
const RUNG_OUT := 0.1                  ## the rungs' middle, out from the wall


## Finds the edge in front of a body (for people seen from snapshots, who only say that they are climbing). Vector3.INF = none.
static func find_edge(space: PhysicsDirectSpaceState3D, feet: Vector3, fwd: Vector3, mask: int, skip: Array[RID]) -> Vector3:
	for ahead: float in [0.3, 0.5, 0.75, 1.0]:
		var from := feet + fwd * ahead + Vector3(0, 1.5, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -1.6, 0), mask, skip)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.position.y < feet.y + 0.1:
			continue
		var y: float = hit.position.y
		q = PhysicsRayQueryParameters3D.create(Vector3(feet.x, y - 0.06, feet.z) - fwd * 0.2, Vector3(feet.x, y - 0.06, feet.z) + fwd * (ahead + 0.1), mask, skip)
		var face := space.intersect_ray(q)
		var at: Vector3 = face.position if not face.is_empty() else feet + fwd * ahead
		return Vector3(at.x, y, at.z)
	return Vector3.INF


## Where limb `i` of a ladder climber holds on, as a height above the ladder's foot, `f` m up it. `base`: how far above the
## feet it takes a new hold. `phase`: 0 or 0.5. Always a rung while it holds; second value: 1 at mid-swing, 0 holding.
static func rung_height(f: float, base: float, phase: float) -> Vector2:
	var c := f / CYCLE + phase
	var n := floorf(c)
	var u := (c - n - (1.0 - SWING)) / SWING
	return Vector2((n - phase + smoothstep(0.0, 1.0, u)) * CYCLE + base, sin(PI * clampf(u, 0.0, 1.0)))


## Blends the climb into the joint targets. `h.climb`: {kind, edge | base, top, out}, all in the world.
static func apply(h: StandInHuman, t: Dictionary) -> void:
	var at := h.get_global_transform_interpolated() if h.is_inside_tree() else h.transform
	for j: String in ["hips_x", "hips_roll", "hips_yaw", "torso_yaw", "torso_roll", "head_yaw", "arm_out_l", "arm_out_r"]:
		t[j] = 0.0
	if h.climb.kind == "ladder":
		_ladder(h, t, at)
	else:
		_over(h, t, at)


static func _over(h: StandInHuman, t: Dictionary, at: Transform3D) -> void:
	var e: Vector3 = at.affine_inverse() * (h.climb.edge as Vector3)
	var up := smoothstep(1.0, 0.35, e.y)                     # how far the body has come up beside the edge
	var past := smoothstep(-0.1, 0.35, e.z)                   # and gone over it
	t.torso_x = lerpf(-0.5, -1.0, up) * (1.0 - past) - 0.15 * past
	t.hips_y = lerpf(0.88, 0.62, up * (1.0 - past)) + 0.05 * past     # down over the hands to keep pushing, then up
	var hips := Vector3(0, t.hips_y, 0)
	# the right foot steps up onto the edge as soon as it can; the left one pushes off, then follows through
	var foot := Vector3(0.12, maxf(e.y, -0.02) + 0.09, minf(e.z, 0.0) - 0.12)
	var stand := Vector3(0.1, 0.09, 0.0)
	var step := smoothstep(1.05, 0.7, e.y)
	h._step_to(t, "r", stand.lerp(foot, step * (1.0 - past)) - hips)
	t.hip_l = lerpf(-0.12, 0.75, maxf(past, up * 0.5))
	t.knee_l = lerpf(-0.3, -1.45, maxf(up, past) * (1.0 - past * 0.4))
	var into := Basis(Vector3.RIGHT, t.torso_x).inverse()
	for side: String in ["l", "r"]:
		var s := 1.0 if side == "r" else -1.0
		var free := {"shoulder_" + side: 0.5, "elbow_" + side: 0.9, "arm_yaw_" + side: 0.0}
		h._hold(t, side, into * (e + Vector3(0.21 * s, 0.03, -0.05) - hips), into * Vector3(-s, 0, -0.3), 0.12)
		for j: String in free:
			t[j] = lerpf(t[j], free[j], past)
	t.head_x = -t.torso_x * 0.8 - 0.15 * (1.0 - past)


static func _ladder(h: StandInHuman, t: Dictionary, at: Transform3D) -> void:
	var base: Vector3 = h.climb.base
	var out: Vector3 = h.climb.out
	var f := at.origin.y - base.y
	var inv := at.affine_inverse()
	t.hips_y = 0.95
	t["hips_z"] = 0.03
	t.torso_x = -0.06
	var hips := Vector3(0, t.hips_y, t["hips_z"])
	var into := Basis(Vector3.RIGHT, t.torso_x).inverse()
	var side_dir := Vector3.UP.cross(out)
	for side: String in ["l", "r"]:
		var s := 1.0 if side == "r" else -1.0
		var hand := rung_height(f, 1.8, 0.0 if side == "r" else 0.5)
		var foot := rung_height(f, 0.6, 0.5 if side == "r" else 0.0)
		var top: float = (h.climb.top as Vector3).y - base.y
		var rail := hand.x > top + 0.1                       # above the last rung: the grab rails
		var p := base + out * (RUNG_OUT + 0.09 * hand.y) + side_dir * s * (0.256 if rail else 0.17) + Vector3(0, hand.x, 0)
		h._hold(t, side, into * (inv * p - hips), into * (Vector3.UP if rail else Vector3(-s, 0, 0)), lerpf(0.9, 0.2, hand.y))
		var q := base + out * (RUNG_OUT + 0.06 + 0.12 * foot.y) + side_dir * s * 0.13 + Vector3(0, foot.x + 0.08, 0)
		h._step_to(t, side, inv * q - hips)
		t["leg_yaw_" + side] = -0.35 * s                       # knees out past the ladder
	t.head_x = 0.12
