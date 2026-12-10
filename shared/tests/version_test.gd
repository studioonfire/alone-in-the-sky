# VERSION is the one version; project.godot mirrors it (ADR 0019).
extends GdUnitTestSuite


func test_project_version_matches_version_file() -> void:
	var file_version: String = FileAccess.get_file_as_string("res://VERSION").strip_edges()
	var project_version: String = ProjectSettings.get_setting("application/config/version")
	assert_str(project_version).is_equal(file_version)
