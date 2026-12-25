class_name KvSurviveWire
extends RefCounted
## The packets of a shared survival night, 15 times a second. Your own body exactly, everybody else you may know of in 13
## bytes. What happens (a blow, a shot, a coat taken) goes as events beside it.

const SNAP := 11
const PALE := 12
const PALE_EACH := 7
const CREW_EACH := 10
const HEAD := 54
const EACH := 13
const STATES := ["up", "down", "out", "in"]

enum Flag { HANDS = 4, GUARD = 8, RAISED = 16, SIGHTS = 32, FIGHTS = 64, KNEELS = 128 }


static func encode(tick: int, ack: int, t: float, me: KvSurvivor, others: Array) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	var body := me.body
	var p := me.person()
	b.put_u8(SNAP)
	b.put_u32(tick)
	b.put_u32(ack)
	b.put_float(t)
	for v: Vector3 in [body.global_position, body.velocity]:
		b.put_float(v.x)
		b.put_float(v.y)
		b.put_float(v.z)
	b.put_u8(body.stance | KvWire.doing(body) << 2 | (32 if body.pace._spent else 0))
	b.put_float(body.pace.breath)
	b.put_u16(roundi(me.needs.warmth * 655.0))
	b.put_u16(roundi(me.needs.wet * 655.0))
	b.put_u16(roundi(p.life * 655.0))
	b.put_u8(STATES.find(p.state))
	b.put_u16(int(minf(p.down_s, 60.0) * 100.0))
	b.put_u8(me.fists.gun.rounds if me.fists.gun else 0)
	b.put_u8(me.fists.gun.spare if me.fists.gun else 0)
	b.put_u8(others.size())
	for o: PackedByteArray in others:
		b.put_data(o)
	KvWire.put_way(b, body)
	return b.data_array


static func person(o: KvSurvivor) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	var body := o.body
	b.put_u8(o.num)
	for k in 3:
		b.put_16(clampi(roundi(body.global_position[k] * KvWire.CM), -32767, 32767))
	b.put_u8(roundi(fposmod(o.facing, TAU) / TAU * 256.0) & 255)
	b.put_u8(body.stance | KvWire.doing(body) << 2 | clampi(roundi((1.0 - body.pace.breath) * 7.0), 0, 7) << 5)
	b.put_u8(roundi(o.needs.looks_cold() * 15.0) | roundi(o.needs.wet * 0.15) << 4)
	var f := o.fists
	var bits := STATES.find(o.person().state)
	bits |= Flag.HANDS if o.hands > 0.0 else 0
	bits |= Flag.GUARD if f.guard else 0
	bits |= Flag.RAISED if f.gun and f.gun.up > 0.3 else 0
	bits |= Flag.SIGHTS if f.gun and f.gun.aiming else 0
	bits |= Flag.FIGHTS if o.rival.is_finite() else 0
	bits |= Flag.KNEELS if o._pries() else 0
	b.put_u8(bits)
	b.put_8(clampi(roundi(o.pitch * 80.0), -127, 127))
	b.put_8(clampi(roundi(o.head_turn() * 40.0), -127, 127))
	return b.data_array


## Where the Stopped are, all in one.
static func pale(tick: int, mind: KvStoppedMind) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(PALE)
	b.put_u32(tick)
	var lane := mind.all.filter(func(m: KvStoppedMind.Mind) -> bool: return not m.crew)
	b.put_u8(lane.size())
	b.put_u8(mind.all.size() - lane.size())
	for m: KvStoppedMind.Mind in lane:
		b.put_u16(clampi(roundi(m.at.x * KvWire.CM), 0, 65535))
		b.put_8(clampi(roundi(m.at.y * 90.0), -127, 127))
		b.put_u8(roundi(fposmod(m.yaw, TAU) / TAU * 256.0) & 255)
		b.put_u8(clampi(roundi(m.speed * 60.0), 0, 254) if m.awake else 255)
		b.put_u16(roundi(m.walked * KvWire.CM) & 65535)
	for m: KvStoppedMind.Mind in mind.all.slice(lane.size()):
		for k in 3:
			b.put_16(clampi(roundi(m.on[k] * KvWire.CM), -32767, 32767))
		b.put_u8(roundi(fposmod(m.yaw, TAU) / TAU * 256.0) & 255)
		b.put_u8(clampi(roundi(m.speed * 60.0), 0, 254) if m.awake else 255)
		b.put_u16(roundi(m.walked * KvWire.CM) & 65535)
	return b.data_array


static func pale_in(data: PackedByteArray) -> Dictionary:
	if data.size() < 7 or data[0] != PALE or data.size() != 7 + data[5] * PALE_EACH + data[6] * CREW_EACH:
		return {}
	var b := StreamPeerBuffer.new()
	b.data_array = data
	b.seek(1)
	var s := {"tick": b.get_u32(), "all": []}
	var many := b.get_u8()
	var crew := b.get_u8()
	for i in many + crew:
		var o := {"on": Vector3(b.get_16(), b.get_16(), b.get_16()) / KvWire.CM, "yaw": b.get_u8() / 256.0 * TAU} if i >= many else {"at": Vector2(b.get_u16() / KvWire.CM, b.get_8() / 90.0), "yaw": b.get_u8() / 256.0 * TAU}
		var v := b.get_u8()
		o.awake = v != 255
		o.speed = v / 60.0 if o.awake else 0.0
		o.walked = b.get_u16() / KvWire.CM
		s.all.append(o)
	return s


## {} when it isn't one, or is cut short.
static func decode(data: PackedByteArray) -> Dictionary:
	if data.size() < HEAD or data[0] != SNAP or data.size() < HEAD + data[HEAD - 1] * EACH:
		return {}
	var b := StreamPeerBuffer.new()
	b.data_array = data
	b.seek(1)
	var s := {"tick": b.get_u32(), "ack": b.get_u32(), "t": b.get_float()}
	s.at = Vector3(b.get_float(), b.get_float(), b.get_float())
	s.v = Vector3(b.get_float(), b.get_float(), b.get_float())
	var f := b.get_u8()
	s.stance = mini(f & 3, 2)
	s.doing = mini(f >> 2 & 7, KvWire.Doing.AIR)
	s.spent = f & 32 != 0
	var way: Variant = KvWire.way_in(data, HEAD + data[HEAD - 1] * EACH, s.doing)
	if way == null:
		return {}
	s.way = way
	s.breath = b.get_float()
	s.warmth = b.get_u16() / 655.0
	s.wet = b.get_u16() / 655.0
	s.life = b.get_u16() / 655.0
	s.state = STATES[b.get_u8() & 3]
	s.down_s = b.get_u16() / 100.0
	s.rounds = b.get_u8()
	s.spare = b.get_u8()
	s.others = {}
	for i in b.get_u8():
		var n := b.get_u8()
		var o := {"at": Vector3(b.get_16(), b.get_16(), b.get_16()) / KvWire.CM, "yaw": b.get_u8() / 256.0 * TAU}
		f = b.get_u8()
		o.stance = mini(f & 3, 2)
		o.doing = mini(f >> 2 & 7, KvWire.Doing.AIR)
		o.tired = (f >> 5) / 7.0
		f = b.get_u8()
		o.cold = (f & 15) / 15.0
		o.wet = (f >> 4) / 15.0
		o.bits = b.get_u8()
		o.pitch = b.get_8() / 80.0
		o.head = b.get_8() / 40.0
		s.others[n] = o
	return s
