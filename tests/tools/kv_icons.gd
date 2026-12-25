extends Node
## Makes the signs of the screen (game/ui/signs, D-1881): people and guns from our own models, white with soft light, the
## rest from filled shapes below. White on nothing; the game gives them their colour.
##   xvfb-run -a godot --path . res://tests/tools/kv_icons.tscn -- --out game/ui/signs [--sheet FILE]

const BIG := 512
const SIZE := 160
## Filled shapes in a square of 100. A = the main colour, B = the same, half seen through.
const SHAPES := {
	"search": '<path d="M4 50C18 26 34 17 50 17s32 9 46 33C82 74 66 83 50 83S18 74 4 50Zm46-21a21 21 0 1 0 0 42 21 21 0 0 0 0-42Z" fill-rule="evenodd"/><circle cx="50" cy="50" r="13"/><circle cx="55" cy="45" r="4.5" fill="#000" fill-opacity=".55"/>',
	"aim": '<path d="M50 14a36 36 0 1 0 0 72 36 36 0 0 0 0-72Zm0 9a27 27 0 1 1 0 54 27 27 0 0 1 0-54Z" fill-rule="evenodd"/><rect x="45.5" y="3" width="9" height="30" rx="3"/><rect x="45.5" y="67" width="9" height="30" rx="3"/><rect x="3" y="45.5" width="30" height="9" rx="3"/><rect x="67" y="45.5" width="30" height="9" rx="3"/><circle cx="50" cy="50" r="5.5"/>',
	"reload": '<g id="r"><path d="M21 88V44c0-13 5-23 10-30 5 7 10 17 10 30v44Z" fill-opacity=".95"/><path d="M46 88V44c0-13 5-23 10-30 5 7 10 17 10 30v44Z" fill-opacity=".75"/></g><rect x="19" y="79" width="24" height="7" fill="#000" fill-opacity=".45"/><rect x="44" y="79" width="24" height="7" fill="#000" fill-opacity=".45"/><path d="M84 12 97 31H89V60H79V31H71Z"/><rect x="79" y="66" width="10" height="8"/><rect x="79" y="79" width="10" height="8"/>',
	"wheel": "@gear",
	"fire": '<g transform="rotate(45 50 50)"><path d="M36 42C36 22 43 6 50-4c7 10 14 26 14 46Z"/><path d="M36 46h28v32H36Z" fill-opacity=".78"/><path d="M33 81h34v9H33Z"/><g fill-opacity=".6"><rect x="14" y="50" width="8" height="40" rx="4"/><rect x="78" y="50" width="8" height="40" rx="4"/></g></g>',
	"one": '<path d="M41 40c0-15 4-25 9-33 5 8 9 18 9 33Z"/><path d="M41 44h18v36H41Z" fill-opacity=".8"/><path d="M39 83h22v8H39Z"/>',
	"many": '<path d="M10 40c0-15 4-25 9-33 5 8 9 18 9 33Z"/><path d="M10 44h18v36H10Z" fill-opacity=".8"/><path d="M8 83h22v8H8Z"/><path d="M41 40c0-15 4-25 9-33 5 8 9 18 9 33Z"/><path d="M41 44h18v36H41Z" fill-opacity=".8"/><path d="M39 83h22v8H39Z"/><path d="M72 40c0-15 4-25 9-33 5 8 9 18 9 33Z"/><path d="M72 44h18v36H72Z" fill-opacity=".8"/><path d="M70 83h22v8H70Z"/>',
	"take": '<g fill="none" stroke="#fff" stroke-linecap="round" stroke-width="12.5"><path d="M34 52V21"/><path d="M48.500 50V12"/><path d="M63 50V17"/><path d="M77 55V29"/></g><path d="M27.500 47h56V66c0 17-11 28-27 28-13 0-21-6-28-17L10.500 55c-3-5 3-11 8-8l12 9Z"/>',
	"fight": '<rect x="13" y="25" width="17" height="34" rx="8"/><rect x="32" y="19" width="17" height="38" rx="8"/><rect x="51" y="19" width="17" height="38" rx="8"/><rect x="70" y="25" width="17" height="33" rx="8"/><path d="M13 60c10 4 16 0 24 0h50v8c0 11-7 16-12 19v8H29v-9C19 81 13 74 13 60Z"/><path d="M22 47h30c8 0 9 13 0 13H37c-6 0-8 7-8 10" fill="none" stroke="#000" stroke-opacity=".45" stroke-width="4.500" stroke-linecap="round"/>',
	"go_on": '<path d="M25 13c0-6 6-8 11-5l46 35c5 4 5 10 0 14L36 92c-5 3-11 1-11-5Z"/>',
	"undo": '<path d="M38 14v18h20c20 0 33 13 33 29S78 90 58 90H30V76h28c11 0 18-6 18-15s-7-15-18-15H38v18L8 39Z"/>',
	"as_new": '<path d="M50 11c13 0 23 5 30 13l10-9v33H57l12-12c-5-6-11-9-19-9-14 0-25 10-25 24s11 24 25 24c10 0 18-5 22-13l14 7c-7 13-20 21-36 21C27 90 9 73 9 51S27 11 50 11Z"/>',
	"leave": '<path d="M12 10h42v14H26v52h28v14H12Z"/><path d="M62 24 92 50 62 76V59H38V41h24Z"/>',
	"left_hand": '<g transform="translate(100 0) scale(-1 1)"><g fill="none" stroke="#fff" stroke-linecap="round" stroke-width="12.500"><path d="M34 52V21"/><path d="M48.500 50V12"/><path d="M63 50V17"/><path d="M77 55V29"/></g><path d="M27.500 47h56V66c0 17-11 28-27 28-13 0-21-6-28-17L10.500 55c-3-5 3-11 8-8l12 9Z"/></g>',
	"grow": '<path d="M8 8h34L30 20l50 50 12-12v34H58l12-12L20 30 8 42Z"/>',
	"light": '<path d="M50 6a44 44 0 1 0 0 88Z"/><path d="M50 6a44 44 0 0 1 0 88Z" fill-opacity=".30"/>',
	"view": '<path d="M6 32c0-5 3-8 8-8h11l7-10h22l7 10h9c5 0 8 3 8 8v36c0 5-3 8-8 8H14c-5 0-8-3-8-8Z" fill-opacity=".0"/><path d="M8 34c0-5 3-8 8-8h42c5 0 8 3 8 8v32c0 5-3 8-8 8H16c-5 0-8-3-8-8Z"/><path d="m70 45 22-13v36L70 55Z"/><circle cx="37" cy="44" r="7.500" fill="#000" fill-opacity=".6"/><path d="M23 67c0-9 6-14 14-14s14 5 14 14Z" fill="#000" fill-opacity=".6"/><path d="M30 6h40l-7-6h14l12 11-12 11H63l7-6H30Z" transform="translate(-9 0) scale(.95)" /><path d="M70 84H30l7-6H23L11 89l12 11h14l-7-6h40Z" transform="translate(5 0) scale(.95)"/>',
	"stick_": '<circle cx="50" cy="50" r="17"/><path d="M50 3 64 21H36Z"/><path d="M50 97 36 79h28Z"/><path d="M3 50 21 36v28Z"/><path d="M97 50 79 64V36Z"/>',
	"gyro": '<rect x="33" y="14" width="34" height="72" rx="7"/><rect x="38" y="23" width="24" height="50" fill="#000" fill-opacity=".5"/><path d="M22 26C10 40 10 60 22 74l7-6C21 57 21 43 29 32l7 4V13L14 18Z" fill-opacity=".0"/><path d="M24 24 6 26l5 5C1 43 1 58 10 70l7-6C11 55 11 46 18 38l5 5Z"/><path d="m76 76 18-2-5-5c10-12 10-27 1-39l-7 6c6 9 6 18-1 26l-5-5Z"/>',
	"t_sens": '<g fill-opacity=".45"><rect x="8" y="19" width="84" height="8" rx="4"/><rect x="8" y="46" width="84" height="8" rx="4"/><rect x="8" y="73" width="84" height="8" rx="4"/></g><circle cx="66" cy="23" r="12"/><circle cx="32" cy="50" r="12"/><circle cx="58" cy="77" r="12"/>',
	"t_gfx": '<path d="M8 20c0-5 3-8 8-8h68c5 0 8 3 8 8v44c0 5-3 8-8 8H16c-5 0-8-3-8-8Zm10 2v40l20-22 14 14 10-9 20 17V22Z" fill-rule="evenodd"/><circle cx="66" cy="33" r="6.500"/><rect x="32" y="80" width="36" height="8" rx="3"/>',
	"t_hud": '<path d="M12 14h76c4 0 6 2 6 6v60c0 4-2 6-6 6H12c-4 0-6-2-6-6V20c0-4 2-6 6-6Zm3 9v54h70V23Z" fill-rule="evenodd"/><circle cx="30" cy="60" r="10"/><circle cx="71" cy="62" r="8"/><circle cx="58" cy="50" r="5"/><rect x="21" y="30" width="22" height="7" rx="3"/><rect x="66" y="30" width="13" height="7" rx="3"/>',
	"t_access": '<path d="M50 5a45 45 0 1 0 0 90 45 45 0 0 0 0-90Zm0 11a8 8 0 1 1 0 16 8 8 0 0 1 0-16Zm26 22-17 5v11l8 26c2 6-6 9-9 3l-8-19-8 19c-3 6-11 3-9-3l8-26V43l-17-5c-5-2-3-9 2-8l18 4h12l18-4c5-1 7 6 2 8Z" fill-rule="evenodd"/>',
	"ear": '<path d="M7 36c0-3 2-5 5-5h16L49 13c4-3 7-1 7 3v68c0 4-3 6-7 3L28 69H12c-3 0-5-2-5-5Z"/><g fill="none" stroke="#fff" stroke-width="7.500" stroke-linecap="round"><path d="M67 36c7 8 7 20 0 28"/><path d="M79 24c14 15 14 37 0 52"/></g>',
	"mic": '<rect x="34" y="5" width="32" height="54" rx="16"/><path d="M19 43v5c0 17 13 31 31 31s31-14 31-31v-5" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/><rect x="46" y="78" width="8" height="12"/><rect x="30" y="88" width="40" height="8" rx="4"/>',
	"mic_off": '<rect x="34" y="5" width="32" height="54" rx="16" fill-opacity=".45"/><path d="M19 43v5c0 17 13 31 31 31s31-14 31-31v-5" fill="none" stroke="#fff" stroke-opacity=".45" stroke-width="8" stroke-linecap="round"/><rect x="30" y="88" width="40" height="8" rx="4" fill-opacity=".45"/><path d="M12 10 88 90" stroke="#fff" stroke-width="9" stroke-linecap="round"/>',
	"ear_off": '<path d="M7 36c0-3 2-5 5-5h16L49 13c4-3 7-1 7 3v68c0 4-3 6-7 3L28 69H12c-3 0-5-2-5-5Z" fill-opacity=".55"/><path d="m69 38 24 24M93 38 69 62" stroke="#fff" stroke-width="9" stroke-linecap="round"/>',
	"map_": '<path d="M6 20 34 9v71L6 91Z"/><path d="M37 9 63 20v71L37 80Z" fill-opacity=".62"/><path d="M66 20 94 9v71L66 91Z"/><path d="M50 34a12 12 0 0 1 12 12c0 9-12 21-12 21S38 55 38 46a12 12 0 0 1 12-12Z" fill="#000" fill-opacity=".6"/>',
	"bag": '<path d="M34 20c0-9 7-15 16-15s16 6 16 15v3c12 4 18 13 18 25v39c0 5-3 8-8 8H24c-5 0-8-3-8-8V48c0-12 6-21 18-25Zm9 1c4-1 10-1 14 0v-2c0-3-3-5-7-5s-7 2-7 5Z" fill-rule="evenodd"/><path d="M27 58h46v26H27Z" fill="#000" fill-opacity=".4"/><rect x="45" y="54" width="10" height="13" rx="2"/>',
	"crate": '<path d="M10 40 23 17c1-3 4-4 7-4h40c3 0 6 1 7 4l13 23Z" fill-opacity=".72"/><path d="M8 45h84v38c0 4-2 6-6 6H14c-4 0-6-2-6-6Z"/><rect x="40" y="40" width="20" height="20" rx="3" fill="#000" fill-opacity=".6"/><rect x="46" y="46" width="8" height="8" rx="4"/><path d="M8 68h84" stroke="#000" stroke-opacity=".3" stroke-width="4"/>',
	"bandage": '<g transform="rotate(-38 50 50)"><rect x="3" y="31" width="94" height="38" rx="19"/><rect x="33" y="31" width="34" height="38" fill="#000" fill-opacity=".38"/><circle cx="43" cy="43" r="3.500"/><circle cx="57" cy="43" r="3.500"/><circle cx="43" cy="57" r="3.500"/><circle cx="57" cy="57" r="3.500"/><circle cx="50" cy="50" r="3.500"/></g>',
	"coat": '<path d="M37 7 13 19C7 22 6 27 5 33L1 66c0 4 2 6 5 6h10l5-31v48c0 4 2 6 6 6h20V32L35 15Z"/><path d="M63 7l24 12c6 3 7 8 8 14l4 33c0 4-2 6-5 6H84l-5-31v48c0 4-2 6-6 6H53V32l12-17Z"/><path d="M41 7h18l-9 17Z" fill-opacity=".55"/>',
	"open": '<path d="M20 6h52c3 0 5 2 5 5v80H63V20H34v71H20Z" fill-opacity=".55"/><path d="M34 20 60 30v70L34 91Z"/><circle cx="53" cy="62" r="4" fill="#000" fill-opacity=".6"/>',
	"talk": '<path d="M12 10h52c5 0 8 3 8 8v28c0 5-3 8-8 8H38L22 68V54H12c-5 0-8-3-8-8V18c0-5 3-8 8-8Z"/><path d="M80 34h8c5 0 8 3 8 8v26c0 5-3 8-8 8h-8v14L64 76H46c-4 0-6-2-7-5l5-7h26c6 0 10-4 10-10Z" fill-opacity=".6"/>',
	"climb": '<path d="M8 92V52h42V22h42v16H66v30H24v24Z"/><path d="m22 42V22H10L31 2l21 20H40v20Z" fill-opacity=".8"/>',
	"storm_": '<path d="M27 58C12 58 5 50 5 40c0-9 7-16 16-17C24 11 34 4 46 4c13 0 24 8 27 20 12 0 21 7 21 17s-8 17-20 17Z"/><path d="M52 44 34 72h14l-6 25 27-34H54l10-19Z" stroke="#000" stroke-opacity=".5" stroke-width="3"/>',
	"feed_": '<rect x="4" y="12" width="92" height="20" rx="5"/><rect x="4" y="40" width="92" height="20" rx="5" fill-opacity=".7"/><rect x="4" y="68" width="92" height="20" rx="5" fill-opacity=".45"/><g fill="#000" fill-opacity=".6"><circle cx="16" cy="22" r="6"/><circle cx="84" cy="22" r="6"/><circle cx="16" cy="50" r="6"/><circle cx="84" cy="50" r="6"/></g>',
	"fell_": '<path d="M4 44h50l8-8h34v12H70l-6 8H46l-6 22H26l4-22H4Z"/><circle cx="80" cy="66" r="15" fill-opacity=".6"/><path d="M40 6c5 7 7 10 7 14a7 7 0 0 1-14 0c0-4 2-7 7-14Z"/><path d="M60 6c5 7 7 10 7 14a7 7 0 0 1-14 0c0-4 2-7 7-14Z" fill-opacity=".6"/>',
	"kit_": '<path d="M36 22V14c0-4 3-7 7-7h14c4 0 7 3 7 7v8h-8v-7H44v7Z"/><path d="M12 24h76c4 0 6 2 6 6v12H6V30c0-4 2-6 6-6Z"/><path d="M6 46h88v38c0 4-2 6-6 6H12c-4 0-6-2-6-6Z" fill-opacity=".75"/><path d="M50 78C34 68 32 61 32 57c0-9 13-12 18-3 5-9 18-6 18 3 0 4-2 11-18 21Z" fill="#000" fill-opacity=".6"/>',
	"tea_": '<path d="M16 40h54v28c0 14-9 22-21 22H37c-12 0-21-8-21-22Z"/><path d="M74 46h6c9 0 14 5 14 13s-6 14-14 14h-6v-8h5c4 0 7-2 7-6s-3-6-7-6h-5Z" fill-rule="evenodd"/><g fill="none" stroke="#fff" stroke-width="6.500" stroke-linecap="round" stroke-opacity=".75"><path d="M30 32c-5-8 5-12 0-22"/><path d="M44 32c-5-8 5-12 0-22"/><path d="M58 32c-5-8 5-12 0-22"/></g>',
	"boom_": '<path d="M24 38h46c3 0 4 2 4 4v48c0 3-2 5-5 5H25c-3 0-5-2-5-5V42c0-2 1-4 4-4Z"/><path d="M20 54h54v8H20Zm0 14h54v8H20Z" fill="#000" fill-opacity=".5"/><path d="M46 38c0-12 6-18 18-20" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round"/><path d="M76 3l3 9 9-3-3 9 9 3-9 4 3 9-9-4-4 9-3-9-9 3 4-9-9-3 9-3-3-9 9 3Z"/>',
	"fog_": '<path d="M36 4h28v10H36Z"/><path d="M34 18h32v8c10 4 16 12 16 22v34c0 7-5 12-12 12H30c-7 0-12-5-12-12V48c0-10 6-18 16-22Z" fill-opacity=".62"/><path d="M32 82c-7 0-11-4-11-10s4-10 10-10c2-8 8-12 15-12 8 0 14 5 15 12 9-1 16 4 16 10s-5 10-12 10Z"/>',
	"hand_x": ""}
const FLAT := "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() {\n\tfloat l = dot(normalize(NORMAL), normalize(vec3(-0.45, 0.65, 0.62)));\n\tALBEDO = vec3(mix(0.50, 1.0, smoothstep(-0.25, 0.75, l)));\n}\n"

var _v := SubViewport.new()
var _c := Camera3D.new()
var _flat := ShaderMaterial.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(a.get("out", "user://signs"))
	DirAccess.make_dir_recursive_absolute(out)
	Graphics.set_process(false)
	KvSurfaces.unpack = true
	for id: String in SHAPES:
		if SHAPES[id] == "":
			continue
		var body: String = _gear() if SHAPES[id] == "@gear" else SHAPES[id]
		var i := Image.new()
		if i.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="-4 -4 108 108" width="108" height="108" fill="#fff">' + body + "</svg>", SIZE * 2 / 108.0) != OK:
			print("BAD ", id)
			continue
		i.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		_keep(i, out, id)
	_flat.shader = Shader.new()
	_flat.shader.code = FLAT
	_v.size = Vector2i(BIG, BIG)
	_v.transparent_bg = true
	_v.own_world_3d = true
	_v.msaa_3d = Viewport.MSAA_8X
	_v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_v)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0, 0, 0, 0)
	we.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_v.add_child(we)
	_c.projection = Camera3D.PROJECTION_ORTHOGONAL
	_c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_v.add_child(_c)
	_c.current = true
	for k: String in KvArms.KINDS.keys() + KvGuns.KINDS.keys():
		await _thing(k, out)
	for p: Array in [["run", -1.35], ["low", -1.05], ["flat", -1.30], ["hop", -1.20], ["sit", -0.9]]:
		await _person(p[0], p[1], out)
	OS.kill(OS.get_process_id())


func _gear() -> String:
	var d := ""
	for i in 8:
		var t := TAU * i / 8.0
		for q: Array in [[-0.27, 34.0], [-0.17, 47.0], [0.17, 47.0], [0.27, 34.0]]:
			var p := Vector2(50, 50) + Vector2.from_angle(t + q[0]) * float(q[1])
			d += ("M" if d == "" else "L") + "%.2f %.2f" % [p.x, p.y]
	return '<path d="%sZM50 33a17 17 0 1 0 0 34 17 17 0 0 0 0-34Z" fill-rule="evenodd" stroke="#fff" stroke-width="4" stroke-linejoin="round"/>' % d


func _dress(n: Node) -> void:
	for m: Node in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		(m as MeshInstance3D).material_override = _flat


func _shoot(mid: Vector3, from: Vector3, up: Vector3, wide: float) -> Image:
	_c.size = wide
	_c.look_at_from_position(mid + from * 4.0, mid, up)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return _v.get_texture().get_image()


## Cut to what is there, in the middle of a square.
func _square(i: Image, turned := 0.0) -> Image:
	var r := i.get_used_rect()
	var s := maxi(r.size.x, r.size.y)
	var o := Image.create(int(s * 1.04), int(s * 1.04), false, Image.FORMAT_RGBA8)
	i.convert(Image.FORMAT_RGBA8)
	o.blit_rect(i, r, Vector2i((o.get_width() - r.size.x) / 2, (o.get_height() - r.size.y) / 2))
	o.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	return o


func _keep(i: Image, out: String, id: String) -> void:
	i.convert(Image.FORMAT_RGBA8)
	i.fix_alpha_edges()
	i.save_png(out.path_join(id + ".png"))
	print("SIGN ", id)


func _thing(k: String, out: String) -> void:
	var m := KvArms.make(k)
	_v.add_child(m)
	_dress(m)
	var gun := KvGuns.is_gun(k)
	# the barrel is +y, up is +z: seen from its left side, the barrel points to the right, a little upward
	var up := (Vector3(0, 0.30 if k in ["revolver", "vesper"] else 0.62, 1.0) if gun else Vector3(0, 0.75, 1.0) if k != "umbrella" else Vector3(0, 0.75, 1.0)).normalized()
	var i := await _shoot(Vector3(0, 0.25, 0), Vector3(1, 0, 0), up, 2.4)
	var r := i.get_used_rect()
	if r.size.x < 4:
		print("EMPTY ", k)
		m.queue_free()
		return
	var one := 2.4 / BIG                       # once more, as near as it fits
	var off := (Vector2(r.get_center()) - Vector2(BIG, BIG) * 0.5) * one
	var mid := Vector3(0, 0.25, 0) + _c.global_basis.x * off.x - _c.global_basis.y * off.y
	i = await _shoot(mid, Vector3(1, 0, 0), up, maxi(r.size.x, r.size.y) * one * 1.08)
	_keep(_square(i), out, "arm_" + k)
	m.queue_free()


func _person(what: String, side: float, out: String) -> void:
	var b := KvBody.new()
	b.who = "gopi"
	_v.add_child(b)
	b.put_on(Color(0, 0, 0, 0))
	b.place(Vector3.ZERO, 0.0)
	var at := Vector3.ZERO
	var fast := 6.4 if what in ["run", "hop"] else 0.0
	for f in 75 if fast == 0.0 else 100:
		at.z += fast / 60.0
		b.crouch = move_toward(b.crouch, 1.0 if what == "low" else 0.0, 0.05)
		b.flat = move_toward(b.flat, 1.0 if what == "flat" else 0.0, 0.05)
		b.sit = move_toward(b.sit, 1.0 if what == "sit" else 0.0, 0.05)
		if what == "hop" and f > 80:
			b.off_ground = 1.0
			at.y = 0.55
			b.foot_at = [at + Vector3(-0.10, 0.30, 0.42), at + Vector3(0.10, 0.12, -0.50)]
			b.reach = [at + Vector3(-0.42, 1.55, 0.40), at + Vector3(0.45, 1.20, -0.30)]
			b.reach_k = [1.0, 1.0]
		b.move(1.0 / 60.0, at, 0.0, Vector3(0, 0, fast))
		if what == "run" and f > 60 and (b.bone_at("foot_L") - b.bone_at("foot_R")).z > 0.80:
			break                            # the widest step
	for g: Node in b.find_children("*", "GPUParticles3D", true, false) + b.find_children("*", "CPUParticles3D", true, false):
		(g as Node3D).visible = false
	_dress(b)
	var i := await _shoot(at + Vector3(0, 0.9, 0), Vector3(sin(side), 0.10, cos(side)).normalized(), Vector3.UP, 2.9)
	var r := i.get_used_rect()
	var one := 2.9 / BIG
	var off := (Vector2(r.get_center()) - Vector2(BIG, BIG) * 0.5) * one
	var mid := at + Vector3(0, 0.9, 0) + _c.global_basis.x * off.x - _c.global_basis.y * off.y
	i = await _shoot(mid, Vector3(sin(side), 0.10, cos(side)).normalized(), Vector3.UP, maxi(r.size.x, r.size.y) * one * 1.08)
	_keep(_square(i), out, what)
	b.queue_free()
