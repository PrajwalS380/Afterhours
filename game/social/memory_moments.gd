class_name MemoryMoments
extends RefCounted
## Moments a player chose to keep in their own Memory Book (DR-061 AC9 first: walking out of prison). Kept on the
## phone (Settings "memory/moments", newest first, at most 50); nothing about other people is stored here.

const KEEP := 50


static func add(kind: String, title: String, text: String, at := -1) -> void:
	var list := all()
	list.push_front({"kind": kind, "title": title.substr(0, 80), "text": text.substr(0, 240),
		"at": at if at >= 0 else int(Time.get_unix_time_from_system())})
	Settings.set_value("memory", "moments", list.slice(0, KEEP))


static func all() -> Array:
	var raw = Settings.get_value("memory", "moments")
	if not raw is Array:
		return []
	return (raw as Array).filter(func(m) -> bool: return m is Dictionary and m.has("title"))
