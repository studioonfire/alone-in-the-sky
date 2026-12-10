class_name SettingsOverlay
extends Overlay
## The Settings Overlay: volumes, language, haptics and the version. Each
## change is applied and saved at once through the Settings. Debug builds add
## the [DebugRows].

## The Settings to show. Set by whoever opens the Overlay (the Sky passes the
## [code]Settings[/code] autoload; tests pass their own) before it enters the
## tree.
var settings: SettingsStore = null
## The layer the Debug info switch shows; set like [member settings].
var debug_layer: CanvasLayer = null

# Language menu entries: "" (System) first, then every shipped language.
var _locale_choices: Array[String] = [""]

@onready var _music: HSlider = %Music
@onready var _sound_effects: HSlider = %SoundEffects
@onready var _language: OptionButton = %Language
@onready var _haptics: CheckButton = %Haptics
@onready var _version: Label = %Version
@onready var _debug_rows: DebugRows = %DebugRows
@onready var _music_label: Label = %MusicLabel
@onready var _sound_effects_label: Label = %SoundEffectsLabel
@onready var _language_label: Label = %LanguageLabel
@onready var _haptics_label: Label = %HapticsLabel
@onready var _version_label: Label = %VersionLabel


func _ready() -> void:
	_language.add_item("")
	for locale: String in SettingsStore.LANGUAGES:
		_locale_choices.append(locale)
		_language.add_item(SettingsStore.LANGUAGES[locale])
	# Before the Settings guard, so the Overlay closes even without Settings;
	# after the menu, because it translates the menu's first item.
	super._ready()
	_debug_rows.show_layer(debug_layer)
	# The load gate instances every scene bare; sky_test proves the Sky sets it.
	if settings == null:
		return
	_show_values()
	_music.value_changed.connect(settings.set_music_volume)
	_sound_effects.value_changed.connect(settings.set_sfx_volume)
	_language.item_selected.connect(_on_language_selected)
	_haptics.toggled.connect(settings.set_haptics_enabled)
	_version.text = "%s (%s)" % [BuildInfo.version(), BuildInfo.commit()]


func _title() -> String:
	return tr("Settings")


func _retranslate() -> void:
	super._retranslate()
	_music_label.text = tr("Music")
	_sound_effects_label.text = tr("Sound effects")
	_language_label.text = tr("Language")
	_haptics_label.text = tr("Haptics")
	_version_label.text = tr("Version")
	# Language names stay in their own language; only "System" is translated.
	_language.set_item_text(0, tr("System"))


func _show_values() -> void:
	_music.set_value_no_signal(settings.music_volume)
	_sound_effects.set_value_no_signal(settings.sfx_volume)
	_language.select(maxi(_locale_choices.find(settings.locale), 0))
	_haptics.set_pressed_no_signal(settings.haptics_enabled)


func _on_language_selected(index: int) -> void:
	settings.set_locale(_locale_choices[index])
