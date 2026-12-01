extends "res://tests/test_case.gd"
## Live ops (B-10 client): consent-gated analytics queue and remote config reads.


func test_nothing_is_queued_without_consent() -> void:
	LiveOps.set_analytics_allowed(false)
	LiveOps.track("app_open")
	assert_eq(LiveOps.queue.size(), 0)


func test_events_are_cleaned_and_capped() -> void:
	LiveOps.apply_status({"optional": {"analytics": true}})
	LiveOps.track("match_end", {"mode": "LAST_CALL", "extracted": true, "placement": 2})
	assert_eq(LiveOps.queue[0], {"name": "match_end", "props": {"mode": "last_call", "extracted": "true", "placement": 2}})
	for i in LiveOps.QUEUE_MAX + 10:
		LiveOps.queue.append({"name": "app_open", "props": {}})
	LiveOps.track("app_open")   # offline (no session): flush does nothing, the queue is trimmed
	assert_eq(LiveOps.queue.size(), LiveOps.QUEUE_MAX)
	LiveOps.set_analytics_allowed(false)
	assert_eq(LiveOps.queue.size(), 0, "saying no later clears what was waiting")


func test_config_values_and_flags() -> void:
	LiveOps.config = {"version": 3, "values": {"store_featured": ["a"]}, "flags": {"afterparty": true}}
	assert_eq(LiveOps.value("store_featured"), ["a"])
	assert_eq(LiveOps.value("missing", 5), 5)
	assert_true(LiveOps.flag("afterparty"))
	assert_false(LiveOps.flag("unknown"))
	LiveOps.config = {}
