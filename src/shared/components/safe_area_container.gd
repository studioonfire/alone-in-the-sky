class_name SafeAreaContainer
extends MarginContainer
## Keeps its children out of notches, rounded corners and the gesture bar: on
## phones, its margins are the parts of the window outside the OS safe area,
## scaled to the stretched viewport. Desktop windows get no margins, since there
## the safe area is only the usable part of the screen (ADR 0005).

const SIDES: Array[String] = ["margin_left", "margin_top", "margin_right", "margin_bottom"]


## Left, top, right, bottom in viewport units, each at least 0.
static func margins(safe: Rect2i, window: Vector2i, viewport: Vector2) -> Vector4:
	if safe.size == Vector2i.ZERO or window.x <= 0 or window.y <= 0:
		return Vector4.ZERO
	var scale_x: float = viewport.x / window.x
	var scale_y: float = viewport.y / window.y
	var left: float = maxf(safe.position.x * scale_x, 0.0)
	var top: float = maxf(safe.position.y * scale_y, 0.0)
	var right: float = maxf((window.x - safe.end.x) * scale_x, 0.0)
	var bottom: float = maxf((window.y - safe.end.y) * scale_y, 0.0)
	return Vector4(left, top, right, bottom)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not OS.has_feature("mobile"):
		return
	get_viewport().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var inset: Vector4 = margins(
		DisplayServer.get_display_safe_area(),
		get_window().size,
		get_viewport().get_visible_rect().size,
	)
	for i: int in SIDES.size():
		add_theme_constant_override(SIDES[i], roundi(inset[i]))
