# The Clock is the only code that reads time (ADR 0025).
extends GdUnitTestSuite


func test_now_uses_injected_source() -> void:
	var clock: GameClock = auto_free(
		GameClock.new(
			func() -> int:
				return 1_700_000_000_000,
		)
	)
	assert_int(clock.now_ms()).is_equal(1_700_000_000_000)


func test_default_source_is_plausible() -> void:
	var clock: GameClock = auto_free(GameClock.new())
	assert_int(clock.now_ms()).is_between(1_700_000_000_000, 4_000_000_000_000)


func test_elapsed_counts_forward() -> void:
	assert_int(GameClock.elapsed_ms(1000, 4500)).is_equal(3500)


func test_elapsed_never_negative() -> void:
	assert_int(GameClock.elapsed_ms(5000, 1000)).is_equal(0)
