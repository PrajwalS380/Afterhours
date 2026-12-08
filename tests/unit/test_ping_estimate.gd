extends "res://tests/test_case.gd"
## MM-001 (D-1133): the phone's ping is the quickest recent round trip to the server; -1 until something was measured.


func test_ping_is_the_quickest_recent_round_trip() -> void:
	assert_eq(BackendService.ping_from([]), -1, "nothing measured yet")
	assert_eq(BackendService.ping_from([180, 64, 220, 95]), 64)
	assert_eq(BackendService.ping_from([9000]), 2000, "capped like the server does")
	assert_eq(BackendService.PING_SAMPLES, 10)
