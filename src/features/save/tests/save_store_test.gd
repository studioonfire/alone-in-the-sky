# The Save: missing vs corrupt, backup recovery, read-only newer versions,
# debounced writes (ADRs 0007, 0008).
extends GdUnitTestSuite

const ROOT: String = "user://test_save"
const NOW_MS: int = 1_700_000_000_123
const DELAY_SEC: float = 0.05


func test_fresh_install_is_fresh_and_writable() -> void:
	var store: SaveStore = _store("fresh")
	store.load_from_disk()
	assert_int(store.load_source).is_equal(PersistentStore.LoadSource.FRESH)
	assert_bool(store.payload.is_empty()).is_true()
	assert_bool(store.read_only).is_false()


func test_round_trip() -> void:
	var store: SaveStore = _store("round_trip")
	store.payload = { "ship": "ship.first" }
	assert_int(store.save_to_disk()).is_equal(OK)
	var again: SaveStore = _store("round_trip")
	again.load_from_disk()
	assert_int(again.load_source).is_equal(PersistentStore.LoadSource.MAIN)
	assert_dict(again.payload).is_equal({ "ship": "ship.first" })


func test_ready_loads_from_disk() -> void:
	var store: SaveStore = _store("ready")
	store.payload = { "planet": "planet.mars" }
	assert_int(store.save_to_disk()).is_equal(OK)
	var again: SaveStore = _store("ready")
	add_child(again)
	assert_dict(again.payload).is_equal({ "planet": "planet.mars" })


func test_corrupt_file_falls_back_to_backup() -> void:
	var store: SaveStore = _store("corrupt")
	store.payload = { "step": 1 }
	assert_int(store.save_to_disk()).is_equal(OK)
	store.payload = { "step": 2 }
	assert_int(store.save_to_disk()).is_equal(OK)
	_write(_path("corrupt"), "{not json")
	var again: SaveStore = _store("corrupt")
	again.load_from_disk()
	assert_int(again.load_source).is_equal(PersistentStore.LoadSource.BACKUP)
	assert_dict(again.payload).is_equal({ "step": 1.0 })


func test_save_after_recovery_keeps_good_backup() -> void:
	var store: SaveStore = _store("recovery")
	store.payload = { "step": 1 }
	assert_int(store.save_to_disk()).is_equal(OK)
	store.payload = { "step": 2 }
	assert_int(store.save_to_disk()).is_equal(OK)
	_write(_path("recovery"), "{not json")
	var recovered: SaveStore = _store("recovery")
	recovered.load_from_disk()
	assert_int(recovered.save_to_disk()).is_equal(OK)
	_write(_path("recovery"), "{not json again")
	var last: SaveStore = _store("recovery")
	last.load_from_disk()
	assert_int(last.load_source).is_equal(PersistentStore.LoadSource.BACKUP)
	assert_dict(last.payload).is_equal({ "step": 1.0 })


func test_corrupt_without_backup_gives_defaults() -> void:
	_write(_path("no_backup"), "{not json")
	var store: SaveStore = _store("no_backup")
	store.load_from_disk()
	assert_int(store.load_source).is_equal(PersistentStore.LoadSource.DEFAULTS)
	assert_bool(store.payload.is_empty()).is_true()


func test_leftover_tmp_is_ignored() -> void:
	var store: SaveStore = _store("leftover")
	store.payload = { "good": true }
	assert_int(store.save_to_disk()).is_equal(OK)
	_write(_path("leftover") + ".tmp", "{half writ")
	var again: SaveStore = _store("leftover")
	again.load_from_disk()
	assert_int(again.load_source).is_equal(PersistentStore.LoadSource.MAIN)
	assert_dict(again.payload).is_equal({ "good": true })


func test_newer_version_is_read_only() -> void:
	var newer: String = '{"version": 99, "saved_at_ms": 1, "payload": {"x": 1}}'
	_write(_path("newer"), newer)
	var store: SaveStore = _store("newer")
	store.load_from_disk()
	assert_bool(store.read_only).is_true()
	assert_int(store.save_to_disk()).is_equal(ERR_UNAVAILABLE)
	assert_error(store.flush).is_success()
	assert_str(AtomicFile.read_text(_path("newer"))).is_equal(newer)


func test_saved_at_is_integer_ms() -> void:
	var store: SaveStore = _store("saved_at")
	assert_int(store.save_to_disk()).is_equal(OK)
	var text: String = AtomicFile.read_text(_path("saved_at"))
	assert_str(text).contains('"saved_at_ms": %d' % NOW_MS)
	var doc: Dictionary = JSON.parse_string(text)
	var raw: float = doc["saved_at_ms"]
	assert_int(int(raw)).is_equal(NOW_MS)


func test_unmigratable_version_is_treated_as_corrupt() -> void:
	_write(_path("unmigratable"), '{"payload": {}}')
	var store: SaveStore = _store("unmigratable")
	store.load_from_disk()
	assert_int(store.load_source).is_equal(PersistentStore.LoadSource.DEFAULTS)


func test_request_save_debounces() -> void:
	var writes: Array[int] = []
	var clock: GameClock = auto_free(
		GameClock.new(
			func() -> int:
				writes.append(1)
				return NOW_MS,
		),
	)
	var store: SaveStore = auto_free(SaveStore.new(_path("debounce"), [], clock, DELAY_SEC))
	add_child(store)
	store.request_save()
	store.request_save()
	assert_bool(store.has_pending_save()).is_true()
	await get_tree().create_timer(DELAY_SEC * 4.0).timeout
	assert_bool(store.has_pending_save()).is_false()
	assert_int(writes.size()).is_equal(1)
	assert_bool(AtomicFile.exists(_path("debounce"))).is_true()


func test_saving_now_cancels_the_pending_save() -> void:
	var store: SaveStore = _store("cancel")
	add_child(store)
	store.request_save()
	assert_bool(store.has_pending_save()).is_true()
	assert_int(store.save_to_disk()).is_equal(OK)
	assert_bool(store.has_pending_save()).is_false()


func _store(case: String) -> SaveStore:
	var clock: GameClock = auto_free(
		GameClock.new(
			func() -> int:
				return NOW_MS,
		)
	)
	return auto_free(SaveStore.new(_path(case), [], clock))


func _path(case: String) -> String:
	return ROOT.path_join(case).path_join("save.json")


func _write(path: String, text: String) -> void:
	assert_int(DirAccess.make_dir_recursive_absolute(path.get_base_dir())).is_equal(OK)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	assert_bool(file.store_string(text)).is_true()
	file.close()
