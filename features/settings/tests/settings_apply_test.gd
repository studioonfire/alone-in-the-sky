# The Settings applied: locale choice, bus volumes, setters, resume (ADR 0009).
extends GdUnitTestSuite

const ROOT: String = "user://test_settings_apply"

var _locale_before: String


func before_test() -> void:
	_locale_before = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale_before)
	for bus: String in SettingsStore.BUSES:
		var index: int = AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(index, false)
		AudioServer.set_bus_volume_db(index, 0.0)


func test_pick_locale_prefers_saved() -> void:
	assert_str(SettingsStore.pick_locale("it", "en")).is_equal("it")


func test_pick_locale_follows_supported_system() -> void:
	assert_str(SettingsStore.pick_locale("", "it")).is_equal("it")


func test_pick_locale_falls_back_to_english() -> void:
	assert_str(SettingsStore.pick_locale("", "fr")).is_equal("en")
	assert_str(SettingsStore.pick_locale("de", "fr")).is_equal("en")


func test_zero_volume_mutes_bus() -> void:
	var store: SettingsStore = _store("mute")
	store.music_volume = 0.0
	store.apply()
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music"))).is_true()
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX"))).is_false()


func test_bus_volume_db() -> void:
	assert_float(SettingsStore.bus_volume_db(1.0)).is_equal(0.0)
	assert_float(SettingsStore.bus_volume_db(0.5)).is_equal_approx(-6.02, 0.01)
	assert_float(SettingsStore.bus_volume_db(2.0)).is_equal(0.0)


func test_each_setter_applies() -> void:
	var store: SettingsStore = _store("setters")
	add_child(store)
	store.set_sfx_volume(0.0)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX"))).is_true()
	store.set_locale("it")
	assert_str(TranslationServer.get_locale()).is_equal("it")
	store.set_haptics_enabled(false)
	assert_bool(store.haptics_enabled).is_false()


func test_resume_reapplies_locale() -> void:
	var store: SettingsStore = _store("resume")
	store.locale = "it"
	store.notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_str(TranslationServer.get_locale()).is_equal("it")


func _store(case: String) -> SettingsStore:
	return auto_free(SettingsStore.new(_path(case)))


func _path(case: String) -> String:
	return ROOT.path_join(case).path_join("settings.cfg")
