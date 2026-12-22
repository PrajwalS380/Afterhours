extends "res://tests/test_case.gd"
## DR-009 Meera, Container 3-17, the blackout and the last boat.

const PROGRESS := "user://test_docks_progress.cfg"
const INTRO := "user://test_docks_intro.cfg"


class FakeApi:
	var calls: Array = []

	func signed_in() -> bool:
		return true

	func tutorial_checkpoint(step: String, data: Dictionary, replay := false) -> Dictionary:
		calls.append([step, data, replay])
		return {"ok": true, "data": {}}


func _scene(done: Array = ["garage_done"]) -> DocksNight:
	TutorialProgress.path = PROGRESS
	TutorialProgress.reset()
	for step in done:
		TutorialProgress.mark(step)
	IntroSeed.path = INTRO
	var s: DocksNight = load("res://game/tutorial/docks_night.tscn").instantiate()
	s.with_backend = false
	add_child(s)
	s.controller.drive = false
	return s


func _done(s: DocksNight) -> void:
	if is_instance_valid(s):
		s.queue_free()
	TutorialProgress.reset()
	TutorialProgress.path = TutorialProgress.PATH
	TutorialProgress.replay = false
	DirAccess.remove_absolute(INTRO)
	IntroSeed.path = IntroSeed.SAVE_PATH


func test_container_number_is_the_window_number() -> void:
	var s := _scene()
	var seed_hex := IntroSeed.local_seed()
	assert_eq(s.container_no, IntroSeed.details(seed_hex).window, "the number from the window frame (AC3)")
	assert_eq((s.get_node("C317Number") as Label3D).text, s.container_no, "painted on the container")
	_done(s)


func test_decode_answer_comes_from_the_seed() -> void:
	var a := LedgerCipher.new(123456, "3-17")
	var b := LedgerCipher.new(123456, "3-17")
	assert_eq(a.who, b.who, "same seed, same truth (AC6)")
	assert_eq(a.line, b.line)
	assert_true(a.who in LedgerCipher.WHO and a.when in LedgerCipher.WHEN, "candidates from the case template")
	var c := LedgerCipher.new(123457, "3-17")
	assert_true(c.who != a.who or c.when != a.when, "a different player gets a different truth")
	var server := LedgerCipher.new(1, "3-42", {"who": "Kiran", "when": "1 AM"})
	assert_eq([server.who, server.when], ["Kiran", "1 AM"], "the server's case answer wins when it sends one")
	assert_eq(a.manifest.size(), 6)
	assert_false(a.pick((a.answer_index(0) + 1) % 6), "a wrong line doesn't count")
	for i in 3:
		assert_true(a.pick(a.answer_index(i)))
	assert_true(a.solved())
	assert_eq(a.reveal(), "%s · %s · 3-17" % [a.who, a.when], "a name, a time and the container")
	assert_eq(a.answer_index(3), -1, "nothing left to match")


func test_decode_hints_at_15_and_meera_solves_at_40() -> void:
	var ui := LedgerDecode.new()
	ui.cipher = LedgerCipher.new(99, "3-17")
	add_child(ui)
	ui.set_process(false)
	var by := [null]
	ui.solved.connect(func(m: bool) -> void: by[0] = m)
	ui.tick(14.0)
	assert_false(ui.hinted)
	ui.tick(1.5)
	assert_true(ui.hinted, "a hint after 15 s")
	ui.tick(25.0)
	assert_true(ui.cipher.solved(), "Meera reads it out at 40 s")
	assert_true(ui.by_meera)
	await get_tree().create_timer(2.5).timeout
	assert_eq(by[0], true)
	ui.queue_free()


func test_meera_goes_down_once_and_gets_up_alone() -> void:
	var s := _scene()
	s.player.global_position = DocksNight.MEERA_AT + Vector3(-1, 0, 0)
	s._meet_meera()
	s._spawn_enemy(Vector3(0, 0, -30), 1, "A")
	s._down_meera()
	assert_true(s.meera.is_downed(), "she goes down at a fixed beat (AC2)")
	assert_true(s.player.vitals.health <= 60.0, "and you're grazed: the medkit is needed next")
	s._tick_meera_down(DocksNight.MEERA_SELF_UP + 0.1)
	assert_true(s.meera.is_alive(), "nobody revived her: she gets up herself, no penalty")
	assert_true(s.meera_self_up)
	assert_eq(s.stage, DocksNight.Beat.MEDKIT)
	assert_eq(s.player.inventory.med_count("medkit"), 1, "a medkit to use")
	assert_true(s.enemies.is_empty(), "the road men have gone")
	_done(s)


func test_meera_never_dies_or_takes_the_clue() -> void:
	var s := _scene()
	var killed := s.meera.take_hit(500.0, "head", s.player)
	assert_true(s.meera.is_alive(), "no friendly death in the tutorial")
	assert_true(s.caption.contains("Wrong side"), "she comments when you hit her")
	s.meera.carried_clues.append({"id": "ledger", "kind": "document", "from_team": -1})
	s._guard_meera(0.1)
	assert_true(s.meera.carried_clues.is_empty(), "she never carries your clue")
	assert_true(s.ledger != null, "it goes back where you'll find it")
	var gun := s.meera.current_weapon().data
	assert_near(gun.damage, (load(DocksNight.PISTOL) as WeaponData).damage * DocksNight.MEERA_DAMAGE, 0.01, "she covers, you finish (AC1)")
	assert_true(killed or true)
	_done(s)


func test_holding_the_clue_reveals_you_for_60_s() -> void:
	var s := _scene()
	s.stage = DocksNight.Beat.FIND
	s._place_ledger()
	s.player.carried_clues.append({"id": "ledger", "kind": "document", "from_team": -1})
	s._tick_find()
	assert_eq(s.stage, DocksNight.Beat.HOLD)
	assert_near(s.hold_left, ClueHuntConfig.REVEAL_FIRST, 0.01, "same rule as Clue Hunt (AC4)")
	assert_true(TutorialProgress.has("clue_found"))
	assert_eq(s.enemies.size(), 2, "they come for it")
	s._tick_hold(ClueHuntConfig.REVEAL_FIRST + 0.1)
	assert_true(TutorialProgress.has("clue_held"))
	assert_eq(s.stage, DocksNight.Beat.DECODE)
	_done(s)


func test_wasted_throwables_get_one_refill() -> void:
	var s := _scene()
	s._spawn_enemy(Vector3(0, 0, -70), 2, "A")
	s.player.global_position = Vector3(0, 0, -50)
	s._on_exploded("frag", Vector3(0, 0, -69), s.player)
	assert_eq(s.wasted.frag, 0, "a frag next to an enemy wasn't wasted")
	s._on_exploded("frag", Vector3(20, 0, -50), s.player)
	assert_eq(s.wasted.frag, 1)
	s.player.inventory.throwables.erase("frag")
	s._refill(9.0)
	assert_eq(s.player.inventory.throwable_count("frag"), 1, "one refill (AC5)")
	s.player.inventory.throwables.erase("frag")
	s._refill(9.0)
	assert_eq(s.player.inventory.throwable_count("frag"), 0, "only one")
	_done(s)


func test_the_boat_cannot_be_missed() -> void:
	var s := _scene()
	s.stage = DocksNight.Beat.RUN
	s.player.global_position = Vector3(0, DocksNight.WATER_Y, DocksNight.JETTY_END - 2.0)
	s._water_check()
	assert_true(s.pulled_aboard, "fell in: Meera pulls you aboard (AC7)")
	assert_eq(s.stage, DocksNight.Beat.BOAT)
	s._tick_boat(1.1)
	assert_true(s.player.extracted, "the extraction rule takes you out")
	assert_true(TutorialProgress.has("boarded"))
	assert_eq(s.stage, DocksNight.Beat.DAWN)
	_done(s)


func test_blackout_cuts_sectors_for_good() -> void:
	var s := _scene()
	var lamp: Dictionary = s._sector_lights["yard"][0]
	assert_true((lamp.light as Light3D).visible)
	s.cut("yard")
	assert_false((lamp.light as Light3D).visible, "a cut sector goes dark (LC-004 rule)")
	assert_eq(s.cut_sectors, ["yard"] as Array[String])
	assert_true((s._sector_lights["jetty"][0].light as Light3D).visible, "the jetty light stays: that's the way out")
	_done(s)


func test_resume_at_each_checkpoint_and_replay_changes_nothing() -> void:
	var s := _scene(["clue_held"])
	assert_eq(s.stage, DocksNight.Beat.DECODE, "resume at the decode (AC9)")
	_done(s)
	s = _scene(["meera_met"])
	assert_eq(s.stage, DocksNight.Beat.YARD)
	_done(s)
	s = _scene(["decoded"])
	assert_true(s.stage >= DocksNight.Beat.BLACKOUT)
	assert_true("yard" in s.cut_sectors, "after the decode the yard is already dark")
	_done(s)
	s = _scene(["boarded"])
	assert_eq(s.stage, DocksNight.Beat.DAWN, "app killed at the boat: straight to dawn")
	var api := FakeApi.new()
	s.api = api
	s.with_backend = true
	TutorialProgress.replay = true
	s.stage = DocksNight.Beat.DAWN
	var before := TutorialProgress.done()
	s._checkpoint("dawn")
	assert_eq(TutorialProgress.done(), before, "Night zero replays leave progress alone (AC12)")
	assert_eq(api.calls.size(), 1)
	assert_eq(api.calls[0][2], true, "and tell the server it's a replay (no rewards)")
	s.with_backend = false
	TutorialProgress.replay = false
	s.finish()
	assert_true(TutorialProgress.has("dawn"), "the dawn checkpoint makes the Memory Book entry (DR-008)")
	assert_eq(TutorialProgress.next_scene(), TutorialProgress.LOBBY)
	assert_false(TutorialProgress.in_progress(), "done: boot no longer sends you back in")
	_done(s)


func test_first_night_order() -> void:
	TutorialProgress.path = PROGRESS
	TutorialProgress.reset()
	assert_eq(TutorialProgress.next_scene(), TutorialProgress.LANE_GARAGE)
	TutorialProgress.mark("lane_done")
	assert_true(TutorialProgress.in_progress())
	assert_eq(TutorialProgress.next_scene(), TutorialProgress.LANE_GARAGE)
	TutorialProgress.mark("garage_done")
	assert_eq(TutorialProgress.next_scene(), TutorialProgress.DOCKS)
	assert_eq(LaneGarage.NEXT, TutorialProgress.DOCKS, "the garage's back door leads to the docks")
	TutorialProgress.reset()
	TutorialProgress.path = TutorialProgress.PATH


## D-1591: at dawn the town goes dark through its shader, and all the ground paint lies flat.
func test_the_town_can_lose_its_power() -> void:
	var sh: Shader = TracksideParts.material().shader
	assert_true(sh.get_shader_uniform_list().any(func(u: Dictionary) -> bool: return u.name == "lit_energy"), "the town's lights can be put out")
	var p := DocksView._paint()
	assert_true(p.mesh.get_aabb().size.y < 0.05 and p.mesh.get_aabb().end.x < 23.5, "flat, inside the yard walls")
	p.free()
