class_name LooseJobs
extends RefCounted
## Work for a second thread that belongs to no node, so no _exit_tree waits for it. A job nobody collects crashes the engine
## when the game closes: its script is already gone when the engine lets go of it (D-2012). ErrorReporter collects them all at the end.
##   var id := LooseJobs.start(func() -> void: …)
##   if LooseJobs.done(id): LooseJobs.take(id)

static var _open := {}


static func start(what: Callable, about := "") -> int:
	var id := WorkerThreadPool.add_task(what, true, about)
	_open[id] = true
	return id


static func done(id: int) -> bool:
	return WorkerThreadPool.is_task_completed(id)


## Waits for it if it isn't done.
static func take(id: int) -> void:
	WorkerThreadPool.wait_for_task_completion(id)
	_open.erase(id)


static func take_all() -> void:
	for id: int in _open.keys():
		take(id)


static func open() -> int:
	return _open.size()
