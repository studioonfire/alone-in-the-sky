# The skeleton is built from Godot built-ins, not a game template

Menus, settings persistence, overlays and scene handling are written by hand on Godot built-ins (`ConfigFile`, `FileAccess`, `JSON`, `Control` containers, `Tween`, `TranslationServer`, `AudioServer`, `DisplayServer`). The owner wants to understand every layer of the foundation, and the game's shape (one Sky, Overlays, no menus or pause, ADR 0006) uses little of what a template provides. Packages are still preferred wherever they solve a real problem: the formatter, the linter, the test framework, the CI actions, and later the platform plugins.

## Considered Options

- **Maaack's Godot Game Template** (1.8k stars, MIT): ready menus, options, pause and loading screens, but it copies about forty example scripts into the project, which become our code, must pass our strict warnings, and teach the template's architecture instead of Godot's.
- **Maaack's Scene Loader alone**: solves loading screens, which a game with one scene does not have.
