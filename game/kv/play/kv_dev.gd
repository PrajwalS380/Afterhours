class_name KvDev
extends Node3D
## Dev, 19, sells papers and runs everywhere (chapters 3 and 44, D-1780). When the sixty clocks cry out he comes running
## from behind, past you and on: that way. And if the stranger's note never found its way to you, he brings it, for a
## coin. He never stands in your way, and he's gone again round the next corner.

const RUNS := 4.3                        ## m/s
const FROM_M := 15.0
const CALLS_M := 5.0
const GONE_M := 21.0
const BESIDE_M := 0.95
const NOTE_FROM := 13.0                  ## minutes: by then you had your chance at the fire
const NOTE_EVERY := 4.0
const STOPS_M := 1.75
const WAITS_S := 14.0
const HALF_LANE := 1.25

var night: KvNight
var state := ""                          ## "", passes, comes, offers
var figure: KvBody
var sold := false
var _passed := false
var _said := false
var _way := 1.0                          ## uphill or down
var _at := Vector3.ZERO
var _speed := 0.0
var _t := 0.0
var _again := 0.0                        ## not before this minute
var _papers: MeshInstance3D
var _note: MeshInstance3D


func _ready() -> void:
	_papers = KvThings.make("newspaper")
	_papers.top_level = true
	_papers.visible = false
	add_child(_papers)
	_note = KvThings.make("note")
	_note.top_level = true
	_note.visible = false
	add_child(_note)
	night.walker.screen.hand.done.connect(func(o: Dictionary) -> void:
		if str(o.id) == "dev":
			buy())


func new_night() -> void:
	_gone()
	sold = false
	_passed = false
	_again = 0.0


## You're down in the lane between the houses, and nothing else is going on.
func can() -> bool:
	var p := night.walker.body.global_position
	return night.link == null and night.case.book.state == "open" and absf(p.z) < KvLanePlan.HALF and p.x > 3.0 and p.x < 116.0 and absf(p.y - night.lane.plan.street(p.x)) < 0.5 \
		and night.chase.state == "" and not night.moment.on and not night.in_past() and not night.wake.is_on() and not night.home.is_on() and night.case.page == null and not night.shut.on


func options() -> Array:
	if state != "offers" or night.case.carried == "":
		return []
	return [{"id": "dev", "at": _note.global_position, "verb": "cash", "reach": 2.4, "hold": 0.4, "first": 1}]


func buy() -> void:
	if state != "offers" or night.case.carried == "":
		return
	sold = true
	_note.visible = false
	Haptics.buzz(40, 0.5)
	night.case.find(night.case.carried, "Dev")
	_run_on()


func _process(dt: float) -> void:
	if state == "":
		if not can():
			return
		if night.ticks.cried and not _passed:
			_passed = true
			_begin("passes")
		elif not sold and night.case.carried != "" and night.minute > maxf(NOTE_FROM, _again) and night.sleeper.state == "" and night.case._busy_with == "":
			_begin("comes")
		return
	if night.moment.on or night.in_past() or night.home.is_on():
		_gone()
		return
	_t += dt
	var you := night.walker.body.global_position
	var ahead := (you.x - _at.x) * _way
	var want := RUNS
	var side := clampf(you.z + (BESIDE_M if you.z < 0.0 else -BESIDE_M), -HALF_LANE, HALF_LANE) if absf(ahead) < 6.0 else _at.z
	match state:
		"passes":
			if not _said and ahead < CALLS_M:
				_said = true
				night.case.say.line("Dev", tr("Baba's clocks are crying again."), true, ["clocks", "come"])
			if ahead < -GONE_M or _at.x < 1.5 or _at.x > 117.5:
				_gone()
				return
		"comes":
			if night.case.carried == "" or absf(you.z) > KvLanePlan.HALF + 0.3 or _t > 25.0:
				_run_on()
				return
			if ahead < STOPS_M + 0.9:
				want = 0.0
				if _speed < 0.3:
					state = "offers"
					_t = 0.0
					night.case.say.line("Dev", tr("Yours? One coin."), true, ["paper", "cash"])
		"offers":
			want = 0.0
			side = _at.z
			if _t > WAITS_S or _at.distance_to(you) > 5.0 or night.case.carried == "":
				_run_on()
				return
	_speed = move_toward(_speed, want, dt * (7.0 if want < _speed else 4.0))
	var was := _at
	_at.x += _way * _speed * dt
	_at.z = move_toward(_at.z, side, dt * 1.6 * minf(_speed / 2.0, 1.0))
	var g := night.ground(Vector3(_at.x, _at.y + 0.3, _at.z))
	_at.y = lerpf(_at.y, g.y if not g.is_empty() else night.lane.plan.street(_at.x), 1.0 - exp(-14.0 * dt))
	var going := (_at - was) / maxf(dt, 0.0001)
	var facing := atan2(you.x - _at.x, you.z - _at.z) if _speed < 0.6 else atan2(going.x, going.z)
	figure.look_at_point = night.walker.look.bone_at("head") if absf(ahead) < 6.0 else Vector3.INF
	figure.move(dt, _at, facing, going)
	_carry()


## Papers under his left arm, the note in his right hand.
func _carry() -> void:
	var f := Basis(Vector3.UP, figure.rotation.y)
	var chest := figure.bone_at("spine04")
	var hold := chest + f * Vector3(0.21, -0.16, 0.05)
	_papers.global_transform = Transform3D(f * Basis(Vector3.RIGHT, 0.25) * Basis(Vector3.BACK, PI / 2 - 0.12), hold + f * Vector3(-0.02, 0.0, 0.0))
	figure.reach = [hold + f * Vector3(0.045, -0.02, 0.07), Vector3.INF]
	figure.reach_k = [1.0, 0.0]
	_note.visible = state == "offers"
	if state == "offers":
		var out := chest + f * Vector3(-0.08, 0.07, 0.42)
		figure.reach[1] = out
		figure.reach_k[1] = smoothstep(0.0, 0.5, _t)
		_note.global_transform = Transform3D(f * Basis(Vector3.RIGHT, 0.9), out + f * Vector3(0, 0.03, 0.07))


func _begin(what: String) -> void:
	var you := night.walker.body.global_position
	var eye := night.walker.eye
	_way = 1.0 if -eye.global_basis.z.x >= 0.0 else -1.0                 # from behind you, the way you look
	if what == "comes":
		_way = -_way                                                     # with the note you see him coming
	var x := you.x - _way * FROM_M
	if x < 2.0 or x > 117.0:
		_way = -_way
		x = you.x - _way * FROM_M
	_at = Vector3(x, night.lane.plan.street(x), 0.0)
	state = what
	_said = false
	_t = 0.0
	_speed = RUNS
	figure = KvBody.new()
	figure.who = "p_dev"
	figure.steps.ground = night.ground
	add_child(figure)
	figure.put_on(Color(0.30, 0.21, 0.07))
	figure.place(_at, PI / 2 * _way)
	_papers.visible = true
	_carry()
	night.steps.listen("dev", figure, KvLimbs.new())


## Off again, the way he was going.
func _run_on() -> void:
	_again = night.minute + NOTE_EVERY
	state = "passes"
	_said = true
	_note.visible = false


func _gone() -> void:
	if state == "":
		return
	state = ""
	_papers.visible = false
	_note.visible = false
	if is_instance_valid(figure):
		figure.queue_free()
	figure = null
