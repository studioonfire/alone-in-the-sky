# Settings live in a ConfigFile; the Save is versioned JSON, written atomically

Settings go to `user://settings.cfg` through `ConfigFile`, as Godot's "Saving games" page recommends for user configuration. The Save goes to `user://save.json`: one JSON object carrying a `version` number and a payload, upgraded on load by an ordered list of migrations. Every write goes to a `.tmp` file that is then renamed over the real one, keeping the previous file as `.bak`; a file that fails to parse falls back to its `.bak`, then to defaults, and logs an error instead of crashing. No user-writable file is ever read with `load()` or `ResourceLoader`, because a `.tres` can carry a script that runs on load.

## Considered Options

- **Binary `store_var`/`get_var`**: smaller, but unreadable when debugging, and `get_var` with objects can execute code.
- **A save addon (SaveMadeEasy)**: encrypts with a device-bound key, so a Save could never move to another device or the server.
- **Resources (`.tres`)**: typed and editor-friendly, but unsafe to load from a writable location.

## Consequences

- Android backup stays at Godot's default (off) until cloud save is designed; iOS backs `user://` up to iCloud by default.

Sources: <https://docs.godotengine.org/en/stable/tutorials/io/saving_games.html>, <https://docs.godotengine.org/en/stable/classes/class_fileaccess.html>.

## Amended 2026-12-10 (gap review)

- **Missing is not corrupt.** A missing file is a fresh install: defaults, no error logged. Only a file that exists and fails to parse falls back to the backup and logs an error.
- **A recovered backup is never overwritten by the corrupt file.** After a load that came from `.bak`, the next write does not rotate the backup.
- **Content is referenced by stable string IDs** (`"planet.mars"`), never by `res://` path, UID or array index, so moving or renaming files never breaks a Save.
- **No player or install identity lives in the Save.** iOS restores `user://` from iCloud onto a new device, so an ID stored there would be cloned; identity arrives with the server (ADR 0021) and gets its own storage decision then.
- Timestamps in the Save are integer milliseconds UTC read through the Clock (ADR 0025).

## Amended 2026-12-10 (skill review)

- **Versions start at 1.** A Save without a `version` is not a Save. Migration `i` in `SaveStore.shipped_migrations()` turns version `i + 1` into `i + 2`, so a build at version N ships N − 1 of them; a test fails when `CURRENT_VERSION` is raised without its migration.
- **The Settings file has no version yet.** It gets a `version` key, and its own migration, the first time a key is renamed or its meaning changes. Until then an unknown or mistyped key falls back to its default.
- **JSON has no engine types.** A `Vector2` or `Color` in the payload is written as named floats (`{"x": 1.0, "y": 2.0}`), and every number comes back as a float.
