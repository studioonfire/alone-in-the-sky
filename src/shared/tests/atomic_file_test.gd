# Atomic writes: .tmp, then backup rotation, then rename (ADR 0008).
extends GdUnitTestSuite

const ROOT: String = "user://test_atomic"


func test_write_then_read_round_trips() -> void:
	var path: String = ROOT.path_join("round_trip/data.txt")
	assert_int(AtomicFile.write_text(path, "hello")).is_equal(OK)
	assert_str(AtomicFile.read_text(path)).is_equal("hello")


func test_second_write_keeps_backup() -> void:
	var path: String = ROOT.path_join("backup/data.txt")
	assert_int(AtomicFile.write_text(path, "a")).is_equal(OK)
	assert_int(AtomicFile.write_text(path, "b")).is_equal(OK)
	assert_str(AtomicFile.read_text(path)).is_equal("b")
	assert_str(AtomicFile.read_text(AtomicFile.backup_of(path))).is_equal("a")


func test_write_without_rotation_keeps_old_backup() -> void:
	var path: String = ROOT.path_join("no_rotation/data.txt")
	assert_int(AtomicFile.write_text(path, "a")).is_equal(OK)
	assert_int(AtomicFile.write_text(path, "b")).is_equal(OK)
	assert_int(AtomicFile.write_text(path, "c", false)).is_equal(OK)
	assert_str(AtomicFile.read_text(path)).is_equal("c")
	assert_str(AtomicFile.read_text(AtomicFile.backup_of(path))).is_equal("a")


func test_missing_file_reads_empty() -> void:
	var path: String = ROOT.path_join("missing/data.txt")
	assert_bool(AtomicFile.exists(path)).is_false()
	assert_str(AtomicFile.read_text(path)).is_empty()


func test_creates_parent_folder() -> void:
	var path: String = ROOT.path_join("deep/er/still/data.txt")
	assert_int(AtomicFile.write_text(path, "x")).is_equal(OK)
	assert_bool(AtomicFile.exists(path)).is_true()
	assert_bool(AtomicFile.exists(path + ".tmp")).is_false()
