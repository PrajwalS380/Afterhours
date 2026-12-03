class_name TutorialProgress
extends RefCounted
## First-night checkpoints (DR-007 AC9 → DR-008): saved on the phone at once, so a crash resumes at the last one,
## and sent to the server when signed in. Step ids are the server's (tutorial.ts).

const PATH := "user://tutorial_progress.cfg"
const STEPS := ["lane_done", "garage_done", "meera_met", "clue_found", "clue_held", "decoded", "boarded", "dawn"]

static var path := PATH
static var replay := false             ## the hideout's "Night zero" replay (DR-009 AC12): no rewards, progress kept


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


const LANE_GARAGE := "res://game/tutorial/lane_garage.tscn"
const DOCKS := "res://game/tutorial/docks_night.tscn"
const LOBBY := "res://game/scenes/boot/boot.tscn"


## Where the first night carries on from: the lane until the garage is done, the docks until dawn, then the lobby.
static func next_scene() -> String:
	if not has("garage_done"):
		return LANE_GARAGE
	return DOCKS if not has("dawn") else LOBBY


## Started on this phone but not finished (a crash or the app was closed): boot sends the player back in.
static func in_progress() -> bool:
	var d := done()
	return not d.is_empty() and not "dawn" in d


static func reset() -> void:
	DirAccess.remove_absolute(path)


## Saves locally and reports to the server (no wait; a failure only means the server learns it next time).
static func report(api, step: String, data: Dictionary = {}) -> void:
	mark(step)
	if api and api.has_method("signed_in") and api.signed_in():
		await api.tutorial_checkpoint(step, data)
