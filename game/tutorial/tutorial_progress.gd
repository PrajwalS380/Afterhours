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


## ACC-003 AC3: the first night played as a guest (no account or no network yet) moves to the account at sign-in.
## Sends the furthest step done on this phone when the server is behind (the server treats a later step as all the
## earlier ones, and gives the one-time first-night rewards only once per account and device, D-1134). Returns the
## step sent, or "" when there was nothing to send.
static func sync_to_account(api) -> String:
	if replay or api == null or not api.has_method("tutorial_state"):
		return ""
	var local := done()
	var furthest := ""
	for step in STEPS:
		if step in local:
			furthest = step
	if furthest == "":
		return ""
	var r: Dictionary = await api.tutorial_state()
	if not r.get("ok", false) or typeof(r.get("data")) != TYPE_DICTIONARY:
		return ""
	var on_server: Array = r.data.get("done", []) if r.data.get("done") is Array else []
	if furthest in on_server:
		return ""
	var sent: Dictionary = await api.tutorial_checkpoint(furthest, {})
	return furthest if sent.get("ok", false) else ""

