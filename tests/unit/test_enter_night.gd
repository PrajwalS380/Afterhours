extends "res://tests/test_case.gd"
## DR-004 Enter the Night: the door, the table, the mirror, the wall and the jacket.

const LOCK := "user://test_age_lock.cfg"


class FakeApi:
	var calls: Array = []
	var adult := true
	var name_answer := {"ok": true, "data": {"status": "available"}}
	var set_answer := {"ok": true, "data": {"ok": true}}

	func signed_in() -> bool:
		return true

	func age_confirm(dob: String) -> Dictionary:
		calls.append(["age_confirm", dob])
		return {"ok": true, "data": {"adult": adult, "blocked_until": 0 if adult else 4102444800000}}

	func consent_set(versions: Dictionary, analytics: bool, marketing: bool) -> Dictionary:
		calls.append(["consent_set", versions, analytics, marketing])
		return {"ok": true, "data": {}}

	func name_check(n: String) -> Dictionary:
		calls.append(["name_check", n])
		return name_answer

	func name_set(n: String) -> Dictionary:
		calls.append(["name_set", n])
		return set_answer

	func appearance_set(record: Dictionary) -> Dictionary:
		calls.append(["appearance_set", record])
		return {"ok": true, "data": {"ok": true}}

	func profile_update(fields: Dictionary) -> Dictionary:
		calls.append(["profile_update", fields])
		return {"ok": true, "data": {}}

	func named(n: String) -> Array:
		return calls.filter(func(c: Array) -> bool: return c[0] == n)


func _scene(steps: Array, st := {}) -> EnterNight:
	OnboardingFlow.lock_path = LOCK
	DirAccess.remove_absolute(LOCK)
	EnterNight.plan = steps
	EnterNight.status = st
	var s: EnterNight = load("res://game/onboarding/enter_night.tscn").instantiate()
	s.with_backend = false
	s.api = FakeApi.new()
	add_child(s)
	return s


func _done(s: EnterNight) -> void:
	s.queue_free()
	DirAccess.remove_absolute(LOCK)
	OnboardingFlow.lock_path = OnboardingFlow.LOCK_PATH
	Settings.set_value("profile", "pending_name", "")


const S := OnboardingFlow.Step


func test_steps_are_fixed_and_returning_players_skip_them() -> void:
	OnboardingFlow.lock_path = LOCK
	DirAccess.remove_absolute(LOCK)
	assert_eq(OnboardingFlow.steps({"adult": false, "need": ["terms", "privacy", "guidelines"]}),
		[S.DOOR, S.TABLE, S.MIRROR, S.WALL, S.JACKET], "a new player walks every scene in order (AC1)")
	assert_eq(OnboardingFlow.steps({"adult": true, "need": [], "has_name": true, "has_look": true}), [], "AC11")
	var changed := {"adult": true, "need": ["privacy"], "has_name": true, "has_look": true}
	assert_eq(OnboardingFlow.steps(changed), [S.TABLE], "terms changed: only the table (AC12)")
	assert_eq(OnboardingFlow.papers_to_show(changed), ["privacy"], "showing only the changed paper")
	assert_eq(OnboardingFlow.steps({"blocked_until": 4102444800000}), [S.LOCKED])
	OnboardingFlow.lock_path = OnboardingFlow.LOCK_PATH


func test_only_real_dates_in_the_locale_order() -> void:
	assert_false(OnboardingFlow.valid_date(2023, 2, 29), "no 29 Feb outside leap years (AC2)")
	assert_true(OnboardingFlow.valid_date(2024, 2, 29))
	assert_false(OnboardingFlow.valid_date(2001, 4, 31))
	assert_false(OnboardingFlow.valid_date(1890, 1, 1))
	assert_false(OnboardingFlow.valid_date(3000, 1, 1, 2026), "not in the future")
	assert_eq(OnboardingFlow.parse_iso("2001-07-15"), [2001, 7, 15], "the plain date field for screen readers")
	assert_eq(OnboardingFlow.parse_iso("2001-02-30"), [])
	assert_eq(OnboardingFlow.locale_order("en_US"), "mdy")
	assert_eq(OnboardingFlow.locale_order("hi_IN"), "dmy")
	assert_eq(OnboardingFlow.locale_order("ja_JP"), "ymd")


func test_door_needs_all_three_wheels_and_the_server_decides() -> void:
	var s := _scene([S.DOOR, S.TABLE])
	var api: FakeApi = s.api
	assert_true(s._peephole.visible, "the peephole slides open")
	await s.confirm_age()
	assert_eq(api.named("age_confirm").size(), 0, "nothing is pre-chosen: untouched wheels can't be confirmed")
	s.pick_date(2023, 2, 31)
	assert_eq(s._wheels.d.max_value, 28, "the day wheel only offers real days")
	s.pick_date(1999, 7, 15)
	await s.confirm_age()
	assert_eq(api.named("age_confirm")[0][1], "1999-07-15")
	assert_eq(s.step, S.TABLE, "18+: the door opens and the table follows")
	_done(s)


func test_under_18_locks_without_a_retry_and_stays_locked() -> void:
	var s := _scene([S.DOOR, S.TABLE])
	(s.api as FakeApi).adult = false
	s.pick_date(2015, 1, 1)
	await s.confirm_age()
	assert_eq(s.step, S.LOCKED)
	var buttons := s._panel.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())
	assert_eq(buttons.size(), 0, "a plain message, no retry, no hint (AC3)")
	assert_true(OnboardingFlow.locked_until() > int(Time.get_unix_time_from_system() * 1000.0))
	assert_eq(OnboardingFlow.steps({"adult": false, "need": ["terms"]}), [S.LOCKED], "a second try goes straight to the lock")
	var cfg := ConfigFile.new()
	cfg.load(LOCK)
	assert_eq(cfg.get_section_keys("age"), PackedStringArray(["locked_until"]), "no date of birth kept on the phone")
	_done(s)


func test_table_papers_ticks_and_signature() -> void:
	var s := _scene([S.TABLE, S.MIRROR], {"adult": false, "versions": {"terms": "v", "privacy": "v", "guidelines": "v"}})
	var api: FakeApi = s.api
	assert_eq(s.papers, ["terms", "privacy", "guidelines"])
	s.open_paper("privacy")
	var full: RichTextLabel = s._reader.find_child("FullText", true, false)
	assert_true(full.selection_enabled, "AC4: full text selectable")
	assert_true(full.text.length() > 200)
	assert_eq(LegalTexts.summary_line("privacy"), "We never sell your data, and your photo never leaves your phone.")
	s._pad.draw_to(Vector2(10, 50))
	s._pad.draw_to(Vector2(300, 60))
	await get_tree().process_frame
	assert_eq(api.named("consent_set").size(), 0, "can't sign before every paper is ticked")
	for p in s.papers:
		s.ticks[p] = true
	s._pad.draw_to(Vector2(10, 50))
	s._pad.draw_to(Vector2(60, 52))
	assert_false(s._pad.done, "a dot or a tiny stroke is not a signature (AC6)")
	s._pad.draw_to(Vector2(200, 55))
	await get_tree().process_frame
	var c: Array = api.named("consent_set")[0]
	assert_eq(c[1], {"terms": "v", "privacy": "v", "guidelines": "v"})
	assert_false(c[2] or c[3], "optional ticks stay off unless chosen (AC5)")
	assert_eq(s.step, S.MIRROR)
	_done(s)


func test_sign_button_works_without_drawing() -> void:
	var s := _scene([S.TABLE], {"adult": true, "need": ["terms"], "versions": {"terms": "v2"}})
	assert_eq(s.papers, ["terms"])
	s.ticks["terms"] = true
	s.opt_stats = true
	s._pad.sign_now()
	await get_tree().process_frame
	assert_true((s.api as FakeApi).named("consent_set")[0][2], "a chosen optional tick is sent with the record")
	assert_true(s.finished)
	_done(s)


func test_mirror_presets_layers_lights_and_no_photo() -> void:
	var s := _scene([S.MIRROR, S.WALL])
	var api: FakeApi = s.api
	assert_eq(CharacterRecord.presets().size(), 12)
	var tones := {}
	for r in CharacterRecord.presets():
		tones[snappedf(float(r.data.skin.tone), 0.1)] = true
	assert_true(tones.size() >= 7, "strangers across skin tones")
	var before := DirAccess.get_files_at("user://")
	s.use_my_face()
	assert_eq(api.calls.size(), 0, "no upload of any kind (AC8)")
	assert_eq(DirAccess.get_files_at("user://"), before, "no image written")
	assert_true(s.face_note.contains("stays on this phone") or s.face_note.contains("stay on this phone"))
	for tab in ["face", "skin", "hair", "body", "outfit", "marks"]:
		var rows: Control = s._editor_rows(tab)
		assert_true(rows.get_child_count() > 0, "editor layer " + tab)
		rows.free()   # built outside the tree just to look at it
	s.use_preset(4)
	s.use_preset(5)
	var panels := s._panel.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	assert_eq(panels.size(), 1, "picking presets rebuilds the panel instead of stacking new ones")
	s.set_light("neon")
	assert_eq(s._key.light_color, Color(1.0, 0.25, 0.6))
	for lp in EnterNight.LIGHT_PRESETS:
		s.set_light(lp)
	assert_eq(s.record.data.marks.tattoos, [], "tattoos are opt-in")
	await s.save_look()
	var saved: Dictionary = api.named("appearance_set")[0][1]
	assert_eq(saved.keys().filter(func(k: String) -> bool: return not k in ["version", "face", "skin", "hair", "body", "outfit", "marks", "source"]), [])
	assert_true(JSON.stringify(saved).length() < 4096, "parameters only, well under the server's 4 KB")
	assert_eq(Settings.get_value("profile", "avatar"), s.record.to_code())
	assert_eq(s.step, S.WALL)
	_done(s)


func test_body_shape_never_changes_the_hitbox() -> void:
	var shapes: Array = []
	for body in [{"height": 0.0, "fat": 0.0, "muscle": 0.0, "shoulders": 0.0}, {"height": 1.0, "fat": 1.0, "muscle": 1.0, "shoulders": 1.0}]:
		var r := CharacterRecord.new()
		r.data.body = body
		var p: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
		p.set_avatar(r.to_code())
		add_child(p)
		var cs: CollisionShape3D = p.find_children("*", "CollisionShape3D", true, false)[0]
		shapes.append([cs.shape.get_class(), cs.shape.get("radius"), cs.shape.get("height"), cs.position])
		p.queue_free()
	assert_eq(shapes[0], shapes[1], "AC9: identical collision for every body")


func test_wall_paints_live_checks_and_suggests() -> void:
	var s := _scene([S.WALL, S.JACKET])
	var api: FakeApi = s.api
	s.type_name("Raat")
	assert_eq(s._spray.text, "Raat", "painted as you type (AC10)")
	s.set_spray_style(2)
	assert_eq(s._spray.modulate, EnterNight.SPRAY_STYLES[2].color)
	api.name_answer = {"ok": true, "data": {"status": "taken", "suggestions": ["Raat7", "RaatKa", "Raat_317", "x"]}}
	await s.check_name()
	assert_eq(s.name_state, "taken")
	await get_tree().process_frame
	assert_eq(s._suggest_row.get_child_count(), 3, "3 free suggestions")
	api.name_answer = {"ok": false, "error": "Not connected", "code": 0}
	await s.check_name()
	assert_eq(s.name_state, "offline")
	assert_eq(s._name_status.text, "We'll check your name when you're online.")
	assert_eq(Settings.get_value("profile", "pending_name"), "Raat", "the name is held")
	api.name_answer = {"ok": true, "data": {"status": "available"}}
	await s.claim_name()
	assert_eq(api.named("name_set")[0][1], "Raat")
	assert_eq(s.step, S.JACKET)
	_done(s)


func test_taken_on_confirm_shows_suggestions_and_stays() -> void:
	var s := _scene([S.WALL, S.JACKET])
	(s.api as FakeApi).set_answer = {"ok": true, "data": {"ok": false, "status": "taken", "suggestions": ["A1", "A2", "A3"]}}
	s.type_name("Abcd")
	await s.claim_name()
	assert_eq(s.step, S.WALL, "the server's answer wins")
	assert_eq(s.suggestions, ["A1", "A2", "A3"])
	_done(s)


func test_jacket_ends_the_walk() -> void:
	var s := _scene([S.JACKET])
	await s.grab_jacket()
	assert_false(s._jacket.visible)
	assert_true(s.caption.begins_with("Good. Now you look like nobody."))
	assert_true(s.finished)
	_done(s)
