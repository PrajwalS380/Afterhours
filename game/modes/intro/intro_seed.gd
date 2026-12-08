class_name IntroSeed
extends RefCounted
## First-launch seed and intro progress on this phone (DR-001 AC8/AC9, DR-002, DR-003 AC7–AC9, L-10).
## • The install seed is 16 hex characters, made once. The server keeps its own (intro_bootstrap) and accepts this
##   one as `local_seed` when it has none, so offline first launches line up later.
## • Seeded details are the same on every replay of one install and differ between installs: the window-frame number
##   (which is ALSO the container number of the first night, DR-009 AC3 — same formula as the server's tutorial.ts:
##   "3-" + (10 + first 8 hex digits % 90)), the SUV colour, the train board and the blackout order.
## • Progress {beat, answered, noticed_number, skipped_at, ts, finished} is saved here and sent with
##   intro_progress_set when signed in. Nothing personal: no names, no device ids.

const SAVE_PATH := "user://intro.cfg"
const SUV_COLOURS := [Color("0c0d10"), Color("1b1e24"), Color("2a0f14"), Color("101c2a")]
const BLOCKS := 8                    ## city blocks in the window view, blacked out one by one

static var path := SAVE_PATH         ## tests use their own file


static func train_boards() -> Array:
	return [UiKit.t("Fort · Slow"), UiKit.t("Harbour Line · Fast"), UiKit.t("Docks · Last train"), UiKit.t("Kalapur Central")]


static func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(path)
	return c


## This install's seed (made and saved on first use).
static func local_seed() -> String:
	var c := _cfg()
	var s := str(c.get_value("intro", "seed", ""))
	if not _valid(s):
		s = Crypto.new().generate_random_bytes(8).hex_encode()
		c.set_value("intro", "seed", s)
		c.save(path)
	return s


## The server's seed wins once it's known (intro_bootstrap), so every phone of one account sees the same details.
static func adopt_server_seed(s: String) -> void:
	if not _valid(s):
		return
	var c := _cfg()
	c.set_value("intro", "seed", s.to_lower())
	c.save(path)


static func _valid(s: String) -> bool:
	return s.length() == 16 and s.is_valid_hex_number()


static func seed_number(s: String) -> int:
	return s.substr(0, 8).hex_to_int() if _valid(s) else 0


## The number scratched into the window frame = the first night's container (DR-009 AC3).
static func container_number(s: String) -> String:
	return "3-%d" % (10 + seed_number(s) % 90)


static func details(s: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number(s)
	var order := range(BLOCKS)
	for i in range(order.size() - 1, 0, -1):         # seeded shuffle
		var j := rng.randi_range(0, i)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	var boards := train_boards()
	return {"window": container_number(s), "suv": SUV_COLOURS[rng.randi() % SUV_COLOURS.size()],
		"train": boards[rng.randi() % boards.size()], "blackout": order}


# ---------------------------------------------------------------- progress

static func progress() -> Dictionary:
	var c := _cfg()
	return {"beat": str(c.get_value("progress", "beat", "")), "answered": bool(c.get_value("progress", "answered", false)),
		"noticed_number": bool(c.get_value("progress", "noticed_number", false)),
		"skipped_at": str(c.get_value("progress", "skipped_at", "")), "ts": int(c.get_value("progress", "ts", 0)),
		"finished": bool(c.get_value("progress", "finished", false))}


static func save_progress(p: Dictionary) -> void:
	var c := _cfg()
	for k in ["beat", "answered", "noticed_number", "skipped_at"]:
		if p.has(k):
			c.set_value("progress", k, p[k])
	c.set_value("progress", "ts", int(Time.get_unix_time_from_system() * 1000.0))
	var finished := bool(c.get_value("progress", "finished", false)) or str(p.get("beat", "")) == "title" \
		or str(p.get("skipped_at", "")) != ""
	c.set_value("progress", "finished", finished)
	c.save(path)


## The full intro plays until it was finished (or skipped) once; after that the 5-second version (DR-003 AC8).
static func should_play_full() -> bool:
	return not bool(_cfg().get_value("progress", "finished", false))


## What intro_progress_set expects.
static func server_payload() -> Dictionary:
	var p := progress()
	return {"beat": p.beat, "answered": p.answered, "noticed_number": p.noticed_number, "skipped_at": p.skipped_at,
		"client_ts": p.ts}


## Device profile for intro_bootstrap: only the allowed, non-personal fields (DR-002 AC2).
static func device_profile() -> Dictionary:
	var ram := float(OS.get_memory_info().get("physical", 0)) / (1024.0 * 1024.0 * 1024.0)
	var gpu: String = ["low", "mid", "high"][int(Graphics.detected)]
	var size := DisplayServer.screen_get_size()
	var android := 0
	if OS.get_name() == "Android":
		android = int(str(OS.get_version()).get_slice(".", 0))
	return {"gpu_tier": gpu, "ram_gb": snappedf(ram, 0.5), "android": android, "screen_w": size.x, "screen_h": size.y,
		"phone_lang": OS.get_locale_language()}
