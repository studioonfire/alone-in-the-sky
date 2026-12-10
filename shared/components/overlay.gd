class_name Overlay
extends Control
## The base of every Overlay: a dimmed backdrop over the Sky and a panel with a
## title and a Close button (ADR 0006).
##
## An Overlay closes once, by its button or a press on the backdrop outside the
## panel, and frees itself. A subclass names itself in [method _title] and puts
## its content in the [code]%Content[/code] container.

## Emitted once, when the Overlay starts closing.
signal closed

@onready var _title_label: Label = %Title
@onready var _close_button: Button = %CloseButton
@onready var _backdrop: ColorRect = %Backdrop


func _ready() -> void:
	_close_button.pressed.connect(close)
	_backdrop.gui_input.connect(_on_backdrop_input)
	_retranslate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_retranslate()


## Closes the Overlay; a second call before it is freed does nothing.
func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


## The translated title. Overridden by each Overlay with a translation call on a
## string literal, so the template generator finds the text.
func _title() -> String:
	return ""


func _retranslate() -> void:
	_title_label.text = _title()
	_close_button.text = tr("Close")


func _on_backdrop_input(event: InputEvent) -> void:
	if TapInput.is_tap(event):
		close()
