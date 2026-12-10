class_name DebugInfoLayer
extends CanvasLayer
## A small text corner over everything in debug builds: frame rate, version and
## commit, renderer, window, safe area, where the logs are. Hidden and idle in
## release builds. Registered as the [code]DebugInfo[/code] autoload, last; the
## Settings Overlay shows or hides it through [member CanvasLayer.visible] for
## the session.

const REFRESH_SEC: float = 0.5
const FONT_SIZE: int = 16
const LOG_FOLDER: String = "user://logs/"

var _label: Label = null
var _commit: String = ""


## The corner's text, one fact per line in a fixed order.
static func describe(info: Dictionary[String, String]) -> String:
	return "\n".join(
		[
			"fps %s" % info.get("fps", ""),
			"v%s %s" % [info.get("version", ""), info.get("commit", "")],
			"driver %s" % info.get("driver", ""),
			"%s %s" % [info.get("orientation", ""), info.get("size", "")],
			"safe %s" % info.get("safe", ""),
			"log %s" % LOG_FOLDER,
		],
	)


func _init() -> void:
	layer = 100


func _ready() -> void:
	if not OS.is_debug_build():
		# Kept as an inert node rather than freed, so the autoload name never
		# points at a freed instance.
		visible = false
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	_commit = BuildInfo.commit()
	var safe_area: SafeAreaContainer = SafeAreaContainer.new()
	safe_area.name = "SafeArea"
	safe_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(safe_area)
	_label = Label.new()
	_label.name = "Label"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.modulate.a = 0.7
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	safe_area.add_child(_label)
	var timer: Timer = Timer.new()
	timer.wait_time = REFRESH_SEC
	timer.timeout.connect(_refresh)
	add_child(timer)
	timer.start()
	_refresh()


func _refresh() -> void:
	# The timer keeps ticking while hidden; a skipped tick costs nothing.
	if not visible:
		return
	var size: Vector2 = get_viewport().get_visible_rect().size
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var info: Dictionary[String, String] = {
		"fps": str(roundi(Engine.get_frames_per_second())),
		"version": BuildInfo.version(),
		"commit": _commit,
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"orientation": "portrait" if size.y >= size.x else "landscape",
		"size": "%dx%d" % [roundi(size.x), roundi(size.y)],
		"safe": "%d,%d %dx%d" % [safe.position.x, safe.position.y, safe.size.x, safe.size.y],
	}
	_label.text = describe(info)
