extends RefCounted
## Command-line argument parsing shared by the dedicated server and tests.
## Accepts "--key value", "--key=value" and bare "--flag" (value true).

static func parse(args: PackedStringArray) -> Dictionary:
	var result := {}
	var i := 0
	while i < args.size():
		var arg := args[i]
		if arg.begins_with("--"):
			var body := arg.substr(2)
			if body.is_empty():
				i += 1
				continue
			if body.contains("="):
				var eq := body.find("=")
				result[body.substr(0, eq)] = body.substr(eq + 1)
			elif i + 1 < args.size() and not args[i + 1].begins_with("--"):
				result[body] = args[i + 1]
				i += 1
			else:
				result[body] = true
		i += 1
	return result


## Godot puts arguments after "--" in get_cmdline_user_args(); arguments it does not
## recognise stay in get_cmdline_args(). We read both so either style works.
static func current() -> Dictionary:
	var merged := parse(OS.get_cmdline_args())
	merged.merge(parse(OS.get_cmdline_user_args()), true)
	return merged
