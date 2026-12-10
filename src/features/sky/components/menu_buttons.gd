class_name MenuButtons
extends Control
## The Menu button in the bottom-right corner and the Overlay buttons it
## reveals along the bottom edge. An Overlay button asks for its Overlay; the
## Sky opens it. Reads no autoload: the Sky reacts to [signal button_tapped].

## Emitted when an Overlay button asks for its Overlay.
signal overlay_requested(scene: PackedScene)
## Emitted on every tap on one of these buttons, for haptic feedback.
signal button_tapped

const SETTINGS_OVERLAY: PackedScene = preload("res://src/features/settings/settings_overlay.tscn")

@onready var _menu_button: Button = %MenuButton
@onready var _settings_button: Button = %SettingsButton
@onready var _overlay_buttons: Control = %OverlayButtons


func _ready() -> void:
	_overlay_buttons.visible = false
	_menu_button.pressed.connect(_on_menu_pressed)
	_settings_button.pressed.connect(_on_overlay_button.bind(SETTINGS_OVERLAY))
	_retranslate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_retranslate()


## Shows the Overlay buttons when hidden, hides them when shown.
func toggle() -> void:
	_overlay_buttons.visible = not _overlay_buttons.visible


func hide_buttons() -> void:
	_overlay_buttons.visible = false


## True while the Overlay buttons are shown.
func is_revealed() -> bool:
	return _overlay_buttons.visible


func _retranslate() -> void:
	_menu_button.text = tr("Menu")
	_menu_button.accessibility_name = tr("Menu")
	_settings_button.text = tr("Settings")


func _on_menu_pressed() -> void:
	button_tapped.emit()
	toggle()


func _on_overlay_button(scene: PackedScene) -> void:
	button_tapped.emit()
	hide_buttons()
	overlay_requested.emit(scene)
