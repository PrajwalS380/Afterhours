extends Node
## Coins against a REAL Nakama (S-24, LB-1): two phones of one person, a line on which half of all calls break, before or after the server heard them.
## Usage: godot --headless --path . res://tests/integration/kv_purse_smoke.tscn -- --backend http://127.0.0.1:7350
## Ends with "KV PURSE SMOKE PASS".

const Cmdline := preload("res://game/core/cmdline.gd")
const Gate := preload("res://tests/integration/gate_helper.gd")
const TIMEOUT_S := 50.0
const STEPS := 60                        ## every second one is a night

var _rng := RandomNumberGenerator.new()
var _breaks := true
var _cuts := 0


func _ready() -> void:
	get_tree().create_timer(TIMEOUT_S).timeout.connect(func() -> void: _end("timed out"))
	_rng.seed = int(Cmdline.current().get("seed", "3"))
	BackendService.device_id_override = "purse-smoke-%d-%d" % [Time.get_unix_time_from_system(), randi()]
	BackendService.configure(str(Cmdline.current().get("backend", "http://127.0.0.1:7350")))
	if not await BackendService.sign_in_dev():
		return _end("sign-in: " + BackendService.status_message)
	var gate: String = await Gate.pass_gate(SocialApi.new())        # the wreck asks for 18+ and consent
	if gate != "":
		return _end(gate)
	var a := _phone("a")
	var b := _phone("b")
	a.kauri = 2500
	a.moti = 130
	a.mohar = 1000                          # six hatches, not seven
	a.stones = {"tester": 1, "tester_mohar": 1}
	a.give("kestrel", "cloudburst")
	a.write()
	await _until(a)
	await _until(b)
	if a.kauri != 2500 or b.kauri != 2500 or b.owned.size() != 1 or b.mohar != 1000:
		return _end("taken over: %d and %d Kauri" % [a.kauri, b.kauri])
	var story := KvStory.new()
	for k: String in KvStory.COUNTS:
		story.n[k] = 0
	var ship := str(a.line.wreck().get("id", ""))
	for i in STEPS:
		var p: KvPurse = [a, b][i % 2]
		match i % 4:
			0, 1: p.night("", {"level": 1, "seconds": 100, "lasted": 0.2, "beaten": i % 5}, story, -1.0, [])
			2: p.line.want({"do": "chest", "kind": "bronze"})
			3: p.line.want({"do": "chest", "kind": "gold"})
		if i % 6 == 1:
			p.line.want({"do": "wreck", "ship": ship, "hatch": i / 6})
		if i % 5 < 4:
			p.line.sync()                    # both at the same moment
			[a, b][(i + 1) % 2].line.sync()
			while a.line._busy or b.line._busy:
				await get_tree().process_frame
	_breaks = false
	for i in 2:
		for p: KvPurse in [a, b]:
			p.line._hello = false
			await _until(p)
	var nights := int(a.stones.has("nights_5"))
	var chests := 0
	for k: String in a.opened:
		chests += int(a.opened[k])
	var bare: int = 10 - a.line.wreck().holds.count("")
	var paid := (1000 - a.mohar) / 149
	print("KV WRECK: %s, %d hatches open, %d paid, %d Mohar left" % [ship, bare, paid, a.mohar])
	if a.mohar != 1000 - 149 * paid or b.mohar != a.mohar or paid > bare or paid < 4:
		return _end("%d hatches and %d Mohar" % [bare, a.mohar])
	print("KV PURSE: %d cuts, %d Kauri, %d Moti, %d things, %d chests, %d at the shore" % [_cuts, a.kauri, a.moti, a.owned.size(), chests, a.gifts.size()])
	if [a.kauri, a.moti, a.owned.size()] != [b.kauri, b.moti, b.owned.size()]:
		return _end("the two phones don't agree")
	if a.day_nights != STEPS / 2 or nights != 1:
		return _end("%d nights were counted, %d were played" % [a.day_nights, STEPS / 2])
	if _cuts < 20:
		return _end("the line hardly broke")
	if a.owned.size() != 1 + chests + paid or chests < 4:
		return _end("%d chests and %d things" % [chests, a.owned.size()])
	var had := [a.kauri, a.moti, a.owned.size()]          # the game is installed anew: nothing is left on the phone
	a.line.free()
	a = _phone("a")
	if a.kauri != 0 or a.line.nr != 0:
		return _end("the new phone isn't new")
	await _until(a)
	if [a.kauri, a.moti, a.owned.size()] != had:
		return _end("installed anew: %s instead of %s" % [[a.kauri, a.moti, a.owned.size()], had])
	_breaks = true                           # three orders wait, and the app is closed in between
	for i in 3:
		a.night("", {"level": 1, "seconds": 100, "lasted": 0.2, "beaten": 0}, story, -1.0, [])
		a.line.free()
		a = _phone("a", false)
	if a.line.waits.size() != 3 or a.line.waits[0].nr != 1:
		return _end("closed in between: %s" % [a.line.waits])
	_breaks = false
	a.line._hello = false
	await _until(a)
	if a.day_nights != STEPS / 2 + 3:
		return _end("%d nights after three more" % a.day_nights)
	_end("")


func _phone(who: String, anew := true) -> KvPurse:
	for f: String in ["user://smoke_base_%s.cfg" % who, "user://smoke_line_%s.cfg" % who]:
		if anew and FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	var p := KvPurse.kept("user://smoke_base_%s.cfg" % who)
	var l := KvPurseLine.on(p, "user://smoke_line_%s.cfg" % who)
	l.sign_in = func() -> bool: return BackendService.status == BackendService.Status.CONNECTED
	l.ask = _ask
	return p


func _ask(what: String, payload: Dictionary) -> Dictionary:
	var at := _rng.randi() % 4 if _breaks else 9
	if at == 0:
		_cuts += 1
		return {"ok": false, "code": 0}
	var r: Dictionary = await BackendService.call_rpc_ex(what, payload)
	if at == 1:
		_cuts += 1
		return {"ok": false, "code": 0}
	return r


func _until(p: KvPurse) -> void:
	while not await p.line.sync():
		await get_tree().process_frame


func _end(why: String) -> void:
	print("KV PURSE SMOKE PASS" if why == "" else "KV PURSE SMOKE FAIL: " + why)
	get_tree().quit(0 if why == "" else 1)
