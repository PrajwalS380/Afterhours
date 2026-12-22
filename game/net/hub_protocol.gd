class_name HubProtocol
extends RefCounted
## Night Market hub traffic (HUB-003, D-1069). Small binary packets, unreliable (late positions are useless):
##   phone → server  POS:  [u8 POS][f32 x][f32 y][f32 z][u16 yaw][u8 flags]          10 times a second
##   server → phone  SNAP: [u8 SNAP][u32 tick][u8 n] n × [u16 id][f32 x][f32 y][f32 z][u16 yaw][u8 flags][u8 emote][u8 line]
## Everything else is a reliable event (see HubServer). Emotes and lines are indexes into fixed lists: nobody can
## put their own text over their head, so there's nothing unfiltered to show (AC2).

const POS := 20
const SNAP := 21
const FLAG_CROUCH := 1
const FLAG_SIT := 2
const FLAG_SPRINT := 4

## Index 0 = none. Every emote has a StandInHuman pose and face (AVA-012).
const EMOTES := ["", "wave", "laugh", "clap", "shrug", "peace", "fire", "salute", "toast", "thanks", "sit", "sleep"]
## Quick lines (index 0 = none). English here; each phone shows them in its own language (UX-007).
const LINES := ["", "Hi!", "Hello there!", "Good game!", "Anyone up for a match?", "Want to duo?", "Nice look!",
	"Thanks!", "Ha ha!", "See you later!", "Be right back", "Chai, anyone?"]


static func encode_pos(pos: Vector3, yaw: float, flags: int) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(POS)
	b.put_float(pos.x)
	b.put_float(pos.y)
	b.put_float(pos.z)
	b.put_u16(_yaw16(yaw))
	b.put_u8(flags & 0xff)
	return b.data_array


## {} when the packet isn't a well-formed POS.
static func decode_pos(data: PackedByteArray) -> Dictionary:
	if data.size() != 16 or data[0] != POS:
		return {}
	var b := StreamPeerBuffer.new()
	b.data_array = data
	b.get_u8()
	var pos := Vector3(b.get_float(), b.get_float(), b.get_float())
	if not (is_finite(pos.x) and is_finite(pos.y) and is_finite(pos.z)):
		return {}
	return {"pos": pos, "yaw": b.get_u16() / 65535.0 * TAU, "flags": b.get_u8()}


## people: [{id, pos, yaw, flags, emote, line}] (emote/line are indexes).
static func encode_snap(tick: int, people: Array) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(SNAP)
	b.put_u32(tick)
	var n := mini(people.size(), 255)
	b.put_u8(n)
	for i in n:
		var p: Dictionary = people[i]
		b.put_u16(int(p.id) & 0xffff)
		b.put_float(p.pos.x)
		b.put_float(p.pos.y)
		b.put_float(p.pos.z)
		b.put_u16(_yaw16(float(p.yaw)))
		b.put_u8(int(p.flags) & 0xff)
		b.put_u8(clampi(int(p.emote), 0, EMOTES.size() - 1))
		b.put_u8(clampi(int(p.line), 0, LINES.size() - 1))
	return b.data_array


static func decode_snap(data: PackedByteArray) -> Dictionary:
	if data.size() < 6 or data[0] != SNAP:
		return {}
	var b := StreamPeerBuffer.new()
	b.data_array = data
	b.get_u8()
	var tick := b.get_u32()
	var n := b.get_u8()
	if data.size() != 6 + n * 19:
		return {}
	var people := []
	for i in n:
		var id := b.get_u16()
		var pos := Vector3(b.get_float(), b.get_float(), b.get_float())
		var yaw := b.get_u16() / 65535.0 * TAU
		var flags := b.get_u8()
		var emote := b.get_u8()
		var line := b.get_u8()
		people.append({"id": id, "pos": pos, "yaw": yaw, "flags": flags,
			"emote": EMOTES[emote] if emote < EMOTES.size() else "", "line": line if line < LINES.size() else 0})
	return {"tick": tick, "people": people}


static func _yaw16(yaw: float) -> int:
	return int(fposmod(yaw, TAU) / TAU * 65535.0)
