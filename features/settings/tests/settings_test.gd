# The Settings on disk: defaults, round trip, validation, debounced writes and
# backup recovery (ADRs 0007, 0008).
extends GdUnitTestSuite

const ROOT: String = "user://test_settings"


func test_defaults_on_fresh_install() -> void:
	var store: SettingsStore = _store("fresh")
	store.load_from_disk()
	assert_int(store.load_source).is_equal(PersistentStore.LoadSource.FRESH)
	assert_float(store.music_volume).is_equal(SettingsStore.DEFAULT_VOLUME)
	assert_float(store.sfx_volume).is_equal(SettingsStore.DEFAULT_VOLUME)
	assert_str(store.locale).is_empty()
	assert_bool(store.haptics_enabled).is_true()


func test_round_trip() -> void:
	var store: SettingsStore = _store("round_trip")
	store.music_volume = 0.25
	store.sfx_volume = 0.5
	store.locale = "it"
	store.haptics_enabled = false
	assert_int(store.save_to_disk()).is_equal(OK)
	var again: SettingsStore = _store("round_trip")
	again.load_from_disk()
	assert_int(again.load_source).is_equal(PersistentStore.LoadSource.MAIN)
	assert_float(again.music_volume).is_equal(0.25)
	assert_float(again.sfx_volume).is_equal(0.5)
	assert_str(again.locale).is_equal("it")
	assert_bool(again.haptics_enabled).is_false()


func test_out_of_range_volume_is_clamped() -> void:
	_write(_path("clamp"), "[settings]\nmusic_volume=3.0\nsfx_volume=-1.0\n")
	var store: SettingsStore = _store("clamp")
	store.load_from_disk()
	assert_float(store.music_volume).is_equal(1.0)
	assert_float(store.sfx_volume).is_equal(0.0)


func test_wrong_type_falls_back_to_default() -> void:
	_write(_path("wrong_type"), '[settings]\nmusic_volume="loud"\nhaptics_enabled=7\n')
	var store: SettingsStore = _store("wrong_type")
	store.load_from_disk()
	assert_int(store.load_source).is_equal(PersistentStore.LoadSource.MAIN)
	assert_float(store.music_volume).is_equal(SettingsStore.DEFAULT_VOLUME)
	assert_bool(store.haptics_enabled).is_true()


func test_unknown_saved_locale_is_dropped() -> void:
	_write(_path("locale"), '[settings]\nlocale="de"\n')
	var store: SettingsStore = _store("locale")
	store.load_from_disk()
	assert_str(store.locale).is_empty()


func test_setter_requests_save() -> void:
	var store: SettingsStore = _store("setter")
	add_child(store)
	store.set_music_volume(0.5)
	assert_bool(store.has_pending_save()).is_true()


func test_changed_is_emitted() -> void:
	var store: SettingsStore = _store("changed")
	add_child(store)
	var seen: Array[int] = []
	store.changed.connect(
		func() -> void:
			seen.append(1),
	)
	store.set_sfx_volume(0.3)
	assert_int(seen.size()).is_equal(1)


func test_setters_reject_bad_values() -> void:
	var store: SettingsStore = _store("reject")
	add_child(store)
	store.set_music_volume(5.0)
	store.set_locale("xx")
	assert_float(store.music_volume).is_equal(1.0)
	assert_str(store.locale).is_empty()


func test_save_after_recovery_keeps_good_backup() -> void:
	var store: SettingsStore = _store("recovery")
	store.music_volume = 0.1
	assert_int(store.save_to_disk()).is_equal(OK)
	store.music_volume = 0.2
	assert_int(store.save_to_disk()).is_equal(OK)
	_write(_path("recovery"), "not [ a config")
	var recovered: SettingsStore = _store("recovery")
	recovered.load_from_disk()
	assert_int(recovered.load_source).is_equal(PersistentStore.LoadSource.BACKUP)
	assert_int(recovered.save_to_disk()).is_equal(OK)
	_write(_path("recovery"), "not [ a config again")
	var last: SettingsStore = _store("recovery")
	last.load_from_disk()
	assert_int(last.load_source).is_equal(PersistentStore.LoadSource.BACKUP)
	assert_float(last.music_volume).is_equal(0.1)


func _store(case: String) -> SettingsStore:
	return auto_free(SettingsStore.new(_path(case)))


func _path(case: String) -> String:
	return ROOT.path_join(case).path_join("settings.cfg")


func _write(path: String, text: String) -> void:
	assert_int(DirAccess.make_dir_recursive_absolute(path.get_base_dir())).is_equal(OK)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	assert_bool(file.store_string(text)).is_true()
	file.close()
