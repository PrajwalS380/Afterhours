extends "res://tests/test_case.gd"
## Content packs (OPS-012, D-1079): manifest checks, resume after a dropped connection, checksum before use.


## A tiny HTTP server for the test: serves one blob, honours "Range: bytes=N-".
class BlobServer:
	extends Node
	var tcp := TCPServer.new()
	var blob := PackedByteArray()
	var port := 0
	var ranges: Array = []
	var _peers: Array = []

	func start() -> void:
		for p in range(7941, 7960):
			if tcp.listen(p, "127.0.0.1") == OK:
				port = p
				return

	func _process(_d: float) -> void:
		while tcp.is_connection_available():
			_peers.append({"s": tcp.take_connection(), "buf": ""})
		for c in _peers.duplicate():
			var s: StreamPeerTCP = c.s
			s.poll()
			var n := s.get_available_bytes()
			if n > 0:
				c.buf += s.get_utf8_string(n)
			if c.buf.contains("\r\n\r\n"):
				var start := 0
				for line in c.buf.split("\r\n"):
					if line.to_lower().begins_with("range: bytes="):
						start = int(line.substr(13).get_slice("-", 0))
				ranges.append(start)
				var body := blob.slice(start)
				var head := "HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [
					"206 Partial Content" if start > 0 else "200 OK", body.size()]
				s.put_data(head.to_utf8_buffer())
				s.put_data(body)
				_peers.erase(c)


func _pack(server: BlobServer, sha: String) -> Dictionary:
	return {"id": "maps_test", "version": 1, "kind": "maps", "size": server.blob.size(), "sha256": sha,
		"url": "http://127.0.0.1:%d/maps_test-1.pck" % server.port}


func test_manifest_is_checked() -> void:
	var good := "a".repeat(64)
	var m := PackManager.parse_manifest(JSON.stringify({"manifest_version": 2, "packs": [
		{"id": "maps_harbour", "version": 2, "kind": "maps", "size": 10, "sha256": good, "url": "https://cdn.example/maps_harbour-2.pck"},
		{"id": "voices_hi", "version": 1, "size": 10, "sha256": good, "url": "http://cdn.example/voices_hi-1.pck"},
		{"id": "Bad Id", "version": 1, "size": 10, "sha256": good, "url": "https://x/y"},
		{"id": "cos_x", "version": 1, "size": 10, "sha256": "short", "url": "https://x/y"}]}))
	assert_eq(m.packs.size(), 1, "http, bad ids and bad checksums are dropped (HTTPS only, AC2)")
	assert_eq(m.packs[0].id, "maps_harbour")
	assert_true(PackManager.parse_manifest("nope").has("error"))


func test_asks_before_big_or_low_data_downloads() -> void:
	var old := DataMeter.low_data()
	DataMeter.set_low_data(false)
	var small := {"id": "cos_a", "version": 1, "size": 1024 * 1024, "sha256": "", "url": ""}
	var big := {"id": "maps_b", "version": 1, "size": 80 * 1024 * 1024, "sha256": "", "url": ""}
	assert_eq(PackManager.decide(small, 10 * 1024 * 1024 * 1024), "auto")
	assert_eq(PackManager.decide(big, 10 * 1024 * 1024 * 1024), "ask_wifi", "big packs ask and recommend Wi-Fi (AC4)")
	assert_eq(PackManager.decide(big, 60 * 1024 * 1024), "no_space", "not enough storage: a clear message")
	assert_true(PackManager.question(big, "ask_wifi").contains("Wi-Fi"))
	DataMeter.set_low_data(true)
	assert_eq(PackManager.decide(small, 10 * 1024 * 1024 * 1024), "ask", "low-data mode: everything asks")
	DataMeter.set_low_data(old)


func test_resume_and_checksum() -> void:
	var server := BlobServer.new()
	add_child(server)
	server.start()
	var data := PackedByteArray()
	for i in 300000:
		data.append(i * 7 % 251)
	server.blob = data
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	var sha := h.finish().hex_encode()
	var pm := PackManager.new()
	add_child(pm)
	var pack := _pack(server, sha)
	PackManager.remove(pack)
	pm.abort_after = 120000
	var first := await pm.download(pack)
	assert_true(first.contains("continue"), "the connection dropped: " + first)
	assert_false(PackManager.installed(pack))
	pm.abort_after = -1
	var second := await pm.download(pack)
	assert_eq(server.ranges, [0, 120000], "the second try asked only for the rest (Range, AC3)")
	assert_true(PackManager.installed(pack), "complete and checked: " + second)
	assert_eq(PackManager.sha256_file(PackManager.file_for(pack)), sha)
	PackManager.remove(pack)
	# A wrong checksum: never used, deleted, downloads again from zero next time.
	var bad := _pack(server, "0".repeat(64))
	var r := await pm.download(bad)
	assert_true(r.contains("damaged"), r)
	assert_false(PackManager.installed(bad), "a pack with a wrong checksum is never used (AC2)")
	assert_false(FileAccess.file_exists(PackManager.file_for(bad) + ".part"))
	pm.queue_free()
	server.tcp.stop()
	server.queue_free()
	await get_tree().process_frame
