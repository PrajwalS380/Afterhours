class_name KvTownLamps
extends RefCounted
## The lamps of the big island's streets (K-55), in the same list as all others (KvLamps.table), so a bullet finds them and a
## server knows them. KvStreet draws them and their light. Hearths and the forge are no glass: they burn on.

const FROM := 200                        ## their numbers begin here

static var _each := {}                   ## kind of street → [x, y, z, power]


static func each(kind := 0) -> Array:
	if not _each.has(kind):
		_each[kind] = JSON.parse_string(FileAccess.get_file_as_string(KvStreet.DIR + KvStreet.STREETS[kind].looks + "street.json")).lamps
	return _each[kind]


static func table() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var towns := KvTowns.all()
	var c := KvStoredLight.colour_of(KvLamps.KINDS.bulb[0])
	c = Color(c.r, c.g, c.b) / maxf(c.r, maxf(c.g, c.b))
	for t in towns.size():
		for i in each(towns[t].kind).size():
			var l: Array = each(towns[t].kind)[i]
			var n := FROM + out.size()
			out.append({"id": "street/%s/lamp/%d" % [towns[t].id, i], "line": n, "kind": "lantern" if l[1] > 1.6 else "hearth", "what": "lantern", "reason": "the street", "kelvin": 2700, "lumen": 450, "shadow": false,
				"group": "street", "meter": "line/city", "at": towns[t].at * Vector3(l[0], l[1], l[2]), "reach": KvStreet.reach(l[3]), "colour": c, "strength": float(l[3]), "real_one": false, "cone": false, "n": n, "light": Color.BLACK,
				"town": t, "of": i, "level": 1.0, "goal": 1.0, "acts": [], "out": false})
	return out
