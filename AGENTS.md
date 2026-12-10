# Alone in the Sky — agent guide

A mobile game made with Godot 4 and GDScript, starting from an empty foundation: the Sky, one Menu button, a Settings Overlay, safe saves and one Clock. Domain words: `CONTEXT.md`; decisions: `docs/adr/`; the plan being built: `docs/superpowers/plans/`.

## Before planning or writing code

Every plan and every review checks each task in this order (ADR 0029). A plan lists what it loaded in `## Documentation checked`.

1. **Skills.** Load the GodotPrompter skills for the task's area and apply them:

   | Area | Skills (`godot-prompter:<name>`) |
   |---|---|
   | any GDScript | `gdscript-patterns`, `godot-code-review` |
   | scenes, nodes, components | `scene-organization`, `component-system` |
   | Overlays, controls, layout | `godot-ui`, `responsive-ui` |
   | input, Back, taps | `input-handling` |
   | the Save, the Settings, files | `save-load`, `resource-pattern` |
   | text and languages | `localization` |
   | Android, iOS, exports, permissions | `mobile-development`, `export-pipeline` |
   | tests | `godot-testing` |
   | audio | `audio-system` |
   | performance | `godot-optimization` |

2. **Local docs.** This file, `CONTEXT.md`, the ADRs and the guide for the area (table at the end).

3. **Official docs.** Context7 `/websites/godotengine_en_stable` for every engine API and pattern used.

When they disagree, an ADR or this file wins over a skill, the official docs win on engine facts, and a disagreement worth keeping becomes an ADR.

## Always

- Before touching an area, read its guide below. The guides hold the full rules; this file holds only what every edit needs.
- The repository serves any coding agent and any person, not one tool: rules live here and in `docs/`, logic lives in scripts under `tools/`, and a tool-specific file (`CLAUDE.md`, `.claude/`, `.codex/`) only points at them.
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
- Write GDScript as `docs/guides/gdscript-style.md` says: file name = `class_name` in snake_case, no `class_name` that repeats an engine class (`GameSky`, not `Sky`), `##` doc comments after `extends`, the style guide's member order, `tr()` only on string literals, `preload` for scenes known at edit time, no component reading an autoload (only autoloads and `game_sky.gd` do).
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
| Import (creates `.uid` files) | `tools/godot.sh --headless --path . --import` |
| Load gate (import first) | `tools/hooks/godot-gate.sh` |
| Tests | `tools/test.sh` |
| Android APK of an environment | `tools/export.sh dev` |

## Idioms

Patterns that compile under the full warning set, proven by `src/shared/tests/strict_idioms_test.gd` (the strict-warning spike).

| Pattern | Snippet | Why |
|---|---|---|
| A test-owned node | `var probe: Probe = auto_free(Probe.new())` | `auto_free` returns `Variant`; assigning it to a typed variable compiles and keeps the node typed |
| A tap in a test | push an `InputEventMouseButton` press (`button_mask = MOUSE_BUTTON_MASK_LEFT`) then release with `get_viewport().push_input(event, true)`, awaiting `get_tree().process_frame` after each (`Taps.tap()` in `src/shared/tests/support/taps.gd`) | gdUnit4's `simulate_mouse_*` does not reach controls in headless runs, and without `true` the stretch transform moves the point off the control |
| Waiting a frame in a test | `await get_tree().process_frame` | awaiting gdUnit4's `@abstract` helpers (`await_input_processed()`, `assert_signal(...).is_emitted(...)`) is a `redundant_await` compile error |
| Checking a signal in a test | `var seen: Array[int] = []` then `thing.changed.connect(func(value: int) -> void: seen.append(value))`, assert on `seen` | replaces `assert_signal`, which cannot be awaited under the strict set; a typed `Array` is shared by reference with the lambda |
| A number from JSON | `var raw: float = doc.get("version", 0.0)` then `int(raw)` | JSON numbers are `float`; `int(doc.get(...))` does not compile (`int()` refuses a `Variant`) |
| A value from a `ConfigFile` | `var music: float = config.get_value("audio", "music", 0.0)` | the `Variant` result assigned to a typed variable compiles; validate its type first when the file may be corrupt |
| A `Callable` result | `var result: int = source.call()` | same rule: typed assignment of the `Variant` result |
| A property through `scene_runner` | `var shown: Vector2 = runner.get_property("custom_minimum_size")` | same rule |
| A lambda | written on its own lines; the formatter splits one-line lambdas | `gdscript-formatter --check` rejects the one-line form |

## Guides (`docs/guides/`, read on demand)

| When you work on | Read |
|---|---|
| machine setup, the engine pin, installs, gates, the agent loop, tests, translations, logs | `tooling.md` |
| where a file goes, folder rules, imports | `layout.md` |
| launch, background, resume, Back, quitting, when the game saves | `app-lifecycle.md` |
| `_init`, `_ready`, `@onready`, signals between scenes, translations in nodes | `node-lifecycle.md` |
| GitHub Actions, required checks, CI logs and reports, builds | `ci-and-builds.md` |
| naming, member order, doc comments, dependencies between scenes, best practices and errors to avoid | `gdscript-style.md` |
| first day here, music-only setup, how a change reaches `dev` | `getting-started.md` |
| a build on a phone, logs, the device checklist | `device-testing.md` |
| the phases of the game and what comes next | `game-lifecycle.md` |
