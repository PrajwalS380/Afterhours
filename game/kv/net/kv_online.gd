class_name KvOnline
extends RefCounted
## The way of a phone into a shared night: sign in, ask the brain for an island, connect. Then open KvSurviveNight (online = true), or
## KvNight for "night".

const DevConnect := preload("res://game/core/dev_connect.gd")


## "" when connected, else why not, in words for the player.
static func enter(mode := "survive") -> String:
	if not await BackendService.sign_in_dev():
		return BackendService.status_message
	var r: Dictionary = await BackendService.call_rpc_ex("kv_night_find", {"mode": mode})
	if not r.ok:
		return str(r.error)
	return await DevConnect.join(r.data)
