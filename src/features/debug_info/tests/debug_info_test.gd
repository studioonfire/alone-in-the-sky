# The debug corner's text, in a fixed order.
extends GdUnitTestSuite


func test_describe_formats_fixed_order() -> void:
	var info: Dictionary[String, String] = {
		"fps": "30",
		"version": "0.0.0",
		"commit": "0123456",
		"driver": "vulkan",
		"orientation": "portrait",
		"size": "720x1600",
		"safe": "0,66,0,33",
	}
	var expected: String = (
		"fps 30\nv0.0.0 0123456\ndriver vulkan\nportrait 720x1600\nsafe 0,66,0,33\n"
		+ "log user://logs/"
	)
	assert_str(DebugInfoLayer.describe(info)).is_equal(expected)


func test_refresh_fills_label() -> void:
	var layer: DebugInfoLayer = auto_free(DebugInfoLayer.new())
	add_child(layer)
	var label: Label = layer.get_node("SafeArea/Label")
	assert_str(label.text).starts_with("fps ")
	assert_str(label.text).ends_with("log user://logs/")
