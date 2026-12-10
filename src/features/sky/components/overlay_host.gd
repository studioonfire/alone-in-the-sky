class_name OverlayHost
extends Control
## Holds the Overlay open over the Sky: at most one at a time (ADR 0006).

var _open: Overlay = null


func _init() -> void:
	# Built from code in tests, so it lays itself out instead of relying on the
	# scene's anchors.
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Closes the open Overlay, if any, then opens [param scene] in its place.
## [param setup] receives the new Overlay before it enters the tree, so its
## dependencies are set when its [code]_ready[/code] runs.
func open(scene: PackedScene, setup: Callable = Callable()) -> Overlay:
	close_top()
	var overlay: Overlay = scene.instantiate()
	if setup.is_valid():
		setup.call(overlay)
	overlay.closed.connect(_on_closed.bind(overlay))
	add_child(overlay)
	_open = overlay
	return overlay


## Closes the open Overlay; false when none was open.
func close_top() -> bool:
	if not has_open():
		return false
	_open.close()
	return true


func has_open() -> bool:
	return _open != null


func _on_closed(overlay: Overlay) -> void:
	if _open == overlay:
		_open = null
