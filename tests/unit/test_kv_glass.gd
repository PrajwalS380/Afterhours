extends "res://tests/test_case.gd"
## The ring of a scope stands still while you look through it, whatever the gun and the lens do (D-2021).


func test_the_ring_stands_still_at_a_shot() -> void:
	var g := KvGlass.new()
	g._ready()
	g.size = Vector2(1280, 576)
	for i in 30:
		g.look(true, 1.0, 0.09, 12.5, Vector2.ZERO, 1.0 / 30.0)
	var ring: float = g.material.get_shader_parameter("ring")
	assert_near(ring, KvGlass.HOLDS, 0.001)
	for k in [[0.06, 13.5], [0.12, 11.8], [0.09, 12.5]]:      # the kick: nearer, farther, and the lens with it
		g.look(true, 1.0, k[0], k[1], Vector2(0.1, -0.2), 1.0 / 30.0)
		assert_near(g.material.get_shader_parameter("ring"), ring, 0.001)
		assert_near((g.material.get_shader_parameter("centre") as Vector2).length(), 0.0, 0.001)
	g.look(true, 0.5, 0.2, 40.0, Vector2.ZERO, 1.0 / 30.0)
	assert_false(g.takes(), "the gun goes down: the real one is seen again")
	g.free()
