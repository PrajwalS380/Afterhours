class_name KvWire
extends RefCounted
## The packets of a shared night. Phone → server: NetProtocol.encode_commands, as in matches. Server → phone: SNAP, 15
## times a second: the clock, your own body exactly, everybody else you may know of in 9 bytes each.

const SNAP := 10
const EVERY := 2                         ## ticks between two snapshots
const CM := 100.0                        ## places go as whole centimetres in 16 bits: ±327 m around the middle

enum Doing { WALK, HOLD, LEAP, OVER, DOWN }      ## what a body does that isn't walking


static func doing(b: PlayerBody) -> Doing:
	if b.is_climbing():
		return Doing.HOLD
	if b.is_mantling():
		return Doing.LEAP if b.way_now in ["jump", "drop"] else Doing.DOWN if b.way_now == "down" else Doing.OVER
	return Doing.WALK


## others: [{seat, body}]
static func encode(tick: int, ack: int, minute: float, me: PlayerBody, others: Array) -> PackedByteArray:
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
	b.put_u8(others.size())
	for o: Dictionary in others:
		var p: PlayerBody = o.body
		b.put_u8(o.seat)
		for k in 3:
			b.put_16(clampi(roundi(p.global_position[k] * CM), -32767, 32767))
		b.put_u8(roundi(fposmod(p.rotation.y, TAU) / TAU * 256.0) & 255)
		b.put_u8(p.stance | doing(p) << 2 | clampi(roundi((1.0 - p.pace.breath) * 7.0), 0, 7) << 5)
	return b.data_array


## {} when it isn't one, or is cut short.
static func decode(data: PackedByteArray) -> Dictionary:
	if data.size() < 43 or data[0] != SNAP or data.size() != 43 + data[42] * 9:
		return {}
	var b := StreamPeerBuffer.new()
	b.data_array = data
	b.seek(1)
	var s := {"tick": b.get_u32(), "ack": b.get_u32(), "minute": b.get_float()}
	s.at = Vector3(b.get_float(), b.get_float(), b.get_float())
	s.v = Vector3(b.get_float(), b.get_float(), b.get_float())
	var f := b.get_u8()
	s.stance = mini(f & 3, 2)
	s.doing = mini(f >> 2 & 7, Doing.DOWN)
	s.spent = f & 32 != 0
	s.breath = b.get_float()
	s.others = {}
	for i in b.get_u8():
		var seat := b.get_u8()
		var at := Vector3(b.get_16(), b.get_16(), b.get_16()) / CM
		var yaw := b.get_u8() / 256.0 * TAU
		f = b.get_u8()
		s.others[seat] = {"at": at, "yaw": yaw, "stance": mini(f & 3, 2), "doing": mini(f >> 2 & 7, Doing.DOWN), "tired": (f >> 5) / 7.0}
	return s
