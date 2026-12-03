class_name TutorialProgress
extends RefCounted
## First-night checkpoints (DR-007 AC9 → DR-008): saved on the phone at once, so a crash resumes at the last one,
## and sent to the server when signed in. Step ids are the server's (tutorial.ts).

const PATH := "user://tutorial_progress.cfg"
const STEPS := ["lane_done", "garage_done", "meera_met", "clue_found", "clue_held", "decoded", "boarded", "dawn"]

static var path := PATH


static func done() -> Array:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return []
	return cfg.get_value("night", "done", [])


static func has(step: String) -> bool:
	return step in done()


## Marks `step` (and every earlier step, like the server does) as done.
static func mark(step: String) -> void:
	var at := STEPS.find(step)
	if at < 0:
		return
	var list := done()
	for i in at + 1:
		if not STEPS[i] in list:
			list.append(STEPS[i])
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("night", "done", list)
	cfg.save(path)


static func reset() -> void:
	DirAccess.remove_absolute(path)


## Saves locally and reports to the server (no wait; a failure only means the server learns it next time).
static func report(api, step: String, data: Dictionary = {}) -> void:
	mark(step)
	if api and api.has_method("signed_in") and api.signed_in():
		await api.tutorial_checkpoint(step, data)
