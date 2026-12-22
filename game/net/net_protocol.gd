class_name NetProtocol
extends RefCounted
## Binary messages between phone and game server (Step 1.7, T-26). Small on purpose: 30 per second.
##   CMDS  (phone → server, unreliable): the last few InputCommands (repeats cover lost packets)
##   SNAP  (server → phone, unreliable): every player's position/look/state, your own private state,
##          match state and the shots fired this tick
## Reliable one-off events (join info, loot appearing/disappearing, announcements, results) travel as
## Godot variants through NetService RPCs.

const CMDS := 1
const SNAP := 2
## FUT-009 squad voice (D-1203): phone → server [VOICE] + one VoiceCodec packet; server → teammate
## [VOICE, speaker seat] + the same packet. The server never decodes or keeps it.
const VOICE := 3
const VOICE_MAX := 400

## Weapon ids by index (snapshots send a byte, not a string).
const WEAPONS := ["vesper9", "mamba", "kestrel_ar", "longshot", "breaker", "volt_t2"]
const WEAPON_PATHS := {"vesper9": "res://game/data/weapons/vesper9.tres", "mamba": "res://game/data/weapons/mamba.tres",
	"kestrel_ar": "res://game/data/weapons/kestrel_ar.tres", "longshot": "res://game/data/weapons/longshot.tres",
	"breaker": "res://game/data/weapons/breaker.tres", "volt_t2": "res://game/data/weapons/volt_taser.tres"}
const MEDS := ["bandage", "medkit", "adrenaline"]
const AMMO_SYNC := ["9mm", "rifle", "marksman", "shell", "taser"]
const THROWABLES := ["frag", "smoke", "flash"]
const ZONES := ["", "head", "torso", "limb"]


# ---------------------------------------------------------------- commands

static func encode_commands(cmds: Array) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(CMDS)
	b.put_u8(cmds.size())
	for c in cmds:
		b.put_data((c as InputCommand).to_bytes())
	return b.data_array


static func decode_commands(data: PackedByteArray) -> Array[InputCommand]:
	var out: Array[InputCommand] = []
	if data.size() < 2 or data[0] != CMDS:
		return out
	var n := data[1]
	for i in n:
		var start := 2 + i * 20
		if start + 20 > data.size():
			break
		out.append(InputCommand.from_bytes(data.slice(start, start + 20)))
	return out


# ---------------------------------------------------------------- squad voice (FUT-009)

static func encode_voice(packet: PackedByteArray) -> PackedByteArray:
	var b := PackedByteArray([VOICE])
	b.append_array(packet)
	return b


## Server side: the same packet with the speaker's seat in front, for their teammates.
static func voice_from(seat: int, data: PackedByteArray) -> PackedByteArray:
	var b := PackedByteArray([VOICE, seat & 0xff])
	b.append_array(data.slice(1))
	return b


## Phone side: {seat, packet} or {} for anything else.
static func decode_voice(data: PackedByteArray) -> Dictionary:
	if data.size() < 3 or data[0] != VOICE or data.size() > VOICE_MAX + 2:
		return {}
	return {"seat": int(data[1]), "packet": data.slice(2)}


# ---------------------------------------------------------------- snapshots

## bodies: every PlayerBody by seat. me: the receiving player's seat (-1 = spectator).
## shots: [{seat, pos, zone, damage, killed}] fired this tick. rules: LastCallRules (or null).
## relevant (interest management, big matches: D-1110): one byte per seat, 0 = leave this body out of this snapshot
## (the phone keeps its last pose); empty = everyone. A bitmask on the wire, so a skipped body costs one bit.
## Every body's public part of a snapshot, made once per tick and shared by all the players' snapshots (D-1112).
static func body_bytes(bodies: Array) -> Array:
	var out := []
	for p: PlayerBody in bodies:
		var b := StreamPeerBuffer.new()
		b.put_float(p.global_position.x)
		b.put_float(p.global_position.y)
		b.put_float(p.global_position.z)
		b.put_u16(int(fposmod(p.rotation.y, TAU) / TAU * 65535.0))
		b.put_16(int(clampf(p.pitch / 1.5, -1.0, 1.0) * 32767.0))
		var flags := int(p.vitals.life) & 3
		if p.stance == PlayerBody.Stance.CROUCH: flags |= 4
		if p.stance == PlayerBody.Stance.PRONE: flags |= 64
		if p.is_ads: flags |= 8
		if p.is_sprinting: flags |= 16
		if p.extracted: flags |= 32
		var held := restraint_bits(p)
		var busy := busy_byte(p)
		if busy != 0: held |= 16
		if held != 0: flags |= 128
		b.put_u8(flags)
		var w := p.current_weapon()
		# held weapon in the low 4 bits (15 = none), worn vest and helmet levels (0–3) in the top 4 (D-1216)
		var wi := WEAPONS.find(w.data.id) if w else 15
		b.put_u8((wi if wi >= 0 else 15) | (mini(p.inventory.vest_level, 3) << 4) | (mini(p.inventory.helmet_level, 3) << 6))
		if held != 0:   # DR-058: hands up / stunned / cuffed, and who leads a cuffed person
			b.put_u8(held)
			b.put_u8(bodies.find(p.escort) if p.cuffed and p.escort in bodies else 255)
			if held & 8:   # DR-019: a fighter's hand-to-hand state (pose and breath) for everyone's screen
				b.put_u8(melee_byte(p.melee))
				b.put_u8(clampi(roundi(p.melee.stamina), 0, 255))
			if busy != 0:   # reloading, healing or reviving, for everyone's screen (D-1611)
				b.put_u8(busy)
		out.append(b.data_array)
	return out


static func encode_snapshot(tick: int, ack: int, bodies: Array, me: int, shots: Array, rules: LastCallRules,
		relevant := PackedByteArray(), pre: Array = [], vehicles: Array = []) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(SNAP)
	b.put_u32(tick)
	b.put_u32(ack)
	b.put_u8(bodies.size())
	var culled := relevant.size() == bodies.size()
	b.put_u8(1 if culled else 0)
	if culled:
		for i in range(0, bodies.size(), 8):
			var mask := 0
			for k in mini(8, bodies.size() - i):
				if relevant[i + k] != 0 or i + k == me:
					mask |= 1 << k
			b.put_u8(mask)
	if pre.size() != bodies.size():
		pre = body_bytes(bodies)
	for seat in bodies.size():
		if culled and relevant[seat] == 0 and seat != me:
			continue
		b.put_data(pre[seat])
	# Your own private state.
	b.put_u8(me if me >= 0 else 255)
	if me >= 0 and me < bodies.size():
		_put_self(b, bodies[me], rules)
	# Match state.
	b.put_float(rules.time if rules else 0.0)
	var cuts := 0
	var open_bits := 0
	if rules:
		var ids: Array = HarbourMap.RISK.keys()
		for i in ids.size():
			if rules.cut_sectors.has(ids[i]):
				cuts |= 1 << i
		for i in LastCallConfig.EXTRACTIONS.size():
			var e: Dictionary = LastCallConfig.EXTRACTIONS[i]
			if rules.open_now.get(e.id, false):
				open_bits |= 1 << i
	b.put_u16(cuts)
	b.put_u8(open_bits)
	for e in LastCallConfig.EXTRACTIONS:
		b.put_u8(int(rules.seats.get(e.id, 0)) if rules else 0)
	# Shots this tick (sound + impacts for everyone, hit confirmation for the shooter).
	b.put_u8(mini(shots.size(), 255))
	for i in mini(shots.size(), 255):
		var s: Dictionary = shots[i]
		b.put_u8(s.seat)
		b.put_float(s.pos.x)
		b.put_float(s.pos.y)
		b.put_float(s.pos.z)
		b.put_u8(maxi(ZONES.find(str(s.zone)), 0) | (16 if s.killed else 0))
		b.put_u8(clampi(roundi(float(s.damage)), 0, 255))
	_put_vehicles(b, vehicles, bodies)
	return b.data_array


## Vehicles (SYS-W12 part 2): the full drive state (the driver's phone rewinds to it) and who sits where.
## Only sent when the map has vehicles; older snapshots simply end before this part.
static func _put_vehicles(b: StreamPeerBuffer, vehicles: Array, bodies: Array) -> void:
	if vehicles.is_empty():
		return
	b.put_u8(vehicles.size())
	for v: Vehicle in vehicles:
		var st := v.get_state()
		var pos: Vector3 = st[0]
		b.put_float(pos.x)
		b.put_float(pos.y)
		b.put_float(pos.z)
		b.put_float(st[1])
		b.put_float(st[2])
		b.put_float(st[3])
		b.put_float(st[4])
		b.put_float(st[5])
		b.put_u16(clampi(ceili(float(st[6])), 0, 65535))
		b.put_u8(1 if v.lost else 0)
		b.put_u8(v.occupants.size())
		for o in v.occupants:
			var i := bodies.find(o) if o != null else -1
			b.put_u8(i if i >= 0 else 255)


static func _get_vehicles(b: StreamPeerBuffer) -> Array:
	var out := []
	if b.get_position() >= b.get_size():
		return out
	var n := b.get_u8()
	for i in n:
		var pos := Vector3(b.get_float(), b.get_float(), b.get_float())
		var st := [pos, b.get_float(), b.get_float(), b.get_float(), b.get_float(), b.get_float(), float(b.get_u16())]
		var lost := b.get_u8() == 1
		var seats := []
		for k in b.get_u8():
			var who := b.get_u8()
			seats.append(-1 if who == 255 else who)
		out.append({"state": st, "lost": lost, "seats": seats})
	return out


static func _put_self(b: StreamPeerBuffer, p: PlayerBody, rules: LastCallRules) -> void:
	b.put_float(p.velocity.x)
	b.put_float(p.velocity.y)
	b.put_float(p.velocity.z)
	b.put_u8(clampi(ceili(p.vitals.health), 0, 255))
	b.put_u8(clampi(ceili(p.vitals.down_health), 0, 255))
	b.put_u8(clampi(ceili(p.vitals.bleed_left), 0, 255))
	b.put_u8(clampi(roundi(p.vitals.revive_progress * 40.0), 0, 255))
	b.put_u8(p.current_slot)
	for i in 3:
		b.put_u8(WEAPONS.find(p.weapons[i].data.id) if i < p.weapons.size() else 255)
		b.put_u8(p.weapons[i].ammo if i < p.weapons.size() else 0)
	for t in AMMO_SYNC:
		b.put_u16(clampi(p.inventory.ammo_count(t), 0, 65535))
	b.put_u8(p.inventory.vest_level | (p.inventory.helmet_level << 4))
	b.put_u32(p.inventory.cash)
	for m in MEDS:
		b.put_u8(p.inventory.med_count(m))
	b.put_u8(MEDS.find(p.using_med) + 1)
	b.put_u8(clampi(roundi(p.use_left * 10.0), 0, 255))
	var w := p.current_weapon()
	b.put_u8(clampi(roundi(w.reload_left * 10.0), 0, 255) if w else 0)
	b.put_u8(p.carried_tags.size())
	b.put_u8(clampi(roundi(float(rules.extract_progress.get(p, 0.0)) * 10.0), 0, 255) if rules else 0)
	b.put_u8(1 if p.inventory.infinite_ammo else 0)
	for t in THROWABLES:
		b.put_u8(p.inventory.throwable_count(t))
	b.put_u8(clampi(roundi(p.blind_left * 10.0), 0, 255))
	for i in 3:
		b.put_u8(attachment_mask(p.weapons[i].attachments) if i < p.weapons.size() else 0)


static func decode_snapshot(data: PackedByteArray) -> Dictionary:
	var b := StreamPeerBuffer.new()
	b.data_array = data
	if b.get_u8() != SNAP:
		return {}
	var snap := {"tick": b.get_u32(), "ack": b.get_u32(), "bodies": []}
	var n := b.get_u8()
	var shown := PackedByteArray()
	shown.resize(n)
	shown.fill(1)
	if b.get_u8() == 1:
		for i in range(0, n, 8):
			var mask := b.get_u8()
			for k in mini(8, n - i):
				shown[i + k] = 1 if mask & (1 << k) else 0
	for i in n:
		if shown[i] == 0:   # out of this phone's interest this tick: same keys, marked hidden
			snap.bodies.append({"hidden": true, "pos": Vector3.ZERO, "yaw": 0.0, "pitch": 0.0, "life": 0, "crouch": false,
				"stance": PlayerBody.Stance.STAND, "ads": false, "sprint": false, "extracted": false, "weapon": "",
				"surrendered": false, "stunned": false, "cuffed": false, "escort": -1, "melee": -1, "stamina": 0, "vest": 0, "helmet": 0})
			continue
		var pos := Vector3(b.get_float(), b.get_float(), b.get_float())
		var yaw := b.get_u16() / 65535.0 * TAU
		var pitch := b.get_16() / 32767.0 * 1.5
		var flags := b.get_u8()
		var held_byte := b.get_u8()
		var weapon := held_byte & 15
		var held := 0
		var escort := 255
		if flags & 128:
			held = b.get_u8()
			escort = b.get_u8()
		var melee := -1
		var stamina := 0
		if held & 8:
			melee = b.get_u8()
			stamina = b.get_u8()
		var busy := b.get_u8() if held & 16 else 0
		snap.bodies.append({"pos": pos, "yaw": yaw, "pitch": pitch, "life": flags & 3, "crouch": flags & 4 != 0,
			"stance": PlayerBody.Stance.PRONE if flags & 64 else (PlayerBody.Stance.CROUCH if flags & 4 else PlayerBody.Stance.STAND),
			"ads": flags & 8 != 0, "sprint": flags & 16 != 0, "extracted": flags & 32 != 0,
			"weapon": WEAPONS[weapon] if weapon < WEAPONS.size() else "",
			"surrendered": held & 1 != 0, "stunned": held & 2 != 0, "cuffed": held & 4 != 0, "escort": escort if escort < n else -1,
			"melee": melee, "stamina": stamina, "busy": busy, "vest": (held_byte >> 4) & 3, "helmet": held_byte >> 6})
	var me := b.get_u8()
	snap["me"] = -1 if me == 255 else me
	if me != 255:
		var s := {}
		s.vel = Vector3(b.get_float(), b.get_float(), b.get_float())
		s.health = b.get_u8()
		s.down_health = b.get_u8()
		s.bleed = b.get_u8()
		s.revive = b.get_u8() / 40.0
		s.slot = b.get_u8()
		s.weapons = []
		for i in 3:
			var wid := b.get_u8()
			var ammo := b.get_u8()
			if wid < WEAPONS.size():
				s.weapons.append({"id": WEAPONS[wid], "ammo": ammo})
		s.ammo = {}
		for t in AMMO_SYNC:
			s.ammo[t] = b.get_u16()
		var armor := b.get_u8()
		s.vest = armor & 15
		s.helmet = armor >> 4
		s.cash = b.get_u32()
		s.meds = {}
		for m in MEDS:
			s.meds[m] = b.get_u8()
		var med := b.get_u8()
		s.using_med = MEDS[med - 1] if med > 0 and med <= MEDS.size() else ""
		s.use_left = b.get_u8() / 10.0
		s.reload_left = b.get_u8() / 10.0
		s.tags = b.get_u8()
		s.extract_progress = b.get_u8() / 10.0
		s.infinite = b.get_u8() == 1
		s.throwables = {}
		for t in THROWABLES:
			s.throwables[t] = b.get_u8()
		s.blind = b.get_u8() / 10.0
		s.attachments = []
		for i in 3:
			s.attachments.append(attachments_from_mask(b.get_u8()))
		snap["self"] = s
	snap["time"] = b.get_float()
	snap["cuts"] = b.get_u16()
	snap["open"] = b.get_u8()
	snap["seats"] = []
	for e in LastCallConfig.EXTRACTIONS:
		snap.seats.append(b.get_u8())
	snap["shots"] = []
	var shots := b.get_u8()
	for i in shots:
		var seat := b.get_u8()
		var pos := Vector3(b.get_float(), b.get_float(), b.get_float())
		var zk := b.get_u8()
		var dmg := b.get_u8()
		snap.shots.append({"seat": seat, "pos": pos, "zone": ZONES[zk & 15] if (zk & 15) < ZONES.size() else "",
			"killed": zk & 16 != 0, "damage": dmg})
	snap["vehicles"] = _get_vehicles(b)
	return snap


## Attachments on one weapon as bits, in ItemTable.ATTACHMENTS order (CBT-008).
static func attachment_mask(attached: Dictionary) -> int:
	var ids := ItemTable.ATTACHMENTS.keys()
	var mask := 0
	for id in attached.values():
		var i := ids.find(id)
		if i >= 0:
			mask |= 1 << i
	return mask


static func attachments_from_mask(mask: int) -> Array:
	var out := []
	var ids := ItemTable.ATTACHMENTS.keys()
	for i in ids.size():
		if mask & (1 << i):
			out.append(ids[i])
	return out


## DR-058: 1 hands up, 2 stunned, 4 cuffed (0 = free; the common case costs nothing on the wire).
static func restraint_bits(p: PlayerBody) -> int:
	return (1 if p.surrendered else 0) | (2 if p.stun_left > 0.0 else 0) | (4 if p.cuffed else 0) | (8 if p.melee != null else 0)


const MELEE_MOVES := ["", "light", "heavy", "grapple", "dodge"]


## A fighter's state in one byte: phase (3 bits), move (3 bits), blocking (1 bit).
static func melee_byte(m: MeleeState) -> int:
	return int(m.phase) | (maxi(MELEE_MOVES.find(m.move), 0) << 3) | (64 if m.blocking else 0)


## The server's hand-to-hand state on a body. Puppets take it all; my own predicted body keeps its own moves and
## breath but always takes what the server decided happened to it (a stagger, a throw, a knockout).
static func apply_melee(p: PlayerBody, sb: Dictionary, own := false) -> void:
	var mb := int(sb.get("melee", -1))
	if mb < 0:
		return
	if p.melee == null:
		p.melee = MeleeState.new(p)
	var phase: MeleeState.Phase = (mb & 7) as MeleeState.Phase
	if own:
		var forced := [MeleeState.Phase.STAGGER, MeleeState.Phase.DOWN, MeleeState.Phase.KO]
		if phase in forced and p.melee.phase != phase:
			p.melee.phase = phase
			p.melee.move = ""
			p.melee.timer = 0.3
		elif p.melee.phase == MeleeState.Phase.KO and phase != MeleeState.Phase.KO:
			p.melee.reset()   # a new round: back on your feet
		p.melee.stamina = minf(p.melee.stamina, float(sb.get("stamina", 100)) + 12.0)   # never more breath than the server allows
		return
	p.melee.phase = phase
	var mv := (mb >> 3) & 7
	p.melee.move = MELEE_MOVES[mv] if mv < MELEE_MOVES.size() else ""
	p.melee.blocking = mb & 64 != 0
	p.melee.stamina = float(sb.get("stamina", 100))


## Puts the server's restraint state on a body (a puppet, or my own predicted one). A stun only needs to show, so a
## short stun is kept alive by each snapshot until the server says it is over.
## What someone's hands are busy with (D-1611), one byte: which (reload, a med, reviving, climbing, throwing) × 31 + how far through it.
const BUSY := ["reload", "bandage", "medkit", "adrenaline", "revive", "climb", "ladder", "throw"]
const BUSY_STEPS := 31


static func busy_byte(p: PlayerBody) -> int:
	if p.vitals.life != Vitals.Life.ALIVE:
		return 0
	var w := p.current_weapon()
	var climb := p.climb_kind()
	if climb != "":
		return 1 + BUSY.find(climb) * BUSY_STEPS
	if p.throw_left > 0.0:
		return 1 + BUSY.find("throw") * BUSY_STEPS + clampi(int(p.throw_progress() * BUSY_STEPS), 0, BUSY_STEPS - 1)
	if p.reviving != null:
		return 1 + BUSY.find("revive") * BUSY_STEPS
	if p.using_med != "":
		return 1 + BUSY.find(p.using_med) * BUSY_STEPS + clampi(int(p.med_progress() * BUSY_STEPS), 0, BUSY_STEPS - 1)
	if w and w.is_reloading():
		return 1 + clampi(int((1.0 - w.reload_left / maxf(w.data.reload_time, 0.01)) * BUSY_STEPS), 0, BUSY_STEPS - 1)
	return 0


## Onto another player's body here: looks only (`own` = your own body, whose reload and med are already known).
static func apply_busy(p: PlayerBody, sb: Dictionary, own := false) -> void:
	var v := int(sb.get("busy", 0)) - 1
	@warning_ignore("integer_division")
	var what: String = BUSY[v / BUSY_STEPS] if v >= 0 and v / BUSY_STEPS < BUSY.size() else ""
	var left := 1.0 - (v % BUSY_STEPS + 0.5) / BUSY_STEPS if v >= 0 else 0.0
	p.tending = what == "revive"
	if own:
		return
	p.climb_seen = what if what in ["climb", "ladder"] else ""
	p.throw_left = left * PlayerBody.THROW_S if what == "throw" else 0.0
	p.using_med = what if what in MEDS else ""
	p.use_left = left * float(ItemTable.MEDS[what].time) if what in MEDS else 0.0
	var w := p.current_weapon()
	if w:
		w.reload_left = left * w.data.reload_time if what == "reload" else 0.0


static func apply_restraint(p: PlayerBody, sb: Dictionary, bodies: Array) -> void:
	p.surrendered = sb.get("surrendered", false) == true
	if sb.get("stunned", false) == true:
		p.stun_left = maxf(p.stun_left, 0.3)
	else:
		p.stun_left = 0.0
	p.cuffed = sb.get("cuffed", false) == true
	var e := int(sb.get("escort", -1))
	p.escort = bodies[e] if p.cuffed and e >= 0 and e < bodies.size() else null
