class_name KvDeckWait
extends TextureRect
## Where a room waits (chapter 66, D-1933): the deck of the last ferry by night. You stand in front, whoever comes in stands
## behind you, and when the room starts she casts off. It has a world of its own behind the page, so the shore's light and
## sounds don't reach it, and the shore isn't drawn meanwhile.

const MOST := [6, 9, 12]                 ## bodies by tier; the page tells who else is there
const COATS := ["wool", "oilskin", "ferry", "cotton", "padded", "cape", "poncho"]
const LEAVES_S := 2.6                    ## s you see her go before it gets dark

static var wanted := DisplayServer.get_name() != "headless"

var home: KvFireside
var lobby: KvLobby
var deck := KvFerryDeck.new()
var there := {}                          ## user → {body, at: place}
var shine := 0.0
var goes := false                        ## the page is shut, or nobody is in a room any more
var _view := SubViewport.new()
var _stands := false
var _t := 0.0


static func of(home_: KvFireside, lobby_: KvLobby) -> KvDeckWait:
	var d := KvDeckWait.new()
	d.home = home_
	d.lobby = lobby_
	var layer := home_.face.get_parent()
	layer.add_child(d)
	layer.move_child(d, 0)
	return d


func _ready() -> void:
	name = "Deck"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	modulate.a = 0.0
	_view.own_world_3d = true
	_view.audio_listener_enable_3d = true
	_view.msaa_3d = Viewport.MSAA_2X if Graphics.tier > 0 else Viewport.MSAA_DISABLED
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	texture = _view.get_texture()
	deck.begin()                             # its boards are laid by a helper meanwhile


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(deck) and deck.get_parent() == null:
		deck.free()


func _process(dt: float) -> void:
	_t += dt
	if not _stands:
		if goes:
			queue_free()
		elif WorkerThreadPool.is_task_completed(deck._job):
			_stand()
		return
	var whole := get_viewport().get_visible_rect().size
	var fine := Vector2i((Vector2(DisplayServer.window_get_size()) if DisplayServer.get_name() != "headless" else whole) * get_viewport().scaling_3d_scale)
	if _view.size != fine and fine.x > 8:
		_view.size = fine
	_people()
	for id: String in there:
		_moves(there[id], dt)
	shine = move_toward(shine, 0.0 if goes else 1.0, dt / (0.35 if goes else 0.8))
	modulate.a = smoothstep(0.0, 1.0, shine)
	get_viewport().disable_3d = shine >= 1.0
	if goes and shine <= 0.0:
		queue_free()


func _stand() -> void:
	_stands = true
	var we := WorldEnvironment.new()
	we.environment = KvFerryDeck.environment()
	_view.add_child(we)
	_view.add_child(deck)
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


## One more or one less at a time, so nothing stops.
func _people() -> void:
	var list := in_order(lobby.room.get("members", []), MOST[clampi(Graphics.tier, 0, 2)])
	var ids := list.map(func(p: Dictionary) -> String: return who_is(p))
	for id: String in there.keys():
		if id not in ids and not goes:
			there[id].body.queue_free()
			there.erase(id)
			return
	for p: Dictionary in list:               # somebody has changed
		var id := who_is(p)
		if id != "me" and there.has(id) and there[id].dress != dress_of(p):
			var at: int = there[id].at
			there[id].body.queue_free()
			there[id] = {"body": _other(p, at), "at": at, "dress": dress_of(p)}
			return
	for p: Dictionary in list:
		var id := who_is(p)
		if not there.has(id):
			var i := 0 if id == "me" else _free_place()
			if id != "me":
				there[id] = {"body": _other(p, i), "at": i, "dress": dress_of(p)}
				return
			var b := KvBody.new()
			b.who = home.story.who
			b.close_up = true
			_view.add_child(b)
			KvWorn.prepare(b)
			b.set_when = "always"                # dressed as at home, the outfit too
			b.looks = home.purse.worn()
			b.wear(home.story.wear.values().filter(func(k: String) -> bool: return k != ""))
			b.hold(home.story.carry)
			b.place(KvFerryDeck.stand(i).origin, KvFerryDeck.facing(i))
			there[id] = {"body": b, "at": i, "dress": {}}
			return


func _other(p: Dictionary, i: int) -> KvBody:
	var d := dress_of(p)
	var b := KvBody.new()
	b.who = d.who
	_view.add_child(b)
	KvWorn.prepare(b)
	b.set_when = "always"
	if d.set != "":
		b.looks = {"set": d.set}
	b.wear(d.wear)
	b.place(KvFerryDeck.stand(i).origin, KvFerryDeck.facing(i))
	return b


## What they wear, as their phone and their purse say. An older phone says nothing: then any body, in a coat.
static func dress_of(p: Dictionary) -> Dictionary:
	var id := who_is(p)
	var d: Variant = p.get("dress")
	if not d is Dictionary or not d.get("who") is String or d.who not in KvBody.PLAYERS:
		return {"who": body_of(id), "wear": [COATS[absi(hash(id + "coat")) % COATS.size()]], "set": ""}
	var wear: Array = d.wear if d.get("wear") is Array else []
	return {"who": d.who, "wear": wear.filter(func(k: Variant) -> bool: return k is String and not KvWardrobe.of(k).is_empty()),
		"set": KvSet.clean(d.set) if d.get("set") is String else ""}


func _free_place() -> int:
	var taken := there.values().map(func(d: Dictionary) -> int: return d.at)
	for i in range(1, 50):
		if i not in taken:
			return i
	return 49


func _moves(d: Dictionary, dt: float) -> void:
	var b: KvBody = d.body
	var at := KvFerryDeck.stand(d.at).origin
	var face := KvFerryDeck.facing(d.at)
	KvFireside.at_ease(b, Transform3D(Basis(Vector3.UP, face), at), true)
	b.move(dt, at, face, Vector3.ZERO)
	var turn := fmod(_t + d.at * 5.3, 17.0)      # now at you, now at the city that lies behind
	b.look_at_point = deck.lens.global_position if turn < 9.0 or d.at == 0 and turn < 13.0 else Vector3(9.0, 2.2, -4.0)


func cast_off() -> void:
	if _stands:
		deck.cast_off()


func leaves() -> bool:
	return _stands and deck.left >= 0.0


## You first, then the others as they came; who has lost the line isn't on the deck.
static func in_order(members: Array, most: int) -> Array:
	var mine := members.filter(func(p: Dictionary) -> bool: return KvLobby.is_me(p))
	var rest := members.filter(func(p: Dictionary) -> bool: return not KvLobby.is_me(p) and bool(p.get("here", true)))
	return (mine + rest).slice(0, most)


static func who_is(p: Dictionary) -> String:
	return "me" if KvLobby.is_me(p) else str(p.get("user_id", ""))


## The same face as in the page's list.
static func body_of(id: String) -> String:
	return KvSurvivor.BODIES[absi(hash(id)) % KvSurvivor.BODIES.size()]
