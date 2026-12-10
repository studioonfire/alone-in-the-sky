# Tests use gdUnit4, held to the same strictness as game code

Tests run on gdUnit4 (MIT, about 1.3k stars) through one script, `tools/test.sh`, the same locally, in the pre-push hook and in CI; it runs gdUnit4's own command-line runner on the vendored addon and the pinned engine, and treats warnings (exit 101) as failures. Tests run with a throwaway user folder (a temporary `override.cfg` sets a custom user directory) so they never read or write a developer's real Settings or Save. gdUnit4 supports several Godot minors per release, has a scene runner that simulates touch, and runs headless. Each feature keeps its tests in its own `tests/` folder, excluded from exports. Test code obeys every compiler warning and lint rule game code does; autoloads take their file paths and clocks as arguments so tests need no mocks. Every public method of an autoload has a test and every Overlay has a scene-runner test. There is no maintained line-coverage tool for GDScript on Godot 4, so coverage is a review rule, not a percentage.

## Considered Options

- **GUT** (about 2.8k stars): mature, but each release targets one Godot minor, which fights ADR 0003's newest-stable rule.
