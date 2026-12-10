@abstract class_name PersistentStore
extends Node
## The base of every store that lives in one file: the Save and the Settings.
##
## Reads the file, falls back to its backup and then to defaults (ADR 0008),
## writes it atomically through [AtomicFile], and debounces writes so a burst of
## changes costs one write (ADR 0007). A subclass decodes and encodes its own
## format and implements [method save_to_disk]; everything that saves a store
## calls [method flush].

## Where the last load came from.
enum LoadSource {
	FRESH, ## Neither the file nor its backup exists: a fresh install.
	MAIN, ## The file was read.
	BACKUP, ## The file was unreadable; its backup was read.
	DEFAULTS, ## Both copies were unreadable; the store holds defaults.
}

## Seconds between a change and its write.
const SAVE_DELAY_SEC: float = 2.0

## Where the last load came from; a write after a [code]BACKUP[/code] load keeps
## the good backup instead of rotating it away.
var load_source: LoadSource = LoadSource.FRESH

var _path: String
var _timer: Timer = Timer.new()


func _init(path: String, save_delay_sec: float = SAVE_DELAY_SEC) -> void:
	_path = path
	_timer.one_shot = true
	_timer.wait_time = save_delay_sec
	_timer.timeout.connect(_on_save_timer)
	add_child(_timer)


## Writes the store now. [constant ERR_UNAVAILABLE] means the store chose not
## to write (the read-only Save); any other non-OK value is a failed write.
@abstract func save_to_disk() -> Error


## Writes the store now and logs a failed write; a deliberate skip
## ([constant ERR_UNAVAILABLE]) is not logged. The one way the game saves a
## store: the debounce timer and [code]Lifecycle[/code] both call it.
func flush() -> void:
	var error: Error = save_to_disk()
	if error != OK and error != ERR_UNAVAILABLE:
		push_error("%s: write failed (%s)" % [_path, error_string(error)])


## Writes the store once the save delay has passed without another request.
func request_save() -> void:
	_timer.start()


## True while a requested write is still waiting.
func has_pending_save() -> bool:
	return not _timer.is_stopped()


## Reads the file, else its backup; [param decode] turns text into the
## decoded value, or [code]null[/code] when the text is unreadable. Sets
## [member load_source] and returns [code]null[/code] when nothing was readable.
func _read_with_backup(decode: Callable) -> Variant:
	var backup: String = AtomicFile.backup_of(_path)
	if not AtomicFile.exists(_path) and not AtomicFile.exists(backup):
		load_source = LoadSource.FRESH
		return null
	load_source = LoadSource.MAIN
	var value: Variant = decode.call(AtomicFile.read_text(_path))
	if value == null:
		push_error("%s is unreadable, trying the backup" % _path)
		load_source = LoadSource.BACKUP
		value = decode.call(AtomicFile.read_text(backup))
	if value == null:
		push_error("%s has no readable copy, starting from defaults" % _path)
		load_source = LoadSource.DEFAULTS
	return value


## Writes [param text] atomically, keeping the backup after a recovery.
func _write(text: String) -> Error:
	var rotate: bool = load_source != LoadSource.BACKUP
	var error: Error = AtomicFile.write_text(_path, text, rotate)
	if error == OK:
		load_source = LoadSource.MAIN
		# Saved now, so a write still waiting on the debounce would repeat it.
		_timer.stop()
	return error


func _on_save_timer() -> void:
	flush()
