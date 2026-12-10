class_name GameSky
extends Control
## The Sky: the one scene the player sees (ADR 0006). It hosts the Menu button
## and the Overlays, decides what Back does, and is the only scene that wires
## autoloads ([code]Lifecycle[/code], [code]Settings[/code]) to the components
## below it. Named [code]GameSky[/code] because Godot already has a [Sky] class.

@onready var _background: ColorRect = %Background
@onready var _title: Label = %Title
@onready var _menu_buttons: MenuButtons = %MenuButtons
@onready var _overlay_host: OverlayHost = %OverlayHost


func _ready() -> void:
	Lifecycle.back_requested.connect(_on_back_requested)
	_menu_buttons.overlay_requested.connect(_on_overlay_requested)
	_menu_buttons.button_tapped.connect(_on_button_tapped)
	_background.gui_input.connect(_on_background_input)
	_retranslate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_retranslate()


## Closes the open Overlay, else hides revealed Overlay buttons. False when
## there was nothing to close: Back then leaves the game.
func handle_back() -> bool:
	if _overlay_host.close_top():
		return true
	if _menu_buttons.is_revealed():
		_menu_buttons.hide_buttons()
		return true
	return false


func _retranslate() -> void:
	_title.text = tr("Alone in the sky")


func _on_back_requested() -> void:
	if not handle_back():
		Lifecycle.quit()


func _on_overlay_requested(scene: PackedScene) -> void:
	_overlay_host.open(scene, _wire_overlay)


# Hands each Overlay the autoloads it shows; Overlays never read them.
func _wire_overlay(overlay: Overlay) -> void:
	if overlay is SettingsOverlay:
		var settings_overlay: SettingsOverlay = overlay
		settings_overlay.settings = Settings
		settings_overlay.debug_layer = DebugInfo


func _on_button_tapped() -> void:
	Haptics.tap(Settings.haptics_enabled)


func _on_background_input(event: InputEvent) -> void:
	if TapInput.is_tap(event):
		_menu_buttons.hide_buttons()
