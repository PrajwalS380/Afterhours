class_name PackManager
extends Node
## Content packs (OPS-012, D-1079): maps, cosmetics and voices download separately, so the first install stays small.
##   manifest → {manifest_version, packs: [{id, version, kind, size, sha256, url}]}  (tools/packs/make_manifest.py)
##   • HTTPS only (plain http is refused, except 127.0.0.1 in tests).
##   • Downloads go to user://packs/<id>-<version>.pck.part and RESUME from where they stopped (HTTP Range).
##   • The SHA-256 is checked before a pack is used; a wrong one is deleted and only that pack downloads again.
##   • Asking first: every download asks in low-data mode; big ones (≥ BIG_BYTES) always ask and recommend Wi-Fi
##     (phones don't tell apps whether they're on Wi-Fi without a plugin, so the player decides). DataMeter rules.
##   • Not enough free space → a clear message and the list of packs that can be removed.
## Hosting (R2 or similar) needs the owner's approval (D-02); until a manifest URL is configured, nothing downloads.

signal progress(id: String, done: int, total: int)

const DIR := "user://packs"
const BIG_BYTES := 20 * 1024 * 1024
const CHUNK := 65536

var manifest := {}
var abort_after := -1               ## tests: stop a download after this many bytes (simulates a dropped connection)


## {} and a reason when the manifest isn't usable.
static func parse_manifest(text: String) -> Dictionary:
	var json := JSON.new()
	var m = json.data if json.parse(text) == OK else null   # (parse() doesn't print an error for bad input)
	if typeof(m) != TYPE_DICTIONARY or typeof(m.get("packs")) != TYPE_ARRAY:
		return {"error": "Bad pack list."}
	var packs := []
	for p in m.packs:
		if typeof(p) != TYPE_DICTIONARY:
			continue
		var id := str(p.get("id", ""))
		var url := str(p.get("url", ""))
		var sha := str(p.get("sha256", "")).to_lower()
		if not RegEx.create_from_string("^[a-z][a-z0-9_]{1,40}$").search(id) or sha.length() != 64 or not safe_url(url):
			continue
		packs.append({"id": id, "version": int(p.get("version", 0)), "kind": str(p.get("kind", "")), "size": int(p.get("size", 0)),
			"sha256": sha, "url": url})
	return {"manifest_version": int(m.get("manifest_version", 0)), "packs": packs}


static func safe_url(url: String) -> bool:
	return url.begins_with("https://") or url.begins_with("http://127.0.0.1:")


static func file_for(pack: Dictionary) -> String:
	return "%s/%s-%d.pck" % [DIR, pack.id, int(pack.version)]


static func sha256_file(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		h.update(f.get_buffer(CHUNK))
	return h.finish().hex_encode()


static func installed(pack: Dictionary) -> bool:
	return FileAccess.file_exists(file_for(pack))


## "auto", "ask", "ask_wifi" (big: recommend Wi-Fi) or "no_space".
static func decide(pack: Dictionary, space_left: int) -> String:
	var need := int(pack.size) - _part_size(pack)
	if space_left >= 0 and need > space_left - 50 * 1024 * 1024:   # keep 50 MB free for the phone
		return "no_space"
	if int(pack.size) >= BIG_BYTES:
		return "ask_wifi"
	return DataMeter.allow_download(need)


static func question(pack: Dictionary, how: String) -> String:
	match how:
		"ask_wifi":
			return UiKit.t("This pack is %s. Wi-Fi is best for big downloads. Download now?") % DataMeter.pretty(int(pack.size))
		"no_space":
			return UiKit.t("Not enough space for this pack (%s). Remove packs you don't use, or free up space.") % DataMeter.pretty(int(pack.size))
	return DataMeter.download_question(int(pack.size))


static func _part_size(pack: Dictionary) -> int:
	var part := file_for(pack) + ".part"
	if not FileAccess.file_exists(part):
		return 0
	var f := FileAccess.open(part, FileAccess.READ)
	return f.get_length() if f else 0


## Downloads (or resumes) one pack, checks it and mounts it. Returns "" or a short reason.
func download(pack: Dictionary) -> String:
	if not safe_url(str(pack.get("url", ""))):
		return "Downloads must use HTTPS."
	DirAccess.make_dir_recursive_absolute(DIR)
	var final := file_for(pack)
	if FileAccess.file_exists(final):
		return mount(pack)
	var part := final + ".part"
	var have := _part_size(pack)
	var problem := await _fetch(pack, part, have)
	if problem != "":
		return problem   # the .part stays: the next try resumes
	if sha256_file(part) != str(pack.sha256):
		DirAccess.remove_absolute(part)   # corrupt: start this pack again from zero next time
		LiveOps.track("pack_download", {"result": "bad_checksum"})
		return "The download was damaged. Try again."
	DirAccess.rename_absolute(part, final)
	LiveOps.track("pack_download", {"result": "ok"})
	return mount(pack)


func mount(pack: Dictionary) -> String:
	if sha256_file(file_for(pack)) != str(pack.sha256):
		DirAccess.remove_absolute(file_for(pack))
		return "The pack was damaged and has been removed. Download it again."
	if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(file_for(pack)), true):
		return "The pack couldn't be opened."
	return ""


static func remove(pack: Dictionary) -> void:
	for path in [file_for(pack), file_for(pack) + ".part"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## HTTP GET with Range from `offset`, appending to `part`. Works with servers that ignore Range (status 200:
## starts over).
func _fetch(pack: Dictionary, part: String, offset: int) -> String:
	var url: String = pack.url
	var tls := url.begins_with("https://")
	var rest := url.substr(8 if tls else 7)
	var slash := rest.find("/")
	var host_port := rest.substr(0, slash) if slash >= 0 else rest
	var path := rest.substr(slash) if slash >= 0 else "/"
	var host := host_port
	var port := 443 if tls else 80
	if host_port.contains(":"):
		host = host_port.get_slice(":", 0)
		port = int(host_port.get_slice(":", 1))
	var http := HTTPClient.new()
	var err := http.connect_to_host(host, port, TLSOptions.client() if tls else null)
	if err != OK:
		return "Couldn't reach the download server."
	while http.get_status() in [HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_RESOLVING]:
		http.poll()
		await get_tree().process_frame
	if http.get_status() != HTTPClient.STATUS_CONNECTED:
		return "Couldn't reach the download server."
	var headers := PackedStringArray(["User-Agent: AfterhoursPacks/1"])
	if offset > 0:
		headers.append("Range: bytes=%d-" % offset)
	http.request(HTTPClient.METHOD_GET, path, headers)
	while http.get_status() == HTTPClient.STATUS_REQUESTING:
		http.poll()
		await get_tree().process_frame
	if not http.has_response() or http.get_response_code() not in [200, 206]:
		return "The pack isn't available right now."
	var f: FileAccess
	if http.get_response_code() == 206 and offset > 0:
		f = FileAccess.open(part, FileAccess.READ_WRITE)
		f.seek_end()
	else:
		f = FileAccess.open(part, FileAccess.WRITE)
		offset = 0
	var got := offset
	var this_run := 0
	while http.get_status() == HTTPClient.STATUS_BODY:
		http.poll()
		var chunk := http.read_response_body_chunk()
		if chunk.is_empty():
			await get_tree().process_frame
			continue
		if abort_after >= 0 and this_run + chunk.size() > abort_after:
			chunk = chunk.slice(0, abort_after - this_run)
			f.store_buffer(chunk)
			f.close()
			http.close()
			DataMeter.add(this_run + chunk.size())
			return "The download stopped. It will continue from where it stopped."
		f.store_buffer(chunk)
		got += chunk.size()
		this_run += chunk.size()
		progress.emit(str(pack.id), got, int(pack.size))
	f.close()
	http.close()
	DataMeter.add(this_run)
	if got < int(pack.size):
		return "The download stopped. It will continue from where it stopped."
	return ""
