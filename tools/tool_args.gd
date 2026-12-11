## The tools' arguments, given after `--` as name=value (`godot ... --script tools/epoch.gd -- days=60`).
class_name ToolArgs
extends RefCounted


## The value given for `name`, or `fallback`.
static func arg(name: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return fallback
