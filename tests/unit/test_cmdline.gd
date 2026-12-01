extends "res://tests/test_case.gd"

const Cmdline := preload("res://game/core/cmdline.gd")


func test_key_value_pairs() -> void:
	var args := Cmdline.parse(PackedStringArray(["--port", "7777", "--match-id", "abc"]))
	assert_eq(args.get("port"), "7777")
	assert_eq(args.get("match-id"), "abc")


func test_equals_style() -> void:
	var args := Cmdline.parse(PackedStringArray(["--token=s3cret=x"]))
	assert_eq(args.get("token"), "s3cret=x")


func test_bare_flag() -> void:
	var args := Cmdline.parse(PackedStringArray(["--server", "--port", "1"]))
	assert_eq(args.get("server"), true)
	assert_eq(args.get("port"), "1")


func test_ignores_positional_and_empty() -> void:
	var args := Cmdline.parse(PackedStringArray(["res://x.tscn", "--", "--a", "b"]))
	assert_eq(args.size(), 1)
	assert_eq(args.get("a"), "b")
