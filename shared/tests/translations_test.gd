# Every string in the template is translated in every catalogue, and the
# Italian catalogue is the one the engine loads (ADR 0009).
extends GdUnitTestSuite

const TEMPLATE: String = "res://shared/translations/messages.pot"
const CATALOGUES: Array[String] = [
	"res://shared/translations/en.po",
	"res://shared/translations/it.po",
]

var _locale_before: String


func before_test() -> void:
	_locale_before = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_locale_before)


func test_every_msgid_translated() -> void:
	var ids: Dictionary[String, String] = _entries(TEMPLATE)
	assert_bool(ids.is_empty()).is_false()
	for catalogue: String in CATALOGUES:
		var entries: Dictionary[String, String] = _entries(catalogue)
		for id: String in ids:
			var missing: String = "%s lacks \"%s\"" % [catalogue, id]
			assert_bool(entries.has(id)).override_failure_message(missing).is_true()
			if catalogue.ends_with("it.po"):
				var empty: String = "%s leaves \"%s\" empty" % [catalogue, id]
				assert_str(entries.get(id, "")).override_failure_message(empty).is_not_empty()


func test_every_tr_literal_is_in_template() -> void:
	var ids: Dictionary[String, String] = _entries(TEMPLATE)
	var tr_call: RegEx = RegEx.create_from_string("\\btr\\(\"([^\"]+)\"\\)")
	for path: String in _scripts("res://features") + _scripts("res://shared"):
		for found: RegExMatch in tr_call.search_all(FileAccess.get_file_as_string(path)):
			var missing: String = "%s: \"%s\" is not in the template" % [path, found.get_string(1)]
			assert_bool(ids.has(found.get_string(1))).override_failure_message(missing).is_true()


func test_every_script_with_text_generates_the_template() -> void:
	var listed: PackedStringArray = ProjectSettings.get_setting(
		"internationalization/locale/translations_pot_files",
	)
	var tr_call: RegEx = RegEx.create_from_string("\\btr\\(\"")
	for path: String in _scripts("res://features") + _scripts("res://shared"):
		if path.contains("/tests/") or tr_call.search(FileAccess.get_file_as_string(path)) == null:
			continue
		var missing: String = "%s translates text but is not in translations_pot_files" % path
		assert_bool(listed.has(path)).override_failure_message(missing).is_true()


func test_italian_catalogue_loads() -> void:
	TranslationServer.set_locale("it")
	assert_str(tr("Settings")).is_equal("Impostazioni")


# msgid -> msgstr for every entry except the header (empty msgid).
func _entries(path: String) -> Dictionary[String, String]:
	var entries: Dictionary[String, String] = { }
	var id: String = ""
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("msgid "):
			id = _quoted(line)
		elif line.begins_with("msgstr ") and not id.is_empty():
			entries[id] = _quoted(line)
	return entries


func _quoted(line: String) -> String:
	return line.substr(line.find("\"") + 1).trim_suffix("\"")


func _scripts(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for dir: String in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(dir)))
	return found
