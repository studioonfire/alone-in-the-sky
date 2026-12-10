# The engine is the newest stable Godot that a released gdUnit4 supports

The project always runs the newest `-stable` Godot listed on the official download archive, provided a released gdUnit4 supports it; otherwise it runs the newest stable that one does. Release candidates are never used. On 2026-12-10 that is 4.7.2-stable (4.8 is at rc3). The version is pinned in exactly one place (`.godot-version`), read by CI, the getting-started guide and the hooks; export templates always match it. Patch releases are taken as they ship, because Godot's release policy says only the latest patch of a series is supported and platform fixes matter most on mobile. A minor bump is its own change, checked against gdUnit4, the CI images and every vendored plugin.

## Considered Options

- **Always the newest stable, regardless of tooling**: a 4.8.0 the test runner cannot load would leave CI without tests.
- **Lock 4.7.2 until a later plan**: drifts away from the newest stable the owner asked for.

Sources: <https://godotengine.org/download/archive/>, <https://docs.godotengine.org/en/stable/about/release_policy.html>.

Resolved on 2026-12-10: Godot 4.7.2-stable, gdUnit4 6.2.3 (`shared/tests/strict_idioms_test.gd` passes on it under the full warning set).
