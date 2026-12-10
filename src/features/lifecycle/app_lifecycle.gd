class_name AppLifecycle
extends Node
## Turns the platform's lifecycle into game events. Everything is saved when
## the app goes to the background or is closed, the one save the OS guarantees
## time for (ADR 0007). Back (Android's button, Escape on desktop) becomes
## [signal back_requested]. Nothing here pauses the tree (ADR 0006).
## Registered as the [code]Lifecycle[/code] autoload, after [code]Settings[/code]
## and [code]Save[/code].

## Emitted when the player presses Back; the Sky decides what it closes.
signal back_requested

## What the Back key last did: nothing pending, a press not yet counted, or a
## press already counted that may still be reported a second time.
enum KeyBack {
	NONE,
	ARMED,
	SPENT,
}

var _savers: Array[Callable] = []
var _key_back: KeyBack = KeyBack.NONE


func _ready() -> void:
	add_saver(Settings.flush)
	add_saver(Save.flush)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			# The navigation mode can only change while the player is away.
			_key_back = KeyBack.NONE
			save_all()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			# One step later: on a tap inside a frame, Android 16's second report
			# arrives before the key event it belongs to.
			_on_go_back.call_deferred()
		_:
			pass


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	back_requested.emit()
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key: InputEventKey = event
	if key.keycode != KEY_BACK or key.echo:
		return
	_key_back = KeyBack.ARMED if key.pressed else KeyBack.NONE


## Adds a function that writes something to disk and logs its own failures,
## such as [method PersistentStore.flush].
func add_saver(saver: Callable) -> void:
	_savers.append(saver)


## Runs every saver in order; one that fails does not stop the rest.
func save_all() -> void:
	for saver: Callable in _savers:
		saver.call()


## Quits the game: every node hears [constant Node.NOTIFICATION_WM_CLOSE_REQUEST]
## (this one saves on it), then [param quitter] runs, or the tree quits
## (Godot docs: Handling quit requests).
func quit(quitter: Callable = Callable()) -> void:
	if is_inside_tree():
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	else:
		# Only in tests, which build a Lifecycle outside the tree.
		notification(NOTIFICATION_WM_CLOSE_REQUEST)
	if quitter.is_valid():
		quitter.call()
	else:
		get_tree().quit()


# Godot reports a Back key when it goes down, and Android 16 reports the same
# press again when it comes up, without telling Godot the key was released
# (Godot #123454). Counted twice, the first closes the Overlay and the second
# quits the game; so one press counts once, however long it is held. Gestures
# send no key and always count.
func _on_go_back() -> void:
	if _key_back == KeyBack.SPENT:
		return
	if _key_back == KeyBack.ARMED:
		_key_back = KeyBack.SPENT
	back_requested.emit()
