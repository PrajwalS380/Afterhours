extends "res://tests/test_case.gd"
## C-10 (D-3014): the moonlight comes from the moon you see, in every place.

const SKIES := ["res://game/art/shaders/night_sky.gdshader", "res://game/art/shaders/skyline.gdshader"]
## Places with a moon of their own, and why. Everything else in game/ takes it from NightKit.moonlight().
const OWN := {
	"res://game/scenes/dates/date_spots.gd": "D-1600: each spot frames its moon and tells its sky where it is",
	"res://game/scenes/dates/rooftop_date.gd": "D-1600: the same",
	"res://game/scenes/intro/intro.gd": "not matched yet: the Lead's file, under Asks in docs/team/status-agent-c.md",
	"res://game/scenes/hero_docks/hero_docks.gd": "the same",
	"res://game/scenes/boot/lobby_backdrop.gd": "no sky in the picture",
	"res://game/scenes/art_corner/art_corner.gd": "no sky in the picture"}


func _one_moon(root: Node, place: String) -> void:
	var moons := root.find_children("Moon", "DirectionalLight3D", true, false)
	assert_eq(moons.size(), 1, "%s has one moon" % place)
	for m: DirectionalLight3D in moons:
		assert_true(m.transform.basis.z.dot(NightKit.moon_dir()) > 0.9999, "%s: the light comes from the moon" % place)
		assert_true(m.light_energy > 0.0, "%s: it shines" % place)


func test_the_sky_and_the_skyline_know_where_the_moon_is() -> void:
	var re := RegEx.create_from_string("uniform vec3 moon_dir = vec3\\(([-0-9.]+), ([-0-9.]+), ([-0-9.]+)\\)")
	for path: String in SKIES:
		var hit := re.search((load(path) as Shader).code)
		assert_true(hit != null, "%s has a moon" % path)
		if hit:
			var d := Vector3(hit.get_string(1).to_float(), hit.get_string(2).to_float(), hit.get_string(3).to_float())
			assert_true(d.normalized().dot(NightKit.moon_dir()) > 0.9999, "%s starts from NightKit's moon" % path)


func test_every_place_is_lit_from_there() -> void:
	for real: bool in [true, false]:
		var root := Node3D.new()
		add_child(root)
		var g := Greybox.new(root)
		g.realistic = real
		g.night_environment()
		_one_moon(root, "a match map (%s)" % ("Medium and High" if real else "Low"))
		root.queue_free()
	var hub := Node3D.new()
	add_child(hub)
	HubDistrict.build(hub)
	_one_moon(hub, "the hub")
	hub.queue_free()
	for v: Node3D in [BusinessVenue.new(), PrisonVenue.new()]:
		add_child(v)
		v.call("build", false)
		v.call("_lighting")
		_one_moon(v, (v.get_script() as Script).resource_path)
		v.queue_free()
	var train := LastTrainMap.new()
	train.set_process(false)
	train.set_physics_process(false)
	add_child(train)
	train.set_process(false)
	train.set_physics_process(false)
	train.call("_environment")
	_one_moon(train, "the Last Train")
	train.queue_free()


## A new place that turns a moon of its own is caught here: the angle must be NightKit's, or the reason stand in OWN.
func test_no_other_file_turns_its_own_moon() -> void:
	var files: Array[String] = []
	_scripts("res://game", files)
	assert_true(files.size() > 200, "the scripts are found")
	var turn := RegEx.create_from_string("moon\\.rotation_degrees = Vector3\\(([-0-9.]+), ([-0-9.]+), ([-0-9.]+)\\)")
	for path in files:
		if OWN.has(path):
			continue
		for hit in turn.search_all(FileAccess.get_file_as_string(path)):
			var at := Vector3(hit.get_string(1).to_float(), hit.get_string(2).to_float(), hit.get_string(3).to_float())
			assert_true(at.is_equal_approx(NightKit.MOON_TURN), "%s turns its moon to %s" % [path, at])


func _scripts(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_scripts(dir + "/" + d, out)
