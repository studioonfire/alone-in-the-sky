# The Overlay base: closes once by its button or a tap on the backdrop, never
# by a tap inside its panel.
extends GdUnitTestSuite

const SCENE: PackedScene = preload("res://src/shared/components/overlay.tscn")


func test_close_button_emits_closed_once() -> void:
	var overlay: Overlay = await _overlay()
	var seen: Array[int] = _count_closed(overlay)
	var button: Button = overlay.get_node("%CloseButton")
	await Taps.tap_control(button)
	assert_int(seen.size()).is_equal(1)


func test_second_close_is_ignored() -> void:
	var overlay: Overlay = await _overlay()
	var seen: Array[int] = _count_closed(overlay)
	overlay.close()
	overlay.close()
	assert_int(seen.size()).is_equal(1)


func test_tap_on_backdrop_closes() -> void:
	var overlay: Overlay = await _overlay()
	var seen: Array[int] = _count_closed(overlay)
	await Taps.tap(overlay.get_viewport(), Vector2(2, 2))
	assert_int(seen.size()).is_equal(1)


func test_other_buttons_on_backdrop_do_not_close() -> void:
	var overlay: Overlay = await _overlay()
	var seen: Array[int] = _count_closed(overlay)
	for button: MouseButton in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_DOWN]:
		await Taps.tap(overlay.get_viewport(), Vector2(2, 2), button)
	assert_int(seen.size()).is_equal(0)


func test_tap_inside_panel_does_not_close() -> void:
	var overlay: Overlay = await _overlay()
	var seen: Array[int] = _count_closed(overlay)
	var content: Control = overlay.get_node("%Content")
	await Taps.tap_control(content)
	assert_int(seen.size()).is_equal(0)


func test_tap_inside_panel_reaches_panel() -> void:
	var overlay: Overlay = await _overlay()
	var panel: Control = overlay.get_node("%Panel")
	var presses: Array[int] = []
	panel.gui_input.connect(
		func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.is_pressed():
				presses.append(1),
	)
	var content: Control = overlay.get_node("%Content")
	await Taps.tap_control(content)
	assert_int(presses.size()).is_equal(1)


func _overlay() -> Overlay:
	var overlay: Overlay = auto_free(SCENE.instantiate())
	add_child(overlay)
	await get_tree().process_frame
	return overlay


func _count_closed(overlay: Overlay) -> Array[int]:
	var seen: Array[int] = []
	overlay.closed.connect(
		func() -> void:
			seen.append(1),
	)
	return seen
