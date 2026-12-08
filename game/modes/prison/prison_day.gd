class_name PrisonDay
extends RefCounted
## A prisoner's day in Kalapur Central without UI (DR-061 part 1, D-1117): the sentence clock, workshop jobs that cut
## time (never more than 30 % of the sentence, DR-062), library lessons that teach skills, trades with prison tokens,
## guard searches that find contraband and send you to solitary, yard fights for respect, and the contacts respect
## opens. Offline it is a practice stay (nothing is saved); online the city's sentence is the clock (part 2).
## No torture, nothing cruel: solitary is a short quiet room and a couple of minutes on the clock.

signal said(text: String, kind: String)      ## kind: "info", "good", "bad", "guard"
## What happened, for the city's record (PrisonSync, part 2). Practice stays ignore them.
signal job_started(kind: String)
signal job_done(kind: String)
signal lesson_started(id: String)
signal lesson_learned(id: String)
signal bought(item: String)
signal sent_to_solitary(reason: String)      ## "contraband" or "fight"
signal fought(won: bool)

const C := preload("res://game/modes/prison/prison_config.gd")

var practice := true
var sentence_minutes := C.PRACTICE_MINUTES   ## the whole sentence (for the 30 % cap)
var left_s := C.PRACTICE_MINUTES * 60.0       ## time still to serve
var worked_off_min := 0                       ## minutes the workshop already took off
var tokens := 2
var respect := 0
var carrying := {}                            ## good id → count
var skills: Array[String] = []
var contacts: Array[String] = []
var solitary_left := 0.0
var job := {}                                 ## the workshop job in hand (see start_job)
var lesson := {}                              ## the lesson open in the library (see start_lesson)
var stats := {"jobs": 0, "lessons": 0, "fights": 0, "wins": 0, "searches": 0, "found": 0, "trades": 0, "minutes_off": 0}
var rng := RandomNumberGenerator.new()


func setup(seed_value: int, minutes := C.PRACTICE_MINUTES, left := -1.0, is_practice := true) -> void:
	rng.seed = seed_value
	practice = is_practice
	sentence_minutes = maxi(1, minutes)
	left_s = left if left >= 0.0 else minutes * 60.0


func tick(dt: float) -> void:
	left_s = maxf(0.0, left_s - dt)
	if solitary_left > 0.0:
		solitary_left = maxf(0.0, solitary_left - dt)
		if solitary_left == 0.0:
			said.emit(UiKit.t("The door opens. Back to the block."), "info")
	if not job.is_empty():
		job.t += dt
		if job.t > C.JOB_MAX_S:
			said.emit(UiKit.t("The foreman takes the job back: too slow."), "bad")
			job = {}
		elif job.state == "inspect" and job.t >= C.JOB_MIN_S:
			_finish_job()
	if not lesson.is_empty():
		lesson.t += dt


func can_leave() -> bool:
	return left_s <= 0.0 and solitary_left <= 0.0


func in_solitary() -> bool:
	return solitary_left > 0.0


## Minutes the workshop may still take off (DR-062: at most 30 % of the sentence).
func work_off_left() -> int:
	return maxi(0, int(floor(sentence_minutes * 0.3)) - worked_off_min)


static func clock(seconds: float) -> String:
	var s := int(ceil(seconds))
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]


# ---------------------------------------------------------------- the workshop

## A job: units to build, each from the job's parts in the order the blueprint shows (a new order every unit).
func start_job(kind: String) -> bool:
	if not C.JOBS.has(kind) or not job.is_empty() or in_solitary():
		return false
	job = {"kind": kind, "unit": 0, "units": int(C.JOBS[kind].units), "step": 0, "order": [], "mistakes": 0, "t": 0.0, "state": "build"}
	_new_unit()
	job_started.emit(kind)
	return true


func _new_unit() -> void:
	var order: Array = (C.JOBS[job.kind].parts as Array).duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = order[i]
		order[i] = order[j]
		order[j] = tmp
	job.order = order
	job.step = 0


## The part the blueprint wants next ("" when the units are built).
func job_wants() -> String:
	return "" if job.is_empty() or job.state != "build" else str(job.order[job.step])


## Puts a part in: "ok" (next step), "unit" (a unit done), "wrong" (start this unit again), "sent_back" (too many
## mistakes: the job is lost), "inspect" (all built: the inspector checks until JOB_MIN_S), "done" (paid now).
func pick(part: String) -> String:
	if job.is_empty() or job.state != "build":
		return ""
	if part != job.order[job.step]:
		job.mistakes += 1
		if job.mistakes > C.MISTAKE_LIMIT:
			said.emit(UiKit.t("Too many mistakes. The foreman sends the job back."), "bad")
			job = {}
			return "sent_back"
		job.step = 0
		return "wrong"
	job.step += 1
	if job.step < job.order.size():
		return "ok"
	job.unit += 1
	if job.unit < job.units:
		_new_unit()
		return "unit"
	job.state = "inspect"
	if job.t >= C.JOB_MIN_S:
		_finish_job()
		return "done"
	return "inspect"


func _finish_job() -> void:
	var kind: String = job.kind
	job = {}
	var off := mini(C.JOB_MINUTES_OFF, work_off_left())
	worked_off_min += off
	left_s = maxf(0.0, left_s - off * 60.0)
	tokens += C.JOB_TOKENS
	_respect(C.RESPECT_JOB)
	stats.jobs += 1
	stats.minutes_off += off
	if off > 0:
		said.emit(UiKit.t("Job done: %d minutes off and %d tokens.") % [off, C.JOB_TOKENS], "good")
	else:
		said.emit(UiKit.t("Job done: %d tokens. Work can't cut any more time.") % C.JOB_TOKENS, "good")
	job_done.emit(kind)
	if kind == "lock" and rng.randf() < C.LOCK_SHIM_CHANCE:
		carrying["shim"] = int(carrying.get("shim", 0)) + 1
		said.emit(UiKit.t("A spare shim ends up in your sleeve. Guards search for these."), "info")


# ---------------------------------------------------------------- the library

static func lesson_pages(id: String) -> Array:
	match id:
		"lock_basics":
			return [UiKit.t("A lock is only as good as its weakest part: cheap padlocks fail at the shackle, not the body."),
				UiKit.t("Pins inside the cylinder must line up for the plug to turn. Worn locks have loose pins."),
				UiKit.t("Good locks hide their screws and use hardened steel. Look before you choose a door.")]
		"law_basics":
			return [UiKit.t("A warrant needs evidence in a case file. Without one, a search can be thrown out."),
				UiKit.t("At trial the jury hears both sides. Being there for your trial keeps your bail safe."),
				UiKit.t("You may appeal a guilty verdict once. New evidence is what wins an appeal.")]
		"first_aid":
			return [UiKit.t("Someone knocked down: check they're breathing, then turn them on their side."),
				UiKit.t("Press hard on a cut with clean cloth and keep pressing. Don't keep checking it."),
				UiKit.t("Shaking and cold after a fight is shock: keep them warm and talk to them.")]
	return []


## [question, [choices], right index] × 2 for each lesson.
static func lesson_quiz(id: String) -> Array:
	match id:
		"lock_basics":
			return [[UiKit.t("Where does a cheap padlock usually fail?"), [UiKit.t("The shackle"), UiKit.t("The key"), UiKit.t("The paint")], 0],
				[UiKit.t("What must line up for the plug to turn?"), [UiKit.t("The screws"), UiKit.t("The pins"), UiKit.t("The hinges")], 1]]
		"law_basics":
			return [[UiKit.t("What does a warrant need?"), [UiKit.t("A rumour"), UiKit.t("A crowd"), UiKit.t("Evidence in a case file")], 2],
				[UiKit.t("What wins an appeal?"), [UiKit.t("New evidence"), UiKit.t("Shouting"), UiKit.t("Paying the jury")], 0]]
		"first_aid":
			return [[UiKit.t("Someone is knocked down. First?"), [UiKit.t("Shake them"), UiKit.t("Check they're breathing"), UiKit.t("Walk away")], 1],
				[UiKit.t("A bad cut: what do you do?"), [UiKit.t("Press hard with clean cloth"), UiKit.t("Wash it in tea"), UiKit.t("Check it every second")], 0]]
	return []


func start_lesson(id: String) -> bool:
	if not C.LESSONS.has(id) or not lesson.is_empty() or in_solitary() or skills.has(C.LESSONS[id].skill):
		return false
	lesson = {"id": id, "page": 0, "q": -1, "t": 0.0}
	lesson_started.emit(id)
	return true


## Turns the page; after the last page the questions start. Returns the lesson's state: "page", "quiz".
func lesson_next() -> String:
	if lesson.is_empty():
		return ""
	if lesson.q < 0:
		lesson.page += 1
		if lesson.page >= lesson_pages(lesson.id).size():
			lesson.q = 0
			return "quiz"
		return "page"
	return "quiz"


## Answers the current question: "right", "wrong" (read again: back to the first page), "learned", "wait" (all
## right, but the lesson needs LESSON_MIN_S of reading: answer the last one again in a moment).
func lesson_answer(choice: int) -> String:
	if lesson.is_empty() or lesson.q < 0:
		return ""
	var quiz := lesson_quiz(lesson.id)
	var q: Array = quiz[lesson.q]
	if choice != int(q[2]):
		lesson.page = 0
		lesson.q = -1
		said.emit(UiKit.t("Not quite. Read it again."), "bad")
		return "wrong"
	if lesson.q + 1 < quiz.size():
		lesson.q += 1
		return "right"
	if lesson.t < C.LESSON_MIN_S:
		said.emit(UiKit.t("The librarian wants you to read it properly. Take your time."), "info")
		return "wait"
	var skill: String = C.LESSONS[lesson.id].skill
	skills.append(skill)
	stats.lessons += 1
	said.emit(UiKit.t("You learned: %s") % UiKit.t(C.LESSONS[lesson.id].name), "good")
	var learned_id: String = lesson.id
	lesson = {}
	lesson_learned.emit(learned_id)
	return "learned"


# ---------------------------------------------------------------- the mess hall

func buy(item: String) -> bool:
	if not C.GOODS.has(item) or in_solitary() or tokens < int(C.GOODS[item].price):
		return false
	tokens -= int(C.GOODS[item].price)
	carrying[item] = int(carrying.get(item, 0)) + 1
	stats.trades += 1
	bought.emit(item)
	return true


func has_contraband() -> bool:
	for k in carrying:
		if C.GOODS.has(k) and C.GOODS[k].contraband and int(carrying[k]) > 0:
			return true
	return false


## A guard searches me: contraband is found (SEARCH_FIND_CHANCE) → taken, solitary and minutes on the clock.
func search() -> Array:
	stats.searches += 1
	if not has_contraband() or rng.randf() >= C.SEARCH_FIND_CHANCE:
		said.emit(UiKit.t("A guard pats you down and waves you on."), "info")
		return []
	var found: Array = []
	for k in carrying.keys():
		if C.GOODS.has(k) and C.GOODS[k].contraband:
			found.append(k)
			carrying.erase(k)
	stats.found += 1
	_solitary("contraband")
	said.emit(UiKit.t("The guard finds it and takes it. Solitary, and %d minutes on your time.") % C.SOLITARY_MINUTES, "guard")
	return found


## Fighting outside the yard ring: the guards take you to solitary (contraband stays hidden).
func punish_fight() -> void:
	_solitary("fight")
	said.emit(UiKit.t("Fighting outside the yard: the guards take you to solitary. %d minutes on your time.") % C.SOLITARY_MINUTES, "guard")


func _solitary(reason: String) -> void:
	job = {}
	lesson = {}
	solitary_left = C.SOLITARY_S
	left_s += C.SOLITARY_MINUTES * 60.0
	sent_to_solitary.emit(reason)


## Hot tea: breath comes back faster for the next yard fight.
func drink_tea() -> bool:
	if int(carrying.get("tea", 0)) <= 0:
		return false
	carrying["tea"] = int(carrying.tea) - 1
	if carrying.tea <= 0:
		carrying.erase("tea")
	return true


# ---------------------------------------------------------------- the yard and contacts

func yard_result(won: bool) -> void:
	stats.fights += 1
	if won:
		stats.wins += 1
		tokens += 1
	_respect(C.RESPECT_WIN if won else C.RESPECT_LOSS)
	fought.emit(won)


func _respect(change: int) -> void:
	respect = clampi(respect + change, 0, C.RESPECT_MAX)
	for c in C.CONTACTS:
		if respect >= int(c.respect) and not contacts.has(str(c.id)):
			contacts.append(str(c.id))
			said.emit(UiKit.t("%s, %s, will talk to you now. There's work for you outside.") % [c.name, UiKit.t(c.role)], "good")


static func contact(id: String) -> Dictionary:
	for c in C.CONTACTS:
		if c.id == id:
			return c
	return {}
