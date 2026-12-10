# CI is one workflow per platform; Android ships a debug APK signed with a stable key

Checks (`ci.yml`: hooks, load gate, tests) run on every pull request. Each platform has its own workflow that builds only what it needs: `android.yml` exports a debug APK on every pull request and push to `dev` and uploads it as an artifact, using `chickensoft-games/setup-godot` (with `use-dotnet: false` and export templates), Temurin JDK 17 and the Android SDK. The APK uses the prebuilt export template, without a Gradle build. It is signed with one debug keystore kept as a base64 repository secret and passed through `GODOT_ANDROID_KEYSTORE_DEBUG_*`, because Godot otherwise generates a new debug key on every run and a phone refuses to install a build signed differently from the last. Release builds, the release key and AAB wait for the store plan.

## Considered Options

- **The barichello/godot-ci Docker image**: zero setup, but Android-only and with older SDK tools than Godot 4.7 asks for.
- **firebelley/godot-export**: no signing and no iOS.

Source: <https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html>.

## Amended 2026-12-10 (gap review)

- **CI inspects the APK it ships**: `aapt2 dump badging` must show the expected package, version code, `minSdkVersion`, `targetSdkVersion` 36 and only the expected permissions; `unzip -l` must list no `tests/` or `gdUnit4` file; the size goes into the job summary.
- **Debug builds carry a `.debug` package suffix** and their own display name, so a debug build and a future store build can live side by side on one phone.
- **Version code** is `major × 1,000,000 + minor × 1,000 + patch` (ADR 0019).
- Only the gates job skips Git LFS; jobs that export fetch it with a cache.

## Amended 2026-12-10 (dev, not debug)

The build CI ships is the **dev** build, named for the environment it belongs to, one per branch: dev, test, prod. Its package suffix is `.dev` (not `.debug`), its display name `Alone in the Sky (dev)`, and its key the dev key, kept as `ANDROID_DEV_KEYSTORE_B64` and `ANDROID_DEV_KEYSTORE_PASSWORD`. Godot's own words stay where Godot defines them: the export is `--export-debug` and the override variables are `GODOT_ANDROID_KEYSTORE_DEBUG_*`.

Builds are made with `tools/export.sh <environment>`, the one file where Godot's words for the dev environment appear.
