extends "res://tests/test_case.gd"


func test_device_id_is_stable_and_long_enough() -> void:
	var first: String = BackendService.get_device_id()
	assert_true(first.length() >= 10, "Nakama needs at least 10 characters")
	assert_eq(BackendService.get_device_id(), first)


func test_user_id_parsed_from_jwt() -> void:
	# header.payload.signature — payload {"uid":"abc-123"} base64url without padding
	var payload := Marshalls.utf8_to_base64('{"uid":"abc-123"}').replace("=", "").replace("+", "-").replace("/", "_")
	assert_eq(BackendService._user_id_from_token("x." + payload + ".y"), "abc-123")


func test_not_configured_without_url() -> void:
	var old_url: String = BackendService.base_url
	BackendService.configure("")
	assert_false(BackendService.is_configured())
	assert_eq(BackendService.status_name(), "NOT_CONFIGURED")
	BackendService.configure(old_url)
