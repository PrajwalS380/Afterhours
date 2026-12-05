class_name BusinessScreen
extends Control
## The phone's Business page (DR-070 part 2, D-1125). Online: the businesses I own in my World, each with today's
## jobs (how many are left), the fortify upgrades (bought with World money, shown in the room), the defence hours (when
## a raid can be fought, part 3), and Go to work. Offline (or with nothing owned): practice shifts at four kinds.
## Emits `closed`.

signal closed

const Scene := preload("res://game/business/business_scene.gd")
const C := preload("res://game/business/business_config.gd")

var api = SocialApi.new()
var world_id := ""
var my_name := ""                        ## my username (owners are listed by name)
var owned: Array = []                    ## [{property: {id, name, kind, district}, life: business_life's answer, raids: business_raids'}]
var others: Array = []                   ## businesses other people own (police can raid, rival crews attack)
const RaidScene := preload("res://game/business/raid_scene.gd")
## Opens a practice raid; tests replace it.
var start_raid := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/business/raid.tscn")
## Opens the business scene; tests replace it.
var start_scene := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/business/business.tscn")
var _body: VBoxContainer
var _list: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("Business"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_body.add_child(UiKit.label(UiKit.t("A business earns only when someone works it: repairs, deliveries, stock, customers. No work, no income."), 17, UiKit.MUTED))
	_message = UiKit.label("", 17, UiKit.MUTED)
	_message.name = "Message"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(_message)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	_body.add_child(_list)
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	if my_name == "":
		var n = Settings.get_value("profile", "username")
		my_name = str(n) if n != null else ""
	if world_id == "":
		_render()
	else:
		await reload()


func reload() -> void:
	UiKit.set_message(_message, UiKit.t("Checking your keys…"))
	var r: Dictionary = await api.property_list(world_id)
	if not is_inside_tree():
		return
	owned = []
	others = []
	if r.ok and r.data is Dictionary:
		for p in r.data.get("properties", []):
			if my_name != "" and str(p.get("owner", "")) == my_name:
				var life: Dictionary = await api.business_life(world_id, str(p.id))
				if not is_inside_tree():
					return
				if life.ok and life.data is Dictionary:
					var raids: Dictionary = await api.business_raids(world_id, str(p.id))
					if not is_inside_tree():
						return
					owned.append({"property": p, "life": life.data, "raids": raids.data if raids.ok and raids.data is Dictionary else {}})
			elif str(p.get("owner", "")) != "":
				others.append(p)
		UiKit.set_message(_message, "")
	else:
		UiKit.set_message(_message, str(r.get("error", UiKit.t("No signal."))), UiKit.BAD)
	_render()


func _render() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for o in owned:
		_list.add_child(_card(o))
	if owned.is_empty() and world_id != "":
		_list.add_child(UiKit.label(UiKit.t("You don't own a business in this World yet. Buy one on the Contracts page, or practise a shift below."), 17, UiKit.TEXT))
	if not others.is_empty():
		_list.add_child(UiKit.section(UiKit.t("Other businesses")))
		_list.add_child(_wrap(UiKit.label(UiKit.t("Police can raid with a warrant; a rival crew can attack. Fights happen only in the owner's defence hours; outside them the police search with no fight."), 16, UiKit.MUTED)))
		for p in others:
			_list.add_child(_other_row(p))
	_list.add_child(UiKit.section(UiKit.t("Practice shift")))
	_list.add_child(UiKit.label(UiKit.t("Every job works, nothing is paid."), 16, UiKit.MUTED))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	_list.add_child(row)
	for k in C.PRACTICE:
		var kind: String = k
		var b := UiKit.button(UiKit.t(C.KIND_NAMES[kind]), 19, func() -> void: practice(kind))
		b.name = "Practice_" + kind
		b.custom_minimum_size = Vector2(200, 64)
		row.add_child(b)
	_list.add_child(UiKit.section(UiKit.t("Practice raid")))
	_list.add_child(UiKit.label(UiKit.t("A fortified garage, every upgrade built. Hold for 2 minutes."), 16, UiKit.MUTED))
	var raids := HFlowContainer.new()
	raids.add_theme_constant_override("h_separation", 8)
	_list.add_child(raids)
	for rk in [["police", "Police raid"], ["rival", "Rival attack"]]:
		var k: String = rk[0]
		var b := UiKit.button(UiKit.t(rk[1]), 19, func() -> void: practice_raid("garage", k, ALL_UPGRADES, ""))
		b.name = "PracticeRaid_" + k
		b.custom_minimum_size = Vector2(200, 64)
		raids.add_child(b)


## One upgrade on the card (also used by tests).
static func upgrade_line(u: Dictionary, built: bool) -> String:
	var name := UiKit.t(str(C.UPGRADE_NAMES.get(str(u.get("id", "")), u.get("id", ""))))
	return (UiKit.t("%s · built") % name) if built else (UiKit.t("%s · %d") % [name, int(u.get("price", 0))])


## The defence hours in words (also used by tests).
static func defence_line(d) -> String:
	if not d is Dictionary:
		return UiKit.t("No defence hours set: a raid is a search with no fight.")
	return UiKit.t("Defence hours %02d:00 to %02d:00. Raids then can be fought.") % [int(d.from_h), int(d.to_h)]


func _card(o: Dictionary) -> Control:
	var p: Dictionary = o.property
	var life: Dictionary = o.life
	var id := str(p.get("id", ""))
	var card := UiKit.card()
	card.name = "Biz_" + id
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.label(str(p.get("name", "")), 22, UiKit.TEXT))
	col.add_child(UiKit.label(UiKit.t(str(C.KIND_NAMES.get(str(life.get("kind", "")), ""))) + (" · " + UiKit.t("closed") if life.get("closed", false) else ""), 16, UiKit.MUTED))
	for l in life.get("loops", []):
		col.add_child(UiKit.label("· " + Scene.loop_line(l, false), 17, UiKit.TEXT))
	var go := UiKit.button(UiKit.t("Go to work"), 22, func() -> void: go_to_work(o))
	go.name = "Work_" + id
	go.custom_minimum_size = Vector2(0, 64)
	col.add_child(go)
	var raids: Dictionary = o.get("raids", {})
	var due := int(life.get("repair_due", raids.get("repair_due", 0)))
	if due > 0:
		var fix := UiKit.button(UiKit.t("Repair the raid damage · %d") % due, 19, func() -> void: await repair(id))
		fix.name = "Repair_" + id
		col.add_child(fix)
	for rd in (raids.get("raids", []) as Array).slice(0, 3):
		col.add_child(_wrap(UiKit.label("· " + raid_line(rd), 16, UiKit.MUTED)))
	if life.get("owner", false):
		col.add_child(UiKit.section(UiKit.t("Fortify")))
		var fort: Dictionary = life.get("fortify", {}) if life.get("fortify") is Dictionary else {}
		for u in life.get("upgrades", []):
			var uid := str(u.get("id", ""))
			var built := bool(fort.get(uid, false))
			var b := UiKit.button(upgrade_line(u, built), 18, func() -> void: await fortify(id, uid))
			b.name = "Fortify_%s_%s" % [id, uid]
			b.disabled = built
			b.tooltip_text = str(u.get("effect", ""))
			col.add_child(b)
			var eff := UiKit.label(str(u.get("effect", "")), 15, UiKit.MUTED)
			eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(eff)
		col.add_child(UiKit.section(UiKit.t("Defence hours")))
		var dl := UiKit.label(defence_line(life.get("defence")), 17, UiKit.TEXT)
		dl.name = "Defence_" + id
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(dl)
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		col.add_child(row)
		for w in [[18, 22], [20, 2], [22, 4]]:
			var from_h: int = w[0]
			var to_h: int = w[1]
			var b := UiKit.button("%02d–%02d" % [from_h, to_h], 18, func() -> void: await set_defence(id, from_h, to_h))
			b.name = "Hours_%s_%d" % [id, from_h]
			row.add_child(b)
		var drill := UiKit.button(UiKit.t("Practice a raid here"), 18, func() -> void:
			practice_raid(str(life.get("kind", "garage")), "police", fort, str(p.get("name", ""))))
		drill.name = "Drill_" + id
		col.add_child(drill)
	return card


const ALL_UPGRADES := {"shutters": true, "cameras": true, "hidden_room": true, "escape_exit": true, "safe": true}


func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A past raid in words (also used by tests).
static func raid_line(r: Dictionary) -> String:
	var who := UiKit.t("Police raid") if str(r.get("kind", "")) == "police" else UiKit.t("Rival attack")
	var what := ""
	match str(r.get("status", "")):
		"held": what = UiKit.t("held")
		"lost": what = UiKit.t("lost")
		"searched": what = UiKit.t("searched, no fight")
		"fight": what = UiKit.t("on its way")
	var line := "%s · %s" % [who, what]
	if r.get("evidence", false):
		line += " · " + UiKit.t("evidence found")
	if int(r.get("taken", 0)) > 0:
		line += " · " + UiKit.t("%d dirty money taken") % int(r.taken)
	return line


func _other_row(p: Dictionary) -> Control:
	var id := str(p.get("id", ""))
	var col := VBoxContainer.new()
	col.name = "Other_" + id
	col.add_child(UiKit.label("%s · %s" % [str(p.get("name", "")), str(p.get("owner", ""))], 18, UiKit.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	for rk in [["police", "Raid (police)"], ["rival", "Attack (crew)"]]:
		var k: String = rk[0]
		var b := UiKit.button(UiKit.t(rk[1]), 17, func() -> void: await call_raid(id, k))
		b.name = "Raid_%s_%s" % [id, k]
		row.add_child(b)
	return col


## What calling a raid did (also used by tests).
static func call_line(d: Dictionary) -> String:
	if d.get("fight", false):
		return UiKit.t("It's their defence hours: the fight is on. Get there.")
	var s: Dictionary = d.get("search", {}) if d.get("search") is Dictionary else {}
	if s.get("evidence", false):
		return UiKit.t("A search with no fight: evidence found, %d dirty money seized.") % int(s.get("seized", 0))
	return UiKit.t("A search with no fight: nothing found.")


func call_raid(id: String, kind: String) -> void:
	var r: Dictionary = await api.business_raid_call(world_id, id, kind)
	if not is_inside_tree():
		return
	UiKit.set_message(_message, call_line(r.data) if r.ok and r.data is Dictionary else str(r.get("error", "")), UiKit.OK if r.ok else UiKit.BAD)


func repair(id: String) -> void:
	var r: Dictionary = await api.business_repair(world_id, id)
	await _result(r, UiKit.t("Repaired. Back to work."))


func practice_raid(kind: String, raid_kind: String, fort: Dictionary, title: String) -> void:
	RaidScene.kind_next = kind
	RaidScene.raid_next = raid_kind
	RaidScene.fortify_next = fort.duplicate()
	RaidScene.title_next = title
	start_raid.call()


func practice(kind: String) -> void:
	Scene.kind_next = kind
	Scene.title_next = str(C.PRACTICE.get(kind, ""))
	Scene.world_next = ""
	start_scene.call()


func go_to_work(o: Dictionary) -> void:
	var p: Dictionary = o.property
	var life: Dictionary = o.life
	Scene.kind_next = str(life.get("kind", p.get("kind", "")))
	Scene.title_next = str(p.get("name", ""))
	Scene.property_next = str(p.get("id", ""))
	Scene.world_next = world_id
	Scene.fortify_next = life.get("fortify", {}) if life.get("fortify") is Dictionary else {}
	Scene.loops_next = life.get("loops", [])
	start_scene.call()


func fortify(id: String, upgrade: String) -> void:
	var r: Dictionary = await api.business_fortify(world_id, id, upgrade)
	await _result(r, UiKit.t("Built. You'll see it next time you're there."))


func set_defence(id: String, from_h: int, to_h: int) -> void:
	var r: Dictionary = await api.business_defence(world_id, id, from_h, to_h)
	await _result(r, UiKit.t("Defence hours set."))


func _result(r: Dictionary, ok_text: String) -> void:
	if not is_inside_tree():
		return
	if r.ok:
		await reload()
	UiKit.set_message(_message, ok_text if r.ok else str(r.get("error", "")), UiKit.OK if r.ok else UiKit.BAD)
