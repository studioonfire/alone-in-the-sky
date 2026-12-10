# Addons are vendored in the repository at tagged releases

Addons live in `addons/`, committed, each installed from a tagged release (or an Asset Store version) and recorded in `addons/VERSIONS.md` with its repository, tag and commit. An update is its own commit. The Godot Asset Store has no lockfile or command line, the old Asset Library is deprecated, and mobile plugins ship as Android `.aar` and iOS `.xcframework` binaries that must be committed anyway, so vendoring is the one approach that keeps CI and exports reproducible offline. Lint and compiler warnings skip `addons/`, which is not our code.

## Considered Options

- **gd-plug**: pins by tag or commit in a `plug.gd`; worth it past about five pure-GDScript addons.
- **GodotEnv**: requires the .NET SDK.

Source: <https://godotengine.org/article/introducing-the-godot-asset-store/>.

## Amended 2026-12-10 (local patches)

An add-on that does not work with this project may carry a patch, as small as will do. Each one is listed in `addons/VERSIONS.md` with its reason and held by a test, so an update cannot drop it unnoticed.
