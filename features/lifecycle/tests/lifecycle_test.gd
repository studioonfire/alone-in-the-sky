# The Lifecycle: what saves when the app leaves the foreground, and how Back
# and quitting reach the game (ADRs 0006, 0007).
extends GdUnitTestSuite

var _calls: Array[String] = []


func before_test() -> void:
	_calls.clear()


func test_paused_saves_all_in_order() -> void:
	var lifecycle: AppLifecycle = _lifecycle()
	lifecycle.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_array(_calls).is_equal(["first", "second"])


func test_close_request_saves() -> void:
	var lifecycle: AppLifecycle = _lifecycle()
	lifecycle.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	assert_array(_calls).is_equal(["first", "second"])


func test_failing_saver_does_not_stop_others() -> void:
	var lifecycle: AppLifecycle = auto_free(AppLifecycle.new())
	lifecycle.add_saver(
		func() -> void:
			_calls.append("broken")
			push_error("disk full"),
	)
	lifecycle.add_saver(_saver("after"))
	lifecycle.save_all()
	assert_array(_calls).is_equal(["broken", "after"])


func test_go_back_emits_back_requested() -> void:
	var lifecycle: AppLifecycle = _lifecycle()
	var seen: Array[int] = _count_back(lifecycle)
	lifecycle.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_int(seen.size()).is_equal(1)
	assert_array(_calls).is_empty()


func test_quit_saves_before_quitting() -> void:
	var lifecycle: AppLifecycle = _lifecycle()
	lifecycle.quit(
		func() -> void:
			_calls.append("quit"),
	)
	assert_array(_calls).is_equal(["first", "second", "quit"])


func test_focus_out_does_not_save() -> void:
	var lifecycle: AppLifecycle = _lifecycle()
	lifecycle.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_array(_calls).is_empty()


func test_escape_emits_back_requested() -> void:
	var lifecycle: AppLifecycle = _lifecycle()
	var seen: Array[int] = _count_back(lifecycle)
	var event: InputEventAction = InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	lifecycle._unhandled_input(event)
	assert_int(seen.size()).is_equal(1)


func _lifecycle() -> AppLifecycle:
	var lifecycle: AppLifecycle = auto_free(AppLifecycle.new())
	lifecycle.add_saver(_saver("first"))
	lifecycle.add_saver(_saver("second"))
	return lifecycle


func _saver(label: String) -> Callable:
	return func() -> void:
		_calls.append(label)


func _count_back(lifecycle: AppLifecycle) -> Array[int]:
	var seen: Array[int] = []
	lifecycle.back_requested.connect(
		func() -> void:
			seen.append(1),
	)
	return seen
