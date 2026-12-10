class_name SaveStore
extends PersistentStore
## The player's progress: versioned JSON (ADR 0008), saved when the app goes to
## the background and at most once every two seconds otherwise (ADR 0007).
## Registered as the [code]Save[/code] autoload.

const PATH: String = "user://save.json"
## The version this build writes; older documents are migrated up to it.
const CURRENT_VERSION: int = 1

## The game's data. Content is referred to by stable string IDs
## ([code]"planet.mars"[/code]), never by path or index (ADR 0008).
var payload: Dictionary = { }
## True when the file was written by a newer game version: it is never
## overwritten, so a downgrade cannot destroy progress.
var read_only: bool = false

var _migrations: Array[Callable]
var _clock: GameClock


## The upgrade steps this build ships, one per version after the first:
## entry [code]i[/code] turns version [code]i + 1[/code] into [code]i + 2[/code].
## Raising [constant CURRENT_VERSION] adds a step here and a fixture test.
static func shipped_migrations() -> Array[Callable]:
	return []


## Brings [param doc] up to [param target]; [code]migrations[i][/code] turns
## version [code]i + 1[/code] into [code]i + 2[/code]. Returns an empty
## dictionary when a step is missing; version 0 (no version) has none.
static func migrate(doc: Dictionary, migrations: Array[Callable], target: int) -> Dictionary:
	var current: Dictionary = doc
	var version: int = version_of(current)
	while version < target and not current.is_empty():
		if version < 1 or version > migrations.size():
			current = { }
		else:
			current = migrations[version - 1].call(current)
			version += 1
			current["version"] = version
	return current


## The document's version; 0 when missing or not a number.
static func version_of(doc: Dictionary) -> int:
	var raw: Variant = doc.get("version", 0)
	var version: int = 0
	if raw is float:
		var number: float = raw
		version = int(number)
	elif raw is int:
		version = raw
	return version


func _init(
	path: String = PATH,
	migrations: Array[Callable] = shipped_migrations(),
	clock: GameClock = null,
	save_delay_sec: float = SAVE_DELAY_SEC,
) -> void:
	super(path, save_delay_sec)
	_migrations = migrations
	_clock = clock


func _ready() -> void:
	load_from_disk()


## Reads the Save; see [enum PersistentStore.LoadSource] for the outcomes.
func load_from_disk() -> void:
	read_only = false
	payload = { }
	var doc: Variant = _read_with_backup(_decode)
	if doc == null:
		return
	var loaded: Dictionary = doc
	read_only = version_of(loaded) > CURRENT_VERSION
	payload = loaded["payload"]


## Writes the Save now; [constant ERR_UNAVAILABLE] when it is read-only.
func save_to_disk() -> Error:
	if read_only:
		return ERR_UNAVAILABLE
	var doc: Dictionary = {
		"version": CURRENT_VERSION,
		"saved_at_ms": _clock_or_default().now_ms(),
		"payload": payload,
	}
	return _write(JSON.stringify(doc, "\t"))


# The document, migrated, or null when it is not a readable Save.
func _decode(text: String) -> Variant:
	var json: JSON = JSON.new()
	if text.is_empty() or json.parse(text) != OK or not json.data is Dictionary:
		return null
	var doc: Dictionary = json.data
	if not doc.get("payload") is Dictionary:
		return null
	# A newer document passes through unchanged and loads read-only.
	doc = migrate(doc, _migrations, CURRENT_VERSION)
	if doc.is_empty():
		return null
	return doc


func _clock_or_default() -> GameClock:
	if _clock == null:
		_clock = Clock
	return _clock
