class_name ErrorCounter
extends Logger
## Counts every error the engine logs while the load gate runs (ADR 0013).
## `_log_error` is an engine virtual with eight parameters, so this file alone is
## excluded from gdlint (ADR 0027).

var _count: int = 0
var _mutex: Mutex = Mutex.new()


func _log_error(
	_function: String,
	_file: String,
	_line: int,
	_code: String,
	_rationale: String,
	_editor_notify: bool,
	error_type: int,
	_script_backtraces: Array[ScriptBacktrace],
) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	_mutex.lock()
	_count += 1
	_mutex.unlock()


## Errors logged so far.
func count() -> int:
	_mutex.lock()
	var value: int = _count
	_mutex.unlock()
	return value
