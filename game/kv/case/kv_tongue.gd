class_name KvTongue
## Case texts in the player's language (D-1732). The server sends finished English lines, made from pieces with a
## name, a day or a hand in them. This finds the piece a line was made from, and fills the translated piece.
## A line it doesn't know stays as it is.

const FILE := "res://game/kv/case/pieces.json"      ## made by tools/kv/practice_cases.js from the server's pieces

static var _pics := {}                              ## piece → the name of its picture
static var _pieces: Array = []                      ## [[RegEx, English piece, its open places]]


static func say(line: String) -> String:
	if line == "" or TranslationServer.get_locale().begins_with("en"):
		return line
	var whole := String(TranslationServer.translate(line))
	if whole != line:
		return whole
	if _pieces.is_empty():
		_read()
	for p: Array in _pieces:
		var m: RegExMatch = (p[0] as RegEx).search(line)
		if m == null:
			continue
		var piece := String(TranslationServer.translate(p[1]))
		if piece == p[1]:
			return line                             # not translated yet: better all English than half
		for name: String in p[2]:
			piece = piece.replace("{%s}" % name, String(TranslationServer.translate(m.get_string(name))))
		return piece
	return line


## → {piece, pic, fill: {who, day, hand …}} for a line the server made, {} for any other. `pic` names its picture.
static func piece(line: String) -> Dictionary:
	if _pieces.is_empty():
		_read()
	if _pics.has(line):
		return {"piece": line, "pic": _pics[line], "fill": {}}
	for p: Array in _pieces:
		var m: RegExMatch = (p[0] as RegEx).search(line)
		if m:
			var fill := {}
			for name: String in p[2]:
				fill[name] = m.get_string(name)
			return {"piece": p[1], "pic": _pics.get(p[1], ""), "fill": fill}
	return {}


static func _read() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var words: Dictionary = d.words
	for i in d.lines.size():
		_pics[d.lines[i]] = d.pics[i]
	for piece: String in d.lines:
		var open := []
		var find := _plain(piece)
		for name: String in words:
			var mark := "{%s}" % name
			if not mark in piece:
				continue
			open.append(name)
			find = find.replace(_plain(mark), "(?<%s>%s)" % [name, "|".join((words[name] as Array).map(_plain))])
		if not open.is_empty():
			_pieces.append([RegEx.create_from_string("^" + find + "$"), piece, open])


static func _plain(text: Variant) -> String:
	var out := ""
	for c in str(text):
		out += "\\" + c if c in "\\.^$|?*+()[]{}" else c
	return out
