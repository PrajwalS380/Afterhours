class_name BusinessLoop
extends RefCounted
## One loop at a business, as rules without UI (DR-070 part 2, D-1125). Five mini-games cover every kind's two loops:
##   fix      walk to each fault (on the car, or at a machine), pick the right tool; a wrong tool costs time
##   collect  hold USE at each marked spot (shelves, the van, the store room) before the clock runs out
##   deliver  take the order at the counter, carry it across the street to the corner in time
##   match    three customers each ask for a look; pick the cut, colour and trim they asked for
##   round    walk the checkpoints in order and hold USE at each
## The city decides the pay; this only says when the work is done. `said` carries what to show.

signal said(text: String, kind: String)

const C := preload("res://game/business/business_config.gd")

var kind := ""
var loop := ""
var game := ""                     ## fix / collect / deliver / match / round
var t := 0.0                       ## seconds working (wrong tools add to it)
var limit := 0.0                   ## 0 = no clock
var done := false
var failed := false
var step := 0
## fix: [[fault id, text, tool]]; collect: [Vector3]; round: [Vector3]; match: [{cut, colour, trim}]
var items: Array = []
var got: Array = []                ## collect: the spots already done (indices)
var carrying := false              ## deliver: the order is in my hands
var hold := 0.0                    ## the current hold's progress (s)
var picks := {}                    ## match: this customer's picks so far
var rng := RandomNumberGenerator.new()


func setup(kind_id: String, loop_id: String, seed_value: int) -> void:
	kind = kind_id
	loop = loop_id
	game = str(C.LOOPS.get(kind, {}).get(loop, ""))
	rng.seed = seed_value
	match game:
		"fix":
			var pool: Array = (C.FIX_FAULTS.get(kind, C.FIX_FAULTS.garage) as Array).duplicate()
			_shuffle(pool)
			items = pool.slice(0, C.FIX_COUNT)
			limit = 0.0
		"collect":
			var pool: Array = C.COLLECT_SPOTS.duplicate()
			_shuffle(pool)
			items = pool.slice(0, C.COLLECT_COUNT)
			limit = C.COLLECT_TIME
		"deliver":
			limit = C.DELIVER_TIME
		"match":
			for i in C.MATCH_CUSTOMERS:
				var want := {}
				for part in C.MATCH_PARTS:
					want[part] = (C.MATCH_PARTS[part] as Array)[rng.randi() % (C.MATCH_PARTS[part] as Array).size()]
				items.append(want)
		"round":
			items = C.ROUND.duplicate()


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp


func time_left() -> float:
	return maxf(0.0, limit - t) if limit > 0.0 else -1.0


static func near(a: Vector3, b: Vector3, r := C.SPOT_R) -> bool:
	var d := a - b
	d.y = 0.0
	return d.length() <= r


## Every frame: the clock, and arriving at the corner with a delivery.
func tick(dt: float, at: Vector3) -> void:
	if done or failed:
		return
	t += dt
	if limit > 0.0 and t >= limit:
		failed = true
		said.emit(UiKit.t("Out of time. The customer gave up."), "bad")
		return
	if game == "deliver" and carrying and near(at, C.DROP, 1.8):
		_finish(UiKit.t("Delivered. The customer signs for it."))


## Where the work is right now (for the marker and the arrow).
func target() -> Vector3:
	match game:
		"fix": return C.FIX_SPOTS.get(str(items[step][0]), C.COUNTER) if step < items.size() else C.COUNTER
		"collect":
			for i in items.size():
				if not got.has(i):
					return items[i]
			return C.COUNTER
		"deliver": return C.DROP if carrying else C.COUNTER
		"match": return C.COUNTER
		"round": return items[step] if step < items.size() else C.COUNTER
	return C.COUNTER


## Every spot still to visit (collect shows all of them).
func targets() -> Array:
	if game == "collect":
		var out: Array = []
		for i in items.size():
			if not got.has(i):
				out.append(items[i])
		return out
	return [target()]


## The task in one line (also used by tests).
func task_line() -> String:
	if done:
		return UiKit.t("Done. The customer is paying.")
	if failed:
		return UiKit.t("This one's lost.")
	match game:
		"fix": return UiKit.t("Fault %d of %d: %s. Pick the right tool there.") % [step + 1, items.size(), UiKit.t(str(items[step][1]))]
		"collect": return UiKit.t("Collect: %d of %d. Hold USE at each marked spot.") % [got.size(), items.size()]
		"deliver": return UiKit.t("Carry the order across the street to the corner.") if carrying else UiKit.t("Take the order from the counter.")
		"match":
			var w: Dictionary = items[step]
			return UiKit.t("Customer %d of %d wants: %s, %s, %s.") % [step + 1, items.size(), UiKit.t(str(w.cut)), UiKit.t(str(w.colour)), UiKit.t(str(w.trim))]
		"round": return UiKit.t("Checkpoint %d of %d. Hold USE there.") % [step + 1, items.size()]
	return ""


## What USE does where I stand ("" = nothing here).
func use_label(at: Vector3) -> String:
	if done or failed:
		return ""
	match game:
		"fix": return UiKit.t("FIX") if near(at, target()) else ""
		"collect": return UiKit.t("TAKE") if _collect_here(at) >= 0 else ""
		"deliver": return UiKit.t("TAKE") if not carrying and near(at, C.COUNTER) else ""
		"match": return UiKit.t("SERVE") if near(at, C.COUNTER) else ""
		"round": return UiKit.t("CHECK") if near(at, target()) else ""
	return ""


func _collect_here(at: Vector3) -> int:
	for i in items.size():
		if not got.has(i) and near(at, items[i]):
			return i
	return -1


## USE pressed once: what needs a panel says so ("tools" / "rack"); the rest happens here.
func use(at: Vector3) -> String:
	if done or failed:
		return ""
	match game:
		"fix":
			return "tools" if near(at, target()) else ""
		"deliver":
			if not carrying and near(at, C.COUNTER):
				carrying = true
				said.emit(UiKit.t("Order in hand. The corner across the street, quick."), "info")
		"match":
			return "rack" if near(at, C.COUNTER) else ""
	return ""


## USE held (collect and round): true when this hold completed a spot.
func use_held(dt: float, at: Vector3) -> bool:
	if done or failed:
		return false
	if game == "collect":
		var i := _collect_here(at)
		if i < 0:
			hold = 0.0
			return false
		hold += dt
		if hold >= C.COLLECT_HOLD:
			hold = 0.0
			got.append(i)
			if got.size() >= items.size():
				_finish(UiKit.t("All collected. Back to work."))
			else:
				said.emit(UiKit.t("Got it. %d to go.") % (items.size() - got.size()), "good")
			return true
	elif game == "round":
		if not near(at, target()):
			hold = 0.0
			return false
		hold += dt
		if hold >= C.ROUND_HOLD:
			hold = 0.0
			step += 1
			if step >= items.size():
				_finish(UiKit.t("Round done. All quiet."))
			else:
				said.emit(UiKit.t("Checked. Next checkpoint."), "good")
			return true
	return false


func use_released() -> void:
	hold = 0.0


func hold_need() -> float:
	return C.COLLECT_HOLD if game == "collect" else (C.ROUND_HOLD if game == "round" else 0.0)


## The tools on the bench, in a fixed order (fix).
func tool_choices() -> Array:
	var out: Array = []
	for f in C.FIX_FAULTS.get(kind, C.FIX_FAULTS.garage):
		if not out.has(f[2]):
			out.append(f[2])
	return out


## Fix: try a tool on the current fault.
func pick_tool(tool: String) -> bool:
	if game != "fix" or done or failed:
		return false
	if tool != str(items[step][2]):
		t += C.FIX_WRONG_S
		said.emit(UiKit.t("Wrong tool. That cost you time."), "bad")
		return false
	step += 1
	if step >= items.size():
		_finish(UiKit.t("Fixed. It runs like new."))
	else:
		said.emit(UiKit.t("Fixed. Next fault."), "good")
	return true


## Match: pick one piece; when all three parts are picked the customer checks them.
func pick(part: String, value: String) -> String:
	if game != "match" or done or failed:
		return ""
	picks[part] = value
	if picks.size() < C.MATCH_PARTS.size():
		return "picked"
	var want: Dictionary = items[step]
	var ok := true
	for p in C.MATCH_PARTS:
		if str(picks[p]) != str(want[p]):
			ok = false
	picks = {}
	if not ok:
		t += C.FIX_WRONG_S
		said.emit(UiKit.t("Not what they asked for. Try again."), "bad")
		return "wrong"
	step += 1
	if step >= items.size():
		_finish(UiKit.t("Every customer leaves happy."))
	else:
		said.emit(UiKit.t("Wrapped and paid. Next customer."), "good")
	return "right"


func _finish(text: String) -> void:
	done = true
	said.emit(text, "good")
