class_name CalmStart
extends RefCounted
## Right after joining, the phone still loads and may freeze for a moment. A first step sent before that freeze is
## repeated by the server until the next one comes, and pulls you about a metre away (build 418). So the first command
## waits for five quick pictures in a row, two seconds at most. The server lets your body stand still until then.

const QUICK_MS := 100
const FRAMES := 5
const LONGEST := 60                      ## ticks: a slow phone starts anyway

var calm := false
var _ticks := 0
var _frames := 0
var _frame := -1
var _ms := -1


## Asked once each tick. Several ticks can fall into one picture when the phone catches up.
func now(frame: int, ms: int) -> bool:
	if calm:
		return true
	_ticks += 1
	if frame != _frame:
		_frames = _frames + 1 if _ms >= 0 and ms - _ms < QUICK_MS else 0
		_frame = frame
		_ms = ms
	calm = _frames >= FRAMES or _ticks >= LONGEST
	return calm
