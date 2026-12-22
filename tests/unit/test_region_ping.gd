extends "res://tests/test_case.gd"
## MM-006 (D-1176): ping to each region, best of 3, shown in the lobby and sent with find_match.

var _times := {}
var _asked: Array = []


func _regions() -> Dictionary:
	return {"ok": true, "data": {"default": "in-west", "regions": [{"id": "in-west", "name": "Mumbai", "ping_url": ""},
		{"id": "in-south", "name": "Chennai", "ping_url": "https://south.example/healthcheck"},
		{"id": "far", "name": "Far", "ping_url": "https://far.example/healthcheck"}]}}


func _request(url: String) -> int:
	_asked.append(url)
	var list: Array = _times.get(url, [-1])
	return int(list[(_asked.size() - 1) % list.size()])


func test_best_of_three_and_unreachable_regions() -> void:
	_times = {BackendService.base_url.trim_suffix("/") + "/healthcheck": [70, 50, 60],
		"https://south.example/healthcheck": [35, 90, 40], "https://far.example/healthcheck": [-1]}
	await RegionPing.refresh(_request, _regions)
	assert_eq(_asked.size(), 9, "3 tries each")
	assert_eq(RegionPing.pings, {"in-west": 50, "in-south": 35}, "an unreachable region is left out")
	assert_eq(RegionPing.best(), {"id": "in-south", "name": "Chennai", "ms": 35})
	assert_eq(RegionPing.label(), "Ping 35 ms · Chennai")
	assert_true(RegionPing.measured_ms > 0)
	RegionPing.pings = {}
	assert_eq(RegionPing.label(), "", "nothing before a measurement")
	RegionPing.measured_ms = 0
