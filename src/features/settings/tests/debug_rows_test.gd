# The Settings Overlay's debug rows: shown in debug builds when there is a
# layer to toggle, wired to that layer and to pseudolocalization.
extends GdUnitTestSuite

const SCENE: PackedScene = preload("res://src/features/settings/components/debug_rows.tscn")

var _pseudo_before: bool


func before_test() -> void:
	_pseudo_before = TranslationServer.pseudolocalization_enabled


func after_test() -> void:
	TranslationServer.pseudolocalization_enabled = _pseudo_before


func test_rows_stay_hidden_without_a_layer() -> void:
	var rows: DebugRows = await _rows()
	rows.show_layer(null)
	assert_bool(rows.visible).is_false()


func test_debug_info_toggles_the_layer() -> void:
	var layer: CanvasLayer = auto_free(CanvasLayer.new())
	var rows: DebugRows = await _rows()
	rows.show_layer(layer)
	var debug_info: CheckButton = rows.get_node("%DebugInfo")
	assert_bool(rows.visible).is_true()
	assert_bool(debug_info.button_pressed).is_true()
	debug_info.button_pressed = false
	assert_bool(layer.visible).is_false()


func test_pseudolocalization_follows_its_switch() -> void:
	var rows: DebugRows = await _rows()
	var pseudo: CheckButton = rows.get_node("%Pseudolocalization")
	pseudo.button_pressed = true
	assert_bool(TranslationServer.pseudolocalization_enabled).is_true()
	pseudo.button_pressed = false
	assert_bool(TranslationServer.pseudolocalization_enabled).is_false()


func _rows() -> DebugRows:
	var rows: DebugRows = auto_free(SCENE.instantiate())
	add_child(rows)
	await get_tree().process_frame
	return rows
