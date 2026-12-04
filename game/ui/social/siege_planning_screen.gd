class_name SiegePlanningScreen
extends Control
## The phone's Siege page (DR-021 part 4, D-1108): the planning view for a practice Siege of the Fort. Pick a side
## (defend the Fort or attack with your crew), how many attacking crews (1–10, AC1) and players (up to 60, AC2), then
## spend the side's budget on items with caps (AC4: money can't win alone). The order is checked with
## SiegeConfig.check_order and every problem is shown in plain words. Bot crews buy a standard kit. Start opens the
## siege scene. Emits `closed`.

signal closed

const SiegeScene := preload("res://game/modes/siege/siege_scene.gd")
## The practice budget per side (in-game money; the weekly siege spends the crew bank instead).
const BUDGET := {"defend": 40000, "attack": 15000}
const ITEM_NAMES := {"barricade": "Sandbag barricade", "gate_plate": "Gate plate", "mounted_light": "Mounted light",
	"field_post": "Field post", "ladder": "Ladder", "breach_charge": "Breach charge", "smoke": "Smoke"}
## What the bot sides buy (inside caps and budget).
const BOT_DEFEND := {"barricade": 6, "gate_plate": 1, "mounted_light": 4, "field_post": 1}
const BOT_ATTACK := {"breach_charge": 3, "ladder": 1, "smoke": 2}

var api                                     ## unused offline (the phone passes it to every screen)
var side := "attack"
var crews := 4
var players := 24
var order := {}                             ## kind → count, for your side
var _body: VBoxContainer
## Opens the siege scene; tests replace it.
var start_scene := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/siege/siege.tscn")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	order = BOT_ATTACK.duplicate()
	var p := UiKit.page(UiKit.t("Siege of the Fort"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_render()


func _render() -> void:
	for c in _body.get_children():
		_body.remove_child(c)   # out now, so the new rows keep their names
		c.queue_free()
	_body.add_child(UiKit.label(UiKit.t("One crew holds the old Fort; up to 10 crews attack it through the outer walls, the courtyard and the clock tower. Attacking crews fight each other too: the crew holding the tower at the end wins."), 18, UiKit.MUTED))
	_body.add_child(UiKit.section(UiKit.t("Your side")))
	_body.add_child(UiKit.choice(["attack", "defend"], [UiKit.t("Attack with your crew"), UiKit.t("Defend the Fort")], side,
		func(v: String) -> void:
			side = v
			order = (BOT_ATTACK if side == "attack" else BOT_DEFEND).duplicate()
			_render()))
	_body.add_child(UiKit.section(UiKit.t("Attacking crews")))
	_body.add_child(UiKit.choice(["1", "2", "4", "6", "10"], ["1", "2", "4", "6", "10"], str(crews), func(v: String) -> void:
		crews = int(v)
		players = maxi(players, crews + 2)
		_render()))
	_body.add_child(UiKit.section(UiKit.t("Players")))
	_body.add_child(UiKit.choice(["12", "24", "40", "60"], ["12", "24", "40", "60"], str(players), func(v: String) -> void:
		players = maxi(int(v), crews + 2)
		_render()))
	var shape := SiegeScene.match_shape(players, crews)
	_body.add_child(UiKit.label(UiKit.t("%d defenders · crews of %s · everyone else is a bot") % [shape.defenders,
		", ".join(shape.crews.map(func(n) -> String: return str(n)))], 17, UiKit.MUTED))
	_body.add_child(UiKit.section(UiKit.t("Shopping list")))
	for kind in SiegeConfig.ITEMS:
		var it: Dictionary = SiegeConfig.ITEMS[kind]
		if it.side != "both" and it.side != side:
			continue
		_body.add_child(_item_row(kind, it))
	var check := SiegeConfig.check_order(side, order, int(BUDGET[side]))
	var sum := UiKit.label(UiKit.t("Cost: %d of %d") % [int(check.cost), int(BUDGET[side])], 20, UiKit.OK if check.ok else UiKit.BAD)
	sum.name = "Cost"
	_body.add_child(sum)
	for prob in check.problems:
		_body.add_child(UiKit.label(str(prob), 17, UiKit.BAD))
	_body.add_child(UiKit.label(UiKit.t("Items have caps, so money alone can't win a siege. Kills near a spawn and kills of bots score nothing."), 16, UiKit.MUTED))
	var start := UiKit.button(UiKit.t("Start practice siege"), 26, start_siege)
	start.name = "Start"
	start.disabled = not check.ok
	_body.add_child(start)


func _item_row(kind: String, it: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Item_" + kind
	row.add_theme_constant_override("separation", 10)
	var n := int(order.get(kind, 0))
	var l := UiKit.label(UiKit.t("%s · %d each · %d/%d") % [UiKit.t(ITEM_NAMES.get(kind, kind)), int(it.price), n, int(it.cap)], 19)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var minus := UiKit.button("−", 24, func() -> void: change(kind, -1))
	minus.name = "Minus"
	minus.custom_minimum_size = Vector2(64, 56)
	minus.disabled = n <= 0
	row.add_child(minus)
	var plus := UiKit.button("+", 24, func() -> void: change(kind, 1))
	plus.name = "Plus"
	plus.custom_minimum_size = Vector2(64, 56)
	plus.disabled = n >= int(it.cap)
	row.add_child(plus)
	return row


## One more or one fewer of an item (inside 0..cap).
func change(kind: String, by: int) -> void:
	order[kind] = clampi(int(order.get(kind, 0)) + by, 0, int(SiegeConfig.ITEMS[kind].cap))
	_render()


## Everything the scene needs: your side's order, the bots' standard kits for the rest.
func items() -> Dictionary:
	var attack := []
	for c in crews:
		attack.append(order.duplicate() if side == "attack" and c == 0 else BOT_ATTACK.duplicate())
	return {"defend": order.duplicate() if side == "defend" else BOT_DEFEND.duplicate(), "attack": attack}


func start_siege() -> void:
	if not SiegeConfig.check_order(side, order, int(BUDGET[side])).ok:
		return
	SiegeScene.side_next = side
	SiegeScene.crews_next = crews
	SiegeScene.players_next = players
	SiegeScene.items_next = items()
	start_scene.call()
