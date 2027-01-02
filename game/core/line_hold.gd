class_name LineHold
extends RefCounted
## Sure messages to somebody who stands still (a phone building its night) wait here, in order, until the line is known again.
## Sent at once they go unanswered for seconds: ENet then believes in a line of seconds, one that is lost afterwards waits up to
## 20 s and everything behind it too, and the old ones end a line that is fine (D-5035).

const LEARNS_MS := 300                   ## the late answers come first; before them the old guess still looks right
const STOOD_MS := 1000                   ## who moves again sooner hasn't stood still: no answer came late
const MOST_MS := 3000                    ## a line that really is so slow: no longer than this

var _since_ms := 0
var _moves_ms := -1                      ## since when they move again; -1: still standing
var _waits: Array[PackedByteArray] = []


func _init(ms := 0) -> void:
	_since_ms = ms


func moves(ms: int) -> void:
	if _moves_ms < 0:
		_moves_ms = ms


## Still again, perhaps before it was let go from the last time. What waits goes on waiting.
func stands(ms: int) -> void:
	_since_ms = ms
	_moves_ms = -1


func moving() -> bool:
	return _moves_ms >= 0


## `wrong`: does ENet still take the line for a slow one?
func holds(ms: int, wrong: bool) -> bool:
	if _moves_ms >= 0 and _moves_ms - _since_ms < STOOD_MS:
		return false
	return _moves_ms < 0 or ms - _moves_ms < LEARNS_MS or wrong and ms - _moves_ms < MOST_MS


func wait(data: PackedByteArray) -> void:
	_waits.append(data)


func take() -> Array[PackedByteArray]:
	var l := _waits
	_waits = []
	return l
