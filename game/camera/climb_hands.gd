class_name ClimbHands
extends Node3D
## The player's own hands in first person while climbing (D-1612): palms on the edge of the wall they go over, or hand over
## hand on a ladder's rungs. Same space as the first-person gun. Looks only.

var kind := ""
var _arms: Array[Node3D] = []


static func build(kind_: String, person: StandInHuman) -> ClimbHands:
	var h := ClimbHands.new()
	h.name = "ClimbHands"
	h.kind = kind_
	var real := RealHands.new()
	h.add_child(real)
	var how := "ledge" if kind_ == "climb" else "rung"
	for side: String in ["l", "r"]:
		h._arms.append(real._arm(person, side, "%s_%s" % [how, side], Vector3.ZERO))
	return h


## `cam`: the camera's place in the world; `climb`: what the body is climbing (see PlayerBody.climb_look).
func pose(cam: Transform3D, feet: Vector3, climb: Dictionary) -> void:
	var inv := cam.affine_inverse()
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var p: Vector3
		if kind == "ladder":
			var out: Vector3 = climb.out
			var hand := ClimbPose.rung_height(feet.y - climb.base.y, 1.8, 0.0 if i == 1 else 0.5)
			p = inv * (climb.base + out * (ClimbPose.RUNG_OUT + 0.09 * hand.y) + Vector3.UP.cross(out) * s * 0.17 + Vector3(0, hand.x, 0))
		else:
			p = inv * (climb.edge as Vector3)
			# kept where the eye can see them: just inside the bottom of the view, until the body is past the edge
			var gone := smoothstep(-0.25, 0.3, p.z)
			p = Vector3(0.21 * s + clampf(p.x, -0.2, 0.2), clampf(p.y, -0.36, 0.1) - 0.5 * gone, clampf(p.z, -0.62, -0.42))
		_arms[i].position = p
