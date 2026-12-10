# Alone in the Sky — agent guide

A mobile game made with Godot 4 and GDScript, starting from an empty foundation: the Sky, one Menu button, a Settings Overlay, safe saves and one Clock. Domain words: `CONTEXT.md`; decisions: `docs/adr/`; the plan being built: `docs/superpowers/plans/`.

## Always

- Before touching an area, read its guide below. The guides hold the full rules; this file holds only what every edit needs.
- English everywhere: code, comments, docs, commits. Player-visible text only through `tr()` (ADR 0009).
- Words follow `CONTEXT.md`: Sky, Overlay, Menu button, Overlay button, Back, Settings, Save, Server time. Never "screen", "menu item", "popup", "options", "savegame".
- Every declaration has an explicit static type; `:=` is a compile error (ADR 0002). Follow the Idioms table below.
- Never write `@warning_ignore`, `@warning_ignore_start`, `# gdlint: disable`, `# gdlint-ignore` or `# fmt: off`; a hook rejects them. The only way past a wrong gate is ADR 0012's per-file escape valve: exclude that file from that rule in the tool's config, with a comment naming the ADR that records why.
- Only the `Clock` autoload reads time. Times are integer milliseconds UTC; progress is `now - start`, never a sum of frame deltas (ADR 0025).
- The Save refers to content by stable string IDs (`"planet.mars"`), never by `res://` path, UID or index; no player or install identity in the Save (ADR 0008).
- Create scripts so their `.uid` exists: run `tools/godot.sh --headless --path . --import` after adding a `.gd`; commit the `.uid`; never hand-edit `uid=` in a `.tscn` (ADR 0023).
- Check every Godot API against Context7 `/websites/godotengine_en_stable` before using it (ADR 0023).
- gdlint limits: 100 columns, 400 lines per file, at most 5 arguments, 4 returns, 12 public methods, complexity rank B or better (ADR 0012).
- An autoload's `class_name` differs from its autoload name (`GameClock` → `Clock`, `SettingsStore` → `Settings`, `SaveStore` → `Save`, `AppLifecycle` → `Lifecycle`, `DebugInfoLayer` → `DebugInfo`). Tests create instances through the `class_name`; game code uses the autoload.
- Each feature's tests live in its own `tests/` folder. Every `Node` a test creates is wrapped in `auto_free(...)`.
- Player text is set from code with `tr()` inside a private `_retranslate()`, called from `_ready()` and on `NOTIFICATION_TRANSLATION_CHANGED`; those nodes use `AUTO_TRANSLATE_MODE_DISABLED`.
- Layout-only full-rect containers use `MOUSE_FILTER_IGNORE`. Every tappable control has `custom_minimum_size` of at least 96×96.
- No secret, keystore, real Team ID, IP or token in git, docs or logs; placeholders only — the repository is public.
- Every guide ends with `## History and gotchas` (one dated line each: symptom, cause, fix).
- Never commit, push or open a pull request unless the owner asks.

## Commands

| What | Command |
|---|---|
| Run the pinned Godot | `tools/godot.sh <args>` |
| Every commit-stage gate | `prek run --all-files` |
| Push-stage gate (import, load gate, tests) | `prek run --all-files --hook-stage pre-push` |
| Gates on one file | `prek run --files <file>` |
| Fix GDScript formatting | `gdscript-formatter --safe <file>` |

## Idioms

Patterns that compile under the full warning set (filled by the strict-warning spike, plan Task 4).

| Pattern | Snippet | Why |
|---|---|---|

## Guides (`docs/guides/`, read on demand)

| When you work on | Read |
|---|---|
| machine setup, the engine pin, installs, gates, the agent loop, tests, translations, logs | `tooling.md` |
