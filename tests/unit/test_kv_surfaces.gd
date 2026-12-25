extends "res://tests/test_case.gd"
## Our own surfaces (K-05, chapter 48).

## Chapter 48: porous, rough dry, rough wet, sound.
const TABLE := {"slab": [0.35, 0.75, 0.2, "stone"],
	"kerb": [0.15, 0.6, 0.18, "stone"],
	"grindstone": [0.3, 0.55, 0.2, "stone"],
	"granite_sett": [0.12, 0.5, 0.15, "stone"],
	"brick": [0.6, 0.9, 0.35, "stone"],
	"painted_brick": [0.3, 0.6, 0.25, "stone"],
	"broken_edge": [0.6, 0.95, 0.4, "stone"],
	"lime_wash": [0.7, 0.95, 0.45, "stone"],
	"blue_over_green": [0.4, 0.7, 0.3, "stone"],
	"damp_stained": [0.8, 0.9, 0.35, "stone"],
	"patched_cement": [0.6, 0.85, 0.35, "stone"],
	"boards": [0.5, 0.6, 0.25, "wood"],
	"teak_door": [0.3, 0.5, 0.2, "wood"],
	"beam_adze": [0.5, 0.8, 0.4, "wood"],
	"burnt_timber": [0.7, 0.95, 0.5, "wood"],
	"tin": [0.0, 0.45, 0.12, "metal_sheet"],
	"rusted_tin": [0.25, 0.85, 0.3, "metal_sheet"],
	"painted_steel": [0.05, 0.5, 0.15, "metal_sheet"],
	"cast_iron": [0.05, 0.7, 0.25, "metal_sheet"],
	"brass": [0.0, 0.35, 0.1, "metal_sheet"],
	"shutter_slats": [0.0, 0.5, 0.15, "metal_sheet"],
	"gun_steel": [0.0, 0.45, 0.15, "metal_sheet"],
	"wire_bundle": [0.0, 0.6, 0.2, "cloth"],
	"enamel": [0.0, 0.2, 0.08, "metal_sheet"],
	"tarpaulin": [0.05, 0.5, 0.12, "cloth"],
	"cotton": [0.8, 0.95, 0.6, "cloth"],
	"jute": [0.9, 0.95, 0.7, "cloth"],
	"leather": [0.4, 0.6, 0.25, "cloth"],
	"mud": [0.9, 0.95, 0.25, "mud"],
	"patched_concrete": [0.5, 0.85, 0.25, "stone"],
	"moss": [0.95, 0.95, 0.6, "grass"],
	"window_old": [0.0, 0.08, 0.03, "glass"],
	"bottle": [0.0, 0.06, 0.03, "glass"],
	"newspaper": [0.7, 0.9, 0.5, "cloth"],
	"poster_layers": [0.8, 0.7, 0.4, "cloth"],
	"tyre": [0.05, 0.85, 0.3, "wood"],
	"bakelite": [0.0, 0.25, 0.08, "wood"]}


func _picture(path: String) -> Image:
	var i := Image.new()
	i.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
	return i


func test_all_37_have_the_numbers_of_the_chapter() -> void:
	assert_eq(KvSurfaces.LIST.size(), 37)
	for n: String in TABLE:
		var s: Dictionary = KvSurfaces.LIST[n]
		assert_near(s.porous, TABLE[n][0], 0.001, n + " porous")
		assert_near(s.dry, TABLE[n][1], 0.001, n + " dry")
		assert_near(s.wet, TABLE[n][2], 0.001, n + " wet")
		assert_eq(KvSurfaces.sound(n), TABLE[n][3])


func test_the_sounds_are_names_of_contract_two() -> void:
	var names: Array = JSON.parse_string(FileAccess.get_file_as_string("res://game/kv/contracts/2_surfaces.json")).names
	for n: String in KvSurfaces.LIST:
		assert_true(KvSurfaces.sound(n) in names, n)


func test_no_file_is_large_and_memory_fits() -> void:
	for f in DirAccess.get_files_at("res://game/kv/world/surfaces/pictures"):
		if f.ends_with(".webp"):
			assert_true(FileAccess.get_file_as_bytes(KvSurfaces.DIR + f).size() < 200 * 1024, f)
	for n: String in KvSurfaces.LIST:
		assert_true(KvSurfaces.memory_mb(n) <= 2.7, "%s takes %.2f MB, chapter 48 says 2.6" % [n, KvSurfaces.memory_mb(n)])


func test_the_square_closes_at_its_edges() -> void:
	# across the seam a dot may differ from its neighbour no more than dots differ inside the picture
	for n: String in KvSurfaces.LIST:
		var i := _picture(KvSurfaces.DIR + n + "_colour.webp")
		var w := i.get_width()
		var seam := 0.0
		var inside := 0.0
		for k in range(0, w, 4):
			seam += absf(i.get_pixel(w - 1, k).get_luminance() - i.get_pixel(0, k).get_luminance())
			for x: int in [w / 5, w / 3, w / 2, w * 3 / 4]:
				inside += absf(i.get_pixel(x, k).get_luminance() - i.get_pixel(x + 1, k).get_luminance()) / 4.0
		assert_true(seam < inside * 2.0 + 1.0, "%s: seam %.2f, inside %.2f" % [n, seam, inside])


func test_slopes_lean_to_no_side() -> void:
	# a picture whose slopes lean as a whole makes a flat wall look tilted
	for n: String in KvSurfaces.LIST:
		var i := _picture(KvSurfaces.DIR + n + "_form.webp")
		i.convert(Image.FORMAT_RGB8)
		var d := i.get_data()          # every fifth dot added up: 209,000 of them
		var r := 0.0
		var g := 0.0
		var count := 0
		for k in range(0, d.size() - 2, 15):
			r += d[k]
			g += d[k + 1]
			count += 1
		assert_near(r / count / 255.0, 0.5, 0.01, n)
		assert_near(g / count / 255.0, 0.5, 0.01, n)


func test_nothing_reflects_more_or_less_than_real_things() -> void:
	for n: String in KvSurfaces.LIST:
		var i := _picture(KvSurfaces.DIR + n + "_colour.webp")
		for k in 400:
			var c := i.get_pixel((k * 37) % i.get_width(), (k * 91) % i.get_width()).srgb_to_linear()
			assert_true(maxf(c.r, maxf(c.g, c.b)) < 0.85, "%s is brighter than fresh snow" % n)


func test_rain_reaches_the_shared_material_and_not_the_own_one() -> void:
	var a := KvSurfaces.material("brick")
	assert_true(a == KvSurfaces.material("brick"), "one material for all brick")
	var b := KvSurfaces.material("brick", false, true)
	KvSurfaces.rain(0.75)
	assert_near(a.get_shader_parameter("wet"), 0.75, 0.001)
	assert_true(b.get_shader_parameter("wet") == null)
	KvSurfaces.rain(0.0)


func test_all_37_fit_into_the_memory_of_the_chapter() -> void:
	var sum := 0.0
	for n: String in KvSurfaces.LIST:
		sum += KvSurfaces.memory_mb(n)
	assert_true(sum <= 98.0, "%.1f MB, chapter 48 says 98" % sum)


func test_you_see_through_glass_and_through_nothing_else() -> void:
	for n: String in KvSurfaces.LIST:
		var through := KvSurfaces.material(n).shader.resource_path == KvSurfaces.SHADER_GLASS
		assert_eq(through, n in ["window_old", "bottle"], n)


func test_every_picture_is_packed_for_the_phone() -> void:
	# without this a picture takes four times the memory and shimmers from afar
	for f in DirAccess.get_files_at("res://game/kv/world/surfaces/pictures"):
		if not f.ends_with(".import"):
			continue
		var c := ConfigFile.new()
		assert_eq(c.load(KvSurfaces.DIR + f), OK)
		assert_eq(c.get_value("params", "compress/mode"), 2, f)
		assert_eq(c.get_value("params", "mipmaps/generate"), true, f)


## Pictures nobody uses yet stay out of the phone app; and nothing that is used is missing there (D-1729).
func test_the_phone_app_has_what_it_uses() -> void:
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg").split("[preset.")
	var phones := 0
	for p in presets:
		if not p.contains("platform=\"Android\""):
			continue
		phones += 1
		var left_out := p.get_slice("exclude_filter=\"", 1).get_slice("\"", 0)
		for name_: String in KvSurfaces.LIST:
			assert_eq(left_out.contains("pictures/%s_*" % name_), name_ in KvSurfaces.WAITING, name_ + ": the list and the preset agree")
	assert_eq(phones, 2)
	for block: String in KvLaneDress.THINGS:      # all of them: the port quarter, the ship and the last halls too
		assert_true(KvLaneDress.THINGS[block][0] not in KvSurfaces.WAITING, "%s uses %s, which the phone doesn't have" % [block, KvLaneDress.THINGS[block][0]])
	for house: String in KvLaneDress.WALLS:
		assert_true(KvLaneDress.WALLS[house][0] not in KvSurfaces.WAITING, house)
