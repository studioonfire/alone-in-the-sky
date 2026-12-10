class_name DebugRows
extends GridContainer
## The Settings Overlay's debug-only rows: session switches for the debug
## corner and for pseudolocalization (ADR 0009). Neither is saved. Hidden in
## release builds.

@onready var _debug_info: CheckButton = %DebugInfo
@onready var _pseudolocalization: CheckButton = %Pseudolocalization
@onready var _debug_info_label: Label = %DebugInfoLabel
@onready var _pseudolocalization_label: Label = %PseudolocalizationLabel


func _ready() -> void:
	visible = false
	_pseudolocalization.set_pressed_no_signal(TranslationServer.pseudolocalization_enabled)
	_pseudolocalization.toggled.connect(TranslationServer.set_pseudolocalization_enabled)
	_retranslate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_retranslate()


## Shows the rows in debug builds, with the Debug info switch driving
## [param layer]'s visibility.
func show_layer(layer: CanvasLayer) -> void:
	if not OS.is_debug_build() or layer == null:
		return
	visible = true
	_debug_info.set_pressed_no_signal(layer.visible)
	_debug_info.toggled.connect(layer.set_visible)


func _retranslate() -> void:
	_debug_info_label.text = tr("Debug info")
	_pseudolocalization_label.text = tr("Pseudolocalization")
