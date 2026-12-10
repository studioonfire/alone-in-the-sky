# The Settings Overlay shows the current Settings and changes them live.
extends GdUnitTestSuite

const SCENE: PackedScene = preload("res://src/features/settings/settings_overlay.tscn")
const ROOT: String = "user://test_settings_overlay"

var _locale_before: String


func before_test() -> void:
	_locale_before = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale_before)


func test_controls_show_current_values() -> void:
	var store: SettingsStore = _store("values")
	store.music_volume = 0.25
	store.sfx_volume = 0.5
	store.locale = "it"
	store.haptics_enabled = false
	var overlay: SettingsOverlay = await _overlay(store)
	var music: HSlider = overlay.get_node("%Music")
	var sfx: HSlider = overlay.get_node("%SoundEffects")
	var language: OptionButton = overlay.get_node("%Language")
	var haptics: CheckButton = overlay.get_node("%Haptics")
	assert_float(music.value).is_equal(0.25)
	assert_float(sfx.value).is_equal(0.5)
	assert_int(language.selected).is_equal(2)
	assert_bool(haptics.button_pressed).is_false()


func test_language_menu_lists_every_shipped_language() -> void:
	var overlay: SettingsOverlay = await _overlay(_store("languages"))
	var language: OptionButton = overlay.get_node("%Language")
	assert_int(language.item_count).is_equal(SettingsStore.LANGUAGES.size() + 1)
	assert_str(language.get_item_text(2)).is_equal("Italiano")


func test_slider_updates_settings() -> void:
	var store: SettingsStore = _store("slider")
	var overlay: SettingsOverlay = await _overlay(store)
	var music: HSlider = overlay.get_node("%Music")
	music.value = 0.35
	assert_float(store.music_volume).is_equal_approx(0.35, 0.001)


func test_language_choice_sets_locale() -> void:
	var store: SettingsStore = _store("language")
	var overlay: SettingsOverlay = await _overlay(store)
	var language: OptionButton = overlay.get_node("%Language")
	language.select(2)
	language.item_selected.emit(2)
	await get_tree().process_frame
	assert_str(store.locale).is_equal("it")
	var title: Label = overlay.get_node("%Title")
	assert_str(title.text).is_equal("Impostazioni")


func test_version_label_shows_version_and_commit() -> void:
	var overlay: SettingsOverlay = await _overlay(_store("version"))
	var version: Label = overlay.get_node("%Version")
	var expected: String = "%s (%s)" % [BuildInfo.version(), BuildInfo.commit()]
	assert_str(version.text).is_equal(expected)


func test_controls_are_big_enough_to_tap() -> void:
	var overlay: SettingsOverlay = await _overlay(_store("sizes"))
	for path: String in ["%Music", "%SoundEffects", "%Language", "%Haptics"]:
		var control: Control = overlay.get_node(path)
		assert_float(control.get_combined_minimum_size().y).is_greater_equal(96.0)


func test_language_choices_are_big_enough_to_tap() -> void:
	var overlay: SettingsOverlay = await _overlay(_store("popup"))
	var language: OptionButton = overlay.get_node("%Language")
	var popup: PopupMenu = language.get_popup()
	var row: float = popup.get_contents_minimum_size().y / popup.item_count
	assert_float(row).is_greater_equal(96.0)


func test_without_settings_it_still_closes() -> void:
	var overlay: SettingsOverlay = auto_free(SCENE.instantiate())
	add_child(overlay)
	await get_tree().process_frame
	var seen: Array[int] = []
	overlay.closed.connect(
		func() -> void:
			seen.append(1),
	)
	var close: Button = overlay.get_node("%CloseButton")
	await Taps.tap_control(close)
	assert_int(seen.size()).is_equal(1)


func test_debug_rows_control_the_debug_layer() -> void:
	var layer: CanvasLayer = auto_free(CanvasLayer.new())
	var overlay: SettingsOverlay = auto_free(SCENE.instantiate())
	overlay.settings = _store("debug")
	overlay.debug_layer = layer
	add_child(overlay)
	await get_tree().process_frame
	var rows: DebugRows = overlay.get_node("%DebugRows")
	var debug_info: CheckButton = rows.get_node("%DebugInfo")
	assert_bool(rows.visible).is_true()
	debug_info.button_pressed = false
	assert_bool(layer.visible).is_false()


func _store(case: String) -> SettingsStore:
	var store: SettingsStore = auto_free(SettingsStore.new(ROOT.path_join(case).path_join("s.cfg")))
	add_child(store)
	return store


func _overlay(store: SettingsStore) -> SettingsOverlay:
	var overlay: SettingsOverlay = auto_free(SCENE.instantiate())
	overlay.settings = store
	add_child(overlay)
	await get_tree().process_frame
	return overlay
