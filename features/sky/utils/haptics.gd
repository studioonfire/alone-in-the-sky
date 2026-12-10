class_name Haptics
extends RefCounted
## A short vibration on taps, when the player has haptics on. Does nothing on
## platforms without a vibration motor.

const TAP_MS: int = 15


## Vibrates briefly when [param enabled].
static func tap(enabled: bool) -> void:
	if enabled:
		Input.vibrate_handheld(TAP_MS)
