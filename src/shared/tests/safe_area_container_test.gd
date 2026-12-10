# The safe-area margins: the OS's safe rect in window pixels, scaled to the
# stretched viewport, never negative.
extends GdUnitTestSuite


func test_margins_scale_to_viewport() -> void:
	var margins: Vector4 = SafeAreaContainer.margins(
		Rect2i(0, 100, 1080, 2250),
		Vector2i(1080, 2400),
		Vector2(720, 1600),
	)
	assert_vector(margins).is_equal_approx(Vector4(0, 66.67, 0, 33.33), Vector4.ONE * 0.01)


func test_landscape_cutout_on_left() -> void:
	var margins: Vector4 = SafeAreaContainer.margins(
		Rect2i(90, 0, 2310, 1080),
		Vector2i(2400, 1080),
		Vector2(1600, 720),
	)
	assert_vector(margins).is_equal_approx(Vector4(60, 0, 0, 0), Vector4.ONE * 0.01)


func test_margins_never_negative() -> void:
	var margins: Vector4 = SafeAreaContainer.margins(
		Rect2i(-10, -10, 1100, 2420),
		Vector2i(1080, 2400),
		Vector2(720, 1600),
	)
	assert_vector(margins).is_equal(Vector4.ZERO)


func test_no_safe_area_means_no_margins() -> void:
	var margins: Vector4 = SafeAreaContainer.margins(
		Rect2i(),
		Vector2i(1080, 2400),
		Vector2(720, 1600),
	)
	assert_vector(margins).is_equal(Vector4.ZERO)
