# The Sky: Back closes the open Overlay, then hides revealed buttons, then lets
# the game quit; a tap on the Sky hides the buttons; the title follows the
# language (ADRs 0006, 0007, 0009).
extends GdUnitTestSuite

const SCENE: PackedScene = preload("res://src/features/sky/sky.tscn")
const OVERLAY: PackedScene = preload("res://src/shared/components/overlay.tscn")

var _locale_before: String


func before_test() -> void:
	_locale_before = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale_before)


func test_back_closes_open_overlay_first() -> void:
	var sky: GameSky = await _sky()
	var buttons: MenuButtons = sky.get_node("%MenuButtons")
	var host: OverlayHost = sky.get_node("%OverlayHost")
	buttons.toggle()
	host.open(OVERLAY)
	assert_bool(sky.handle_back()).is_true()
	assert_bool(host.has_open()).is_false()
	assert_bool(buttons.is_revealed()).is_true()


func test_back_hides_revealed_buttons() -> void:
	var sky: GameSky = await _sky()
	var buttons: MenuButtons = sky.get_node("%MenuButtons")
	buttons.toggle()
	assert_bool(sky.handle_back()).is_true()
	assert_bool(buttons.is_revealed()).is_false()


func test_back_with_nothing_open_returns_false() -> void:
	var sky: GameSky = await _sky()
	assert_bool(sky.handle_back()).is_false()


func test_tap_on_sky_hides_buttons() -> void:
	var sky: GameSky = await _sky()
	var buttons: MenuButtons = sky.get_node("%MenuButtons")
	buttons.toggle()
	await Taps.tap(sky.get_viewport(), Vector2(40, 40))
	assert_bool(buttons.is_revealed()).is_false()


func test_wheel_on_sky_keeps_buttons() -> void:
	var sky: GameSky = await _sky()
	var buttons: MenuButtons = sky.get_node("%MenuButtons")
	buttons.toggle()
	await Taps.tap(sky.get_viewport(), Vector2(40, 40), MOUSE_BUTTON_WHEEL_UP)
	assert_bool(buttons.is_revealed()).is_true()


func test_title_follows_language() -> void:
	var sky: GameSky = await _sky()
	var title: Label = sky.get_node("%Title")
	TranslationServer.set_locale("it")
	await get_tree().process_frame
	assert_str(title.text).is_equal("Solo nel cielo")
	TranslationServer.set_locale("en")
	await get_tree().process_frame
	assert_str(title.text).is_equal("Alone in the sky")


func test_settings_overlay_gets_the_autoloads() -> void:
	var sky: GameSky = await _sky()
	var buttons: MenuButtons = sky.get_node("%MenuButtons")
	var host: OverlayHost = sky.get_node("%OverlayHost")
	buttons.overlay_requested.emit(MenuButtons.SETTINGS_OVERLAY)
	var overlay: SettingsOverlay = host.get_child(0)
	assert_object(overlay.settings).is_same(Settings)
	assert_object(overlay.debug_layer).is_same(DebugInfo)


func _sky() -> GameSky:
	var sky: GameSky = auto_free(SCENE.instantiate())
	add_child(sky)
	await get_tree().process_frame
	return sky
