class_name TapInput
extends RefCounted
## What counts as a tap on a background (gdscript-style.md § Input): a pressed
## left button. A touch arrives as one through emulate_mouse_from_touch; a wheel
## step or a right-click is a button press too and is not a tap.


## True when [param event] is a tap.
static func is_tap(event: InputEvent) -> bool:
	var press: InputEventMouseButton = event as InputEventMouseButton
	return press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT
