# Strict-warning spike (plan Task 4 Step 5): every pattern later tasks need,
# compiled under the full warning set. The working forms are recorded in
# AGENTS.md § Idioms.
extends GdUnitTestSuite


class Probe:
	extends Node

	signal poked(value: int)

	var count: int = 0


	func poke(value: int) -> void:
		count += 1
		poked.emit(value)


func test_auto_free_node_then_add_child() -> void:
	var probe: Probe = auto_free(Probe.new())
	add_child(probe)
	assert_bool(probe.is_inside_tree()).is_true()


func test_tap_pushed_into_viewport_reaches_button() -> void:
	var button: Button = auto_free(Button.new())
	button.position = Vector2(10, 10)
	button.size = Vector2(200, 100)
	var probe: Probe = auto_free(Probe.new())
	button.pressed.connect(probe.poke.bind(1))
	add_child(button)
	await get_tree().process_frame
	await Taps.tap(get_viewport(), Vector2(60, 60))
	assert_int(probe.count).is_equal(1)


func test_scene_runner_reads_property() -> void:
	var button: Button = auto_free(Button.new())
	button.custom_minimum_size = Vector2(200, 100)
	var runner: GdUnitSceneRunner = scene_runner(button)
	var shown: Vector2 = runner.get_property("custom_minimum_size")
	assert_that(shown).is_equal(Vector2(200, 100))


func test_signal_collected_into_typed_array() -> void:
	var probe: Probe = auto_free(Probe.new())
	var seen: Array[int] = []
	probe.poked.connect(
		func(value: int) -> void:
			seen.append(value),
	)
	probe.poke(3)
	assert_array(seen).is_equal([3])


func test_json_into_typed_dictionary_and_int() -> void:
	var parsed: Variant = JSON.parse_string('{"version": 2}')
	assert_bool(parsed is Dictionary).is_true()
	var doc: Dictionary = parsed
	var raw: float = doc.get("version", 0.0)
	var version: int = int(raw)
	assert_int(version).is_equal(2)


func test_config_file_value_into_typed_variable() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "music", 0.5)
	var music: float = config.get_value("audio", "music", 0.0)
	assert_float(music).is_equal(0.5)


func test_callable_result_is_typed() -> void:
	var source: Callable = func() -> int:
		return 42
	var result: int = source.call()
	assert_int(result).is_equal(42)
