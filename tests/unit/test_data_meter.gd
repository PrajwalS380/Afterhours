extends "res://tests/test_case.gd"
## Low-data mode and the data meter (UX-008, D-1073).


func test_counts_only_during_a_match() -> void:
	DataMeter.end_match()
	var before := DataMeter.session_bytes
	DataMeter.add(1000)
	assert_eq(DataMeter.session_bytes, before + 1000)
	DataMeter.begin_match()
	assert_eq(DataMeter.match_bytes, 0)
	DataMeter.add(2048)
	DataMeter.add_http(100, 400)
	assert_eq(DataMeter.match_bytes, 2048 + 500 + DataMeter.HTTP_OVERHEAD)
	assert_eq(DataMeter.end_match(), 2048 + 500 + DataMeter.HTTP_OVERHEAD)
	DataMeter.add(5000)
	assert_eq(DataMeter.match_bytes, 2048 + 500 + DataMeter.HTTP_OVERHEAD, "nothing counted after the match")


func test_pretty_and_line() -> void:
	assert_eq(DataMeter.pretty(3 * 1048576 + 400000), "3.4 MB")
	assert_eq(DataMeter.pretty(820 * 1024), "820 KB")
	assert_eq(DataMeter.pretty(10), "1 KB")
	assert_true(DataMeter.match_line(2048).contains("2 KB"))


func test_no_automatic_downloads_in_low_data_mode() -> void:
	var old := DataMeter.low_data()
	DataMeter.set_low_data(false)
	assert_eq(DataMeter.allow_download(200 * 1024), "auto", "small things download by themselves normally")
	assert_eq(DataMeter.allow_download(40 * 1048576), "ask", "big packs always ask")
	DataMeter.set_low_data(true)
	assert_true(Settings.get_value("network", "low_data") == true, "the setting is saved (AC4)")
	assert_eq(DataMeter.allow_download(1024), "ask", "low-data mode: nothing downloads automatically (AC2)")
	assert_true(DataMeter.download_question(40 * 1048576).contains("40.0 MB"))
	DataMeter.set_low_data(old)


func test_real_enet_traffic_is_counted() -> void:
	var server := ENetConnection.new()
	assert_eq(server.create_host_bound("127.0.0.1", 7931, 4), OK)
	var client := ENetConnection.new()
	client.create_host(1)
	var peer := client.connect_to_host("127.0.0.1", 7931)
	DataMeter.begin_match()
	var sent := false
	for i in 60:
		server.service(0)
		var ev := client.service(0)
		if ev[0] == ENetConnection.EVENT_CONNECT and not sent:
			peer.send(0, PackedByteArray(range(200).map(func(_x: int) -> int: return 7)), ENetPacketPeer.FLAG_RELIABLE)
			sent = true
		await get_tree().process_frame
	DataMeter.poll(client)
	var used := DataMeter.end_match()
	assert_true(sent, "connected")
	assert_true(used >= 200, "the 200-byte packet plus headers was counted (%d)" % used)
	client.destroy()
	server.destroy()


func test_settings_toggle_and_results_line() -> void:
	var old := DataMeter.low_data()
	var panel: Node = load("res://game/ui/settings_panel.gd").new()
	add_child(panel)
	var toggle := panel.find_child("LowData", true, false) as CheckButton
	assert_true(toggle != null, "low-data switch in Settings (AC1)")
	toggle.button_pressed = not old
	assert_eq(DataMeter.low_data(), not old)
	DataMeter.set_low_data(old)
	panel.queue_free()
	DataMeter.begin_match()
	DataMeter.add(3 * 1048576)
	var r := ResultsScreen.new()
	add_child(r)
	r.show_results({"teams": [], "mode": "last_call"}, "You")
	var texts := r.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.any(func(t: String) -> bool: return t.contains("3.0 MB")), "data used this match on the results screen (AC3)")
	assert_false(DataMeter.in_match)
	r.queue_free()
	await get_tree().process_frame
