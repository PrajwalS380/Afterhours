extends "res://tests/test_case.gd"


func test_backend_starts_not_configured() -> void:
	assert_eq(BackendService.status_name(), "NOT_CONFIGURED")


func test_net_starts_not_configured() -> void:
	assert_eq(NetService.status_name(), "NOT_CONFIGURED")


func test_all_autoloads_present() -> void:
	for autoload_name in ["EventBus", "Settings", "BackendService", "NetService"]:
		assert_true(get_tree().root.has_node(autoload_name), autoload_name + " autoload missing")
