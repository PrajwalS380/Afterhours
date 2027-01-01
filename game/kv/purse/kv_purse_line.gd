class_name KvPurseLine
extends Node
## The line between the purse on this phone and the true one on the server (S-24, LB-1; server/src/kv/purse.ts). As soon as
## a server is set up (BackendConfig), the phone only shows and asks. Every wish gets a number and is written down before it is
## sent, and sent again until there is an answer: the server does each number once. Without a line the wishes wait here.
## The old file, user://kv_purse.cfg, stays as it was; what the server said last lies in its own file.

signal told(nr: int, answer: Dictionary)
signal changed

const FILE := "user://kv_purse_s.cfg"
const AT_ONCE := 20                      ## wishes in one call, as the server takes them
const SOON_S := 5.0                      ## the first try again; then twice as long each time
const LATE_S := 60.0
const ALONE := 0.5                       ## until the server has said its own number
const ALONE_FULL_TO := 5                 ## and that: whoever isn't further yet, everybody plays the first levels alone
const WORD_S := 1800.0                   ## so long the home page waits for a game server's word
const AGAIN_S := 20.0                    ## the home page looks at the true purse again after so long
const DAY_SHIFT := 19800                 ## s: the server's day turns at midnight in India

var p: KvPurse
var file := FILE
var user := ""                           ## whose purse it is
var phone := ""                          ## this phone's name there: nobody else's business, drawn by lot
var nr := 0                              ## wishes so far
var waits: Array = []                    ## [{nr, do, …}] without an answer yet
var state := {}                          ## what the server said last; {} = never met
var lost := false                        ## the last try found no line
var ask := Callable()                    ## (rpc, payload) → {ok, data, error, code}. Tests put their own here
var sign_in := Callable()                ## → bool
var _answers := {}                       ## nr → answer, while the app runs
var _expects := {}                       ## the shared night on the home page, until the server has said what it brought: {at, last}
var _shown := {}                         ## nr → the night on the home page whose numbers it is
var _hello := false                      ## has the server been asked since the app, or the page, was opened?
var _hello_s := 1000.0
var _next := 0.0
var _back := SOON_S
var _busy := false


## Is there a server to ask? Not in a build without one: then the phone keeps the purse itself, as before.
static func wanted() -> bool:
	return BackendService.is_configured() and not NetService.is_server_mode()


static func on(purse: KvPurse, from := FILE) -> KvPurseLine:
	var l := KvPurseLine.new()
	l.name = "PurseLine"
	l.p = purse
	l.file = from
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	l._read()
	purse.line = l
	return l


func live() -> void:
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(self)


## The home page opened: the other phone may have been busy.
func look() -> void:
	if _hello_s > AGAIN_S:
		_hello = false
		_next = 0.0


## The ship of the month as the server tells it; {"mode": "off"} until it has told.
func wreck() -> Dictionary:
	if not state.get("wreck") is Dictionary:
		return {"mode": "off"}
	var w: Dictionary = state.wreck
	w.now = float(state.get("now", 0))
	return w


func joined() -> bool:
	return not state.is_empty()


## What a night of yours is worth just now: all of it when a server saw it, or when there is none at all; alone less, once
## you are above level 5, whichever level you go back to (D-5007, D-5010). `level`: your own.
static func share(level: int) -> float:
	if not wanted() or KvSurviveLink.counts:
		return 1.0
	var l := KvPurse.kept().line
	return l.alone_worth(Time.get_unix_time_from_system(), level) if l else 1.0 if level <= ALONE_FULL_TO else ALONE


func alone_worth(unix: float, level: int) -> float:
	if p.day_nights >= KvPurse.FULL_NIGHTS and p.day >= _today(unix):
		return 0.0                           # the thirteenth night of a day that nobody saw
	return 1.0 if level <= int(state.get("alone_full_to", ALONE_FULL_TO)) else clampf(float(state.get("alone", ALONE)), 0.0, 1.0)


static func _today(unix: float) -> int:
	return int((unix + DAY_SHIFT) / 86400.0)


## Level, Embers and trail as the server counts them go over what the phone has; not while it still has to hear of a night.
func over(s: KvStory) -> void:
	var t := _table(state, "story")
	if t.is_empty() or waiting("night") or _expects:
		return
	for k: String in ["level", "ring", "tide", "tide_embers", "tide_best"]:
		s.set(k, maxi(int(t.get(k, s.get(k))), 1 if k in ["level", "tide"] else 0))
	s.in_once = t.get("in_once") == true
	s.past = {}
	for k: Variant in _table(t, "past"):
		s.past[str(k)] = int(t.past[k])
	for w: Variant in _list(t, "trail"):
		s.owned[str(w)] = 1


# ---------------------------------------------------------------- what the purse wants

## Writes a wish down. → its number.
func want(what: Dictionary) -> int:
	nr += 1
	what.nr = nr
	waits.append(what)
	keep()
	_next = 0.0
	changed.emit()
	return nr


## The wish of this kind that still waits, or {}.
func waiting(what: String) -> Dictionary:
	for o: Dictionary in waits:
		if o.do == what:
			return o
	return {}


## {} until there is one.
func answer(of: int) -> Dictionary:
	return _answers.get(of, {})


## The night is told. What it will bring is worked out here too, only to show it: the server's word comes after it.
func night(d: Dictionary, story: KvStory, unix: float, guns: Array) -> Dictionary:
	var with := guns.map(func(g: String) -> String: return "%s/%s" % [g, p.on.get(g, "")]).filter(KvWakings.is_living)
	var n := {"ended": int(unix), "with": with}
	for k: String in ["level", "before", "seconds", "up", "won", "quit", "beaten", "helped", "downs", "hits", "blows", "shots", "shots_hit", "heads", "coats", "arms"]:
		if d.has(k):
			n[k] = d[k]
	var today := _today(unix)
	var worth := 1.0 if KvSurviveLink.counts else float(d.get("share", alone_worth(unix, story.level)))      # the story was told first, and may have risen by it
	if today > p.day:
		p.day = today
		p.day_nights = 0
	p.day_nights += 1
	var out := {"gifts": [], "kauri": 0, "moti": 0, "first": p.day_nights == 1, "tired": p.day_nights > KvPurse.FULL_NIGHTS, "stones": [], "week": false, "waits": true}
	if not d.get("quit", false):
		out.kauri = roundi(KvPurse.worth(d) * (2.0 if out.first else 0.5 if out.tired else 1.0) * worth)
	if KvSurviveLink.counts:                 # a game server saw it and has told the purse: here it is only looked at
		KvSurviveLink.counts = false
		_expects = {"at": unix, "was": int(_table(state, "last").get("at", 0)), "last": story.last}
		_hello = false
		_next = 0.0
		changed.emit()
		return out
	_shown[want({"do": "night", "night": n})] = story.last
	return out


# ---------------------------------------------------------------- kept on this phone

## First beside it, then in its place, as the purse does it.
func keep() -> bool:
	var c := ConfigFile.new()
	for k: String in ["user", "phone", "nr", "waits", "state"]:
		c.set_value("line", k, get(k))
	c.set_value("line", "say", _say())
	var ok := c.save(file + ".new") == OK and DirAccess.rename_absolute(ProjectSettings.globalize_path(file + ".new"), ProjectSettings.globalize_path(file)) == OK
	return ok and (joined() or p.write())      # until it is taken over, the old file is still the purse


func _read() -> void:
	var c := ConfigFile.new()
	if c.load(file) != OK:
		c.load(file + ".new")
	user = str(c.get_value("line", "user", ""))
	phone = str(c.get_value("line", "phone", ""))
	nr = maxi(KvStory._int(c, "line", "nr", 0), 0)
	var w: Variant = c.get_value("line", "waits", [])
	waits = (w if w is Array else []).filter(func(o: Variant) -> bool: return o is Dictionary and o.get("nr") is int and o.get("do") is String)
	for o: Dictionary in waits:
		nr = maxi(nr, o.nr)
	if phone.length() < 8:
		phone = Crypto.new().generate_random_bytes(8).hex_encode()
	var s: Variant = c.get_value("line", "state", {})
	if s is Dictionary and s.get("joined") == true:
		_take(s)
		var say: Variant = c.get_value("line", "say", {})
		if say is Dictionary:
			_lay_over(say)


## What was changed here and the server doesn't know yet: what you wear, what you looked at, what the tide has brought home.
func _say() -> Dictionary:
	if not joined():
		return {}
	var out := {}
	if p.on != state.on:
		out.on = p.on.duplicate()
	var seen: Array = state.fresh.filter(func(id: String) -> bool: return not p.fresh.has(id))
	if seen:
		out.seen = seen
	var landed: Array = state.gifts.filter(func(id: String) -> bool: return not id in p.gifts)
	if landed:
		out.landed = landed
	return out


func _lay_over(say: Dictionary) -> void:
	if say.get("on") is Dictionary:
		p.on = (say.on as Dictionary).duplicate()
		for gun: String in p.on.keys():
			if not p.has(gun, str(p.on[gun])):
				p.on.erase(gun)
	for id: Variant in say.get("seen", []):
		p.fresh.erase(id)
	for id: Variant in say.get("landed", []):
		p.gifts.erase(id)


## The server's word. Others hold on to these dictionaries (KvStory.chests): they're filled again, not replaced.
func _take(s: Dictionary) -> void:
	for k: String in ["kauri", "moti", "mohar", "day", "day_nights", "week"]:
		p.set(k, int(s.get(k, 0)))
	p.week_paid = s.get("week_paid") == true
	for k: String in ["owned", "fresh", "stones"]:
		var all := {}
		for id: Variant in _list(s, k):
			all[str(id)] = 1
		(p.get(k) as Dictionary).clear()
		(p.get(k) as Dictionary).merge(all)
		s[k] = all.keys()
	for k: String in ["dry", "opened", "used"]:
		var all := {}
		for id: Variant in _table(s, k):
			all[str(id)] = int(s[k][id])
		p.set(k, all)
	for k: String in ["on", "woken"]:
		s[k] = _table(s, k)
		p.set(k, (s[k] as Dictionary).duplicate())
	s.gifts = _list(s, "gifts").map(func(id: Variant) -> String: return str(id))
	p.gifts = s.gifts.duplicate()
	p.told_tasks = _list(s, "tasks").filter(func(t: Variant) -> bool: return t is Dictionary and KvPurse.WEEK.has(t.get("id"))).map(func(t: Dictionary) -> Dictionary:
		return {"id": t.id, "got": int(t.get("got", 0)), "need": maxi(int(t.get("need", 1)), 1), "done": t.get("done") == true})
	s.erase("answers")
	state = s
	var said := _table(s, "last")
	if _expects and int(said.get("at", 0)) > _expects.was:
		_expects.last.kauri = int(said.get("kauri", 0))
		_expects.last.moti = int(said.get("moti", 0))
		_expects = {}


static func _list(s: Dictionary, k: String) -> Array:
	return s[k] if s.get(k) is Array else []


static func _table(s: Dictionary, k: String) -> Dictionary:
	return s[k] if s.get(k) is Dictionary else {}


# ---------------------------------------------------------------- over the line

func _process(dt: float) -> void:
	_hello_s += dt
	_next -= dt
	if _expects and _hello and not _busy and _next <= 0.0:          # the game server's word is on its way
		_hello = false
		_next = SOON_S
		if Time.get_unix_time_from_system() - _expects.at > WORD_S:
			_expects = {}
	if _next <= 0.0 and not _busy and (not _hello or waits or _say()):
		sync()


## Says hello, hands over what this phone had, tells all that waits. True: nothing waits any more.
func sync() -> bool:
	if _busy:
		return false
	_busy = true
	var ok := await _sync()
	_busy = false
	_back = SOON_S if ok else minf(_back * 2.0, LATE_S)
	_next = 0.0 if ok else _back
	if lost == ok:
		lost = not ok
	changed.emit()
	return ok


func _sync() -> bool:
	if sign_in.is_valid():
		if not await sign_in.call():
			return false
	elif BackendService.status != BackendService.Status.CONNECTED and not await BackendService.sign_in_dev():
		return false
	if not ask.is_valid() and BackendService.user_id != user:
		_change_user(BackendService.user_id)
	if not _hello:
		var r := await _call("kv_purse_get", {})
		if not r.get("ok", false):
			return false
		if r.data.get("joined") != true:
			var had := _hand_over() if r.data.get("take_over") == true else {}
			if had.is_empty() and r.data.get("take_over") == true:
				return false                         # no room on the phone: later
			r = await _call("kv_purse_take", {"purse": had} if had else {})
			if not r.get("ok", false) or r.data.get("joined") != true:
				return false
		_heard(r.data)
		_hello = true
		_hello_s = 0.0
	while waits or _say():
		var some := waits.slice(0, AT_ONCE)
		var r := await _call("kv_purse_tell", {"orders": some, "say": _say()})
		if not r.get("ok", false):
			return false
		var answers := _table(r.data, "answers")
		var before := waits.size()
		waits = waits.filter(func(o: Dictionary) -> bool: return not answers.has(str(o.nr)))
		_heard(r.data)
		for o: Dictionary in some:
			if answers.get(str(o.nr)) is Dictionary:
				_tell(o.nr, answers[str(o.nr)])
		if some and waits.size() == before:          # it was heard and not understood: try later, not for ever now
			return false
	return true


func _call(what: String, payload: Dictionary) -> Dictionary:
	payload.phone = phone
	var r: Dictionary = await ask.call(what, payload) if ask.is_valid() else await BackendService.call_rpc_ex(what, payload)
	if int(r.get("code", 0)) == 401 and not ask.is_valid():          # signed in for too long
		if not await BackendService.sign_in_dev():
			return {}
		r = await BackendService.call_rpc_ex(what, payload)
	if r.get("ok", false) and not r.get("data") is Dictionary:
		return {}
	return r


func _heard(s: Dictionary) -> void:
	var say := _say()                        # changed here while the call was on its way: it stays, and is said next
	nr = maxi(nr, int(s.get("nr", 0)))       # an old copy of this phone's files must not count from the beginning
	_take(s)
	_lay_over(say)
	keep()


func _tell(of: int, a: Dictionary) -> void:
	_answers[of] = a
	if _shown.has(of):
		for k: String in ["kauri", "moti"]:
			_shown[of][k] = int(a.get(k, 0))
		_shown.erase(of)
	told.emit(of, a)


## Another account on this phone: what waits for the first one waits until it is back.
func _change_user(to: String) -> void:
	if user != "":
		keep()
		_move(file, _of(user))
		if FileAccess.file_exists(_of(to)):
			_move(_of(to), file)
		state = {}
		p.read(p.file)
		_shown = {}
		_answers = {}
		_hello = false
		_read()
	user = to
	keep()


func _of(who: String) -> String:
	return file.get_basename() + "_" + who.md5_text() + ".cfg"


func _move(from: String, to: String) -> void:
	DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))


## Everything this phone had before there was a server. Its name makes sure that it is taken over once.
func _hand_over() -> Dictionary:
	var s := KvStory.kept() if p.file == KvPurse.FILE else KvStory.new()
	if p.id == "":
		p.id = Crypto.new().generate_random_bytes(16).hex_encode()
		if not p.write():                    # without its name on the phone it could be given away twice
			p.id = ""
			return {}
	var n := s.n.duplicate()                 # nights that still wait are told on their own: here they'd count twice
	var arms := s.arms.duplicate()
	var late := 0
	for o: Dictionary in waits:
		if o.do != "night":
			continue
		late += 1
		var d: Dictionary = o.night
		for k: String in ["beaten", "downs", "hits", "blows", "shots", "shots_hit", "heads", "seconds", "coats"]:
			n[k] = maxi(int(n.get(k, 0)) - int(d.get(k, 0)), 0)
		for k: String in ["nights", "survived", "won"]:
			n[k] = maxi(int(n.get(k, 0)) - (1 if k == "nights" or d.get("up") == true and (k == "survived" or d.get("won") == true) else 0), 0)
		for a: String in _table(d, "arms"):
			arms[a] = maxi(int(arms.get(a, 0)) - int(d.arms[a]), 0)
	return {"day": p.day, "day_nights": maxi(p.day_nights - late, 0), "week": p.week, "week_paid": p.week_paid, "week_from": p.week_from, "id": p.id, "kauri": p.kauri, "moti": p.moti, "mohar": p.mohar, "owned": p.owned.keys(), "fresh": p.fresh.keys(), "gifts": p.gifts, "on": p.on, "dry": p.dry, "opened": p.opened,
		"wrecks": p.wrecks, "used": p.used, "woken": p.woken, "stones": p.stones.keys(), "n": n, "arms": arms, "level": s.level, "ring": s.ring, "in_once": s.in_once, "tide": s.tide, "tide_embers": s.tide_embers, "tide_best": s.tide_best, "past": s.past,
		"trail": s.owned.keys()}
