class_name SecureScreen
extends RefCounted
## Blocks screenshots and screen recording while a real photo is on screen (TRU-007 AC3, D-1198).
## Two ways, tried in order:
##   1. An "AfterhoursSecure" Android plugin, if one is ever added: setSecure(on: bool) → bool.
##   2. No plugin needed: Godot's own Android bridge (AndroidRuntime + JavaClassWrapper, Godot 4.4+) adds
##      FLAG_SECURE to the game's window on Android's UI thread, then reads the flag back to make sure it stuck.
## If neither works (a PC, an old phone), real photos are NOT shown at all. set_secure is a coroutine: await it.

const PLUGIN := "AfterhoursSecure"
const FLAG_SECURE := 8192                ## android.view.WindowManager.LayoutParams.FLAG_SECURE

static var plugin_override: Object       ## tests


static func _plugin() -> Object:
	if plugin_override:
		return plugin_override
	return Engine.get_singleton(PLUGIN) if Engine.has_singleton(PLUGIN) else null


static func _runtime() -> Object:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return null
	return Engine.get_singleton("AndroidRuntime")


static func available() -> bool:
	return _plugin() != null or _runtime() != null


## Turns the block on or off. True only when the window really is protected (or, for `on == false`, released).
static func set_secure(on: bool) -> bool:
	var p := _plugin()
	if p != null:
		return bool(p.call("setSecure", on))
	var rt := _runtime()
	if rt == null:
		return false
	var activity: Object = rt.call("getActivity")
	if activity == null:
		return false
	var change := func() -> void:
		var window: Object = activity.call("getWindow")
		if on:
			window.call("addFlags", FLAG_SECURE)
		else:
			window.call("clearFlags", FLAG_SECURE)
	activity.call("runOnUiThread", rt.call("createRunnableFromGodotCallable", change))
	# The UI thread does it a moment later: wait, then read the flag back.
	var tree := Engine.get_main_loop() as SceneTree
	for i in 4:
		await tree.process_frame
	var attrs: Object = (activity.call("getWindow") as Object).call("getAttributes")
	if attrs == null:
		return false
	# `flags` is a public field: read it through Java reflection (only method calls cross the bridge).
	var field: Object = (attrs.call("getClass") as Object).call("getField", "flags")
	var flags := int(field.call("getInt", attrs)) if field != null else 0
	return ((flags & FLAG_SECURE) != 0) == on
