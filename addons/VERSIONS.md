# Vendored addons

Addons are copied into the repository at a tagged release (ADR 0016). An update is its own commit: replace the folder with the new tag's copy, update this table, run every gate.

| Addon | Repository | Tag | Commit | Why |
|---|---|---|---|---|
| `addons/gdUnit4/` | <https://github.com/godot-gdunit-labs/gdUnit4> | `v6.2.3` | `f2e4f8679ebd28e27ef523a4fb7b09e8337bfce9` | test framework, run by `tools/test.sh` (ADR 0014) |
| `addons/GDQuest_GDScript_formatter/` | <https://github.com/GDQuest/GDScript-formatter> | `0.28.0` | `468ca8d21a1a8a5d7d49285a4dcd5361ce7bf6ab` | format-on-save in the editor, same release as the prek hook (ADR 0012); taken from the release's `godot-addon.zip` |

The formatter add-on keeps its upstream folder name: its scripts load each other by `res://addons/GDQuest_GDScript_formatter/…` paths.

## Local patches

Redo these on every update; `src/shared/tests/addon_scripts_test.gd` fails when one is lost.

| Addon | Patch | Why |
|---|---|---|
| `GDQuest_GDScript_formatter` `0.28.0` | the `Settings` enum of `editor/quick_setup_window.gd` is renamed `QuickSetting`, in that file and in `plugin.gd` | our `Settings` autoload shadows the name, and the plugin did not parse (issue #7) |
