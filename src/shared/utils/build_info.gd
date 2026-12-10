class_name BuildInfo
extends RefCounted
## Which build this is: the version (ADR 0019) and the commit it came from. CI
## writes `src/app/build_info.json` before exporting (git-ignored); a local build has
## none and reports "dev".

const PATH: String = "res://src/app/build_info.json"
const LOCAL: String = "dev"
const SHORT_LENGTH: int = 7


## The game's version, from [code]application/config/version[/code] (ADR 0019).
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))


## The first seven characters of the build's commit; [code]"dev"[/code] when
## the file is missing or unreadable.
static func commit(path: String = PATH) -> String:
	if not FileAccess.file_exists(path):
		return LOCAL
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return LOCAL
	var doc: Dictionary = parsed
	var raw: Variant = doc.get("commit")
	if not raw is String:
		return LOCAL
	var full: String = raw
	return full.left(SHORT_LENGTH) if full.length() >= SHORT_LENGTH else LOCAL
