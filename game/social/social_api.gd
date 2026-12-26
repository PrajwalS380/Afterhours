class_name SocialApi
extends RefCounted
## The app's door to the social server functions Agent B built (server/src/social/, docs/team/).
## Every call returns {ok: true, data: …} or {ok: false, error: "readable message"}; screens show the error.
## Screens take an object with these same methods, so tests can pass a fake instead.

const VIBES := ["chill", "tryhard", "night owl", "talker"]
const VISIBILITY := ["everyone", "connections", "nobody"]
const REQUESTS_FROM := ["everyone", "played_with", "nobody"]
const REPORT_CATEGORIES := ["harassment", "sexual_content", "hate", "scam", "underage", "cheating", "impersonation", "other"]


func signed_in() -> bool:
	return BackendService.status == BackendService.Status.CONNECTED and BackendService.session_token != ""


# ---------------------------------------------------------------- account gate (ACC-004/005)

func account_status() -> Dictionary:
	return await _rpc("account_status")


func age_confirm(dob: String) -> Dictionary:
	return await _rpc("age_confirm", {"dob": dob})


## `versions` comes from account_status (the documents shown to the player).
func consent_set(versions: Dictionary, analytics: bool, marketing: bool) -> Dictionary:
	return await _rpc("consent_set", {"terms": versions.get("terms", ""), "privacy": versions.get("privacy", ""),
		"guidelines": versions.get("guidelines", ""), "analytics": analytics, "marketing": marketing})


# ---------------------------------------------------------------- profile (PRO-001/005/007, ACC-006)

func profile_get(user_id := "") -> Dictionary:
	return await _rpc("profile_get", {} if user_id == "" else {"user_id": user_id})


## PRO-008: {earned: [{id, at}], shown: [ids], frame, frames_owned: [ids]}
func badges_list() -> Dictionary:
	return await _rpc("badges_list")


func profile_update(fields: Dictionary) -> Dictionary:
	return await _rpc("profile_update", fields)


func username_check(name: String) -> Dictionary:
	return await _rpc("username_check", {"name": name})


func username_set(name: String) -> Dictionary:
	return await _rpc("username_set", {"name": name})


func privacy_set(fields: Dictionary) -> Dictionary:
	return await _rpc("privacy_set", fields)


## ACC-009: removes the account and its social data for good. Needs the exact word DELETE.
func account_delete() -> Dictionary:
	return await _rpc("account_delete", {"confirm": "DELETE"})


func presence_update(status: String) -> Dictionary:
	return await _rpc("presence_update", {"status": status})


# ---------------------------------------------------------------- connections (CON-004…008) and recent (CON-007)

func connection_request(target: String, match_id := "") -> Dictionary:
	return await _rpc("connection_request", {"target": target} if match_id == "" else {"target": target, "match_id": match_id})


func connection_respond(request_id: String, accept: bool) -> Dictionary:
	return await _rpc("connection_respond", {"request_id": request_id, "accept": accept})


func connection_list() -> Dictionary:
	return await _rpc("connection_list")


func connection_requests_incoming() -> Dictionary:
	return await _rpc("connection_requests_incoming")


func connection_remove(target: String) -> Dictionary:
	return await _rpc("connection_remove", {"target": target})


func recently_played() -> Dictionary:
	return await _rpc("recently_played")


# ---------------------------------------------------------------- notifications (HUB-005, Agent B's B-7)

func notifications_list() -> Dictionary:
	return await _rpc("notifications_list")


func notifications_read_all() -> Dictionary:
	return await _rpc("notifications_read", {"all": true})


# ---------------------------------------------------------------- progress (PRG-001/008, Agent B's B-8)

## {xp, level, rank, level_xp, next_level_xp, matches} — the hidden skill rating is never sent.
func progress_get() -> Dictionary:
	return await _rpc("progress_get")


func match_history(user_id := "", before := "") -> Dictionary:
	var payload := {}
	if user_id != "":
		payload["user_id"] = user_id
	if before != "":
		payload["before"] = before
	return await _rpc("match_history", payload)


# ---------------------------------------------------------------- vouches (TRU-001, Agent B's B-4)

const VOUCHES := ["great_teammate", "clutch", "respectful", "good_comms", "funny"]
const VOUCH_LABELS := {"great_teammate": "Great teammate", "clutch": "Clutch", "respectful": "Respectful",
	"good_comms": "Good comms", "funny": "Funny"}


func vouch_give(target: String, match_id: String, category: String) -> Dictionary:
	return await _rpc("vouch_give", {"target": target, "match_id": match_id, "category": category})


# ---------------------------------------------------------------- chat (PHN-002, Agent B's B-6)

func chat_send(to: String, text: String) -> Dictionary:
	return await _rpc("chat_send", {"to": to, "text": text})


## Newest last, 50 per page; `before` = id of the oldest message already shown (older page). Marks the thread read.
func chat_history(with_user: String, before := "") -> Dictionary:
	return await _rpc("chat_history", {"with": with_user} if before == "" else {"with": with_user, "before": before})


func chat_threads() -> Dictionary:
	return await _rpc("chat_threads")


# ---------------------------------------------------------------- safety (SAF-001/002/003)

## B-36: end any date/call with them, block them and file an urgent report, in one step. Returns help lines.
func i_feel_unsafe(with_id: String, context: String) -> Dictionary:
	return await _rpc("i_feel_unsafe", {"with": with_id, "context": context})


## SAF-015: the helplines (remote config `help_lines`).
func help_info() -> Dictionary:
	return await _rpc("help_info")


func block(target: String) -> Dictionary:
	return await _rpc("block_player", {"target": target})


func unblock(target: String) -> Dictionary:
	return await _rpc("unblock_player", {"target": target})


## SAF-002: mute hides their chat (not pings); they are never told. Use MuteList so every screen agrees.
func mute(target: String) -> Dictionary:
	return await _rpc("mute_player", {"target": target})


func unmute(target: String) -> Dictionary:
	return await _rpc("unmute_player", {"target": target})


## In a match the app only knows the player's username.
func mute_name(name: String) -> Dictionary:
	return await _rpc("mute_player", {"name": name})


func unmute_name(name: String) -> Dictionary:
	return await _rpc("unmute_player", {"name": name})


## {ids, names}
func list_mutes() -> Dictionary:
	return await _rpc("list_mutes")


func report(target: String, category: String, note := "", match_id := "") -> Dictionary:
	return await _rpc("report_player", {"target": target, "category": category, "note": note, "match_id": match_id})


# ---------------------------------------------------------------- dates (Agent B's B-14)

## `at` = when, in ms since 1970 (0 = now); up to 7 days ahead.
func date_invite(to: String, spot: String, at := 0, theme := "") -> Dictionary:
	var body := {"to": to, "spot": spot}
	if at > 0:
		body["at"] = at
	if theme != "":
		body["theme"] = theme   # ECO-008: the server keeps it only if I own it (B-43)
	return await _rpc("date_invite", body)


func date_respond(invite_id: String, accept: bool) -> Dictionary:
	return await _rpc("date_respond", {"invite_id": invite_id, "accept": accept})


func date_list() -> Dictionary:
	return await _rpc("date_list")


## Either person, any time, no reason needed. Optional report {category, note} and block.
func date_end(date_id: String, report := {}, block := false) -> Dictionary:
	var payload := {"date_id": date_id}
	if not report.is_empty():
		payload.report = report
	if block:
		payload.block = true
	return await _rpc("date_end", payload)


## Date room (B-35): both phones see the same card, turns and answers. Join is also the heartbeat.
func date_room_join(date_id: String) -> Dictionary:
	return await _rpc("date_room_join", {"date_id": date_id})


func date_room_next(date_id: String) -> Dictionary:
	return await _rpc("date_room_next", {"date_id": date_id})


func date_room_answer(date_id: String, choice: int) -> Dictionary:
	return await _rpc("date_room_answer", {"date_id": date_id, "choice": choice})


## The rooftop (DATE-002): where I am ({x, z, yaw, pose, emote}); the room comes back with them_at.
func date_room_move(date_id: String, spot: Dictionary) -> Dictionary:
	var payload := spot.duplicate()
	payload["date_id"] = date_id
	return await _rpc("date_room_move", payload)


## Personal space (HUB-004): true lets my date come inside my 1 m boundary (off by default).
func date_room_space(date_id: String, let_close: bool) -> Dictionary:
	return await _rpc("date_room_space", {"date_id": date_id, "let_close": let_close})


## Photo mode (DATE-008): take a photo of us both from this camera ({x, y, z, yaw, pitch}) with a filter; the other
## person is asked whether to keep it.
func date_room_photo(date_id: String, filter: String, cam: Dictionary) -> Dictionary:
	return await _rpc("date_room_photo", {"date_id": date_id, "filter": filter, "cam": cam})


func date_room_photo_answer(date_id: String, id: String, keep: bool) -> Dictionary:
	return await _rpc("date_room_photo_answer", {"date_id": date_id, "id": id, "keep": keep})


## Duo date challenges (DATE-005): kind "escape" | "cans" | "lights"; act with {answer} / {hits} / {cell}.
func date_challenge_start(date_id: String, kind: String) -> Dictionary:
	return await _rpc("date_challenge_start", {"date_id": date_id, "kind": kind})


func date_challenge_act(date_id: String, act: Dictionary) -> Dictionary:
	var payload := act.duplicate()
	payload["date_id"] = date_id
	return await _rpc("date_challenge_act", payload)


func date_challenge_quit(date_id: String) -> Dictionary:
	return await _rpc("date_challenge_quit", {"date_id": date_id})


## Gentle interactions (DATE-007): my switch. Paired emotes play only while both people have it on.
func date_room_gentle(date_id: String, on: bool) -> Dictionary:
	return await _rpc("date_room_gentle", {"date_id": date_id, "on": on})


func date_prompts(date_id: String) -> Dictionary:
	return await _rpc("date_prompts", {"date_id": date_id})


# ---------------------------------------------------------------- Slow Reveal + numbers (Agent B's B-13)

func identity_set(first_name: String) -> Dictionary:
	return await _rpc("identity_set", {"first_name": first_name})


func reveal_get(with_user: String) -> Dictionary:
	return await _rpc("reveal_get", {"with": with_user})


func reveal_set(with_user: String, level: int) -> Dictionary:
	return await _rpc("reveal_set", {"with": with_user, "level": level})


func numbers_request(with_user: String) -> Dictionary:
	return await _rpc("numbers_request", {"with": with_user})


func numbers_respond(with_user: String, accept: bool) -> Dictionary:
	return await _rpc("numbers_respond", {"with": with_user, "accept": accept})


## `confirm` must be true: the player ticked "I understand this can't be taken back".
func numbers_share(with_user: String, number: String, confirm: bool) -> Dictionary:
	return await _rpc("numbers_share", {"with": with_user, "number": number, "confirm": confirm})


func numbers_hide(with_user: String) -> Dictionary:
	return await _rpc("numbers_hide", {"with": with_user})


# ---------------------------------------------------------------- crews (Agent B's B-16)

func crew_get(crew_id := "") -> Dictionary:
	return await _rpc("crew_get", {"crew_id": crew_id} if crew_id != "" else {})


func crew_create(name: String, join: String) -> Dictionary:
	return await _rpc("crew_create", {"name": name, "join": join})


func crew_join(crew_id: String) -> Dictionary:
	return await _rpc("crew_join", {"crew_id": crew_id})


func crew_leave() -> Dictionary:
	return await _rpc("crew_leave")


func crew_requests() -> Dictionary:
	return await _rpc("crew_requests")


func crew_request_respond(user_id: String, accept: bool) -> Dictionary:
	return await _rpc("crew_request_respond", {"user": user_id, "accept": accept})


func crew_invite(target: String) -> Dictionary:
	return await _rpc("crew_invite", {"target": target})


func crew_invite_respond(crew_id: String, accept: bool) -> Dictionary:
	return await _rpc("crew_invite_respond", {"crew_id": crew_id, "accept": accept})


func crew_kick(user_id: String) -> Dictionary:
	return await _rpc("crew_kick", {"user": user_id})


func crew_role(user_id: String, role: String) -> Dictionary:
	return await _rpc("crew_role", {"user": user_id, "role": role})


func crew_chat_send(text: String) -> Dictionary:
	return await _rpc("crew_chat_send", {"text": text})


func crew_chat_history(before := 0) -> Dictionary:
	return await _rpc("crew_chat_history", {"before": before} if before > 0 else {})


# ---------------------------------------------------------------- crew offers and the trial job (DR-014, D-1049)

## "off" | "played_with" | "open"
func crew_offers_pref(offers: String) -> Dictionary:
	return await _rpc("crew_offers_pref", {"offers": offers})


func crew_recruit_list() -> Dictionary:
	return await _rpc("crew_recruit_list")


func crew_offer_send(target: String, pitch: String) -> Dictionary:
	return await _rpc("crew_offer_send", {"target": target, "pitch": pitch})


func crew_offers_list() -> Dictionary:
	return await _rpc("crew_offers_list")


func crew_offer_respond(offer_id: String, accept: bool) -> Dictionary:
	return await _rpc("crew_offer_respond", {"offer_id": offer_id, "accept": accept})


## The player decides for themself; a leader / officer passes the trial member's `user`.
func crew_trial_decide(keep: bool, user := "") -> Dictionary:
	return await _rpc("crew_trial_decide", {"keep": keep, "user": user} if user != "" else {"keep": keep})

# ---------------------------------------------------------------- crew bank (DR-018, D-1051) — in-game money only

func crew_bank_get(world_id: String) -> Dictionary:
	return await _rpc("crew_bank_get", {"world_id": world_id})


func crew_bank_withdraw(world_id: String, amount: int, dirty := false) -> Dictionary:
	return await _rpc("crew_bank_withdraw", {"world_id": world_id, "amount": amount, "dirty": dirty})


func crew_bank_approve(world_id: String, request_id: String) -> Dictionary:
	return await _rpc("crew_bank_approve", {"world_id": world_id, "request_id": request_id})


## rule: "equal" | "role" | "contribution"; bank_pct 0–100 stays in the bank first
func crew_split_set(world_id: String, rule: String, bank_pct: int) -> Dictionary:
	return await _rpc("crew_split_set", {"world_id": world_id, "rule": rule, "bank_pct": bank_pct})


func crew_bank_freeze(world_id: String, user_id: String, frozen: bool) -> Dictionary:
	return await _rpc("crew_bank_freeze", {"world_id": world_id, "user": user_id, "frozen": frozen})


func crew_upgrade_buy(world_id: String, upgrade: String) -> Dictionary:
	return await _rpc("crew_upgrade_buy", {"world_id": world_id, "upgrade": upgrade})

# ---------------------------------------------------------------- the night clock (DR-049, Agent B's night.ts)

## {night, prime, city_time, phase: {id, price, police, reward, heat}, starts_at, ends_at, midnight: {at, ...},
## now, next: {id, at}}. All times are the server's (ms).
func night_state(world_id: String) -> Dictionary:
	return await _rpc("night_state", {"world_id": world_id})


## SYS-C4: the weather in a region now: {type, effects, slot, changes_at, next_type}.
func weather_now(world_id: String, region: String) -> Dictionary:
	return await _rpc("weather_now", {"world_id": world_id, "region": region})


## HUB-005 / PHN-009 (B-37): push notifications. push_get → {enabled, phones, available}.
func push_get() -> Dictionary:
	return await _rpc("push_get", {})


func push_settings(enabled: bool) -> Dictionary:
	return await _rpc("push_settings", {"enabled": enabled})


func push_register(token: String) -> Dictionary:
	return await _rpc("push_register", {"token": token, "platform": "android"})


func push_unregister(token: String) -> Dictionary:
	return await _rpc("push_unregister", {"token": token})


## AVA-008 (D-1181): saved outfits {slots: {combat, date, crew}} ("" = empty); a slot holds a whole look's code.
func outfit_slots_get() -> Dictionary:
	return await _rpc("outfit_slots_get", {})


func outfit_slot_save(slot: String, code: String) -> Dictionary:
	return await _rpc("outfit_slot_save", {"slot": slot, "code": code})


## ECO-011: your purchases, newest first: {purchases: [{at, kind, item_id, item, coins, refunded, amount?, currency?}], cursor}.
func purchases_list(cursor: String = "") -> Dictionary:
	return await _rpc("purchases_list", {"cursor": cursor})


## CRW-004: your crew's XP, level, this week's crew challenges and banners won ({crew_id: ""} when not in a crew).
func crew_progress_get() -> Dictionary:
	return await _rpc("crew_progress_get", {})


## ECO-003 (D-1186): the coin packs on sale ({enabled: false} while buying coins is switched off).
func coin_packs_get() -> Dictionary:
	return await _rpc("coin_packs_get", {})


## ECO-003: the server checks a Google Play receipt and adds the pack's coins once.
func coin_pack_verify(receipt: String, price_micros: int, currency: String) -> Dictionary:
	return await _rpc("coin_pack_verify", {"receipt": receipt, "price_micros": price_micros, "currency": currency})


## SYS-C1: the Drift's current step (one read is enough to jump to it after a reconnect): {status, step, step_id,
## kind, started_at, step_at, next_at, collapsed, phase, server_time}.
func drift_state(world_id: String) -> Dictionary:
	return await _rpc("drift_state", {"world_id": world_id})


## SYS-C1 AC4: the Drift for someone who missed it: {status, steps: [{id, kind, district, at}], collapsed, i_was_there,
## where, arrival_scene}.
func drift_recap(world_id: String) -> Dictionary:
	return await _rpc("drift_recap", {"world_id": world_id})


## SYS-C4: kind "short" (next 2 in-game hours) or "long" (next 2 nights): {kind, accuracy, slots: [...]}.
func weather_forecast(world_id: String, region: String, kind := "short") -> Dictionary:
	return await _rpc("weather_forecast", {"world_id": world_id, "region": region, "kind": kind})


## Tonight's facts for the 8 PM radio: {night, prime, narrator, weather, my_heat, bounties_open, bounty_on_you,
## midnight_at}. Never the midnight event's type (that's announced at 11:58).
func night_briefing(world_id: String) -> Dictionary:
	return await _rpc("night_briefing", {"world_id": world_id})


## Tonight's 3 contracts (DR-051): {contracts: [{id, kind, district, pay, minutes, risk, lives}], done_today, crew_job_pay}.
func night_contracts(world_id: String) -> Dictionary:
	return await _rpc("night_contracts", {"world_id": world_id})


## Starts one: {token, contract}. The game server reports the result; the phone never pays itself.
func night_contract_start(world_id: String, contract_id: String) -> Dictionary:
	return await _rpc("night_contract_start", {"world_id": world_id, "contract_id": contract_id})


## Books a game server for a started contract (D-1085): {match: {host, port, token, cert, ticket, mode, kind}} or
## {queued: true} while every server is busy. The game server reports the result and the city pays from that.
func night_contract_play(world_id: String, token: String) -> Dictionary:
	return await _rpc("night_contract_play", {"world_id": world_id, "token": token})


## The Last Run (D-1086): {night, active, from_at, siren_at, now, caches: [{id, district, spot, taken}],
## crew: {opened, max}, key: {have}, courier: {stopped}}. Caches only from 3:00 city time.
func night_lastrun(world_id: String) -> Dictionary:
	return await _rpc("night_lastrun", {"world_id": world_id})


## The World's heist targets: [{target, name, security, ready, cooldown_until, vault, entries}] (DR-055/DR-056).
## The weekly Siege of the Fort (DR-021, D-1109): the week, the holder and its flag colour, sign-ups, my side and order.
func siege_board(world_id: String) -> Dictionary:
	return await _rpc("siege_board", {"world_id": world_id})


## "siege_signup" | "siege_withdraw" | "siege_ally_accept" (leaders and officers; the server checks).
func siege_action(action: String, world_id: String) -> Dictionary:
	return await _rpc(action, {"world_id": world_id})


## The side's shopping list on the preparation day, paid from the crew bank (caps checked on the server).
func siege_order(world_id: String, order: Dictionary) -> Dictionary:
	return await _rpc("siege_order", {"world_id": world_id, "order": order})


## The holder's leader: fill empty defender seats with bots (AC8).
func siege_bots(world_id: String, on: bool) -> Dictionary:
	return await _rpc("siege_bots", {"world_id": world_id, "on": on})


## This week's siege is live: the siege server to join ({match: {host, port, token, cert, ticket, mode}} or {queued}).
func siege_play(world_id: String) -> Dictionary:
	return await _rpc("siege_play", {"world_id": world_id})


## War sieges on an enemy HQ (DR-052, D-1113): my crew's wars, booking, the card, orders, bots, joining.
func war_siege_list(world_id: String) -> Dictionary:
	return await _rpc("war_siege_list", {"world_id": world_id})


func war_siege_book(world_id: String, war_id: String, at: int) -> Dictionary:
	return await _rpc("war_siege_book", {"world_id": world_id, "war_id": war_id, "at": at})


func war_siege_board(world_id: String, war_id: String) -> Dictionary:
	return await _rpc("war_siege_board", {"world_id": world_id, "war_id": war_id})


func war_siege_order(world_id: String, war_id: String, order: Dictionary) -> Dictionary:
	return await _rpc("war_siege_order", {"world_id": world_id, "war_id": war_id, "order": order})


func war_siege_bots(world_id: String, war_id: String, on: bool) -> Dictionary:
	return await _rpc("war_siege_bots", {"world_id": world_id, "war_id": war_id, "on": on})


func war_siege_play(world_id: String, war_id: String) -> Dictionary:
	return await _rpc("war_siege_play", {"world_id": world_id, "war_id": war_id})


func heist_targets(world_id: String) -> Dictionary:
	return await _rpc("heist_targets", {"world_id": world_id})


## The crew's scouting and plan board on a target (D-1092): nights, findings, which plans are open, the chosen one.
## Police life (DR-058, D-1096): {life_active, academy, on_duty, rank, title, tools, can_go_on_duty, why}.
func police_status(world_id: String) -> Dictionary:
	return await _rpc("police_status", {"world_id": world_id})


## The academy night was finished on this phone (training only: no pay, no XP).
func police_academy_pass(world_id: String) -> Dictionary:
	return await _rpc("police_academy_pass", {"world_id": world_id})


func police_duty_set(world_id: String, on: bool) -> Dictionary:
	return await _rpc("police_duty_set", {"world_id": world_id, "on": on})


## A crime scene from the radio (DR-058 AC6, D-1097): {token, items: [{id, type}], weather}; never who they point to.
func crime_scene_open(world_id: String, scene: String) -> Dictionary:
	return await _rpc("crime_scene_open", {"world_id": world_id, "scene": scene})


## The bagged items and how carefully ([{id, care 0.1–1}]); the city applies them to its own quality.
func crime_scene_bag(world_id: String, token: String, items: Array) -> Dictionary:
	return await _rpc("crime_scene_bag", {"world_id": world_id, "token": token, "items": items})


## Answers a radio call on a game server (D-1099): {match: {host, port, token, cert, ticket, mode}} or {queued: true}.
func police_answer(world_id: String, call_id: String) -> Dictionary:
	return await _rpc("police_answer", {"world_id": world_id, "call": call_id})


## The dispatch radio, on duty only: {calls: [{id, kind, district, at, priority, from}], on_duty_count}.
func police_calls(world_id: String) -> Dictionary:
	return await _rpc("police_calls", {"world_id": world_id})


func heist_scout_board(world_id: String, target: String) -> Dictionary:
	return await _rpc("heist_scout_board", {"world_id": world_id, "target": target})


## Starts a scouting run tonight: {token, layout (no twists), night, nights_used}.
func heist_scout_start(world_id: String, target: String) -> Dictionary:
	return await _rpc("heist_scout_start", {"world_id": world_id, "target": target})


## Ends a scouting run with what was photographed; returns the board.
func heist_scout_finish(world_id: String, target: String, token: String, found: Dictionary, caught: bool) -> Dictionary:
	return await _rpc("heist_scout_finish", {"world_id": world_id, "target": target, "token": token, "found": found, "caught": caught})


## Pays a worker (a fixed price shown first) to leave a staff uniform: the smart plan opens. Returns the board.
func heist_scout_bribe(world_id: String, target: String) -> Dictionary:
	return await _rpc("heist_scout_bribe", {"world_id": world_id, "target": target})


## The crew's plan for the job (only an open one). Returns the board.
func heist_plan_set(world_id: String, target: String, plan: String) -> Dictionary:
	return await _rpc("heist_plan_set", {"world_id": world_id, "target": target, "plan": plan})


## Books a game server for your crew's heist on a target: {match: {...}} or {queued: true} (D-1091).
func heist_play(world_id: String, target: String) -> Dictionary:
	return await _rpc("heist_play", {"world_id": world_id, "target": target})


## My sentence in a World (DR-062): {in_jail, until, remaining_s, minutes, fine_to_skip, work_off_left_min}.
func sentence_get(world_id: String) -> Dictionary:
	return await _rpc("sentence_get", {"world_id": world_id})


## Pays 1.5× the court fine instead of serving the time: {ok, paid}.
func fine_pay(world_id: String) -> Dictionary:
	return await _rpc("fine_pay", {"world_id": world_id})


# ---------------------------------------------------------------- prison (DR-061 part 2, D-1118)

func prison_state(world_id: String) -> Dictionary:
	return await _rpc("prison_state", {"world_id": world_id})


func prison_job_start(world_id: String, kind: String) -> Dictionary:
	return await _rpc("prison_job_start", {"world_id": world_id, "kind": kind})


func prison_job_finish(world_id: String, job_id: String) -> Dictionary:
	return await _rpc("prison_job_finish", {"world_id": world_id, "job_id": job_id})


func prison_lesson_start(world_id: String, lesson: String) -> Dictionary:
	return await _rpc("prison_lesson_start", {"world_id": world_id, "lesson": lesson})


func prison_lesson_finish(world_id: String, lesson_id: String) -> Dictionary:
	return await _rpc("prison_lesson_finish", {"world_id": world_id, "lesson_id": lesson_id})


func prison_buy(world_id: String, item: String) -> Dictionary:
	return await _rpc("prison_buy", {"world_id": world_id, "item": item})


func prison_caught(world_id: String, reason: String) -> Dictionary:
	return await _rpc("prison_caught", {"world_id": world_id, "reason": reason})


func prison_yard(world_id: String, won: bool) -> Dictionary:
	return await _rpc("prison_yard", {"world_id": world_id, "won": won})


func prison_safe_cell(world_id: String, note := "") -> Dictionary:
	return await _rpc("prison_safe_cell", {"world_id": world_id, "note": note})


func prison_leave(world_id: String) -> Dictionary:
	return await _rpc("prison_leave", {"world_id": world_id})


## DR-063 part 2: breakouts. The plan shows open/sealed routes, the cooldown and the bribe rules before choosing.
func escape_plan(world_id: String) -> Dictionary:
	return await _rpc("escape_plan", {"world_id": world_id})


func escape_start(world_id: String, route: String, approach: String, bribe: String) -> Dictionary:
	return await _rpc("escape_start", {"world_id": world_id, "route": route, "approach": approach, "bribe": bribe})


func escape_finish(world_id: String, escape_id: String, result: String, how: String) -> Dictionary:
	return await _rpc("escape_finish", {"world_id": world_id, "escape_id": escape_id, "result": result, "how": how})


## The World's businesses (DR-071): {properties: [{id, district, name, kind, price, owner (username), open}]}.
func property_list(world_id: String) -> Dictionary:
	return await _rpc("property_list", {"world_id": world_id})


## A business I own or work at (DR-070, D-1124): {kind, name, owner, closed, loops: [{id, pay, min_s, max_s, left_today}],
## fortify: {upgrade: true}, upgrades: [{id, price, effect}], defence}.
func business_life(world_id: String, property_id: String) -> Dictionary:
	return await _rpc("business_life", {"world_id": world_id, "property_id": property_id})


func business_loop_start(world_id: String, property_id: String, loop: String) -> Dictionary:
	return await _rpc("business_loop_start", {"world_id": world_id, "property_id": property_id, "loop": loop})


## {paid, to_owner}; "Not finished yet." while the server's minimum time hasn't passed (the phone tries again).
func business_loop_finish(world_id: String, loop_id: String, done: bool) -> Dictionary:
	return await _rpc("business_loop_finish", {"world_id": world_id, "loop_id": loop_id, "done": done})


func business_fortify(world_id: String, property_id: String, upgrade: String) -> Dictionary:
	return await _rpc("business_fortify", {"world_id": world_id, "property_id": property_id, "upgrade": upgrade})


func business_defence(world_id: String, property_id: String, from_h: int, to_h: int) -> Dictionary:
	return await _rpc("business_defence", {"world_id": world_id, "property_id": property_id, "from_h": from_h, "to_h": to_h})


## Calls a raid (police with the police life) or an attack (a rival crew) on a business (D-1126):
## {raid_id, fight: true} in the owner's defence hours, else {fight: false, search: {evidence, seized}}.
func business_raid_call(world_id: String, property_id: String, kind: String) -> Dictionary:
	return await _rpc("business_raid_call", {"world_id": world_id, "property_id": property_id, "kind": kind})


## The owner's raid history: {raids: [{kind, at, status, evidence, damage, taken}], repair_due, in_hours}.
func business_raids(world_id: String, property_id: String) -> Dictionary:
	return await _rpc("business_raids", {"world_id": world_id, "property_id": property_id})


func business_repair(world_id: String, property_id: String) -> Dictionary:
	return await _rpc("business_repair", {"world_id": world_id, "property_id": property_id})


## The partners' safehouse (DR-076, D-1127): the hidden places, ours, picking and fortifying it.
func safehouse_spots(world_id: String) -> Dictionary:
	return await _rpc("safehouse_spots", {"world_id": world_id})


func safehouse_get(world_id: String) -> Dictionary:
	return await _rpc("safehouse_get", {"world_id": world_id})


func safehouse_pick(world_id: String, spot: String) -> Dictionary:
	return await _rpc("safehouse_pick", {"world_id": world_id, "spot": spot})


func safehouse_fortify(world_id: String, upgrade: String) -> Dictionary:
	return await _rpc("safehouse_fortify", {"world_id": world_id, "upgrade": upgrade})


## My crew's leads on other people's safehouses (no names): {leads: [{spot, name, district, clues, found}]}.
func safehouse_leads(world_id: String) -> Dictionary:
	return await _rpc("safehouse_leads", {"world_id": world_id})


func safehouse_raid_call(world_id: String, spot: String) -> Dictionary:
	return await _rpc("safehouse_raid_call", {"world_id": world_id, "spot": spot})


## Goes down to the World's fight night (DR-019 part 3): {match: {...}} or {queued: true, message}.
func fight_night_play(world_id: String) -> Dictionary:
	return await _rpc("fight_night_play", {"world_id": world_id})


## My fight record in a World: {rating, titles, nights, bouts, wins}.
func fight_profile(world_id: String) -> Dictionary:
	return await _rpc("fight_profile", {"world_id": world_id})


## Books a game server for the Last Run: {match: {...}} or {queued: true}.
func night_lastrun_play(world_id: String) -> Dictionary:
	return await _rpc("night_lastrun_play", {"world_id": world_id})


## The finished night's report: {night, items: [{type, text}], money_change}. Only your own and public events.
func night_report(world_id: String, night: int) -> Dictionary:
	return await _rpc("night_report", {"world_id": world_id, "night": night})


# ---------------------------------------------------------------- tonight's plan (DR-015, D-1048)

func crew_plan_get() -> Dictionary:
	return await _rpc("crew_plan_get")


## plan = {target, start_at (ms), slots: [{role, note}], note, backup}
func crew_plan_pin(plan: Dictionary) -> Dictionary:
	return await _rpc("crew_plan_pin", plan)


func crew_plan_suggest(plan: Dictionary) -> Dictionary:
	return await _rpc("crew_plan_suggest", plan)


func crew_plan_approve() -> Dictionary:
	return await _rpc("crew_plan_approve")


## answer: "in" (with slot_id), "cant" or "out"
func crew_plan_answer(answer: String, slot_id := "") -> Dictionary:
	return await _rpc("crew_plan_answer", {"answer": answer, "slot_id": slot_id})


func crew_plan_cancel() -> Dictionary:
	return await _rpc("crew_plan_cancel")


func crew_plan_finish(outcome: String, summary := "") -> Dictionary:
	return await _rpc("crew_plan_finish", {"outcome": outcome, "summary": summary})

# ---------------------------------------------------------------- party (Agent B's B-9, MM-004/005)

func party_get() -> Dictionary:
	return await _rpc("party_get")


## `match_id`: inviting someone from the same Afterparty room (MM-004).
func party_invite(target: String, match_id := "") -> Dictionary:
	return await _rpc("party_invite", {"target": target} if match_id == "" else {"target": target, "match_id": match_id})
## HUB-002: {modes: {last_call|clue_hunt: {playing, searching, wait_s}}, servers_up}
func mm_stats() -> Dictionary:
	return await _rpc("mm_stats")


func party_accept(invite_id: String) -> Dictionary:
	return await _rpc("party_accept", {"invite_id": invite_id})


func party_decline(invite_id: String) -> Dictionary:
	return await _rpc("party_decline", {"invite_id": invite_id})


func party_leave() -> Dictionary:
	return await _rpc("party_leave")


func party_ready(ready: bool) -> Dictionary:
	return await _rpc("party_ready", {"ready": ready})


# ---------------------------------------------------------------- Night Market hub (HUB-003)

## {host, port, token, cert, ticket, mode: "hub"}: the hub instance to connect to.
func hub_find() -> Dictionary:
	return await _rpc("hub_find")


# ---------------------------------------------------------------- private rooms (MM-007)

func room_create(bots := true) -> Dictionary:
	return await _rpc("room_create", {"bots": bots})


func room_join(code: String) -> Dictionary:
	return await _rpc("room_join", {"code": code})


func room_get() -> Dictionary:
	return await _rpc("room_get")


func room_leave() -> Dictionary:
	return await _rpc("room_leave")


## {"bots": bool} (owner) and/or {"team": 0..5} (your own seat).
func room_set(changes: Dictionary) -> Dictionary:
	return await _rpc("room_set", changes)


func room_kick(user_id: String) -> Dictionary:
	return await _rpc("room_kick", {"user_id": user_id})


func room_new_code() -> Dictionary:
	return await _rpc("room_new_code")


func room_start() -> Dictionary:
	return await _rpc("room_start")


# KAALVANSH rooms (chapter 66, server/src/rooms_kv.ts)

func room_join_invite(id: String) -> Dictionary:
	return await _rpc("room_join", {"invite": id})


func room_invite(user_id: String) -> Dictionary:
	return await _rpc("room_invite", {"user_id": user_id})


func room_invites() -> Dictionary:
	return await _rpc("room_invites")


func room_helper(user_id: String, on: bool) -> Dictionary:
	return await _rpc("room_helper", {"user_id": user_id, "on": on})


func room_keys() -> Dictionary:
	return await _rpc("room_keys")


## The same `order` twice uses one key only.
func room_use_key(kind: String, order: String) -> Dictionary:
	return await _rpc("room_use_key", {"kind": kind, "order": order})


## Both partners tap within 2 minutes → a party. Nothing is sent to the other player.
func play_again(target: String) -> Dictionary:
	return await _rpc("play_again", {"target": target})


# ---------------------------------------------------------------- trust, account notices, my data (B-12, B-11, B-17)

func trust_get() -> Dictionary:
	return await _rpc("trust_get")


func my_restrictions() -> Dictionary:
	return await _rpc("my_restrictions")


func appeal_submit(ban_id: String, text: String) -> Dictionary:
	return await _rpc("appeal_submit", {"ban_id": ban_id, "text": text})


func account_export() -> Dictionary:
	return await _rpc("account_export")


# ---------------------------------------------------------------- coins and store (Agent B's B-15, test mode)

func wallet_get() -> Dictionary:
	return await _rpc("wallet_get")


func coins_claim_daily() -> Dictionary:
	return await _rpc("coins_claim_daily")


func store_list() -> Dictionary:
	return await _rpc("store_list")


func store_buy(item_id: String) -> Dictionary:
	return await _rpc("store_buy", {"item_id": item_id})


# ---------------------------------------------------------------- moderator tools (Agent B's B-11; admins only)

func mod_reports_list(status := "open") -> Dictionary:
	return await _rpc("mod_reports_list", {"status": status})


func mod_report_resolve(report_id: String, outcome: String, note := "") -> Dictionary:
	return await _rpc("mod_report_resolve", {"report_id": report_id, "outcome": outcome, "note": note})


func mod_warn(user_id: String, reason: String) -> Dictionary:
	return await _rpc("mod_warn", {"user": user_id, "reason": reason})


func mod_ban(user_id: String, feature: String, days: int, reason: String, report_id := "") -> Dictionary:
	return await _rpc("mod_ban", {"user": user_id, "feature": feature, "days": days, "reason": reason, "report_id": report_id})


## ACC-009 AC3 (D-1028): carry out a deletion request from the web page (moderators). Same cleanup as account_delete.
func mod_account_delete(username: String, reason: String, confirm: String) -> Dictionary:
	return await _rpc("mod_account_delete", {"username": username, "reason": reason, "confirm": confirm})


func mod_cheat_confirm(report_id: String, reason: String) -> Dictionary:
	return await _rpc("mod_cheat_confirm", {"report_id": report_id, "reason": reason})


func mod_appeals_list() -> Dictionary:
	return await _rpc("mod_appeals_list")


func mod_appeal_decide(appeal_id: String, decision: String, note := "") -> Dictionary:
	return await _rpc("mod_appeal_decide", {"appeal_id": appeal_id, "decision": decision, "note": note})


## Live server status for admins (OPS-014): servers up, matches running, players, queue.
## DR-002: first-launch bootstrap (seed, tier, language, intro progress). Works before the age check.
func intro_bootstrap(device: Dictionary, local_seed: String) -> Dictionary:
	return await _rpc("intro_bootstrap", {"device": device, "local_seed": local_seed})


func intro_progress_set(progress: Dictionary) -> Dictionary:
	return await _rpc("intro_progress_set", progress)
## LIVE-002 (admins): D1/D7/D30 per first-seen day and the onboarding funnel for the last `days` days (1–90).
func retention_dashboard(days := 30) -> Dictionary:
	return await _rpc("retention_dashboard", {"days": days})


func ops_status() -> Dictionary:
	return await _rpc("ops_status")


# ---------------------------------------------------------------- Afterparty (Agent B's B-19)

func afterparty_join(match_id: String) -> Dictionary:
	return await _rpc("afterparty_join", {"match_id": match_id})


func afterparty_get(match_id: String) -> Dictionary:
	return await _rpc("afterparty_get", {"match_id": match_id})


func afterparty_react(match_id: String, emote: String, to := "") -> Dictionary:
	var p := {"match_id": match_id, "emote": emote}
	if to != "":
		p["to"] = to
	return await _rpc("afterparty_react", p)


## CON-003: vote yes/no on a rematch → {ok, rematch: {yes, needed, ends_at, my_vote, result}}
func afterparty_rematch(match_id: String, yes: bool) -> Dictionary:
	return await _rpc("afterparty_rematch", {"match_id": match_id, "yes": yes})
## CON-002: accept a toast or high five someone sent you (it only happens once you accept, within 30 s).
func afterparty_accept(match_id: String, reaction_id: String) -> Dictionary:
	return await _rpc("afterparty_accept", {"match_id": match_id, "reaction_id": reaction_id})


func afterparty_leave(match_id: String) -> Dictionary:
	return await _rpc("afterparty_leave", {"match_id": match_id})


# ---------------------------------------------------------------- Discovery (Agent B's B-20)

func discovery_get() -> Dictionary:
	return await _rpc("discovery_get")


func discovery_set(mode: String, prefs := {}) -> Dictionary:
	var p := {"mode": mode}
	if not prefs.is_empty():
		p["prefs"] = prefs
	return await _rpc("discovery_set", p)


func discovery_browse(mode: String, cursor: Variant = null) -> Dictionary:
	var p := {"mode": mode}
	if cursor != null:
		p["cursor"] = cursor
	return await _rpc("discovery_browse", p)


# ---------------------------------------------------------------- Memory Book (Agent B's B-21)

func memory_book(with_user: String) -> Dictionary:
	return await _rpc("memory_book", {"with": with_user})


# ---------------------------------------------------------------- Challenges (Agent B's B-22)

func challenges_get() -> Dictionary:
	return await _rpc("challenges_get")


## SP-005 AC4: how much of the bot/offline reward caps you've used: {xp_day: {used, cap, resets_at}, coins_week: {…}}.
func reward_caps() -> Dictionary:
	return await _rpc("reward_caps")


func challenge_claim(id: String) -> Dictionary:
	return await _rpc("challenge_claim", {"id": id})


func challenge_reroll(id: String) -> Dictionary:
	return await _rpc("challenge_reroll", {"id": id})


# ---------------------------------------------------------------- Grievances (Agent B's B-23)

func grievance_submit(category: String, text: String) -> Dictionary:
	return await _rpc("grievance_submit", {"category": category, "text": text})


func grievance_list() -> Dictionary:
	return await _rpc("grievance_list")


# ---------------------------------------------------------------- Do not disturb (Agent B's B-24)

func dnd_get() -> Dictionary:
	return await _rpc("dnd_get")


func dnd_set(fields: Dictionary) -> Dictionary:
	return await _rpc("dnd_set", fields)


# ---------------------------------------------------------------- Events and seasons (Agent B's B-25)

func events_get() -> Dictionary:
	return await _rpc("events_get")


func event_claim(event_id: String, id: String) -> Dictionary:
	return await _rpc("event_claim", {"event_id": event_id, "id": id})


# ---------------------------------------------------------------- Night Shift (FUT-001, Lead's night_shift.ts)

func ns_find() -> Dictionary:
	return await _rpc("ns_find")


func ns_get() -> Dictionary:
	return await _rpc("ns_get")


func ns_pick(round: int, yes: bool) -> Dictionary:
	return await _rpc("ns_pick", {"round": round, "yes": yes})


func ns_leave() -> Dictionary:
	return await _rpc("ns_leave")


# ---------------------------------------------------------------- Night Pass (PRG-005, Lead's pass.ts)

func pass_get() -> Dictionary:
	return await _rpc("pass_get")


func pass_claim(tier: int, track := "free") -> Dictionary:
	return await _rpc("pass_claim", {"tier": tier, "track": track})


# ---------------------------------------------------------------- Closed beta (Agent B's B-26)

func beta_status() -> Dictionary:
	return await _rpc("beta_status")


func beta_redeem(code: String) -> Dictionary:
	return await _rpc("beta_redeem", {"code": code})


func beta_my_codes() -> Dictionary:
	return await _rpc("beta_my_codes")


# ---------------------------------------------------------------- Language (Agent B's B-30)

func language_get() -> Dictionary:
	return await _rpc("language_get")


func language_set(lang: String) -> Dictionary:
	return await _rpc("language_set", {"lang": lang})


# ---------------------------------------------------------------- Ranks (Agent B's B-31)

func rank_get(user_id := "") -> Dictionary:
	return await _rpc("rank_get", {"user_id": user_id} if user_id != "" else {})


# ---------------------------------------------------------------- evidence board (SYS-M5, Agent B's board.ts)

func board_get(case_id: String) -> Dictionary:
	return await _rpc("board_get", {"case_id": case_id})


func board_update(case_id: String, ops: Array) -> Dictionary:
	return await _rpc("board_update", {"case_id": case_id, "ops": ops})


func board_propose(case_id: String, answer: Dictionary) -> Dictionary:
	return await _rpc("board_propose", {"case_id": case_id, "answer": answer})


func board_vote(case_id: String, proposal_id: String, yes: bool) -> Dictionary:
	return await _rpc("board_vote", {"case_id": case_id, "proposal_id": proposal_id, "yes": yes})


# ---------------------------------------------------------------- Case Files (SYS-M7, Agent B's case_files.ts)

func case_file_templates() -> Dictionary:
	return await _rpc("case_file_templates")


func case_file_start(template_id: String) -> Dictionary:
	return await _rpc("case_file_start", {"template_id": template_id})


func case_file_secure(case_id: String, clue_ids: Array) -> Dictionary:
	return await _rpc("case_file_secure", {"case_id": case_id, "clue_ids": clue_ids})


## PRG-004: every achievement with my progress (server counts only verified match numbers).
func achievements_get() -> Dictionary:
	return await _rpc("achievements_get")


func leaderboard_get() -> Dictionary:
	return await _rpc("leaderboard_get")


# ---------------------------------------------------------------- moderators: grievances (B-23), trust flags (B-29)

func mod_grievances_list(status := "open") -> Dictionary:
	return await _rpc("mod_grievances_list", {"status": status})


func mod_grievance_update(ref: String, status: String, reply := "") -> Dictionary:
	return await _rpc("mod_grievance_update", {"ref": ref, "status": status, "reply": reply})


func mod_trust_flags() -> Dictionary:
	return await _rpc("mod_trust_flags")


func mod_trust_flag_clear(giver: String, receiver: String) -> Dictionary:
	return await _rpc("mod_trust_flag_clear", {"giver": giver, "receiver": receiver})


# ---------------------------------------------------------------- Verify to use Dates (SAF-008, D-1197; Lead, server/src/verify.ts)

func verify_status() -> Dictionary:
	return await _rpc("verify_status")


func verify_start() -> Dictionary:
	return await _rpc("verify_start")


func verify_submit(image_b64: String) -> Dictionary:
	return await _rpc("verify_submit", {"image": image_b64})


func verify_withdraw() -> Dictionary:
	return await _rpc("verify_withdraw")


func verify_review_list() -> Dictionary:
	return await _rpc("verify_review_list")


# Voice calls (PHN-004, D-1199): Agent B's ringing (B-34, calls.ts) + the Lead's audio relay (voice.ts)

const CALL_RELAY := "relay:adpcm-12k"   ## what we send as the "offer"/"answer": the audio goes through the server

func call_start(to: String) -> Dictionary:
	return await _rpc("call_start", {"to": to, "offer": CALL_RELAY})


func call_answer(call_id: String) -> Dictionary:
	return await _rpc("call_answer", {"call_id": call_id, "answer": CALL_RELAY})


func call_decline(call_id: String) -> Dictionary:
	return await _rpc("call_decline", {"call_id": call_id})


func call_get(call_id: String) -> Dictionary:
	return await _rpc("call_get", {"call_id": call_id})


func call_hangup(call_id: String) -> Dictionary:
	return await _rpc("call_hangup", {"call_id": call_id})


func voice_current() -> Dictionary:
	return await _rpc("voice_current")


func voice_join(call_id: String) -> Dictionary:
	return await _rpc("voice_join", {"call_id": call_id})


func voice_join_date(date_id: String) -> Dictionary:
	return await _rpc("voice_join_date", {"date_id": date_id})


# Photo reveal storage (TRU-007, D-1198; Lead, server/src/photos.ts)

func photo_status() -> Dictionary:
	return await _rpc("photo_status")


func photo_upload(image_b64: String) -> Dictionary:
	return await _rpc("photo_upload", {"image": image_b64})


func photo_delete() -> Dictionary:
	return await _rpc("photo_delete")


func photo_view(user_id: String) -> Dictionary:
	return await _rpc("photo_view", {"user_id": user_id})


func photo_review_list() -> Dictionary:
	return await _rpc("photo_review_list")


func photo_review_decide(user_id: String, approve: bool, reason := "") -> Dictionary:
	return await _rpc("photo_review_decide", {"user_id": user_id, "approve": approve, "reason": reason})


func verify_review_decide(user_id: String, passed: bool, reason := "") -> Dictionary:
	return await _rpc("verify_review_decide", {"user_id": user_id, "pass": passed, "reason": reason})


## ACC-008: where I'm signed in, and ending every session.
func sessions_list() -> Dictionary:
	return await _rpc("sessions_list", {"install_id": BackendService.get_install_id()})


func sign_out_everywhere() -> Dictionary:
	return await _rpc("sign_out_everywhere")


func _rpc(name: String, payload: Dictionary = {}) -> Dictionary:
	return await BackendService.call_rpc_ex(name, payload)


# ---------------------------------------------------------------- Enter the Night (DR-004 → DR-005, DR-006)

func consent_status() -> Dictionary:
	return await _rpc("consent_status")


func name_check(name: String) -> Dictionary:
	return await _rpc("name_check", {"name": name})


func name_set(name: String) -> Dictionary:
	return await _rpc("name_set", {"name": name})


## Only character settings (CharacterRecord.to_dict()), never a photo.
func appearance_set(record: Dictionary) -> Dictionary:
	return await _rpc("appearance_set", {"record": record})


func appearance_get() -> Dictionary:
	return await _rpc("appearance_get")


# ---------------------------------------------------------------- first night (DR-007/009 → DR-008)

func tutorial_checkpoint(step: String, data: Dictionary = {}, replay := false) -> Dictionary:
	return await _rpc("tutorial_checkpoint", {"id": step, "data": data, "device_id": BackendService.get_device_id(),
		"replay": replay})


func tutorial_state() -> Dictionary:
	return await _rpc("tutorial_state")


## Planning to meet in real life (DATE-011): my mark needs every checklist tick; never any location.
func meet_plan_status(with_user: String) -> Dictionary:
	return await _rpc("meet_plan_status", {"with": with_user})


func meet_plan_set(with_user: String, checks: Array) -> Dictionary:
	return await _rpc("meet_plan_set", {"with": with_user, "checks": checks})


func meet_plan_clear(with_user: String) -> Dictionary:
	return await _rpc("meet_plan_clear", {"with": with_user})


# ---------------------------------------------------------------- the Insider (DR-064/065/066)

func insider_prefs(offers: bool) -> Dictionary:
	return await _rpc("insider_prefs", {"offers": offers})


func insider_offer(world_id: String) -> Dictionary:
	return await _rpc("insider_offer", {"world_id": world_id})


func insider_answer(world_id: String, offer_id: String, answer: String) -> Dictionary:
	return await _rpc("insider_answer", {"world_id": world_id, "offer_id": offer_id, "answer": answer})


func insider_quit(world_id: String) -> Dictionary:
	return await _rpc("insider_quit", {"world_id": world_id})


func insider_tasks(world_id: String) -> Dictionary:
	return await _rpc("insider_tasks", {"world_id": world_id})


func plan_variant_get(world_id: String) -> Dictionary:
	return await _rpc("plan_variant_get", {"world_id": world_id})


func info_copy(world_id: String, kind: String) -> Dictionary:
	return await _rpc("info_copy", {"world_id": world_id, "kind": kind})


func insider_mark_plan(world_id: String) -> Dictionary:
	return await _rpc("insider_mark_plan", {"world_id": world_id})


func insider_canary(world_id: String, suspect: String) -> Dictionary:
	return await _rpc("insider_canary", {"world_id": world_id, "suspect": suspect})


func insider_board(world_id: String) -> Dictionary:
	return await _rpc("insider_board", {"world_id": world_id})


func accuse_get(world_id: String) -> Dictionary:
	return await _rpc("accuse_get", {"world_id": world_id})


func accuse_open(world_id: String, accused: String, evidence: Array) -> Dictionary:
	return await _rpc("accuse_open", {"world_id": world_id, "accused": accused, "evidence": evidence})


func accuse_statement(world_id: String, text: String) -> Dictionary:
	return await _rpc("accuse_statement", {"world_id": world_id, "text": text})


func accuse_vote(world_id: String, vote: String) -> Dictionary:
	return await _rpc("accuse_vote", {"world_id": world_id, "vote": vote})


func accuse_result(world_id: String) -> Dictionary:
	return await _rpc("accuse_result", {"world_id": world_id})
