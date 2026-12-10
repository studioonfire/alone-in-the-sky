# Godot 4 mobile skeleton: CI export and addon research

Researched 2026-12-10. GitHub numbers come from the GitHub API (`gh api`) on that date, and Godot facts come from docs.godotengine.org (stable = 4.7) or from Godot source at tag `4.7.2-stable`. Anything I could not confirm against a primary source is marked **UNVERIFIED**.

## 0. Engine baseline (affects every row below)

| Fact | Value | Source |
|---|---|---|
| Latest stable | **4.7.2-stable** (2026-08-18). The earlier 4.7 releases are 4.7.1 (07-14) and 4.7 (06-18). | <https://github.com/godotengine/godot/releases> |
| Next | **4.8-rc3** (2026-12-08), so 4.8 stable is imminent | <https://github.com/godotengine/godot-builds/releases> |
| 4.5 / 4.6 | Both are already superseded. godot-ci has published 4.6.3 (2026-05-21). | <https://github.com/abarichello/godot-ci/releases> |

**Recommendation:** pin **4.7.2** now and plan a bump to 4.8 after it ships. Several mobile plugins below are built against 4.7, and Maaack already targets 4.8.

---

## 1. CI export on GitHub Actions

### 1.1 Tool comparison

| Tool | Stars | Last release | Maintained | License | What it does | Mobile fit |
|---|---|---|---|---|---|---|
| [chickensoft-games/setup-godot](https://github.com/chickensoft-games/setup-godot) | 191 | v2.4.3 (2026-10-01), pushed 2026-12-01 | yes | MIT | Installs Godot 4 on **ubuntu, macOS and Windows** runners. `include-templates: true` adds export templates, and `cache: true` (the default) caches both. Puts `godot` on PATH. **`use-dotnet` defaults to `true`, so set it to `false` for GDScript.** | **Best.** One action serves both the Android (ubuntu) and iOS (macOS) jobs. It does not set up Android, so use setup-java and setup-android for that. |
| [abarichello/godot-ci](https://github.com/abarichello/godot-ci) (Docker image `barichello/godot-ci`) | 1166 | tag/image `4.7.2` (2026-08-18) | yes | MIT | Ubuntu image with Godot, templates, OpenJDK 17, Android SDK, a debug keystore, editor settings and butler. Its README shows release keystore injection through `SECRET_RELEASE_KEYSTORE_BASE64/USER/PASSWORD` variables. | Android only. README says iOS is "Not available yet". Its Dockerfile installs **build-tools 33.0.2, platforms;android-33, ndk 25.2**, which is older than the 4.7 docs require (35 / r28b). That is fine for a prebuilt APK, but a Gradle/AAB build may need extra sdkmanager steps (**UNVERIFIED** whether AGP auto-downloads them in this image). Containers cannot run on macOS. |
| [firebelley/godot-export](https://github.com/firebelley/godot-export) | 656 | v8.0.0 (2026-05-28). The only change was a bump to node 24. | slow | MIT | Exports every preset. `cache` input, downloads from URLs you supply, ubuntu only. | No iOS support and no keystore handling. Its README says to run setup-android first. Weaker than setup-godot for mobile. |
| barichello/godot-ci | — | — | — | — | Same project as abarichello/godot-ci. The Docker Hub namespace is `barichello`. | — |
| [yeslayla/build-godot-action](https://github.com/yeslayla/build-godot-action) | 163 | — | **archived** | MIT | — | Avoid |
| [dulvui/godot4-ios-export](https://github.com/dulvui/godot4-ios-export) / [godot-ios-upload](https://github.com/dulvui/godot-ios-upload) | 3 / 33 | — | **archived** (2025) | MIT | iOS export and TestFlight upload | Good reference for the keychain and profile steps, but do not depend on it. |
| [dulvui/godot-android-export](https://github.com/dulvui/godot-android-export) | 26 | — | **archived** | MIT | — | Avoid |

No newer, high-star mobile-specific action exists. Search on 2026-12-10 found only repos with 5 or fewer stars.

**Verdict:** use `chickensoft-games/setup-godot@v2` with `actions/setup-java@v6` (Temurin 17) and `android-actions/setup-android@v4` on ubuntu, and the same setup-godot action on macOS for iOS. Use the godot-ci image only if you want a zero-setup Android job and accept its old SDK.

### 1.2 Android requirements (Godot 4.7 docs)

Source: <https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html>

- **JDK:** OpenJDK **17** ("Higher JDK versions are supported, but JDK 17 is recommended").

- **SDK:** `platform-tools` (35.0.0+), `build-tools;35.0.1`, `platforms;android-35`, `cmdline-tools;latest`, `cmake;3.10.2.4988404`, `ndk;28.1.13356709` (r28b).

- **Path discovery without an editor_settings file:** Godot source (4.4, 4.5, 4.6 and 4.7.2) defaults `export/android/java_sdk_path` to `$JAVA_HOME` and `export/android/android_sdk_path` to `$ANDROID_HOME` (`platform/android/export/export.cpp`). With setup-java and setup-android on a fresh runner, you do not need to write `editor_settings-4.7.tres`.

- **Keystore env vars** (they override the preset at export time):

  | Option | Env var |
  |---|---|
  | Debug keystore / user / password | `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `GODOT_ANDROID_KEYSTORE_DEBUG_USER`, `GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD` |
  | Release keystore / user / password | `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` |
  | (Encryption) | `GODOT_SCRIPT_ENCRYPTION_KEY` |

  The docs note that keystore and key passwords must currently match.

- **APK vs AAB:**
  - A prebuilt-template APK needs no Gradle and is fine for sideloading onto a phone.
  - **AAB requires a Gradle build.** Play has required AAB for new apps since August 2021.
  - Any Android plugin also requires a Gradle build (billing, notifications, haptics and so on). Their READMEs say "enable gradle/use_gradle_build".

- **CLI flags** (`main/main.cpp` at 4.7.2): `--import`, `--export-release <preset> <path>`, `--export-debug <preset> <path>`, `--export-pack`, and `--install-android-build-template` ("Used in conjunction with --export-release or --export-debug"). The last flag lets CI install `res://android/build` without you committing it.

- **Debug keystore gotcha:** the editor auto-creates a debug keystore with keytool when none exists (`_create_editor_debug_keystore_if_needed`). On CI that means a new key every run, so the phone refuses to install the build over the previous one ("signatures don't match"). Store **one stable debug keystore** as a base64 secret, or commit a throwaway debug keystore.

- `export_presets.cfg` is safe to commit. Secrets live in `.godot/export_credentials.cfg`, which is ignored together with `.godot/` (<https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html>).

- The 4.7 template's Play target API level (Play requires target API 35) is **UNVERIFIED**. Check the preset's `gradle_build/target_sdk` default.

### 1.3 iOS requirements

Sources: <https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html>, <https://docs.godotengine.org/en/stable/classes/class_editorexportplatformios.html>, and Godot source `editor/export/editor_export_platform_apple_embedded.cpp` at 4.7.2.

- You must export on **macOS with Xcode**. No Xcode version is stated (**UNVERIFIED**, so use the runner's default Xcode on `macos-latest`).
- **Required preset fields:** `application/app_store_team_id` (10 characters) and the bundle identifier. Export errors if either is blank.
- **`application/export_project_only`:**
  - `true` writes only the Xcode project.
  - `false` (the default) makes Godot itself run `xcodebuild … archive -allowProvisioningUpdates` and then `-exportArchive -exportOptionsPlist … -allowProvisioningUpdates`, producing an `.ipa`. This exists since PR #86255 (Godot 4.3).
- **Signing preset options:** `code_sign_identity_{debug,release}`, `provisioning_profile_uuid_{debug,release}` ("If left empty, Xcode will download or create a provisioning profile automatically"), `provisioning_profile_specifier_*`, and `export_method_{debug,release}`.
- **Env vars:**
  - The class reference lists `GODOT_APPLE_PLATFORM_PROVISIONING_PROFILE_UUID_{DEBUG,RELEASE}` and `GODOT_APPLE_PLATFORM_PROFILE_SPECIFIER_{DEBUG,RELEASE}`.
  - The tutorial page still lists `GODOT_IOS_PROVISIONING_PROFILE_UUID_{DEBUG,RELEASE}`. The docs disagree, so set both (**UNVERIFIED** which one 4.7.2 honors).
- **Simulator:** **not supported by the official export templates.** PR #102179 (merged 2025-02-03) "Removes explicit support for iOS simulator from editor/exporter". The 4.6 docs say simulator export is "currently not supported". Simulator slices require custom-built templates (`scons platform=ios … ios_simulator=yes`), and the simulator supports only the Compatibility renderer.
- **What you can do without an Apple account:**
  - (a) CI: `export_project_only=true`, then `xcodebuild … CODE_SIGNING_ALLOWED=NO build` as a **compile-only smoke test**. The output cannot install on a phone.
  - (b) Locally: a free Apple ID "Personal Team" in Xcode can sideload to your own device, with profiles that expire after 7 days (**UNVERIFIED** current limits). This is not CI-friendly.
  - **A real-phone iOS artifact from CI needs a paid Apple Developer account.**

#### iOS signing approaches compared

| Approach | How | Pros | Cons |
|---|---|---|---|
| Manual certs in secrets (GitHub's documented pattern) | base64 `.p12` and `.mobileprovision` in secrets → temporary keychain (`security create-keychain/import`) → copy the profile to `~/Library/MobileDevice/Provisioning Profiles` → put the profile UUID in the env var → Godot export with `export_project_only=false`, or your own `xcodebuild`. [apple-actions/import-codesign-certs](https://github.com/apple-actions/import-codesign-certs) v7.2.0 (2026-10-29) wraps the keychain step. The dulvui README shows the full script. | No extra tooling. Works with Godot's built-in xcodebuild call. | Manual renewal every year. Every new device for an ad-hoc build means regenerating the profile. |
| fastlane match ([fastlane](https://github.com/fastlane/fastlane), 42.6k★, 2.242.0, 2026-11-16, MIT) | Certs and profiles encrypted in a private git repo or bucket; CI runs `match` in readonly mode, then `gym`/`xcodebuild` on the exported project | Team-scale, handles renewal and adding devices, `pilot` for TestFlight | Ruby toolchain, a separate storage repo, more moving parts |
| App Store Connect API key + automatic signing | `xcodebuild -allowProvisioningUpdates -authenticationKeyPath/-ID/-IssuerID` | No certs to juggle | Godot's own xcodebuild call does **not** pass the `-authenticationKey*` arguments, so this requires `export_project_only=true` and running xcodebuild yourself. Cloud-signing behavior on CI is **UNVERIFIED**. |

**Verdict for a solo or small skeleton:** use manual certs in secrets and TestFlight (or ad-hoc) as the path to a real phone. Move to `match` when there is more than one signer.

### 1.4 Template caching

- `setup-godot` with `include-templates: true` downloads the full `.tpz` (all platforms) and caches it. `cache: true` is the default.
- If you do it by hand, cache the templates directory with `actions/cache@v6`:
  - Directory: `~/.local/share/godot/export_templates/4.7.2.stable` on Linux, or `~/Library/Application Support/Godot/export_templates/4.7.2.stable` on macOS.
  - Key: `godot-templates-4.7.2`.
  - Download: `https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz`. The URL pattern and folder naming come from the godot-ci Dockerfile.
- Also cache `~/.gradle` once Gradle builds are enabled.

### 1.5 Recommended workflow skeleton

Versions checked 2026-12-10:

- checkout v7.0.1
- setup-java v6.3.0
- setup-android v4.0.4
- setup-godot v2.4.3
- upload-artifact v7.0.2
- cache v6.1.0

```yaml
# .github/workflows/mobile.yml
name: mobile
on: { push: { branches: [dev] }, pull_request: {}, workflow_dispatch: {} }
env:
  GODOT_VERSION: 4.7.2

jobs:
  android:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-java@v6
        with: { distribution: temurin, java-version: '17' }      # sets JAVA_HOME -> Godot default
      - uses: android-actions/setup-android@v4                   # sets ANDROID_HOME -> Godot default
        with:
          packages: 'platform-tools build-tools;35.0.1 platforms;android-35'
          # add 'cmake;3.10.2.4988404 ndk;28.1.13356709' when gradle build is enabled
      - uses: chickensoft-games/setup-godot@v2
        with: { version: '${{ env.GODOT_VERSION }}', use-dotnet: false, include-templates: true }
      - name: Import assets
        run: godot --headless --path . --import
      - name: Restore stable debug keystore
        run: |
          echo "${{ secrets.ANDROID_DEBUG_KEYSTORE_B64 }}" | base64 -d > "$RUNNER_TEMP/debug.keystore"
          echo "GODOT_ANDROID_KEYSTORE_DEBUG_PATH=$RUNNER_TEMP/debug.keystore" >> "$GITHUB_ENV"
      - name: Export debug APK
        env:
          GODOT_ANDROID_KEYSTORE_DEBUG_USER: ${{ secrets.ANDROID_DEBUG_KEYSTORE_USER }}
          GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD: ${{ secrets.ANDROID_DEBUG_KEYSTORE_PASSWORD }}
        run: |
          mkdir -p build/android
          godot --headless --path . --export-debug "Android" build/android/game-debug.apk
          # later (AAB for Play): enable gradle in preset, add --install-android-build-template,
          # set GODOT_ANDROID_KEYSTORE_RELEASE_{PATH,USER,PASSWORD}, use --export-release "Android AAB" build/android/game.aab
      - uses: actions/upload-artifact@v7
        with: { name: android-debug-apk, path: build/android/*.apk }

  ios:
    runs-on: macos-latest
    if: ${{ vars.IOS_ENABLED == 'true' }}   # repo variable; secrets can't be used in job-level if
    steps:
      - uses: actions/checkout@v7
      - uses: chickensoft-games/setup-godot@v2
        with: { version: '${{ env.GODOT_VERSION }}', use-dotnet: false, include-templates: true }
      - uses: apple-actions/import-codesign-certs@v7
        with: { p12-file-base64: '${{ secrets.IOS_P12_B64 }}', p12-password: '${{ secrets.IOS_P12_PASSWORD }}' }
      - name: Install provisioning profile
        run: |
          PP="$RUNNER_TEMP/app.mobileprovision"
          echo "${{ secrets.IOS_PROFILE_B64 }}" | base64 -d > "$PP"
          mkdir -p ~/Library/MobileDevice/Provisioning\ Profiles && cp "$PP" ~/Library/MobileDevice/Provisioning\ Profiles/
          UUID=$(security cms -D -i "$PP" | plutil -extract UUID raw -)
          echo "GODOT_APPLE_PLATFORM_PROVISIONING_PROFILE_UUID_RELEASE=$UUID" >> "$GITHUB_ENV"
          echo "GODOT_IOS_PROVISIONING_PROFILE_UUID_RELEASE=$UUID" >> "$GITHUB_ENV"   # older doc name
      - run: godot --headless --path . --import
      - name: Export + archive + ipa (Godot runs xcodebuild when export_project_only=false)
        run: mkdir -p build/ios && godot --headless --path . --export-release "iOS" build/ios/game.ipa
      - uses: actions/upload-artifact@v7
        with: { name: ios-ipa, path: build/ios/*.ipa }
```

Notes on the skeleton:

- The `ios` job runs only when the repo variable `IOS_ENABLED` is `true`. A variable is used because GitHub does not allow `secrets` in a job-level `if:`.
- Before the Apple account exists, replace the iOS steps with a compile-only check: `export_project_only=true`, then `xcodebuild -project build/ios/game.xcodeproj -scheme game -sdk iphoneos CODE_SIGNING_ALLOWED=NO build`.
- Exact preset names (`"Android"`, `"iOS"`) must match `export_presets.cfg`.
- The `--export-release … .ipa` output-path semantics for iOS (whether it needs a directory path instead) are **UNVERIFIED**. Check the first CI run.

---

## 2. Addon management

| Option | Status (2026-12) | Version pinning | Source |
|---|---|---|---|
| **Godot Asset Store** (store.godotengine.org) | Announced "live and stable" on 2026-05-22. Integrated into the **4.7 editor**, though the 4.7 docs page still says "currently in beta". Offers "multiple download versions per asset" and a per-asset changelog. | **No lockfile, no CLI, no dependency resolution.** Installs are one-time copies into `addons/`. | <https://godotengine.org/article/introducing-the-godot-asset-store/> , <https://docs.godotengine.org/en/stable/community/asset_store/what_is_asset_store.html> |
| Godot Asset Library (legacy) | "should be considered deprecated, and will be set as a read-only repository in the near future". It stays online for older engines. | none | same announcement |
| [imjp94/gd-plug](https://github.com/imjp94/gd-plug) | 305★, MIT. Last release 0.2.6 (**2024-04**), last push 2026-05. | `plug.gd` freezes by branch, tag or commit. Runs with `godot --headless -s plug.gd install`. Needs only Godot and git. | README |
| [chickensoft-games/GodotEnv](https://github.com/chickensoft-games/GodotEnv) | 590★, MIT, v2.19.0 (2026-12-02), active | `addons.json` lists git URLs with a `checkout` ref, `subfolder` and symlinks. **Requires the .NET SDK** (`dotnet tool install`), which is a heavy dependency for a GDScript project. | README |
| godot-package-manager (gpm) / Jummit / gop | 33★ or fewer, last activity 2023 | — | gh search |
| Vendoring (commit `addons/` to git) | Official docs say nothing about committing `addons/`, and the version-control page only says to ignore `.godot/`. In practice, every Asset Library or Store install is a vendored copy. | Pin by recording the version in each addon's `plugin.cfg`, plus a commit. | <https://docs.godotengine.org/en/stable/tutorials/best_practices/version_control_systems.html> |

**Recommendation:** vendor addons in `addons/` and commit them. Pin each one by:

- installing only from a tagged GitHub release or Store version, and
- keeping a short `addons/VERSIONS.md` (or relying on each `plugin.cfg` `version=`) that records repo, tag and SHA, and
- updating in a dedicated commit.

Reasons:

- CI needs no extra step.
- Exports are reproducible offline.
- The Asset Store gives no lockfile anyway.
- Mobile plugins (Android `.aar` and iOS `.xcframework` binaries from release zips) cannot be fetched from git source and must be vendored regardless.

Add gd-plug only if the addon count grows past about 5 pure-GDScript addons. Skip GodotEnv because of the .NET dependency.

---

## 3. Addon inventory

All data comes from the GitHub API on 2026-12-10. Abbreviations: "Last rel" = latest GitHub release, YK = YAGNI verdict (section 4).

### 3.1 Scene management, templates and menus

| Addon | Stars | Last rel | Godot | License | Verdict |
|---|---|---|---|---|---|
| [Maaack/Godot-Game-Template](https://github.com/Maaack/Godot-Game-Template) | 1772 | v1.8.1 (2026-12-10) | "For Godot 4.8 (4.4+ compatible)" | MIT | Full set: main menu, options menus (persisted), pause, credits, scene loader, music and UI sound controllers, level manager, auto-save, setup wizard. Available on the Asset Store. Its repo has a **"no AI/LLM-generated output policy"** for contributions. The most mature option. |
| [Maaack/Godot-Menus-Template](https://github.com/Maaack/Godot-Menus-Template) / [Minimal Game Template](https://github.com/Maaack/Godot-Minimal-Game-Template) | not queried | — | same suite | MIT (suite) | Lighter variants. The Menus Template provides menus without a game scene. |
| [Maaack/Godot-Scene-Loader](https://github.com/Maaack/Godot-Scene-Loader) | 78 | v1.8.1 (2026-12-04) | 4.8 (4.3+) | MIT | Loading screen, progress bar and error handling only. Low stars, but it is the same code that ships in the 1.7k★ template. |
| [glass-brick/Scene-Manager](https://github.com/glass-brick/Scene-Manager) | 658 | v2.1.0 (2026-08-20) | Godot 4 (API wiki) | MIT (file at `addons/scene_manager/LICENSE`; GitHub shows "none") | Shader fade transitions and optional loading screens. Revived in 2026. |
| [nezvers/Godot-GameTemplate](https://github.com/nezvers/Godot-GameTemplate) | 1680 | — (push 2026-11) | Godot 4 (**UNVERIFIED** minor) | MIT | A game-specific (top-down shooter) template rather than a menu skeleton. Not a fit. |
| [crystal-bit/godot-game-template](https://github.com/crystal-bit/godot-game-template) | 999 | — (push 2026-06) | **UNVERIFIED** | MIT | Scene transitions and a simple template. Less active than Maaack. |

### 3.2 Save system and settings persistence

| Option | Stars | Last rel | Godot | License | Verdict |
|---|---|---|---|---|---|
| Built-in `ConfigFile` (settings) and `FileAccess` + JSON / `var_to_str` (save) into `user://` | — | engine | 4.x | MIT | Enough for an idle game's single save. |
| [AdamKormos/SaveMadeEasy](https://github.com/AdamKormos/SaveMadeEasy) | 219 | v0.3.0 (2025-06-24) | Godot 4 | MIT | PlayerPrefs-style API with an encrypted file keyed to the OS unique ID, so **saves cannot move between devices**. That is bad for cloud save or device migration. Skip. |
| [derkork/godot-safe-resource-loader](https://github.com/derkork/godot-safe-resource-loader) | 211 | push 2026-04 | Godot 4 | MIT | Only needed if you save `.tres` Resources, which can embed scripts. Prefer JSON instead. |
| Maaack template's auto-save and options persistence | — | — | — | MIT | Settings persistence comes free with the template. |

No high-star (500 or more) dedicated save addon exists. Searches returned at most about 11 stars beyond the two above.

### 3.3 Debug console and overlays

| Addon | Stars | Last rel | Godot | License | Verdict |
|---|---|---|---|---|---|
| [limbonaut/limbo_console](https://github.com/limbonaut/limbo_console) | 472 | v0.8.0 (2026-06-20) | badge says 4.3 (min) | MIT | Active, small, command registration and autocomplete. Best maintained. On a phone you must add an on-screen toggle, since it is keyboard-centric (**UNVERIFIED** touch UX). |
| [Ark2000/PankuConsole](https://github.com/Ark2000/PankuConsole) | 1439 | v1.7.9 (**2024-07**), last push 2025-01 | 4.x | MIT | Feature-rich but **stale**. Avoid for a new project. |
| [godot-extended-libraries/godot-debug-menu](https://github.com/godot-extended-libraries/godot-debug-menu) | 675 | v1.2.0 (2023-12), push 2025-11 | 4.x, works with the Mobile and Compatibility renderers | MIT | FPS, frametime and hardware overlay that works in exported builds. Useful for device perf checks. |

### 3.4 Logging

| Option | Version | Verdict |
|---|---|---|
| **Built-in `Logger` class + `OS.add_logger()`** | New in **4.5** (`doc/classes/Logger.xml` is absent at 4.4-stable and present at 4.5-stable) | Override `_log_message` and `_log_error` (errors arrive with `script_backtraces`). Calls can come from other threads, so you need a Mutex. Release builds need `debug/settings/gdscript/always_track_call_stacks` for backtraces. Source: <https://docs.godotengine.org/en/stable/classes/class_logger.html> |
| [KOBUGE-Games/godot-logger](https://github.com/KOBUGE-Games/godot-logger) | 202★, MIT, no releases, last commit 2025-11 renamed `Logger`→`KLogger` "to resolve conflict with Godot 4.5" | Not needed now that the engine has a built-in Logger. |

**Verdict:** use `print`, `push_warning` and `push_error` plus, optionally, one small custom `Logger` subclass (file sink or Sentry breadcrumbs). No addon.

### 3.5 State machines

| Addon | Stars | Last rel | Godot | License | Verdict |
|---|---|---|---|---|---|
| [derkork/godot-statecharts](https://github.com/derkork/godot-statecharts) | 1641 | v0.22.5 (2026-06-26) | "Godot Engine 4 or later" | MIT | Pure GDScript, node-based, with a debugger view. Mobile-safe because it has no native code. Use it when an actual state explosion appears. |
| [limbonaut/limboai](https://github.com/limbonaut/limboai) | 3179 | v1.8.1 (2026-08-20) | GDExtension 4.6+ / module 4.7 | MIT | Behavior trees and HSM as a **C++ GDExtension**, which adds a native binary to the Android and iOS export. Overkill for a calm idle game. |
| [bitbrain/beehave](https://github.com/bitbrain/beehave) | 3347 | push 2026-09 | 4.x | MIT | Behavior trees for AI. Not relevant here. |

### 3.6 Camera, tweening and juice

| Option | Stars | Last rel | Godot | License | Verdict |
|---|---|---|---|---|---|
| [ramokz/phantom-camera](https://github.com/ramokz/phantom-camera) | 3703 | v0.12.1.1 (2026-12-02) | 4.4+ (0.12 needs a manual updater hotfix on 4.6+) | MIT | Cinemachine-like. Only worth it with camera movement. An idle game with a static view does not need it. |
| Built-in `Tween` (`create_tween()`) | — | engine | 4.x | MIT | Enough for juice. No high-star juice addon exists (search found at most 4★). |

### 3.7 Localization

| Option | Verdict |
|---|---|
| Built-in TranslationServer with CSV or gettext PO, `tr()`, and the editor's POT generation | Enough. No addon with 20 or more stars exists (search 2026-12-10). |

### 3.8 Mobile platform features

| Feature | Option | Stars | Last rel | Godot | License | Notes |
|---|---|---|---|---|---|---|
| Safe area | **Built-in** `DisplayServer.get_display_safe_area()` | — | engine | 4.x | MIT | "implemented on Android and iOS". `get_display_cutouts()` is Android-only. Write a 15-line `MarginContainer` script. Addons are tiny: [godot-safe-area-rect](https://github.com/c3-hoge-fuga-piyo/godot-safe-area-rect) has 10★ (2023). |
| Haptics | **Built-in** `Input.vibrate_handheld(ms, amplitude)` | — | engine | 4.x | MIT | Android, iOS and Web. Android needs the `VIBRATE` permission. iOS duration needs iOS 13+. |
| Haptics (rich) | [kyoz/godot-haptics](https://github.com/kyoz/godot-haptics) | 40 | v1.0.6 (2026-07-06, "Godot 4.7") | 4.7 | MIT | Light, medium and heavy impact styles. Needs a Gradle build. Later, if the built-in feels too crude. |
| Local notifications | [godot-mobile-plugins/godot-notification-scheduler](https://github.com/godot-mobile-plugins/godot-notification-scheduler) | 46 | v6.0 (2026-06-13), push 2026-11 | built against 4.7 (`common/config/godot.properties`) | MIT | One GDScript API for Android and iOS, plus a Multi zip. Successor to the archived cengiz-pz repo. Relevant to idle games ("your garden is ready"). |
| In-app review | [godot-mobile-plugins/godot-inapp-review](https://github.com/godot-mobile-plugins/godot-inapp-review) | 43 | v5.3 (2026-05-25) | built against 4.7 | MIT | One API for Android and iOS. |
| IAP Android (official) | [godot-sdk-integrations/godot-google-play-billing](https://github.com/godot-sdk-integrations/godot-google-play-billing) | 271 | 3.3.0 (2026-07-27, master). 1.4.0 (2026-09-25) is the legacy 1.x branch. | master is 4.2+ | MIT | Needs a Gradle build. Official IAP demo is on the Asset Store. |
| IAP iOS (official) | [godot-sdk-integrations/godot-storekit2](https://github.com/godot-sdk-integrations/godot-storekit2) | 18 | v0.2 (2025-09-18) | 4.x | MIT | README: "still in ongoing development so the API isn't stable". |
| IAP iOS (legacy official) | [godot-sdk-integrations/godot-ios-plugins](https://github.com/godot-sdk-integrations/godot-ios-plugins) (inappstore, StoreKit 1) | 199 | last release 3.5-stable (**2022**). Godot 4 requires building from source. | 4.x via source | MIT | Avoid. |
| IAP cross-platform (community) | [hyodotdev/openiap](https://github.com/hyodotdev/openiap) `libraries/godot-iap` (formerly hyochan/godot-iap, 37★ and moved) | 172 (monorepo) | godot-iap-4.6.2 (2026-12-02) | Godot 4.x | MIT | Unified StoreKit 2 + Play Billing API, very active. The best single-API option, but it has a small Godot user base. |
| Crash reporting | [getsentry/sentry-godot](https://github.com/getsentry/sentry-godot) (**official Sentry**) | 263 | 2.5.1 (2026-11-12) | SDK 1.x/2.x need **Godot 4.5+** | MIT | GDExtension. Android (arm64/arm32/x86_64/x86), iOS (device + simulator), Web 1.4+. |
| Analytics | [GameAnalytics/GA-SDK-GODOT](https://github.com/GameAnalytics/GA-SDK-GODOT) (official GameAnalytics) | 68 | 3.2.0 (2026-10-21) | 4.5+ | MIT | Android and iOS GDExtension. |
| Firebase (REST, GDScript) | [GodotNuts/GodotFirebase](https://github.com/GodotNuts/GodotFirebase) | 689 | v6.0.6 (2026-05-27) | 4.x | MIT | Modules: auth, database, firestore, functions, storage, remote_config, dynamiclinks. **No Analytics or Crashlytics module.** (Google deprecated Dynamic Links, **UNVERIFIED** date.) |
| Firebase (native) | [godot-mobile-plugins/godot-firebase](https://github.com/godot-mobile-plugins/godot-firebase) | 14 | v1.0 (2026-05-06) | 4.x | MIT | Auth and Firestore only. |
| Ads (not asked) | [poingstudios/godot-admob-plugin](https://github.com/poingstudios/godot-admob-plugin) 658★ v5.1.0 (2026-09-13); [godot-mobile-plugins/godot-admob](https://github.com/godot-mobile-plugins/godot-admob) 120★ v7.0 |  |  | MIT | FYI only. |  |
| Play Games Services (not asked) | [godot-sdk-integrations/godot-play-game-services](https://github.com/godot-sdk-integrations/godot-play-game-services) | 285 | v3.4.0 (2026-07-20) | 4.x | MIT | Cloud save and achievements later. |

---

## 4. "Use now" vs "later" (YAGNI verdict for an empty calm idle game)

The skeleton's job is to boot, show a menu, enter an empty game scene, persist settings, and **produce an installable build on a real phone**. Carry only what that needs.

### Use now (skeleton)

| Item | Why now |
|---|---|
| Godot **4.7.2** pinned (bump to 4.8 when stable) | The CI and plugin matrix depend on it. |
| **setup-godot + setup-java 17 + setup-android**, a debug APK artifact, and a stable debug keystore secret | This is the skeleton's actual deliverable: a build that runs on a phone. |
| iOS job as a **compile-only** check (`export_project_only=true`, `CODE_SIGNING_ALLOWED=NO`) until a paid Apple account exists, then manual certs, the signed `.ipa` and TestFlight | Catches iOS breakage early at zero signing cost. Note that no simulator path exists with official templates. |
| Vendored `addons/` plus a version log | Zero tooling, reproducible. |
| **Maaack's Game Template** (or the Menus Template if you want less) | The skeleton is exactly "menus + options persistence + scene loading + pause". Using a 1.7k★ actively released template beats writing it. Run its setup wizard, then delete the example game scene. The alternative is writing about 3 small scenes yourself plus `ConfigFile`. Either is defensible; the template wins on "prefer packages over code". |
| Built-ins: `DisplayServer.get_display_safe_area()` (safe-area container), `ConfigFile`/JSON save, `Tween`, `tr()` and CSV | Free, no dependency. A safe area matters on the first phone run, because notches cover the UI. |
| **Sentry Godot SDK** | Optional but justifiable now. Crash visibility on real devices from the first device build is cheap (one GDExtension and a DSN) and catches export-only crashes. Defer it if you want zero native addons in the skeleton. |

### Later (when the feature arrives)

| Item | Trigger |
|---|---|
| Gradle build + `--install-android-build-template`, release keystore secrets, AAB | First Play Console upload, or the first Android plugin |
| fastlane match | More than one iOS signer, or frequent device additions |
| godot-notification-scheduler | First "come back" notification feature |
| godot-inapp-review | After a retention loop exists |
| IAP: Play Billing 3.x + StoreKit2 (or OpenIAP godot-iap for one API) | First monetization feature. Re-evaluate then, because the iOS official plugin is still pre-1.0. |
| GameAnalytics / Firebase | When there is a question that needs data |
| godot-statecharts | When the game loop develops real state complexity |
| limbo_console, godot-debug-menu | When you first need cheats or time-skip (likely early for idle tuning) or perf numbers on device |
| kyoz/godot-haptics | If `Input.vibrate_handheld` feels wrong |
| gd-plug | If vendored addons exceed about 5 and updates become painful |

### Skip

| Item | Reason |
|---|---|
| Panku Console | Stale since 2024 |
| KOBUGE logger | Superseded by the built-in 4.5 Logger |
| LimboAI, Beehave | No AI agents in a calm idle game |
| Phantom Camera | Static camera |
| SaveMadeEasy | Device-locked encryption |
| godot-ios-plugins inappstore | Uses the old StoreKit 1 |
| GodotEnv | Requires .NET |
| Archived dulvui and yeslayla actions | Archived |
| firebelley/godot-export | No mobile signing |
