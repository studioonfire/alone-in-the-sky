# GDScript is formatted by GDQuest's formatter and linted by gdlint

Godot has no built-in formatter yet (proposal #3630 is still open). Formatting uses GDQuest's GDScript-formatter (Rust, MIT, monthly releases), configured through `.editorconfig` and run with `--check` in CI and `--safe` locally; its experimental `--reorder-code` is not used. Linting uses gdlint from Scony's gdtoolkit, the only tool with design limits and member-order checks, configured in `gdlintrc` at maximum sensible strictness: 100 columns, 400 lines per file, at most 5 arguments, 4 returns and 12 public methods, with class members in the style-guide order. Cyclomatic complexity is capped at rank B through a wrapper around `gdradon`, which never fails on its own. Suppression comments are banned by a hook.

## Considered Options

- **gdformat** (gdtoolkit's formatter): one package for both jobs, but it has open indentation bugs around multiline lambdas and releases less often.
- **GDQuest's built-in lint subcommand**: fast, but lacks the design limits and the member-order check.

Sources: <https://github.com/GDQuest/GDScript-formatter>, <https://github.com/Scony/godot-gdscript-toolkit>, <https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html>.

## Amended 2026-12-10 (gap review)

- **One formatter version.** The prek `rev`, the binary on `PATH` and the vendored editor add-on are the same release; a hook fails when the local binary differs from the prek `rev`.
- **The escape valve.** When a gate is provably wrong about a file (a tool bug, an engine virtual method with more than five parameters), that one file may be excluded from that one rule, by path, in the tool's config, with a comment naming the ADR that records why. Suppression comments in code stay banned.
