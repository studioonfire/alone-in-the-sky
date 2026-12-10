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
	await get_tree().process_frame
	assert_int(seen.size()).is_equal(1)
	assert_array(_calls).is_empty()


# Android 16 with 3-button navigation reports a press when the key goes down
# and again when it comes up, however long that takes (Godot #123454). The
# release of the key itself never reaches the game.
func test_one_back_key_press_counts_once_however_long_it_is_held() -> void:
	var lifecycle: AppLifecycle = _lifecycle()
	var seen: Array[int] = _count_back(lifecycle)
	lifecycle._input(_back_key(true))
	lifecycle.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	lifecycle._input(_back_key(true, true))
	for frame: int in 5:
		await get_tree().process_frame
	lifecycle.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	assert_int(seen.size()).is_equal(1)
	# A tap inside one frame: the second report arrives first, before the key.
	lifecycle._input(_back_key(false))
	lifecycle.notification.call_deferred(NOTIFICATION_WM_GO_BACK_REQUEST)
	lifecycle.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	lifecycle._input(_back_key(true))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(seen.size()).is_equal(2)


func test_every_new_back_key_press_counts() -> void:
	var lifecycle: AppLifecycle = _lifecycle()
	var seen: Array[int] = _count_back(lifecycle)
	lifecycle._input(_back_key(true))
	lifecycle.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	lifecycle._input(_back_key(false))
	lifecycle._input(_back_key(true))
	lifecycle.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	assert_int(seen.size()).is_equal(2)


# Gesture navigation sends no key, so each report is a new Back; this includes
# one after the player left, switched navigation mode and came back.
func test_back_without_a_key_always_counts() -> void:
	var lifecycle: AppLifecycle = _lifecycle()
	var seen: Array[int] = _count_back(lifecycle)
	lifecycle._input(_back_key(true))
	lifecycle.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	lifecycle.notification(NOTIFICATION_APPLICATION_PAUSED)
	lifecycle.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	lifecycle.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	assert_int(seen.size()).is_equal(3)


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


## The real wiring: the autoloads, in the throwaway user folder of tools/test.sh.
func test_going_to_the_background_writes_pending_settings_and_save() -> void:
	Settings.request_save()
	Save.request_save()
	Lifecycle.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_bool(Settings.has_pending_save()).is_false()
	assert_bool(Save.has_pending_save()).is_false()


func _back_key(pressed: bool, echo: bool = false) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_BACK
	event.pressed = pressed
	event.echo = echo
	return event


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
