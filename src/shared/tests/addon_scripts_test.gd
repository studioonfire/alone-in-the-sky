# The load gate skips addons/, and the editor only logs a plugin that does not
# parse, so an update could quietly lose format-on-save (ADR 0016).
extends GdUnitTestSuite


func test_formatter_plugin_compiles_next_to_our_autoloads() -> void:
	var plugin: GDScript = load("res://addons/GDQuest_GDScript_formatter/plugin.gd")
	assert_object(plugin).is_not_null()
	assert_bool(plugin.can_instantiate()).is_true()
