class_name LastRunRules
extends Node
## The Last Run's rules (DR-051 AC5–AC8, D-1086). Caches: hold use beside one for 10 s with tonight's key (one key per
## cache); the claim goes to the city server, which says yes (paid) or no (someone got there first / your crew has
## 2). The courier van: stop it and its escorts jump out. At the siren (3:17) the run ends. Runs on the authority
## only (the phone offline, the game server online); phones online get a mirror of this state.

signal announced(text: String, kind: String)
signal match_ended(results: Dictionary)
signal cache_changed(id: String)

var player: PlayerBody
var caches: Array = []                ## [{id, pos, pay, state: closed|claiming|opened|taken}]
var have_key := false
var run_s := LastRunConfig.RUN_S
var time := 0.0
var running := false
var van: CourierVan
var courier_stopped := false
var courier_escaped := false
var opened: Array = []
var paid := 0
var hold := 0.0
var holding_id := ""
## Online: asks the city server; it answers with claim_result(). Offline (practice): always yes, nothing is paid.
var claim := Callable()
var spawn_escorts := Callable()       ## (at: Vector3) → void
var _key_warned := false


func start(p: PlayerBody, list: Array, key: bool, seconds: float, courier: CourierVan) -> void:
	player = p
	have_key = key
	run_s = seconds
	van = courier
	var used := []
	caches.clear()
	for c in list:
		var pos := LastRunConfig.spot_pos(str(c.get("spot", "")), used)
		used.append(pos)
		caches.append({"id": str(c.get("id", "")), "pos": pos, "pay": int(c.get("pay", 0)), "state": "closed"})
	if van:
		van.stopped.connect(_on_van_stopped)
		van.escaped.connect(_on_van_escaped)
	running = true
	announced.emit(UiKit.t("Last Run. Caches are out."), "stage")


func caches_left() -> int:
	return caches.filter(func(c: Dictionary) -> bool: return c.state == "closed").size()


func cache_by_id(id: String) -> Dictionary:
	for c in caches:
		if c.id == id:
			return c
	return {}


## The closed cache within reach of `at`, or {}.
func cache_near(at: Vector3) -> Dictionary:
	for c in caches:
		if c.state == "closed" and Vector2(at.x - c.pos.x, at.z - c.pos.z).length() <= LastRunConfig.USE_RANGE:
			return c
	return {}


func _physics_process(delta: float) -> void:
	if not running:
		return
	time += delta
	if van and van.state == "waiting" and time >= LastRunConfig.VAN_LEAVES_S:
		van.depart()
		announced.emit(UiKit.t("The courier van is moving. Stop it before it reaches the exit."), "stage")
	if player.is_out():
		_end("down")
		return
	if time >= run_s:
		announced.emit(UiKit.t("LAST CALL. The siren is going."), "fail")
		_end("siren")
		return
	var c := cache_near(player.global_position)
	if c.is_empty() or not player.interact_held:
		hold = 0.0
		holding_id = ""
		return
	if not have_key:
		if not _key_warned:
			_key_warned = true
			announced.emit(UiKit.t("You need tonight's cache key. Contracts give one."), "fail")
		return
	if holding_id != c.id:
		holding_id = c.id
		hold = 0.0
	hold += delta
	if hold >= LastRunConfig.HOLD_S:
		hold = 0.0
		holding_id = ""
		c.state = "claiming"
		cache_changed.emit(c.id)
		if claim.is_valid():
			claim.call(c.id)
		else:
			claim_result(c.id, true, 0, "")


## The city server's answer for a claim (offline practice: always yes, 0 paid).
func claim_result(id: String, ok: bool, amount: int, text: String) -> void:
	var c := cache_by_id(id)
	if c.is_empty():
		return
	if ok:
		c.state = "opened"
		have_key = false            # one key per cache
		opened.append(id)
		paid += amount
		announced.emit(UiKit.t("Cache open: +%d") % amount if amount > 0 else UiKit.t("Cache open (practice: no pay)."), "stage")
	else:
		c.state = "taken"
		announced.emit(text if text != "" else UiKit.t("Someone got there first."), "fail")
	cache_changed.emit(id)


func _on_van_stopped(at: Vector3) -> void:
	courier_stopped = true
	announced.emit(UiKit.t("The courier van is down! Watch for its escorts."), "stage")
	if spawn_escorts.is_valid():
		spawn_escorts.call(at)


func _on_van_escaped() -> void:
	courier_escaped = true
	announced.emit(UiKit.t("The van got away."), "fail")


func _end(reason: String) -> void:
	if not running:
		return
	running = false
	hold = 0.0
	match_ended.emit({"ok": reason == "siren", "reason": reason, "seconds": time, "caches": opened.size(), "paid": paid,
		"courier_stopped": courier_stopped})


## The player leaves early (or their phone dropped and the seat timed out online).
func abandon() -> void:
	_end("left")
