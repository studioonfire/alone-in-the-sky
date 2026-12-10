# GDScript style

How GDScript is written here, beyond what the formatter and gdlint already fix. Each rule names its source and how it is enforced; "review" means only a reviewer catches it, so a plan or review must check it by hand (ADR 0029).

## Files and names

| Rule | Source | Enforced by |
|---|---|---|
| A script's file name is its `class_name` in snake_case: `GameClock` lives in `game_clock.gd`. A scene keeps the name of the thing it shows (`sky.tscn`). | GDScript style guide, "Naming conventions" | `class-name-file` hook |
| A `class_name` never repeats an engine class. Prefix it instead: `GameSky`, because Godot has `Sky`; `GameClock`. | Godot class reference | review (the parser rejects some clashes, not all) |
| Every script a test or another script refers to by type has a `class_name`, so the compiler checks the calls. A test never reaches a method through `call("name")` or `set("name", …)`. | Static typing docs | review |
| An autoload's `class_name` differs from its autoload name (`SaveStore` registered as `Save`). | ADR 0010, `layout.md` | review |

## Order inside a file

The style guide's order, which the formatter does not enforce:

```text
class_name, extends, ## class doc comment
signals, enums, constants, static variables, @export variables, variables, @onready variables
static methods
_init, _enter_tree, _ready, _process, _notification, _unhandled_input, other engine virtuals
public methods
private methods (leading underscore)
inner classes
```

Enforced by: review.

## Doc comments

- The class doc comment is `##`, right after `extends`; it says what the thing is and which ADR decided it.
- Every public signal, constant, variable and method gets a `##` line unless its name says everything. Engine virtuals (`_ready`) do not.
- `##` comments show in the editor's help (F1); `#` comments do not. Use `#` only inside a function, or above a private function.

Source: GDScript documentation comments. Enforced by: review.

## Scenes and dependencies

| Rule | Source | Enforced by |
|---|---|---|
| A component reads no autoload. It gets what it needs as a property its owner sets (`SettingsOverlay.settings`, which the Sky sets through `OverlayHost.open(scene, setup)` before the Overlay enters the tree), or it emits a signal and the owner acts (`MenuButtons.button_tapped`). Only autoloads and the Sky (`game_sky.gd`) use autoload names. | Best practices: "Scene organization" (design scenes to have no dependencies) | review |
| Call down, signal up: a parent calls its children's methods; a child emits a signal its parent connects in `_ready()`. No `get_parent()`. | Best practices: "Scene organization"; GodotPrompter `godot-code-review` | review |
| Signals are named in the past tense (`closed`, `changed`, `button_tapped`) or as a request (`back_requested`). | GDScript style guide | review |
| A scene known at edit time is a `preload` constant (`MenuButtons.SETTINGS_OVERLAY`), passed around as a `PackedScene`, never as a path string. `load()` is for paths that come from data. | Best practices: "Logic preferences" | `no-runtime-load` hook (game code) |
| One list, one place: data several scripts need (the shipped languages, `SettingsStore.LANGUAGES`) lives on its owner, and everything else is built from it. | Clean code: DRY | review |
| Shared behaviour goes in a base class or a `src/shared/utils/` script, not a copy: the Save and the Settings both extend `PersistentStore`. | Clean code: DRY | review |
| Use the engine's own state instead of a mirror of it: `is_queued_for_deletion()`, not a `_closed` flag. | Godot class reference | review |
| An override of an engine virtual the base class also implements calls it: `super._ready()` in `SettingsOverlay`, whose base `Overlay` wires the backdrop there. | GDScript reference: "Inheritance" | review |
| A node held across an `await` is checked with `is_instance_valid()` before use: the scene may have freed it meanwhile. | `Object` class reference | review |
| A node created only in debug builds is created after the `OS.is_debug_build()` check, so a release build allocates nothing it frees later. An autoload is never freed; it is hidden and disabled. | `Node.queue_free` docs | review |

## Input

| Rule | Source | Enforced by |
|---|---|---|
| Taps are handled as an `InputEventMouseButton` that is pressed and has `button_index == MOUSE_BUTTON_LEFT`. A touch arrives as one too, because `input_devices/pointing/emulate_mouse_from_touch` is on by default; handling `InputEventScreenTouch` as well would handle every tap twice. Without the button check a wheel step or a right-click counts as a tap. Every background asks `TapInput.is_tap(event)` (`src/shared/utils/tap_input.gd`) instead of repeating the check. | Input docs: "Using InputEvent"; `InputEventMouseButton` reference | `overlay_test.gd`, `sky_test.gd` |
| Action names are `StringName` literals: `event.is_action_pressed(&"ui_cancel")`. | GDScript reference: StringName | review |
| Every device API has its Android permission in the export preset: `Input.vibrate_handheld` needs `VIBRATE`. | Android export docs | review (Task 14 export check) |

## Saved data

| Rule | Source | Enforced by |
|---|---|---|
| Raising `SaveStore.CURRENT_VERSION` adds a step to `SaveStore.shipped_migrations()` and a test that loads a fixture of the old version. | ADR 0008 | `save_store_test.gd` (counts the steps); review (fixture) |
| Nothing under `user://` is read with `load()` or `ResourceLoader`: a `.tres` can carry a script that runs on load. | ADR 0008; "Saving games" docs | `no-runtime-load` hook (game code) |
| A write that succeeds stops the pending debounced write, so saving on pause does not write the same data again on resume. Every save goes through `PersistentStore.flush()`, the one place that logs a failed write; a store that chooses not to write (the read-only Save) returns `ERR_UNAVAILABLE` from `save_to_disk()`, which is not logged. `save_to_disk()` is `@abstract`, so a store that does not implement it does not compile. | ADR 0007 | `save_store_test.gd`; the compiler |
| A `Vector2` or `Color` in JSON is written as named floats; every JSON number is read back as a float and converted, as `SaveStore.version_of()` does. | `JSON` class reference | review |

## Text

| Rule | Source | Enforced by |
|---|---|---|
| `tr()` takes a string literal: `tr("Music")`, never `tr(variable)`. The template generator only finds literals. | Internationalization docs | `literal-tr` hook |
| Every `tr()` literal is in `src/shared/translations/messages.pot` and translated in every `.po`. | ADR 0009 | `translations_test.gd` |
| Every script that translates text is listed in `internationalization/locale/translations_pot_files`, or the editor's "Generate POT" drops its strings. | Internationalization docs: "Localization using gettext" | `translations_test.gd` |
| Text that code sets is not translated again by the engine: a Control whose text comes from `tr()` in code, or an `OptionButton` whose items are language names, has `auto_translate_mode` set to disabled. | `Node.auto_translate_mode` docs | review |
| A translated string with a value in it is translated first, then formatted: `tr("%d stars") % count`. A count that changes the words uses `tr_n()`. | Internationalization docs | `literal-tr` hook (the literal); review |
| A language's name is shown in that language ("Italiano") and is not translated. | Common localization practice | review |
| Text is set in `_retranslate()`, called from `_ready()` and on `NOTIFICATION_TRANSLATION_CHANGED` guarded by `is_node_ready()`. | `node-lifecycle.md` | review |

## Tests

| Rule | Source | Enforced by |
|---|---|---|
| A test that changes global state (locale, audio buses, pseudolocalization) restores it in `after_test()`, so a failing assertion cannot leak it into later tests. | gdUnit4 lifecycle | review |
| A test never waits real seconds for a delay the code owns: the delay is a constructor argument (`SaveStore.new(..., save_delay_sec)`) and the test passes a short one. | Clean code: fast tests | review |
| A test taps through `Taps.tap()` (`src/shared/tests/support/taps.gd`). | `AGENTS.md` § Idioms | review |

## Quitting

`Lifecycle.quit()` sends `NOTIFICATION_WM_CLOSE_REQUEST` to every node before quitting, as the docs' "Handling quit requests" page shows, so a node that cleans up on close also cleans up when the game quits itself.

## Where the skills and this project disagree

ADR 0029 lets an ADR overrule a skill. These are the known cases; follow the project, not the skill:

| A skill suggests | This project | Decided by |
|---|---|---|
| A global event-bus autoload for cross-scene signals | Call down, signal up; only the Sky wires autoloads to components | ADR 0006, this guide |
| `:=` inferred declarations | Every declaration has an explicit type; `inferred_declaration` is an error | ADR 0002 |
| GUT for tests | gdUnit4 | ADR 0014 |
| A 1920×1080 base resolution | A 720 square base that follows the device rotation | ADR 0005 |
| CSV translation tables keyed by semantic IDs (`MENU_SETTINGS`) | gettext `.po` files keyed by the English text | ADR 0009 |

## History and gotchas

- 2026-12-10: the first review of the foundation against the official docs found nineteen drifts in code that passed every gate: four file names that did not match their `class_name`, translation labels passed to `tr()` through a variable, a scene loaded by path at tap time, components reading autoloads, `#` comments where the editor's help needs `##`, and duplicated load and debounce logic. Cause: the gates check format and types, not structure or Godot's best practices. Fix: this guide, ADR 0029, and three hooks for the rules a tool can check.
- 2026-12-10: a second review against the GodotPrompter skills found the Settings Overlay still reading autoloads, migrations indexed from version 0 so a version 2 build needed a dummy step, no default migration list for the autoload, and an `OptionButton` whose language names the engine could translate again. Fix: `OverlayHost.open(scene, setup)`, `SaveStore.shipped_migrations()`, the Input and Saved data sections above, and the disagreement table.
