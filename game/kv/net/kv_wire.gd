class_name KvWire
extends RefCounted
## The packets of a shared night. Phone → server: NetProtocol.encode_commands, as in matches. Server → phone: SNAP, 15
## times a second: the clock, your own body exactly, everybody else you may know of in 10 bytes each.

const SNAP := 10
const EVERY := 2                         ## ticks between two snapshots
const CM := 100.0                        ## ways go as whole centimetres
const GRAIN := 80.0                      ## places in 16 bits, 80 for each metre: ±409 m around MID, all of the big island and the water beside it
const MID := Vector3(284, 0, 0)

const HEAD := 47                         ## bytes before the first other person
const EACH := 10
const SITS := 3                          ## in the place of a stance

enum Doing { WALK, HOLD, LEAP, OVER, DOWN, SLIDE, AIR }      ## what a body does that isn't walking


static func doing(b: PlayerBody) -> Doing:
	if b.is_climbing():
		return Doing.HOLD
	if b.is_mantling():
		return Doing.LEAP if b.way_now in ["jump", "drop"] else Doing.DOWN if b.way_now == "down" else Doing.OVER
	if b.is_sliding():
		return Doing.SLIDE
	return Doing.WALK if b.is_on_floor() else Doing.AIR


## A place in six bytes.
static func put_at(b: StreamPeerBuffer, at: Vector3) -> void:
	for k in 3:
		b.put_16(clampi(roundi((at[k] - MID[k]) * GRAIN), -32767, 32767))


static func at_in(b: StreamPeerBuffer) -> Vector3:
	return Vector3(b.get_16(), b.get_16(), b.get_16()) / GRAIN + MID


## While you climb or go over something, your own packet ends with the exact way and how far along it you are (D-1824).
## Without it a phone that began a tick later than the server is put right again and again until it lands.
static func put_way(b: StreamPeerBuffer, p: PlayerBody) -> void:
	if doing(p) not in [Doing.WALK, Doing.AIR]:
		var w := var_to_bytes([p._mantle_path, p._mantle_times, p._mantle_done, p._mantle_exit, p._then_ladder, p._ladder, p.way_now, p._slide_left, p._slide_dir])
		b.put_u16(w.size())
		b.put_data(w)


## The rest of a packet from `from` on: [] when there is none, null when it isn't a way.
static func way_in(data: PackedByteArray, from: int, what: int) -> Variant:
	if what in [Doing.WALK, Doing.AIR]:
		return [] if data.size() == from else null
	if data.size() < from + 2 or data.size() != from + 2 + data.decode_u16(from):
		return null
	var w: Variant = data.decode_var(from + 2)
	if not (w is Array and w.size() == 9 and w[7] is float and w[8] is Vector3 and w[0] is PackedVector3Array and w[1] is PackedFloat32Array and w[2] is float and w[3] is Vector3 and w[4] is Array and w[5] is Array and w[6] is String):
		return null
	return w


static func take_way(p: PlayerBody, w: Array) -> void:
	p.stop_climbing()
	p._slide_left = 0.0
	if w.is_empty():
		return
	p._mantle_path = w[0]
	p._mantle_times = w[1]
	p._mantle_done = w[2]
	p._mantle_exit = w[3]
	p._then_ladder = w[4]
	p._ladder = w[5]
	p.way_now = w[6]
	p._slide_left = w[7]
	p._slide_dir = w[8]


## others: [{seat, body}] and maybe needs: KvNeeds, sits: their yaw while they sit (NAN: they don't), or what person() made of it.
static func encode(tick: int, ack: int, minute: float, me: PlayerBody, others: Array, needs: KvNeeds = null) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(SNAP)
	b.put_u32(tick)
	b.put_u32(ack)
	b.put_float(minute)
	for v: Vector3 in [me.global_position, me.velocity]:
		b.put_float(v.x)
		b.put_float(v.y)
		b.put_float(v.z)
	b.put_u8(me.stance | doing(me) << 2 | (32 if me.pace._spent else 0))
	b.put_float(me.pace.breath)
	b.put_u16(roundi((needs.warmth if needs else 100.0) * 655.0))
	b.put_u16(roundi((needs.wet if needs else 0.0) * 655.0))
	b.put_u8(others.size())
	for o: Variant in others:
		b.put_data(o if o is PackedByteArray else person(o))
	put_way(b, me)
	return b.data_array


## One other person. The island makes these once a tick and gives them to everybody who may know of them.
static func person(o: Dictionary) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	var p: PlayerBody = o.body
	b.put_u8(o.seat)
	put_at(b, p.global_position)
	var sits := float(o.get("sits", NAN))
	b.put_u8(roundi(fposmod(p.rotation.y if is_nan(sits) else sits, TAU) / TAU * 256.0) & 255)
	b.put_u8((p.stance if is_nan(sits) else SITS) | doing(p) << 2 | clampi(roundi((1.0 - p.pace.breath) * 7.0), 0, 7) << 5)
	var n: KvNeeds = o.get("needs")
	b.put_u8(roundi(n.looks_cold() * 15.0) | roundi(n.wet * 0.15) << 4 if n else 0)
	return b.data_array


## {} when it isn't one, or is cut short.
static func decode(data: PackedByteArray) -> Dictionary:
	if data.size() < HEAD or data[0] != SNAP or data.size() < HEAD + data[HEAD - 1] * EACH:
		return {}
	var b := StreamPeerBuffer.new()
	b.data_array = data
	b.seek(1)
	var s := {"tick": b.get_u32(), "ack": b.get_u32(), "minute": b.get_float()}
	s.at = Vector3(b.get_float(), b.get_float(), b.get_float())
	s.v = Vector3(b.get_float(), b.get_float(), b.get_float())
	var f := b.get_u8()
	s.stance = mini(f & 3, 2)
	s.doing = mini(f >> 2 & 7, Doing.AIR)
	s.spent = f & 32 != 0
	var way: Variant = way_in(data, HEAD + data[HEAD - 1] * EACH, s.doing)
	if way == null:
		return {}
	s.way = way
	s.breath = b.get_float()
	s.warmth = b.get_u16() / 655.0
	s.wet = b.get_u16() / 655.0
	s.others = {}
	for i in b.get_u8():
		var seat := b.get_u8()
		var at := at_in(b)
		var yaw := b.get_u8() / 256.0 * TAU
		f = b.get_u8()
		var n := b.get_u8()
		s.others[seat] = {"at": at, "yaw": yaw, "stance": 0 if f & 3 == SITS else f & 3, "sits": f & 3 == SITS, "cold": (n & 15) / 15.0, "wet": (n >> 4) / 15.0, "doing": mini(f >> 2 & 7, Doing.AIR), "tired": (f >> 5) / 7.0}
	return s
