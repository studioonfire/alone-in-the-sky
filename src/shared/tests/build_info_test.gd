# The build's commit, as CI writes it into src/app/build_info.json; "dev" for a
# local build.
extends GdUnitTestSuite

const ROOT: String = "user://test_build_info"


func test_missing_file_is_dev() -> void:
	assert_str(BuildInfo.commit(ROOT.path_join("missing.json"))).is_equal("dev")


func test_reads_short_commit() -> void:
	var path: String = _write("good.json", '{"commit": "0123456789abcdef"}')
	assert_str(BuildInfo.commit(path)).is_equal("0123456")


func test_garbage_is_dev() -> void:
	assert_str(BuildInfo.commit(_write("garbage.json", "{not json"))).is_equal("dev")
	assert_str(BuildInfo.commit(_write("number.json", '{"commit": 7}'))).is_equal("dev")


func _write(file_name: String, text: String) -> String:
	var path: String = ROOT.path_join(file_name)
	assert_int(DirAccess.make_dir_recursive_absolute(ROOT)).is_equal(OK)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	assert_bool(file.store_string(text)).is_true()
	file.close()
	return path
