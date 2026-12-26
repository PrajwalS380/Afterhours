class_name KvArmouryAir
extends RefCounted
## The dust in the hall's light (K-50): shafts of moonlight from the windows of one side, a soft cone below each lamp. One drawing.

const P := preload("res://game/kv/world/armoury/kv_armoury_plan.gd")
const MOON := Vector3(-0.62, -0.70, -0.35)       ## the way moonlight goes. The tool that works out the light reads it too


static func make(to: Node3D) -> MeshInstance3D:
	var b := KvBuild.new()
	var way := MOON.normalized()
	for i in 8:
		var z := P.BAY * (i + 0.5)
		for k in 3:
			var y := 3.0 + 0.95 * k
			var long := y / -way.y
			var a := Vector3(P.HALF - 0.3, y, z)
			_card(b, a, way * long, Vector3(0, 0, 0.85), Color(0.42, 0.58, 0.95, 0.034))
	for l: Array in KvArmoury.LAMPS:
		var at := Vector3(l[0], l[1] - 0.02, l[2])
		for k in 2:
			_card(b, at, Vector3(0, -minf(l[1], 2.1), 0), Vector3.RIGHT.rotated(Vector3.UP, PI / 2 * k + 0.6) * 0.18, Color(1.0, 0.72, 0.42, 0.045), 5.5)
	var m := MeshInstance3D.new()
	m.name = "air"
	var s := ShaderMaterial.new()
	s.shader = preload("res://game/kv/world/armoury/kv_armoury_air.gdshader")
	m.mesh = b.mesh(s)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	return m


static func _card(b: KvBuild, a: Vector3, along: Vector3, half: Vector3, c: Color, wider := 1.0) -> void:
	const N := 4
	for i in N:
		for s in 2:
			var q := []
			for e: Array in [[i, s], [i, s + 1], [i + 1, s + 1], [i + 1, s]]:
				var k: float = e[0] / float(N)
				q.append([a + along * k + half * (float(e[1]) - 1.0) * lerpf(1.0, wider, k), Vector2(e[1] * 0.5, k)])
			for j: int in [0, 1, 2, 0, 2, 3]:
				b.corner(q[j][0], Vector3.UP, c, q[j][1])
