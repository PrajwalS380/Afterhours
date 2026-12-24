class_name KvCaseNight
extends Node
## Your case in the lane (pieces 16, 19 and 20 joined): every hiding place can be searched, some hold a clue. Some people
## remember something, and one carries a note that isn't theirs. The wall and the accusing open from your papers.

signal robbed                            ## you took the paper by force: its owner isn't alone
signal watch_held(scene: String, does: String, hand: String, board: Vector3)
signal decided                            ## the player did something that matters: the director counts from here
signal finished                           ## solved, or no tries left. Whoever owns the night calls start(true) later

const ME := "you"
const TALK_MIN := 0.25                    ## minutes somebody stands still for you

var lane: KvLane
var folk: KvFolk
var walker: KvWalker
var judge := KvPractice.new()             ## alone. In a shared night `link` answers instead
var link: KvLink                          ## the server that keeps this case (null = alone)
var _waits := false                       ## for its answer
var book := KvCaseBook.new()
var seen_past := false                    ## tonight you held the watch to its end
var say := KvSay.new()
var round_ := KvRound.new()
var holdup := KvHoldup.new()
var layer := CanvasLayer.new()
var page: Control                         ## the wall or the table with the seal, null while playing
var where := {}                           ## clue id → Vector3
var told_by := {}                         ## clue id → who knows it
var carrier := ""
var carried := ""                         ## clue id
var says := {}
var film := Callable()                    ## (who, end): shows that you were right, then calls end (KvReveal)
var closing := Callable()                 ## (then): wrong three times, before `finished`
var past := ""                            ## which night the watch shows
var away := false                         ## in the past: nothing can be touched
var _watch := {}                          ## {id, clue, does, hand}
var quiet := false                        ## the first minute: nobody speaks before the telephone
var looked := {}                          ## mark id → true: nothing there
var now := 0.0
var _talks := {}                          ## who → how often
var _asked := {}
var _busy_with := ""
var _answer := {}                         ## what the held up person will do: {how, after, admit}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "Case"
	add_child(layer)
	layer.add_child(say)
	layer.add_child(round_)
	book.ask = judge.ask
	book.file = "user://kv_practice_case.json"
	walker.options = options
	walker.screen.hand.done.connect(_do)
	say.papers_pressed.connect(open_wall)
	round_.chosen.connect(_choose)
	round_.ran_out.connect(func() -> void: _choose(""))
	holdup.answered.connect(_held)
	holdup.ended.connect(_over)
	_rng.randomize()
	quiet = KvWake.wanted                    # then the telephone says it
	start.call_deferred(quiet)


## From now on the server keeps the case. This phone doesn't know where anything is.
func share(l: KvLink) -> void:
	link = l
	book.ask = func(name_: String, payload: Dictionary) -> Dictionary:
		var r := await link.request("ask", {"name": name_, "payload": payload})
		return {"ok": false, "error": "No answer."} if r.has("lost") else r
	book.file = "user://kv_shared_case.json"
	start(false)


func _ask(what: String, payload := {}) -> Dictionary:
	_waits = true
	var r := await link.request(what, payload)
	_waits = false
	if r.has("lost"):
		say.line("", tr("No answer. Try again."), true, ["no_line"])
	return r


func start(next: bool) -> void:
	await book.open(next)
	looked = {}
	_watch = {}
	seen_past = false
	away = false
	if next:
		_talks = {}
		for r: KvResident in folk.people.values():
			r.new_night()
	_asked = {}
	holdup.start_night()
	place_clues()
	say.set_papers(book.clues.size())
	if book.clues.is_empty() and not quiet:
		say.line("Meera", tr("Look under the floor. Not fast. Carefully."), true, ["board"])
	quiet = false
	_show_board()


## The third board of your room: open once you found what lay below it. What a hand left there shows after you saw that hand.
func _show_board() -> void:
	if lane.room == null:
		return
	lane.room.open(1.0 if book.has_clue("c0") else 0.0)
	var saw: bool = _watch.has("does") and book.has_clue(_watch.id)
	lane.room.evidence(_watch.does if saw else "", _watch.get("hand", "") if saw else "")


## Where everything is now. Again after a mistake: what nobody found moves on.
func place_clues() -> void:
	if link:
		where = {}
		told_by = {}
		carrier = ""
		carried = ""
		looked = {}
		if _watch.is_empty():
			_watch = {"id": ""}
		return
	var p: Dictionary = judge.places()
	says = p.says
	past = p.past
	if _watch.is_empty() or _watch.id != p.watch:
		_watch = {"id": p.watch}
	looked = {}
	var names := {}
	for id: String in folk.people:
		names[id] = folk.people[id].data.name
	var r := KvCaseKeeper.lay(p, book.suspects, names, lane)
	where = r.where
	told_by = r.told_by
	carrier = r.carrier
	carried = r.carried


# ---------------------------------------------------------------- what the big button offers

func options() -> Array:
	if page or away or _waits or round_.is_open() or _busy_with != "":
		return []
	var out: Array = folk.options()
	var me := walker.body.global_position + Vector3.UP
	var first := not (book.has_clue("c0") and (seen_past or past == "")) and book.state == "open" and _in_room(walker.body.global_position)      # the board comes first: the rest speaks of it
	for id: String in where:
		if first and id != "c0":
			continue
		if me.distance_to(where[id]) < 2.6 and _open_way(me, where[id]):
			out.append({"id": "clue/" + id, "at": where[id], "verb": "search", "hold": 0.8})
	if book.has_clue("c0") and book.state == "open":
		var board := KvPlaces.at(KvPlaces.ROOM, "c0", lane)
		if me.distance_to(board) < 2.6 and _open_way(me, board):
			out.append({"id": "watch", "at": board, "verb": "watch", "hold": 0.6})
	if first:
		return out
	for m in lane.marks.near(me, 2.4, "spot"):
		if looked.has(m.data.id) or not _open_way(me, m.at.origin):
			continue
		if book.has_clue("c0") and m.at.origin.distance_to(KvPlaces.at(KvPlaces.ROOM, "c0", lane)) < 0.1:
			continue                                # the open board: the watch lies there
		if not where.values().any(func(p: Vector3) -> bool: return p.distance_to(m.at.origin) < 0.3):
			out.append(KvOptions.of_mark(m.data, m.at.origin))
	if link:                                       # places in your room that have no mark: any of them may hold something
		for n in range(1, KvPlaces.IN_ROOM.size()):
			var at := KvPlaces.at(KvPlaces.ROOM, "c%d" % n, lane)
			var id := "room/%d" % n
			if not looked.has(id) and me.distance_to(at) < 2.6 and _open_way(me, at):
				out.append({"id": id, "at": at, "verb": "search", "hold": 0.8})
	return out


## Beside the board, on its floor.
func _in_room(p: Vector3) -> bool:
	return lane.room != null and lane.room.holds(p)


## Not through walls. The last 40 cm may be inside something: that's what hiding places are.
func _open_way(from: Vector3, to: Vector3) -> bool:
	return open_way(lane.get_world_3d().direct_space_state, from, to, [walker.body.get_rid()])


static func open_way(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, without: Array[RID] = []) -> bool:
	var gap := to - from
	if gap.length() < 0.45:
		return true
	var q := PhysicsRayQueryParameters3D.create(from, to - gap.normalized() * 0.4, 1, without)
	return space.intersect_ray(q).is_empty()


func _do(o: Dictionary) -> void:
	decided.emit()
	match o.verb:
		"search":
			if link:
				var r := await _ask("search", {"at": o.at})
				if r.has("lost"):
					return
				looked[o.id] = true
				if r.has("clue"):
					_got(r.clue)
				else:
					say.line("", tr("Nothing. Only dust."), true, ["empty"])
			elif str(o.id).begins_with("clue/"):
				find(str(o.id).trim_prefix("clue/"))
			else:
				looked[o.id] = true
				say.line("", tr("Nothing. Only dust."), true, ["empty"])
		"talk":
			talk(o.id)
		"watch":
			if link and not _watch.has("asked"):
				var r := await _ask("watch")
				if not r.has("past"):
					return
				past = r.past
				_watch.merge(r, true)
				_watch.asked = true
			elif _watch.id != "" and not _watch.has("hand"):
				var c := judge.find(_watch.id)
				if c.has("watch"):
					_watch.merge({"clue": c, "does": c.watch.does, "hand": c.watch.hand})
			away = true
			say.forget()
			watch_held.emit(past, _watch.get("does", "wax"), _watch.get("hand", ""), KvPlaces.at(KvPlaces.ROOM, "c0", lane))


## Back from the past. Who looked away can hold the watch again.
func came_back(saw: bool) -> void:
	away = false
	seen_past = seen_past or saw
	if not saw:
		say.line("Meera", tr("You looked away. Hold it again."), true, ["look_away", "watch"])
		return
	if _watch.has("clue") and not book.has_clue(_watch.id):
		book.add_clue(_watch.clue)
		say.set_papers(book.clues.size())
		say.clue(_watch.clue)
	_show_board()
	if past == "last_week":
		say.line("Meera", tr("That was last week."), not _watch.has("clue"), ["moon"])


func find(clue_id: String, from := "") -> void:
	var c := judge.find(clue_id)
	if not c.is_empty():
		_got(c, from)


func _got(c: Dictionary, from := "") -> void:
	var clue_id: String = c.id
	var seen_it := where.has(clue_id) and walker.body.global_position.distance_to(where[clue_id]) < 3.0
	if seen_it:
		walker.glance(where[clue_id])
	where.erase(clue_id)
	told_by.erase(clue_id)
	if carried == clue_id:
		carried = ""
		carrier = ""
	book.add_clue(c)
	_show_board()
	say.set_papers(book.clues.size())
	say.clue(c, from, (1.5 if clue_id == "c0" else 0.6) if seen_it else 0.0)
	if clue_id == "c0":
		say.line("Meera", tr("Four people. One of them did it."), false, book.suspects.map(func(s: Dictionary) -> String: return "face/" + str(s.id)))
		say.line("Meera", tr("The watch. Hold it."), false, ["watch"])


# ---------------------------------------------------------------- people

func talk(id: String) -> void:
	var r: KvResident = folk.people[id]
	var called: String = r.data.name
	r.send(folk.minute, r.where(folk.minute).at, "talk", TALK_MIN)
	if r.manner(ME) in ["flees", "avoids"]:
		say.line(called, tr("Not you."), true, ["no"])
		return
	r.remember("talked", ME, folk.minute)
	if link and id != carrier:
		var a := await _ask("talk", {"who": id})
		if a.has("clue"):
			_got(a.clue, called)
			return
		if a.has("says"):
			says = {"who": id, "line": a.says}
		if a.has("carries"):
			carrier = id
		if a.has("lost"):
			return
	var knows := told_by.keys().filter(func(c: String) -> bool: return told_by[c] == id)
	knows.sort()
	if not knows.is_empty():
		find(knows[0], called)
		return
	if id == carrier:
		_busy_with = id
		say.line(called, tr("What are you looking at?"), true, ["search", "paper"])
		round_.open(["talk", "take", "let_go"], 6.0)
		return
	var n := int(_talks.get(id, 0))
	_talks[id] = n + 1
	if says.get("who", "") == id and n == 0:
		say.line(called, KvTongue.say(says.line), true, KvPicture.of(says.line).signs)
		return
	var lines: Array = KvLanePeople.SAYS[id]
	say.line(called, tr(lines[n % lines.size()]), true, ["dots"])


func _choose(what: String) -> void:
	if what != "":
		decided.emit()
	var id := _busy_with
	var deal := holdup.deal_of(ME)
	if deal:
		if what != "" and holdup.decide(deal, ME, what, now) and what == "search":
			say.line("", tr("You search. Your back is open."), true, ["search"])
		return
	if id == "":
		return
	var r: KvResident = folk.people[id]
	match what:
		"talk":
			_asked[id] = int(_asked.get(id, 0)) + 1
			_busy_with = ""
			if _asked[id] >= 2 or r.trust(ME) >= 5.0:      # who comes back and asks again gets an answer
				_note(id, r.data.name)
			else:
				say.line(r.data.name, tr("This? Found it. Why should I tell you?"), true, ["paper", "dots"])
		"take":
			_hold_up(id)
		_:
			_busy_with = ""


## The stranger's paper is yours now.
func _note(id: String, from := "") -> void:
	if link == null:
		find(carried, from)
		return
	var r := await _ask("note", {"who": id})
	if r.has("clue"):
		carrier = ""
		_got(r.clue, from)


# ---------------------------------------------------------------- the hold-up

func _hold_up(id: String) -> void:
	var r: KvResident = folk.people[id]
	r.bag.append({"name": "A folded note", "grams": 2, "coins": 0, "odd": true, "kind": "thing"})
	var at: Vector3 = folk.at(id)
	var far := at.distance_to(walker.body.global_position)
	var why := holdup.demand({"id": ME, "level": 1, "player": true, "bag": [], "room_grams": 9000},
		{"id": id, "level": 1, "player": false, "bag": r.bag, "left_hand": "A folded note"}, "left_hand", far, true, now)
	if why != "":
		_take_back(r)
		_busy_with = ""
		say.line(r.data.name, tr("Not again. Not tonight."), true, ["no"])
		return
	r.remember("threatened", ME, folk.minute)
	r.send(folk.minute, r.where(folk.minute).at, "stand", 0.5)
	walker.look.aim_way = (at - walker.body.global_position).normalized()
	_answer = KvHoldup.resident_answers(r, ME, "left_hand", {"meters": far, "friends": _friends_near(id), "robbers": 1}, _rng.randf())
	_answer.at = now + float(_answer.after)
	say.line("", tr("A hand under your coat. It's empty."), true, ["coat", "empty"])


func _friends_near(id: String) -> int:
	var n := 0
	for f: String in folk.people[id].data.friends:
		if folk.bodies.has(f) and folk.at(f).distance_to(folk.at(id)) < 10.0:
			n += 1
	return n


func _held(d: Dictionary) -> void:
	var called: String = folk.people[d.to].data.name
	match d.state:
		"asked":                                   # stalls
			say.line(called, tr("Slowly. We both want to go home."), true, ["hands_up", "home"])
			_answer = {"how": "give" if _rng.randf() < 0.7 else "bluff", "at": now + 2.5, "admit": []}
		"hands_up":
			folk.hands_up[d.to] = true
			say.line(called, tr("Here. Take it.") if not d.shown.is_empty() else tr("I have nothing. Look at me."), true, ["give", "yes"] if not d.shown.is_empty() else ["empty"])
			round_.open(["take", "search", "let_go"] if not d.shown.is_empty() else ["search", "let_go"], KvHoldup.DECIDE_S - 0.5)


func _over(d: Dictionary) -> void:
	folk.hands_up.erase(d.to)
	_busy_with = ""
	_answer = {}
	round_.close()
	var r: KvResident = folk.people[d.to]
	_take_back(r)
	if not d.moved.is_empty():
		r.remember("robbed", ME, folk.minute)
		robbed.emit()
		_note(d.to)
	elif d.how == "ran":
		say.line(r.data.name, tr("Help! Somebody!"), true, ["whistle"])
		var here: Vector2 = r.where(folk.minute).at
		r.send(folk.minute, Vector2(clampf(here.x + (35.0 if here.x < 60.0 else -35.0), 2.0, 118.0), 0.8), "hide", 2.0)
	elif d.how == "fought":
		say.line(r.data.name, tr("There's nothing in that hand. Go home."), true, ["empty", "home"])
	elif d.how == "let_go":
		say.line(r.data.name, tr("… Thank you."), true, ["heart"])
	else:
		say.line("", tr("Nothing."), true, ["empty"])


## The note isn't really theirs: it only exists for you.
static func _take_back(r: KvResident) -> void:
	r.bag = r.bag.filter(func(t: Dictionary) -> bool: return t.name != "A folded note")


# ---------------------------------------------------------------- the wall and the seal

func open_wall() -> void:
	decided.emit()
	if page or _busy_with != "":
		return
	var w := KvWall.new(book)
	w.back_pressed.connect(close_page)
	w.accuse_pressed.connect(func(who: String) -> void: _show(_table(who)))
	_show(w)


func _table(who: String) -> KvAccuse:
	var a := KvAccuse.new(book, who)
	a.answered.connect(func(result: String) -> void:
		if result == "wrong_person":
			folk.people[who].remember("accused_wrongly", ME, folk.minute)
		if book.state == "open" and result != "right":
			place_clues())
	a.closed.connect(func() -> void:
		var right := a.result == "right"
		close_page()
		if right and film.is_valid():
			film.call(who, finished.emit)
		elif book.state == "unsolved" and closing.is_valid():
			closing.call(finished.emit)
		elif book.state != "open":
			finished.emit())
	return a


func _show(p: Control) -> void:
	close_page()
	page = p
	walker.screen.enabled = false
	walker.screen.visible = false
	say.visible = false
	layer.add_child(p)


func close_page() -> void:
	if page:
		page.queue_free()
		page = null
	walker.screen.enabled = true
	walker.screen.visible = true
	say.visible = true


func _physics_process(dt: float) -> void:
	now += dt
	book.tick(dt)
	var deal := holdup.deal_of(ME)
	walker.look.aim = move_toward(walker.look.aim, 1.0 if deal else 0.0, dt * 3.0)
	if deal:
		walker.screen.move = Vector2.ZERO
		walker.facing = atan2(walker.look.aim_way.x, walker.look.aim_way.z)
		if holdup.deals[deal].state == "asked" and not _answer.is_empty() and now >= _answer.at:
			var a := _answer
			_answer = {}
			holdup.answer(deal, _busy_with, a.how, now, a.admit)
	holdup.tick(now)
