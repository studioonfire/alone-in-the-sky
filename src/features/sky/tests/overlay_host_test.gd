# The OverlayHost: at most one Overlay open over the Sky (ADR 0006).
extends GdUnitTestSuite

const SCENE: PackedScene = preload("res://src/shared/components/overlay.tscn")


func test_open_then_close_top() -> void:
	var host: OverlayHost = _host()
	var overlay: Overlay = host.open(SCENE)
	assert_bool(host.has_open()).is_true()
	assert_object(overlay.get_parent()).is_same(host)
	assert_bool(host.close_top()).is_true()
	assert_bool(host.has_open()).is_false()


func test_close_top_without_overlay_is_false() -> void:
	var host: OverlayHost = _host()
	assert_bool(host.close_top()).is_false()


func test_opening_second_replaces_first() -> void:
	var host: OverlayHost = _host()
	var first: Overlay = host.open(SCENE)
	var closed: Array[int] = []
	first.closed.connect(
		func() -> void:
			closed.append(1),
	)
	var second: Overlay = host.open(SCENE)
	assert_int(closed.size()).is_equal(1)
	assert_bool(first.is_queued_for_deletion()).is_true()
	assert_bool(host.has_open()).is_true()
	assert_bool(host.close_top()).is_true()
	assert_bool(second.is_queued_for_deletion()).is_true()


func test_overlay_closing_itself_clears_host() -> void:
	var host: OverlayHost = _host()
	var overlay: Overlay = host.open(SCENE)
	overlay.close()
	assert_bool(host.has_open()).is_false()


func test_setup_runs_before_the_overlay_enters_the_tree() -> void:
	var host: OverlayHost = _host()
	var seen: Array[bool] = []
	host.open(
		SCENE,
		func(overlay: Overlay) -> void:
			seen.append(overlay.is_inside_tree()),
	)
	assert_array(seen).contains_exactly([false])


func _host() -> OverlayHost:
	var host: OverlayHost = auto_free(OverlayHost.new())
	add_child(host)
	return host
