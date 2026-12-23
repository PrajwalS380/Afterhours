class_name LatePhone
extends RefCounted
## A phone that stutters loses ticks for good: its count falls behind the server's, every later command looks old, is
## thrown away, and the server repeats the last one for ever: you run straight on and nothing you do counts (build 421).
## So when packets keep coming too late, the server goes back to the phone's own count. Still one command a tick, so
## nobody gains speed by it.

const PATIENCE := 6                      ## late packets in a row: a single slow one is normal

var _late := 0


## `newest`: the last tick the server used or holds for this phone. Gives the tick to go on after, or `newest`.
func after(cmds: Array, newest: int) -> int:
	if cmds.is_empty():
		return newest
	if (cmds.back() as InputCommand).tick > newest:
		_late = 0
		return newest
	_late += 1
	if _late < PATIENCE:
		return newest
	_late = 0
	return (cmds.front() as InputCommand).tick - 1      # all of this packet: a little store against the next stutter
