# The Menu button reveals the Overlay buttons; each Overlay button asks for its
# Overlay.
extends GdUnitTestSuite

const SCENE: PackedScene = preload("res://src/features/sky/components/menu_buttons.tscn")


func test_starts_hidden() -> void:
	var buttons: MenuButtons = await _buttons()
	assert_bool(buttons.is_revealed()).is_false()


func test_toggle_reveals_and_hides() -> void:
	var buttons: MenuButtons = await _buttons()
	buttons.toggle()
	assert_bool(buttons.is_revealed()).is_true()
	buttons.toggle()
	assert_bool(buttons.is_revealed()).is_false()


func test_menu_button_tap_reveals() -> void:
	var buttons: MenuButtons = await _buttons()
	var menu: Button = buttons.get_node("%MenuButton")
	await Taps.tap_control(menu)
	assert_bool(buttons.is_revealed()).is_true()


func test_settings_button_requests_settings_overlay() -> void:
	var buttons: MenuButtons = await _buttons()
	var requested: Array[PackedScene] = []
	buttons.overlay_requested.connect(
		func(scene: PackedScene) -> void:
			requested.append(scene),
	)
	buttons.toggle()
	var settings: Button = buttons.get_node("%SettingsButton")
	await Taps.tap_control(settings)
	assert_array(requested).is_equal([MenuButtons.SETTINGS_OVERLAY])
	assert_bool(buttons.is_revealed()).is_false()


func test_every_tap_is_reported_for_haptics() -> void:
	var buttons: MenuButtons = await _buttons()
	var taps: Array[int] = []
	buttons.button_tapped.connect(
		func() -> void:
			taps.append(1),
	)
	var menu: Button = buttons.get_node("%MenuButton")
	await Taps.tap_control(menu)
	var settings: Button = buttons.get_node("%SettingsButton")
	await Taps.tap_control(settings)
	assert_int(taps.size()).is_equal(2)


func test_buttons_are_big_enough_to_tap() -> void:
	var buttons: MenuButtons = await _buttons()
	for path: String in ["%MenuButton", "%SettingsButton"]:
		var button: Button = buttons.get_node(path)
		assert_float(button.custom_minimum_size.x).is_greater_equal(96.0)
		assert_float(button.custom_minimum_size.y).is_greater_equal(96.0)


func _buttons() -> MenuButtons:
	var buttons: MenuButtons = auto_free(SCENE.instantiate())
	add_child(buttons)
	await get_tree().process_frame
	return buttons
