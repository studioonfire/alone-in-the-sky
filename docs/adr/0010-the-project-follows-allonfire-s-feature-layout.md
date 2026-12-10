# The project follows allonfire's feature layout, adapted to Godot

The Godot project lives at the repository root. Files are grouped by feature, the way allonfire's `package-layout.md` groups them, so a file's place answers "who reads it?": `features/<feature>/` holds the feature's main scene and script directly, and optional kind folders (`components`, `constants`, `utils`, `assets`, `tests`, `translations`); any other folder inside a feature is a sub-feature with the same shape. Code lives in the deepest feature that contains every reader; what two features read moves to `shared/`, sorted by the same kinds. `addons/` holds vendored addons, `tools/ci/` the headless gates, and non-Godot folders (`docs/`) carry a `.gdignore` so the editor never imports them. The full rules are in `docs/guides/layout.md`.

## Considered Options

- **Folders by type** (`scenes/`, `scripts/`, `assets/`): the shape most Godot tutorials show; one change touches several distant folders.
- **Godot project in a subfolder** (`game/`, as quitestars did): separates tooling from the game, but every command and CI step carries the extra path.

Source: <https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html>.
