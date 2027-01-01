extends "res://tests/test_case.gd"
## No job for a second thread is left behind when the game closes (D-2012).

func test_all_are_collected() -> void:
	LooseJobs.take_all()
	var did := [0]
	var lock := Mutex.new()
	var ids := []
	for i in 5:
		ids.append(LooseJobs.start(func() -> void:
			lock.lock()
			did[0] += 1
			lock.unlock()))
	LooseJobs.take(ids[0])
	assert_eq(LooseJobs.open(), 4)
	LooseJobs.take_all()
	assert_eq(LooseJobs.open(), 0)
	assert_eq(did[0], 5)


## A static list of jobs outlives every node: only LooseJobs may start those.
func test_clothes_and_gun_looks_use_it() -> void:
	for p: String in ["res://game/kv/things/clothes/kv_set.gd", "res://game/kv/machines/living/kv_living.gd"]:
		var t := FileAccess.get_file_as_string(p)
		assert_true(t.contains("LooseJobs.start("), p)
		assert_false(t.contains("WorkerThreadPool."), p)
