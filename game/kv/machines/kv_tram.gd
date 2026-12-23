class_name KvTram
extends Node3D
## The tram of line 1 (K-23): two halves, two sets of wheels, a pole on the roof. Rails at y = 0, it goes along -z.
##   var t := KvTram.make("middle")
##   t.doors("left", 0.6)      # both doors of one side, 0 shut … 1 open; sides as seen by the driver
##   t.roll(12.0)              # metres rolled since the start: turns the wheels
##   t.steer(front, back)      # how far each set of wheels is turned against the body, radians
##   t.lights(1.0)             # bulbs and lamps, 0 to 1
##   t.lean(0.3)               # straps swing, -1 to 1

const BOGIE := 3.40                                       ## from the middle to the middle of each set of wheels
const WHEEL := 0.332
const WIRE := 5.60

var halves: Array[KvMachine] = []
var insides: Array[KvMachine] = []
var bogies: Array[KvMachine] = []
var pole: KvMachine
var bulbs: Array[OmniLight3D] = []
var beam: SpotLight3D
var spills: Array[SpotLight3D] = []
var level := ""


static func make(level_ := "middle") -> KvTram:
	var t := KvTram.new()
	t.name = "tram"
	for i in 2:
		var turn := Transform3D(Basis(Vector3.UP, PI * i), Vector3.ZERO)
		var h := KvMachine.make("tram_half", "far")
		h.transform = turn
		t.halves.append(h)
		t.add_child(h)
		var b := KvMachine.make("tram_bogie", "far")
		b.position = Vector3(0, 0, -BOGIE if i == 0 else BOGIE)
		t.bogies.append(b)
		t.add_child(b)
	t.pole = KvMachine.make("tram_pole", "far")
	t.add_child(t.pole)
	t.set_level(level_)
	return t


func set_level(to: String) -> void:
	if to == level:
		return
	level = to
	for m: KvMachine in halves + bogies + [pole]:
		m.set_level(to)
	var near := to == "near"
	if near and insides.is_empty():
		for i in 2:
			var n := KvMachine.make("tram_inside", "near")
			n.transform = halves[i].transform
			insides.append(n)
			add_child(n)
			n.wet(0.0)
		for k in range(1, 4):
			insides[1].move("seat_%d" % k, 1.0)           # the backs are swung over: everybody looks ahead
	for n in insides:
		n.visible = near
	for m: KvMachine in halves + bogies + insides + [pole]:
		m.look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if m in halves else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func doors(side: String, open: float) -> void:
	for i in 2:
		var s := side if i == 0 else ("left" if side == "right" else "right")
		halves[i].move("door_" + s, open)
		halves[i].move("door_%s_b" % s, open)


func roll(metres: float) -> void:
	for b in bogies:
		for a: String in ["axle_a", "axle_b"]:
			b.move(a, fposmod(metres / (TAU * WHEEL), 1.0))


func steer(front: float, back: float) -> void:
	bogies[0].rotation.y = front
	bogies[1].rotation.y = back


func lean(much: float) -> void:
	for i in insides.size():
		insides[i].move("straps", 0.5 + 0.5 * clampf(much if i == 0 else -much, -1.0, 1.0))


func wet(much: float) -> void:
	for m: KvMachine in halves + bogies + [pole]:
		m.wet(much)                                       # inside it stays dry


## Which side the lamp's stray light falls to: the side of the lane.
func spill_to(side: String) -> void:
	for i in spills.size():
		spills[i].visible = (i == 0) == (side == "left")


## Two warm lights inside and the lamp in front. They cast no shadows: the glass would have none anyway.
func lights(much: float) -> void:
	if bulbs.is_empty():
		for z: float in [-3.3, 3.3]:
			var l := OmniLight3D.new()
			l.position = Vector3(0, 2.7, z)
			l.light_color = Color(1.0, 0.76, 0.46)
			l.omni_range = 8.0
			l.omni_attenuation = 1.1
			l.light_specular = 0.3
			add_child(l)
			bulbs.append(l)
		beam = SpotLight3D.new()
		beam.position = Vector3(0, 1.18, -6.75)
		beam.rotation.x = deg_to_rad(-5)
		beam.light_color = Color(1.0, 0.84, 0.58)
		beam.spot_range = 22.0
		beam.spot_angle = 24.0
		add_child(beam)
		if Graphics.tier > 1:                             # what the lamp throws down the lane: long shadows (chapter 47, 116 m)
			for x: float in [-1.0, 1.0]:
				var s := SpotLight3D.new()
				s.position = Vector3(x * 1.3, 2.0, -5.6)
				s.rotation = Vector3(deg_to_rad(-9), -x * PI / 2, 0)
				s.light_color = beam.light_color
				s.spot_range = 45.0
				s.spot_angle = 46.0
				s.shadow_enabled = true
				spills.append(s)
				add_child(s)
	for s in spills:
		s.light_energy = 3.0 * much
	for l in bulbs:
		l.light_energy = 2.4 * much
		l.visible = much > 0.02
	beam.light_energy = 5.0 * much
	beam.visible = much > 0.02


## How much of it is drawn for somebody at `eye`. On weak phones the middle one is the best there is.
func look_from(eye: Vector3) -> void:
	var p := to_local(eye).abs() - Vector3(1.2, 3.2, 6.8)
	var out := Vector3(maxf(p.x, 0), maxf(p.y, 0), maxf(p.z, 0)).length()
	var near: float = [0.0, 5.0, 12.0][clampi(Graphics.tier, 0, 2)]
	set_level("near" if out < near + (1.0 if level == "near" else 0.0) else "middle" if out < 34.0 + (2.0 if level == "middle" else 0.0) else "far")
