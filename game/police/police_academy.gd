class_name PoliceAcademy
extends Node3D
## The police academy night (DR-058 AC2, D-1095), without UI: on the Glass Towers east street beside the patrol van,
## a recruit learns each arrest tool by doing it once.
##   taser  — hit the practice suspect with the taser (it reaches 10 m)
##   cuff   — hold USE next to them while they are stunned (or have their hands up) to cuff them
##   book   — walk them to the van
##   rules  — a second suspect has their hands up: firing is a violation and the lesson starts again; cuff them
## Practice suspects are unarmed and compliant: when a stun wears off they put their hands up. Emits `lesson_changed`
## and, once every lesson is done, `passed`. The evidence lesson joins with crime scenes (a later part).

signal lesson_changed(id: String)
signal mistake(text: String)
signal passed

const PlayerScene := preload("res://game/actors/player.tscn")
const TASER := preload("res://game/data/weapons/volt_taser.tres")
const LESSONS := ["taser", "cuff", "book", "rules", "done"]
const STATION := Vector3(36, 0.1, 4)
const RECRUIT_AT := Vector3(36, 0.1, 10)
const TARGET_AT := Vector3(36, 0.1, -6)          ## 10 m from the van, so booking is a walk
const SECOND_AT := Vector3(29, 0.1, -4)

var with_environment := true
var map: GlassTowersMap
var van: PoliceVan
var rules: PoliceRules
var recruit: PlayerBody
var target: PlayerBody                    ## the first practice suspect
var second: PlayerBody                    ## the one with their hands up (appears for the rules lesson)
var bodies: Array[PlayerBody] = []
var bullets := BulletSim.new()
var lesson := "taser"
var mistakes := 0
var time := 0.0
var _tick := 0


func setup() -> void:
	map = GlassTowersMap.new()
	add_child(map)
	map.build(false, with_environment)
	if with_environment:
		map.palette.night_environment()
	add_child(bullets)
	van = PoliceVan.new()
	van.with_lights = with_environment
	add_child(van)
	van.build(map.palette, STATION + Vector3(3.5, 0, 0))
	recruit = _body("You", PoliceCallMatch.POLICE_TEAM, RECRUIT_AT, "police")
	recruit.give_weapon(TASER)
	recruit.inventory.add_ammo("taser", 12)
	recruit.inventory.infinite_ammo = true
	target = _body("Practice suspect", PoliceCallMatch.SUSPECT_TEAM, TARGET_AT, "suspect")
	rules = PoliceRules.new()
	add_child(rules)
	rules.setup([recruit] as Array[PlayerBody], [target] as Array[PlayerBody], STATION)
	target.stunned.connect(func(_by: Node) -> void:
		if lesson == "taser":
			_next())
	rules.arrested.connect(func(_o: PlayerBody, s: PlayerBody) -> void:
		if s == target and lesson == "cuff":
			_next()
		elif s == second and lesson == "rules":
			_next())
	rules.booked.connect(func(_o: PlayerBody, s: PlayerBody) -> void:
		if s == target and lesson == "book":
			_next())
	rules.violation.connect(func(_o: PlayerBody, _s: PlayerBody, _k: String) -> void:
		# A violation here is a lesson, not a career: the badge stays, the recruit tries again.
		mistakes += 1
		rules.violations.clear()
		rules.badges_taken.clear()
		mistake.emit(UiKit.t("Never fire at someone with their hands up or in cuffs. Try again.")))


func _body(label: String, team: int, at: Vector3, look: String) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = label
	b.team = team
	b.shooter_id = bodies.size() + 1
	add_child(b)
	b.global_position = at
	b.reset_physics_interpolation()
	b.set_visor_color(PoliceCallMatch.COLORS[look])
	bodies.append(b)
	return b


func _next() -> void:
	lesson = LESSONS[mini(LESSONS.find(lesson) + 1, LESSONS.size() - 1)]
	if lesson == "rules":
		second = _body("Practice suspect", PoliceCallMatch.SUSPECT_TEAM, SECOND_AT, "suspect")
		second.set_surrender(true)        # hands up as they come into view (no grace for that, D-1545)
		rules.add_suspect(second)
	lesson_changed.emit(lesson)
	if lesson == "done":
		passed.emit()


func _physics_process(dt: float) -> void:
	time += dt
	_tick += 1
	for s in [target, second]:
		if s == null:
			continue
		# Compliant practice suspects: once a stun wears off (and they're not cuffed) the hands go back up.
		if not s.cuffed and s.stun_left <= 0.0 and not s.surrendered and s.is_alive() and (s == second or lesson != "taser"):
			s.set_surrender(true)
		var cmd := InputCommand.new()
		cmd.tick = _tick
		s.apply_command(cmd, dt)   # stands still; a cuffed one walks after the officer (T-19)


## What to do now, for the objective line (also used by tests).
static func lesson_text(id: String) -> String:
	match id:
		"taser": return UiKit.t("Fire the taser at the practice suspect (it reaches 10 m).")
		"cuff": return UiKit.t("Hold USE next to them to cuff them.")
		"book": return UiKit.t("Walk them to the van to book them.")
		"rules": return UiKit.t("This one has their hands up. Don't fire. Cuff them.")
		"done": return UiKit.t("Academy passed. You can answer calls now.")
	return ""


## "Lesson 2 of 4" for the detail line (also used by tests).
static func lesson_count(id: String) -> String:
	var i := LESSONS.find(id)
	if i < 0 or id == "done":
		return ""
	return UiKit.t("Lesson %d of %d") % [i + 1, LESSONS.size() - 1]
