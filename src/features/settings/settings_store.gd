class_name SettingsStore
extends PersistentStore
## The player's preferences: volumes, language, haptics. A ConfigFile written
## atomically like the Save (ADR 0008), applied to the audio buses and the
## TranslationServer (ADR 0009). Registered as the [code]Settings[/code]
## autoload.

## Emitted after any preference changes and has been applied.
signal changed

const PATH: String = "user://settings.cfg"
const SECTION: String = "settings"
## The languages the game ships, each with its name in its own language. The
## one list every language choice is built from.
const LANGUAGES: Dictionary[String, String] = { "en": "English", "it": "Italiano" }
## The language used when neither the saved choice nor the system's is shipped.
const FALLBACK_LOCALE: String = "en"
const DEFAULT_VOLUME: float = 0.8
const BUSES: Array[String] = ["Music", "SFX"]

## Music volume, 0 to 1; 0 mutes the bus.
var music_volume: float = DEFAULT_VOLUME
## Sound-effect volume, 0 to 1; 0 mutes the bus.
var sfx_volume: float = DEFAULT_VOLUME
## A key of [constant LANGUAGES], or [code]""[/code] to follow the system.
var locale: String = ""
var haptics_enabled: bool = true


## The language to show: the saved one when shipped, else the system's when
## shipped, else [constant FALLBACK_LOCALE].
static func pick_locale(saved: String, system: String) -> String:
	if LANGUAGES.has(saved):
		return saved
	if LANGUAGES.has(system):
		return system
	return FALLBACK_LOCALE


## A 0-to-1 volume in decibels for an audio bus.
static func bus_volume_db(linear: float) -> float:
	return linear_to_db(clampf(linear, 0.0, 1.0))


func _init(path: String = PATH, save_delay_sec: float = SAVE_DELAY_SEC) -> void:
	super(path, save_delay_sec)


func _ready() -> void:
	load_from_disk()
	apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		apply()


## Reads the Settings; a missing or mistyped value keeps its default.
func load_from_disk() -> void:
	var decoded: Variant = _read_with_backup(_decode)
	var config: ConfigFile = ConfigFile.new()
	if decoded is ConfigFile:
		config = decoded
	_read(config)


## Writes the Settings now.
func save_to_disk() -> Error:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION, "music_volume", music_volume)
	config.set_value(SECTION, "sfx_volume", sfx_volume)
	config.set_value(SECTION, "locale", locale)
	config.set_value(SECTION, "haptics_enabled", haptics_enabled)
	return _write(config.encode_to_text())


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_commit()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_commit()


## Sets the language; anything not in [constant LANGUAGES] means "system".
func set_locale(value: String) -> void:
	locale = value if LANGUAGES.has(value) else ""
	_commit()


func set_haptics_enabled(value: bool) -> void:
	haptics_enabled = value
	_commit()


## Pushes every preference to the engine: bus volumes and the language.
func apply() -> void:
	var volumes: Array[float] = [music_volume, sfx_volume]
	for i: int in BUSES.size():
		var index: int = AudioServer.get_bus_index(BUSES[i])
		if index < 0:
			continue
		AudioServer.set_bus_mute(index, volumes[i] <= 0.0)
		if volumes[i] > 0.0:
			AudioServer.set_bus_volume_db(index, bus_volume_db(volumes[i]))
	TranslationServer.set_locale(pick_locale(locale, OS.get_locale_language()))


func _commit() -> void:
	apply()
	changed.emit()
	request_save()


func _read(config: ConfigFile) -> void:
	music_volume = _volume(config.get_value(SECTION, "music_volume", DEFAULT_VOLUME))
	sfx_volume = _volume(config.get_value(SECTION, "sfx_volume", DEFAULT_VOLUME))
	var saved_locale: Variant = config.get_value(SECTION, "locale", "")
	locale = saved_locale if saved_locale is String and LANGUAGES.has(saved_locale) else ""
	var haptics: Variant = config.get_value(SECTION, "haptics_enabled", true)
	haptics_enabled = haptics if haptics is bool else true


func _volume(raw: Variant) -> float:
	if not (raw is float or raw is int):
		return DEFAULT_VOLUME
	var value: float = raw
	return clampf(value, 0.0, 1.0)


# The parsed file, or null when it is not a readable Settings file.
func _decode(text: String) -> Variant:
	var config: ConfigFile = ConfigFile.new()
	if text.is_empty() or config.parse(text) != OK or not config.has_section(SECTION):
		return null
	return config
