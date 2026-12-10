class_name GameClock
extends Node
## The one place that reads time (ADR 0025). Times are integer milliseconds
## UTC; progress is always [code]now - start[/code], never a sum of frame
## deltas. Registered as the [code]Clock[/code] autoload; tests build their own
## with a fixed source. Named [code]GameClock[/code] so it never shadows the
## autoload name.

var _source: Callable


## Milliseconds from [param start_ms] to [param now]; never negative, so a
## device clock set backwards cannot undo progress.
static func elapsed_ms(start_ms: int, now: int) -> int:
	return maxi(now - start_ms, 0)


## [param source] returns the current time in ms; the device clock by default.
func _init(source: Callable = Callable()) -> void:
	_source = source if source.is_valid() else _device_ms


## The current time, in integer milliseconds UTC.
func now_ms() -> int:
	var now: int = _source.call()
	return now


func _device_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)
