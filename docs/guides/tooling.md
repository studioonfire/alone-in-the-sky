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

**Music only** (a collaborator adding audio): Godot `<pin>`, `git-lfs` and a git client. Nothing else.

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
| `no-direct-time` | commit | any time read outside `features/clock/` | 0025 |
| `forbid-signing-material` | commit | keystores, profiles, APK/AAB/IPA, `export_credentials.cfg` | 0017 |
| `uid-sidecar` | commit | a `.gd` without its `.uid` | 0023 |
| `godot-features` | commit | `project.godot` `config/features` not matching `.godot-version` | 0015 |
| `formatter-version` | commit | a local `gdscript-formatter` different from the pinned release | 0012 |
| file hygiene, `editorconfig-checker`, `typos`, `rumdl`, `shellcheck`, `actionlint`, `zizmor`, `yamllint`, `gitleaks` | commit | broken files, typos, Markdown/shell/YAML/workflow mistakes, leaked secrets | 0015 |
| `commitlint` | commit-msg | a message that is not `type(scope): lower-case subject` | 0015 |
| `godot-gate` | pre-push | an import that breaks, a script or scene that does not load, a failing test | 0013, 0014, 0015 |

`tools/hooks/godot-gate.sh [--with-tests]` passes with a note until `project.godot` and `tools/ci/load_all.tscn` exist.

Run by hand: `prek run --all-files` (commit stage), `prek run --all-files --hook-stage pre-push`. Before the first commit `--all-files` sees nothing, because it lists tracked files; use `prek run --files $(git ls-files -o --exclude-standard)`.

**Escape valve (ADR 0012).** When a gate is wrong for one file, that file alone is excluded from that one hook by path in `.pre-commit-config.yaml`, with a comment naming the ADR that records why. Never a suppression comment in the file.

## Agent loop

Agents are held to the same gates (ADR 0023). `.claude/settings.json` registers two hooks:

- `tools/agent/check-gd.sh` (PostToolUse on `Edit|Write|MultiEdit`): for a `.gd` outside `addons/`, runs `gdscript-formatter`, `gdlint`, `no-lint-suppressions` and `no-direct-time` on that file only. It never rewrites the file; on failure it exits 2 and prints `fix formatting with: gdscript-formatter --safe <file>`, so the agent sees the failure on the edit that caused it.
- `tools/agent/stop-gate.sh` (Stop): when a `.gd` or `.tscn` changed, runs `tools/hooks/godot-gate.sh --with-tests`; on failure it exits 2 with the last 40 log lines, so the agent cannot finish with code that does not load or breaks a test.

Agents check Godot APIs against Context7 `/websites/godotengine_en_stable`. No third-party Godot MCP server: none is official, and the most popular one has been idle since April 2026.

## History and gotchas

- 2026-12-10: scripts lost their executable bit, `Player.gd` and `player.gd` were the same file, and `._*` files appeared next to every file. Cause: the repository sat on the exFAT drive. Fix: the case-sensitive APFS image (ADR 0026).
- 2026-12-10: `brew install --cask temurin@17` installs a `.pkg` and asks for an administrator password. Fix: the `openjdk@17` formula, which needs none; CI still uses Temurin 17.
- 2026-12-10: `prek run commitlint --commit-msg-filename <file>` linted `.git/COMMIT_EDITMSG` instead of the file. Cause: the hook's own definition sets `pass_filenames: false` and calls `commitlint --edit`. Fix: `pass_filenames: true` in our config, so the file is passed to `--edit`.
- 2026-12-10: every file copied from the exFAT drive was executable, so `check-executables-have-shebangs` failed. Fix: `chmod -x` on every file without a shebang, once, after the move to APFS.
- 2026-12-10: `realpath --relative-to` does not exist on macOS. Fix: the agent hook strips the repository root with `${file#"${root}"/}`.
