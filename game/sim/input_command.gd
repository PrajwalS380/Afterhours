class_name InputCommand
extends RefCounted
## One physics tick of player intent (T-19).
## Offline, the local player applies it directly. From Step 1.3 the same bytes go to the
## authoritative server, which applies the SAME rule (PlayerBody.apply_command) — so offline
## and online movement can never drift apart. Sent 30×/s, so it stays tiny (20 bytes).

enum Flag { JUMP = 1, CROUCH = 2, SPRINT = 4, FIRE = 8, ADS = 16, RELOAD = 32, SWITCH = 64, INTERACT = 128 }

var tick := 0
var move := Vector2.ZERO   ## x = right, y = forward, each -1..1
var yaw := 0.0             ## body facing, radians
var pitch := 0.0           ## look up/down, radians
var buttons := 0
var action := 0            ## one-shot item action this tick (Action enum)
var view_tick := 0         ## online: the server tick the player was looking at (lag compensation, CBT-003)

enum Action { NONE = 0, USE_BANDAGE = 1, USE_MEDKIT = 2, USE_ADRENALINE = 3, PRONE = 4, THROW_FRAG = 5, THROW_SMOKE = 6, THROW_FLASH = 7, SIT = 8, SURRENDER = 9, VEHICLE = 10 }   ## PRONE toggles lying flat · SIT: sit on the nearest seat (DATE-002) · SURRENDER: hands up / down (DR-058) · VEHICLE: get in the nearest vehicle, or out of the one you're in (SYS-W12)

## CBT-014: dropping an item is an action too (DROP_FIRST + index here), so the server applies the same rule.
## Order matters: it is the network value. Append only.
const DROP_FIRST := 32
const DROP_ITEMS := ["ammo_9mm", "ammo_rifle", "ammo_marksman", "ammo_shell", "bandage", "medkit", "adrenaline", "frag", "smoke", "flash"]


static func drop_action(item_id: String) -> int:
	var i := DROP_ITEMS.find(item_id)
	return Action.NONE if i < 0 else DROP_FIRST + i


## "" when the action is not a drop.
static func drop_item_of(action_value: int) -> String:
	var i := action_value - DROP_FIRST
	return DROP_ITEMS[i] if i >= 0 and i < DROP_ITEMS.size() else ""


func is_held(button: int) -> bool:
	return buttons & button != 0


## Rounds `move` to what the network can carry, so the local prediction uses exactly
## the values the server will see.
func quantize() -> void:
	move = Vector2(_dq(_q(move.x)), _dq(_q(move.y)))


func to_bytes() -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u32(tick)
	b.put_8(_q(move.x))
	b.put_8(_q(move.y))
	b.put_float(yaw)
	b.put_float(pitch)
	b.put_u8(buttons)
	b.put_u8(action)
	b.put_u32(view_tick)
	return b.data_array


static func from_bytes(data: PackedByteArray) -> InputCommand:
	var b := StreamPeerBuffer.new()
	b.data_array = data
	var cmd := InputCommand.new()
	cmd.tick = b.get_u32()
	var mx := b.get_8()
	var my := b.get_8()
	cmd.move = Vector2(_dq(mx), _dq(my))
	cmd.yaw = b.get_float()
	cmd.pitch = b.get_float()
	cmd.buttons = b.get_u8()
	cmd.action = b.get_u8()
	cmd.view_tick = b.get_u32()
	return cmd


## A copy (used when the server repeats a player's last command because a packet was late).
func duplicate_command() -> InputCommand:
	return InputCommand.from_bytes(to_bytes())


static func _q(v: float) -> int:
	return clampi(roundi(clampf(v, -1.0, 1.0) * 127.0), -127, 127)


static func _dq(v: int) -> float:
	return float(v) / 127.0
