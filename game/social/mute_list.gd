class_name MuteList
extends RefCounted
## The people I muted (SAF-002), shared by every screen. The list lives on the server (so it follows me to every
## match and device); this is the app's copy. Muting hides someone's chat and quick chat, never their pings
## (gameplay), and they are never told. Matches only know names, so both ids and names are kept.

static var ids: Array = []
static var names: Array = []


## Fresh copy from the server. Keeps the old copy if the server can't be reached.
static func refresh(api) -> bool:
	var r: Dictionary = await api.list_mutes()
	if not r.ok:
		return false
	ids = (r.data.get("ids", []) as Array).duplicate()
	names = (r.data.get("names", []) as Array).duplicate()
	return true


static func has_id(user_id: String) -> bool:
	return user_id != "" and ids.has(user_id)


static func has_name(name: String) -> bool:
	return name != "" and names.has(name)


## Match messages: quick chat from a muted player is hidden; pings always show (SAF-002 edge case).
static func hides(from: String, kind: String) -> bool:
	return kind != "ping" and has_name(from)


## Mute or unmute by user id (player card, lobby, after-match list). Returns {ok, error?}.
static func set_muted(api, user_id: String, name: String, on: bool) -> Dictionary:
	var r: Dictionary = await (api.mute(user_id) if on else api.unmute(user_id))
	if r.ok:
		_remember(user_id, name, on)
	return r


## Mute or unmute by the name a match shows. Hidden for this match even if the server can't take it
## (a bot, or no connection); kept for later matches only when the server confirms.
static func set_muted_name(api, name: String, on: bool) -> Dictionary:
	_remember("", name, on)
	return await (api.mute_name(name) if on else api.unmute_name(name))


static func _remember(user_id: String, name: String, on: bool) -> void:
	for pair in [[ids, user_id], [names, name]]:
		var list: Array = pair[0]
		var v: String = pair[1]
		if v == "":
			continue
		if on and not list.has(v):
			list.append(v)
		elif not on:
			list.erase(v)


## Tests.
static func clear() -> void:
	ids.clear()
	names.clear()
