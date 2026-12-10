# The game is written in GDScript, with every compiler warning raised to an error

The game is GDScript only. Because most of its code is written by agents, the compiler is made as strict as Godot allows: every `debug/gdscript/warnings/*` setting is `Error` (2), including `untyped_declaration`, `inferred_declaration` and every `unsafe_*`, except `return_value_discarded`, which stays `Warn` because raising it pushes authors towards suppressions. A warning set to Error is a real compile error in Godot 4.7: the script fails to load. Suppressions (`@warning_ignore`, `@warning_ignore_start`) are banned by a hook, so the rule cannot be bypassed silently.

## Considered Options

- **C# (.NET)**: far stronger static analysis, but it adds the .NET runtime to the APK and IPA, exports iOS through NativeAOT, and most official examples and community addons are GDScript.
- **Default warning levels**: lets untyped and unsafe code compile, which is exactly where generated code drifts.

Sources: <https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/warning_system.html>, <https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html>; full table in `docs/research/2026-12-10-gdscript-quality-gates.md` section 2.
