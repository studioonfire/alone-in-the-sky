# Layout

Where a file goes and why. The decision is ADR 0010 (allonfire's feature layout, adapted to Godot); this guide holds the rules.

## The tree

```text
project.godot, default_bus_layout.tres, export_presets.cfg, icon.svg
VERSION, .godot-version
src/                     every line of the game
  app/                   app-wide wiring only: build_info.json (CI-written, git-ignored)
  shared/                read by more than one feature, sorted by kind
    components/          reusable scenes and scripts (SafeAreaContainer, Overlay)
    constants/
    utils/
    translations/        messages.pot, en.po, it.po
    assets/              the one Theme resource (theme.tres)
    tests/
  features/
    <feature>/           main scene and script sit at the feature root
      components/  constants/  utils/  assets/  tests/   (kind folders, all optional)
      <sub-feature>/     any other folder, same shape
addons/                  vendored, pinned (addons/VERSIONS.md); Godot looks only here
tools/ci/                headless gates run by Godot (load_all) and CI scripts
tools/hooks/, tools/agent/   git and agent hook scripts (.gdignore)
docs/                    ADRs, guides, research, plans (.gdignore)
```

## Rules

- **Main scene and script at the feature root.** `src/features/sky/sky.tscn` and `game_sky.gd`, not `src/features/sky/scenes/sky.tscn`. A script's file name is its `class_name` in snake_case (`GameSky` → `game_sky.gd`); a scene keeps the name of the thing it shows.
- **Kind folders are a closed list:** `components`, `constants`, `utils`, `assets`, `tests`, `translations`. Any other folder inside a feature is a sub-feature with the same shape.
- **Deepest common reader.** Code lives in the deepest feature that contains every reader: one feature reads it, it lives in that feature; two features read it, it moves to `src/shared/`, under its kind.
- **Constants live with their owner** as `const` on the owner's script (GDScript has no module-level constants). A constant several features read sits in `src/shared/constants/`, one script per owner.
- **Autoloads:** the script's `class_name` differs from the autoload name (`GameClock` registered as `Clock`), because an equal name makes the class hide the singleton. Game code uses the autoload; tests build their own instance through the `class_name`.
- **Tests** sit in each feature's `tests/` (and `src/shared/tests/`), are named `<thing>_test.gd`, and are excluded from every export (`exclude_filter` in `export_presets.cfg`).
- **Non-Godot folders carry a `.gdignore`** so the editor never scans or imports them: `docs/`, `tools/hooks/`, `tools/agent/`.

## Imports

`rendering/textures/vram_compression/import_etc2_astc=true` makes Godot also store imported textures in ETC2 and ASTC, the compressed GPU formats Android and iOS phones read. Without it a texture imported on a desktop would only carry desktop formats (S3TC/BPTC), and the mobile export would refuse or fall back to uncompressed textures that use several times the memory.

## History and gotchas

- 2026-12-10: the GDQuest formatter add-on cannot live at `addons/gdscript_formatter/` as first planned. Cause: its scripts load each other by absolute `res://addons/GDQuest_GDScript_formatter/…` paths. Fix: keep the upstream folder name (`addons/VERSIONS.md`).
- 2026-12-10: after the code moved to `src/`, the first import logged `Failed to create an autoload` for the old `res://features/` paths. Cause: `.godot/` still cached where each UID lived. Fix: run `tools/godot.sh --headless --path . --import` once after pulling a move; the second run is clean.
