class_name PrisonSync
extends Node
## A real sentence's prison stay, kept in step with the city (DR-061 part 2, D-1118). The phone plays the prison;
## the city's answers are the truth: the clock, tokens, respect, contacts and skills come from the server, and every
## job, lesson, trade, yard fight and stay in solitary is sent to it. Jobs and lessons are timed on the server (60 s /
## 40 s), so a phone can't hurry them. If the city can't be reached the stay goes on, and the message says so.

signal synced()

const C := preload("res://game/modes/prison/prison_config.gd")
const RETRY_S := 3.0

var api = SocialApi.new()
var world_id := ""
var day: PrisonDay
var job_id := ""
var lesson_id := ""
var errors := 0


func attach(d: PrisonDay, world: String) -> void:
	day = d
	world_id = world
	day.job_started.connect(func(kind: String) -> void: _job_started(kind))
	day.job_done.connect(func(_kind: String) -> void: _job_done())
	day.lesson_started.connect(func(id: String) -> void: _lesson_started(id))
	day.lesson_learned.connect(func(_id: String) -> void: _lesson_done())
	day.bought.connect(func(item: String) -> void: _bought(item))
	day.sent_to_solitary.connect(func(reason: String) -> void: _caught(reason))
	day.fought.connect(func(won: bool) -> void: _fought(won))


## Reads the stay from the city: the clock and everything earned so far.
func load_state() -> bool:
	var r: Dictionary = await api.prison_state(world_id)
	if not r.ok or not r.data is Dictionary:
		_failed(r)
		return false
	apply_state(r.data)
	synced.emit()
	return true


func apply_state(s: Dictionary) -> void:
	if s.has("minutes") and int(s.minutes) > 0:
		day.sentence_minutes = int(s.minutes)
	if s.has("remaining_s"):
		day.left_s = float(s.remaining_s)
	if s.has("work_off_left_min"):
		day.worked_off_min = maxi(0, int(floor(day.sentence_minutes * 0.3)) - int(s.work_off_left_min))
	if s.has("tokens"):
		day.tokens = int(s.tokens)
	if s.has("respect"):
		day.respect = int(s.respect)
	if s.get("contacts") is Array:
		day.contacts.assign((s.contacts as Array).map(func(x) -> String: return str(x)))
	if s.get("skills") is Array:
		day.skills.assign((s.skills as Array).map(func(x) -> String: return str(x)))
	if s.get("carrying") is Dictionary:
		day.carrying = (s.carrying as Dictionary).duplicate()


func _failed(r: Dictionary) -> void:
	errors += 1
	day.said.emit(UiKit.t("The city didn't hear that: %s") % str(r.get("error", UiKit.t("no connection"))), "bad")


func _job_started(kind: String) -> void:
	job_id = ""
	var r: Dictionary = await api.prison_job_start(world_id, kind)
	if r.ok and r.data is Dictionary:
		job_id = str(r.data.get("job_id", ""))
	else:
		_failed(r)


func _job_done() -> void:
	if job_id == "":
		return
	var id := job_id
	for attempt in 3:   # the foreman's clock is the server's: a slow start can need a moment more
		var r: Dictionary = await api.prison_job_finish(world_id, id)
		if r.ok and r.data is Dictionary:
			job_id = ""
			apply_state(r.data)
			return
		if attempt < 2 and str(r.get("error", "")).contains("hasn't checked"):
			await get_tree().create_timer(RETRY_S).timeout
			continue
		_failed(r)
		return


func _lesson_started(id: String) -> void:
	lesson_id = ""
	var r: Dictionary = await api.prison_lesson_start(world_id, id)
	if r.ok and r.data is Dictionary:
		lesson_id = str(r.data.get("lesson_id", ""))
	else:
		_failed(r)


func _lesson_done() -> void:
	if lesson_id == "":
		return
	var id := lesson_id
	for attempt in 3:
		var r: Dictionary = await api.prison_lesson_finish(world_id, id)
		if r.ok and r.data is Dictionary:
			lesson_id = ""
			apply_state(r.data)
			return
		if attempt < 2 and str(r.get("error", "")).contains("properly"):
			await get_tree().create_timer(RETRY_S).timeout
			continue
		_failed(r)
		return


func _bought(item: String) -> void:
	var r: Dictionary = await api.prison_buy(world_id, item)
	if r.ok and r.data is Dictionary:
		apply_state(r.data)
	else:
		_failed(r)


func _caught(reason: String) -> void:
	var r: Dictionary = await api.prison_caught(world_id, reason)
	if r.ok and r.data is Dictionary:
		apply_state(r.data)
	else:
		_failed(r)


func _fought(won: bool) -> void:
	var r: Dictionary = await api.prison_yard(world_id, won)
	if r.ok and r.data is Dictionary:
		apply_state(r.data)
	else:
		_failed(r)


func safe_cell() -> bool:
	var r: Dictionary = await api.prison_safe_cell(world_id)
	if not r.ok:
		_failed(r)
	return r.ok


## Out of the gate: the city closes the stay and tells the crew (AC9).
func leave() -> Dictionary:
	var r: Dictionary = await api.prison_leave(world_id)
	if not r.ok:
		_failed(r)
		return {}
	return r.data if r.data is Dictionary else {}
