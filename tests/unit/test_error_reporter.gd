extends "res://tests/test_case.gd"
## Error reporting (OPS-010): DSN parsing, event shape, privacy, dedupe.


func test_dsn_parsing() -> void:
	ErrorReporter._parse_dsn("https://abc123@o42.ingest.sentry.io/789")
	assert_eq(ErrorReporter.endpoint, "https://o42.ingest.sentry.io/api/789/envelope/")
	assert_eq(ErrorReporter.public_key, "abc123")
	ErrorReporter._parse_dsn("not a dsn")
	assert_false(ErrorReporter.enabled(), "a bad DSN switches reporting off")
	ErrorReporter._parse_dsn("")
	assert_false(ErrorReporter.enabled())


func test_event_has_location_but_no_personal_data() -> void:
	NetService.player_name = "Prajwal-Secret"
	var event := ErrorReporter.build_event({"message": "Invalid call", "file": "res://game/x.gd", "line": 12,
		"frames": [{"function": "_ready", "filename": "res://game/x.gd", "lineno": 12}]})
	assert_eq(event.level, "error")
	assert_eq(event.tags.where, "x.gd:12")
	assert_true(str(event.release).begins_with("afterhours@"))
	assert_eq(event.exception.values[0].stacktrace.frames[0].lineno, 12)
	assert_false(JSON.stringify(event).contains("Prajwal-Secret"), "never includes the player's name")
	assert_false(JSON.stringify(event).contains(BackendService.get_device_id()), "never includes the device id")
	NetService.player_name = "Player"


func test_errors_are_captured_once() -> void:
	var before := ErrorReporter.captured.size()
	ErrorReporter._queue({"message": "boom-unique-77", "file": "a.gd", "line": 1, "frames": []})
	ErrorReporter._queue({"message": "boom-unique-77", "file": "a.gd", "line": 1, "frames": []})
	assert_eq(ErrorReporter.captured.size(), before + 1, "duplicates are reported once")
