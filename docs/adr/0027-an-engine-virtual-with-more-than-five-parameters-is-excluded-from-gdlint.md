# An engine virtual with more than five parameters is excluded from gdlint

gdlint allows at most five parameters per function (ADR 0012). The load gate (ADR 0013) needs to count script errors raised while scenes load and run their `_ready`, because Godot exits 0 on them; the engine's way to see them is a `Logger` subclass registered with `OS.add_logger()`, and its `_log_error` virtual has eight parameters that the engine fixes. The file that overrides it, `tools/ci/error_counter.gd`, is therefore excluded from gdlint, and from gdlint only: the formatter, the strict warnings and every other hook still apply to it. The exclusion is one path in `.pre-commit-config.yaml` with the comment `# ADR 0027`. Any other file that needs the same exclusion gets its own ADR.

## Considered Options

- **Raise the limit to eight for everyone**: loosens every file to fit one engine signature.
- **A `# gdlint: disable` comment in the file**: suppression comments are banned and a hook rejects them (ADR 0023).
- **Scan Godot's output for `SCRIPT ERROR`**: depends on log text the engine does not promise to keep.
