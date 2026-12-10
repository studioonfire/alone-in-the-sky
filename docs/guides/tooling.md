# Tooling

How the machine is set up to build Alone in the Sky: where the repository lives, which Godot runs it, and what else has to be installed. Decisions live in `docs/adr/`; this guide is the how.

## Home

The repository lives on a case-sensitive APFS disk image, not directly on the external drive (ADR 0026). The drive is exFAT, which loses the executable bit, ignores letter case and makes macOS write `._` files next to every file.

- Image: `/Volumes/Crucial-4T/repo/Crucial-4T-APFS.sparsebundle`, one image for every code project.
- Mounted as: `/Volumes/Crucial-4T-APFS/`, one folder per repository; this one is `/Volumes/Crucial-4T-APFS/alone-in-the-sky`.
- Mount: double-click the `.sparsebundle`, or `hdiutil attach /Volumes/Crucial-4T/repo/Crucial-4T-APFS.sparsebundle`. It is in System Settings → General → Login Items, so it mounts at login.
- Unmount: eject `Crucial-4T-APFS` in Finder before unplugging the drive.
- The image grows as it fills, up to 1 TB. `hdiutil compact <image>` gives back the space of deleted files.
- Git is told about the file system once per clone: `git config core.ignorecase false`, `git config core.filemode true`.

Created with:

```bash
hdiutil create -size 1t -type SPARSEBUNDLE -fs "Case-sensitive APFS" \
  -volname Crucial-4T-APFS /Volumes/Crucial-4T/repo/Crucial-4T-APFS.sparsebundle
```

## Engine

- `.godot-version` holds the one engine pin, e.g. `4.7.2` (ADR 0003): the newest stable Godot that a released gdUnit4 supports. Never a release candidate.
- `tools/godot.sh [args…]` runs `$GODOT_BIN` (default `godot`) only when its `--version` starts with `<pin>.stable`, else exits 1 with `godot.sh: expected <pin>, found <x>`. Every Godot call, local and CI, goes through it, so a wrong engine fails loudly instead of silently re-saving files in another format.
- Bump rule: when a newer stable Godot and a gdUnit4 release that supports it both exist, change `.godot-version`, update `config/features` in `project.godot` (the `godot-features` hook checks they agree), run every gate, and append the result to ADR 0003.

## Install

Nothing is assumed present. Two paths:

**Full** (code, builds, phone):

| Tool | How | Why |
|---|---|---|
| Godot `<pin>` | `Godot_v<pin>-stable_macos.universal.zip` from <https://github.com/godotengine/godot-builds/releases> into `~/Applications` | the engine |
| Export templates | `Godot_v<pin>-stable_export_templates.tpz`, contents of `templates/` into `~/Library/Application Support/Godot/export_templates/<pin>.stable/` (or Editor → Manage Export Templates) | Android export |
| prek, git-lfs | `brew install prek git-lfs` | git hooks (ADR 0015), binary assets (ADR 0020) |
| jq | ships with macOS (`/usr/bin/jq`), else `brew install jq` | the agent hook reads JSON |
| gdscript-formatter `0.28.0` | binary from <https://github.com/GDQuest/GDScript-formatter/releases> into `~/.local/bin` | same release as the prek hook and the editor add-on (ADR 0012) |
| JDK 17 | `brew install openjdk@17` | Godot's Android export needs JDK 17 |
| Android SDK | Android Studio's SDK (`~/Library/Android/sdk`) or `brew install --cask android-commandlinetools`; then `sdkmanager "platform-tools" "build-tools;36.1.0" "platforms;android-36" "emulator" "system-images;android-36;google_apis;arm64-v8a"` | `adb`, `apksigner`, `aapt2`, the tablet emulator |

Environment, in `~/.zshenv`:

```bash
export GODOT_BIN="$HOME/Applications/Godot.app/Contents/MacOS/Godot"
export JAVA_HOME="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
```

Godot reads `JAVA_HOME` and `ANDROID_HOME` as its default SDK paths, so the editor needs no setup.

Check: `prek --version`, `git lfs version`, `jq --version`, `gdscript-formatter --version`, `keytool -help`, `adb version`, `"$ANDROID_HOME"/build-tools/36.1.0/aapt2 version`, `tools/godot.sh --version`.

**Music only** (a collaborator adding audio): `getting-started.md` § Music only.

## Gates

Git hooks run through prek from `.pre-commit-config.yaml` (ADR 0015); every `rev` is a commit SHA with its tag as a comment. Install once per clone:

```bash
prek install --hook-type pre-commit --hook-type commit-msg --hook-type pre-push
```

With git 2.54 or later, prek registers the hooks in `.git/config` (`hook.prek-managed-*`) instead of writing `.git/hooks/`, so Git LFS's own `pre-push` script keeps running beside them.

| Hook | Stage | What it stops | ADR |
|---|---|---|---|
| `gdscript-formatter` (`--check`) | commit | GDScript not in the formatter's layout | 0012 |
| `gdlint` | commit | style, ordering, 100 columns, ≤ 5 arguments, ≤ 4 returns, ≤ 12 public methods, ≤ 400 lines | 0012 |
| `gdradon-cc` | commit | a function or class of complexity rank C or worse | 0012 |
| `no-lint-suppressions` | commit | `@warning_ignore`, `# gdlint: disable`, `# fmt: off` and friends | 0002, 0012 |
| `no-direct-time` | commit | any time read outside `src/features/clock/` | 0025 |
| `forbid-signing-material` | commit | keystores, profiles, APK/AAB/IPA, `export_credentials.cfg` | 0017 |
| `uid-sidecar` | commit | a `.gd` without its `.uid` | 0023 |
| `godot-features` | commit | `project.godot` `config/features` not matching `.godot-version` | 0015 |
| `class-name-file` | commit | a script whose file name is not its `class_name` in snake_case | 0029 |
| `literal-tr` | commit | `tr()` called on anything but a string literal | 0009, 0029 |
| `no-runtime-load` | commit | `load()` in game code under `src/` (tests excepted) | 0029 |
| `formatter-version` | commit | a local `gdscript-formatter` different from the pinned release | 0012 |
| file hygiene, `editorconfig-checker`, `typos`, `rumdl`, `shellcheck`, `actionlint`, `zizmor`, `yamllint`, `gitleaks` | commit | broken files, typos, Markdown/shell/YAML/workflow mistakes, leaked secrets | 0015 |
| `commitlint` | commit-msg | a message that is not `type(scope): lower-case subject` | 0015 |
| `godot-gate` | pre-push | an import that breaks, a script or scene that does not load, a failing test | 0013, 0014, 0015 |

`tools/hooks/godot-gate.sh [--with-tests]` imports, runs the load gate, fails on a script error in its output and with the flag runs the tests.

Run by hand: `prek run --all-files` (commit stage), `prek run --all-files --hook-stage pre-push`. Before the first commit `--all-files` sees nothing, because it lists tracked files; use `prek run --files $(git ls-files -o --exclude-standard)`.

**Escape valve (ADR 0012).** When a gate is wrong for one file, that file alone is excluded from that one hook by path in `.pre-commit-config.yaml`, with a comment naming the ADR that records why. Never a suppression comment in the file.

## Agent loop

Agents are held to the same gates (ADR 0023). The scripts live in `tools/agent/`; `.claude/settings.json` (Claude Code) and `.codex/hooks.json` (Codex) only register the same two hooks. Codex runs a project hook only after the project is trusted and the hook is approved with `/hooks`, again after each change to it. Another agent registers the same two scripts; the commit and push hooks and CI hold every agent anyway.

- `tools/agent/check-gd.sh` (PostToolUse on file edits: `Edit|Write|MultiEdit` in Claude Code, `apply_patch` in Codex): for each edited `.gd` outside `addons/`, runs `gdscript-formatter`, `gdlint`, `no-lint-suppressions` and `no-direct-time` on those files only. It never rewrites the file; on failure it exits 2 and prints `fix formatting with: gdscript-formatter --safe <file>`, so the agent sees the failure on the edit that caused it.
- `tools/agent/stop-gate.sh` (Stop): when anything but Markdown changed since the last passing run, runs `tools/hooks/godot-gate.sh --with-tests`; on failure it exits 2 with the last 40 log lines, so the agent cannot finish with code that does not load or breaks a test.

Agents check Godot APIs against Context7 `/websites/godotengine_en_stable`. No third-party Godot MCP server: none is official, and the most popular one has been idle since April 2026.

## Tests

- Runner: gdUnit4 6.2.3, vendored in `addons/gdUnit4/` (ADR 0014). `tools/test.sh` runs every suite under `res://src`, locally, in the pre-push hook and in CI.
- Throwaway user folder: the script writes a temporary `override.cfg` (`config/use_custom_user_dir=true`, `config/custom_user_dir_name="alone-in-the-sky-tests"`), empties that folder first and deletes `override.cfg` on exit, so a test never touches the player's Save or Settings. The same file sets `run/max_fps=0`: the game's 30 fps cap (ADR 0024) would otherwise make every awaited frame in a test cost 33 ms.
- Headless: Godot starts with `--headless` and gdUnit4 with `--ignoreHeadlessMode`. Simulated input from gdUnit4's scene runner does not reach controls there; tests tap by pushing events into the viewport instead (`AGENTS.md` § Idioms).
- Exit codes: `0` passed, `100` failures, `101` warnings (orphan nodes count), anything else a crash. `tools/test.sh` fails on any non-zero code, so an orphan node fails the run. It imports first and also fails when gdUnit4 prints no summary: on a checkout with no class cache nothing parses and Godot still exits 0.
- Reports: gdUnit4 writes `reports/` (git-ignored); CI uploads it.
- No coverage tool: none exists for GDScript that runs headless in CI.
- Load gate: `tools/hooks/godot-gate.sh` runs `tools/ci/load_all.tscn`, which loads every `.gd`, `.tscn` and `.tres`, puts every scene in the tree for one frame, counts every error the engine logs (`tools/ci/error_counter.gd`) and exits 1 on any (ADR 0013). Godot itself exits 0 on script errors, which is why this exists.

## Translations

- Catalogues: `src/shared/translations/messages.pot` (the template), `en.po` and `it.po`, registered under Project Settings → Localization → Translations with `en` as the fallback (ADR 0009). The `Settings` autoload picks the language: the saved choice, else the system language when it is `en` or `it`, else English; it re-reads the system language when the app comes back from the background.
- Adding a string: write it in code as `tr("English text")` inside the node's `_retranslate()`; regenerate the template in Project Settings → Localization → Template Generation (every `.gd` and `.tscn` that calls `tr()`); add the `msgid` with its `msgstr` to both `.po` files.
- Completeness: `src/shared/tests/translations_test.gd` fails when a `msgid` of the template is missing from a catalogue or has an empty Italian `msgstr`.
- Pseudolocalization: debug builds have a switch in the Settings Overlay that turns every text into an accented, longer string, which shows text not routed through `tr()` and labels that clip.

## Logs

- Debug builds write log files: `debug/file_logging/enable_file_logging.debug=true` (a feature-tag override, like Godot's default `.pc`). Release builds write none.
- Where: `user://logs/godot.log`, rotated. On macOS that is `~/Library/Application Support/Godot/app_userdata/Alone in the Sky/logs/`; on Android, inside the app's private files.
- From a phone (dev build only): `device-testing.md` § Logs.

## Editor

- `input_devices/pointing/emulate_touch_from_mouse=true`: a left click in the editor or a desktop run also produces an `InputEventScreenTouch`. Today's code reads only `InputEventMouseButton` (a touch on a phone arrives as one too, through `emulate_mouse_from_touch`), so the setting changes nothing yet; it is kept so future touch-only code (drags, multi-touch) can be tried on the desktop.
- The GDQuest formatter add-on formats on save; the prek hook checks the same release.

## History and gotchas

- 2026-12-10: scripts lost their executable bit, `Player.gd` and `player.gd` were the same file, and `._*` files appeared next to every file. Cause: the repository sat on the exFAT drive. Fix: the case-sensitive APFS image (ADR 0026).
- 2026-12-10: the foundation commit ran no local hook at all. Cause: this clone never ran `prek install`, and `.git/hooks/` held only Git LFS's scripts, which looked like hooks were set up. Fix: `prek install`; `git hook list pre-commit` must print `prek-managed-pre-commit`.
- 2026-12-10: `brew install --cask temurin@17` installs a `.pkg` and asks for an administrator password. Fix: the `openjdk@17` formula, which needs none; CI still uses Temurin 17.
- 2026-12-10: `prek run commitlint --commit-msg-filename <file>` linted `.git/COMMIT_EDITMSG` instead of the file. Cause: the hook's own definition sets `pass_filenames: false` and calls `commitlint --edit`. Fix: `pass_filenames: true` in our config, so the file is passed to `--edit`.
- 2026-12-10: every file copied from the exFAT drive was executable, so `check-executables-have-shebangs` failed. Fix: `chmod -x` on every file without a shebang, once, after the move to APFS.
- 2026-12-10: `realpath --relative-to` does not exist on macOS. Fix: the agent hook strips the repository root with `${file#"${root}"/}`.
- 2026-12-10: taps in tests never reached the button. Cause: in headless runs the canvas_items stretch maps window coordinates onto the 720 viewport with a scale, so a pushed event landed elsewhere; gdUnit4's own input simulation does the same. Fix: `get_viewport().push_input(event, true)` (viewport coordinates), a frame between press and release.
- 2026-12-10: test data survived between runs. Cause: `tools/test.sh` emptied `Godot/app_userdata/alone-in-the-sky-tests`, but with `use_custom_user_dir` Godot puts the folder directly under `~/Library/Application Support` (Linux: `~/.local/share`). Fix: the script now empties that folder.
