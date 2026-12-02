class_name CaseFileStore
extends RefCounted
## Case Files offline cache (SYS-M7 AC6). A case fetched from Nakama (`case_file_start`) is kept on the phone so it
## can be played against bots with no network. It holds every clue's text but never the answer; Nakama signed it
## (`sig`) so an edited copy is refused on the server anyway. Clues secured offline wait in `pending` until the
## phone is online, then go to `case_file_secure`; accusations always go to the server, so never reconnected =
## no rewards.
##   user://case_files/<case_id>.json = {case: {...}, pending: [clueId], synced: [clueId], status: "open"|"done", at}

const DIR := "user://case_files"
const MAX_KEPT := 20                    ## oldest finished cases are dropped past this

var dir := DIR                          ## tests point this at a temp folder


static func valid_case(c: Variant) -> bool:
	if typeof(c) != TYPE_DICTIONARY:
		return false
	var id := str(c.get("case_id", ""))
	return RegEx.create_from_string("^[A-Za-z0-9_-]{1,64}$").search(id) != null and c.get("clues") is Array \
		and c.get("sheet") is Dictionary and str(c.get("sig", "")) != ""


func _path(case_id: String) -> String:
	return "%s/%s.json" % [dir, case_id]


func save_case(c: Dictionary) -> bool:
	if not valid_case(c):
		return false
	DirAccess.make_dir_recursive_absolute(dir)
	var old := load_entry(str(c.case_id))
	var entry := {"case": c, "pending": old.get("pending", []), "synced": old.get("synced", []),
		"status": old.get("status", "open"), "at": int(Time.get_unix_time_from_system())}
	_write(entry)
	_trim()
	return true


func load_entry(case_id: String) -> Dictionary:
	var f := FileAccess.open(_path(case_id), FileAccess.READ)
	if f == null:
		return {}
	var v: Variant = JSON.parse_string(f.get_as_text())
	return v if typeof(v) == TYPE_DICTIONARY and valid_case(v.get("case")) else {}


func _write(entry: Dictionary) -> void:
	var f := FileAccess.open(_path(str(entry.case.case_id)), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(entry))


## Every cached case, newest first.
func entries() -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for name in d.get_files():
		if name.ends_with(".json"):
			var e := load_entry(name.trim_suffix(".json"))
			if not e.is_empty():
				out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.at) > int(b.at))
	return out


## Clues the player got out with in the bot match (only ids this case really has).
func add_secured(case_id: String, clue_ids: Array) -> Array:
	var e := load_entry(case_id)
	if e.is_empty():
		return []
	var known: Array = (e.case.clues as Array).map(func(c: Dictionary) -> String: return str(c.get("clueId", "")))
	var pending: Array = e.pending
	for id in clue_ids:
		if known.has(str(id)) and not pending.has(str(id)) and not (e.synced as Array).has(str(id)):
			pending.append(str(id))
	e.pending = pending
	_write(e)
	return pending


## Sends waiting clues to Nakama. Returns true when nothing is left to send.
func sync(case_id: String, api) -> bool:
	var e := load_entry(case_id)
	if e.is_empty() or (e.pending as Array).is_empty():
		return true
	var r: Dictionary = await api.case_file_secure(case_id, e.pending)
	if not r.ok:
		return false
	e.synced = (e.synced as Array) + (e.pending as Array)
	e.pending = []
	_write(e)
	return true


func mark_done(case_id: String) -> void:
	var e := load_entry(case_id)
	if not e.is_empty():
		e.status = "done"
		_write(e)


func _trim() -> void:
	var all := entries()
	for i in range(MAX_KEPT, all.size()):
		if str(all[i].status) == "done":
			DirAccess.remove_absolute(_path(str(all[i].case.case_id)))
