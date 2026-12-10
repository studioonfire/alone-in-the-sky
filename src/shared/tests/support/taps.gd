class_name Taps
extends RefCounted
## A tap for tests: a left-button press and release pushed into the viewport
## (AGENTS.md § Idioms). Headless runs give the window a size that the
## canvas_items stretch turns into a scale, so the event is pushed in viewport
## (local) coordinates.


## Taps at [param at], in viewport coordinates, with [param button]
## (another button stands for a right-click or a wheel step).
static func tap(viewport: Viewport, at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.button_mask = (1 << (button - 1)) if pressed else 0
		event.pressed = pressed
		event.position = at
		event.global_position = at
		viewport.push_input(event, true)
		await viewport.get_tree().process_frame


## Taps the centre of [param control].
static func tap_control(control: Control) -> void:
	await tap(control.get_viewport(), control.get_global_rect().get_center())
