extends "res://tests/test_case.gd"
## OPS-015 (D-1177): production builds only talk to the production server.

const BackendConfig := preload("res://game/core/backend_config.gd")
const BuildInfo := preload("res://game/core/build_info.gd")


func test_prod_builds_never_point_elsewhere() -> void:
	var BS := preload("res://game/autoload/backend_service.gd")
	assert_true(BS.may_point_at("dev", "https://dev.example", "http://127.0.0.1:7350"), "dev builds: tests and CI may")
	assert_true(BS.may_point_at("prod", "https://prod.example", "https://prod.example/"))
	assert_false(BS.may_point_at("prod", "https://prod.example", "https://dev.example"))
	assert_false(BS.may_point_at("prod", "https://prod.example", "http://127.0.0.1:7350"))


func test_this_build_is_dev() -> void:
	assert_eq(BackendConfig.ENVIRONMENT, "dev", "the repository always holds the dev settings; CI writes prod")
	assert_eq(BuildInfo.CHANNEL, "dev")
