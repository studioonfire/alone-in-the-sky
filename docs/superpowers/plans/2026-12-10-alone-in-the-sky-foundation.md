# Alone in the Sky — Foundation (Empty Game) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An empty Godot mobile game — launch straight into the Sky, one Menu button, a Settings Overlay, lifecycle-safe persistence, one Clock, EN/IT, both orientations — held to the strictest GDScript gates, built by CI into a debug APK that installs on the owner's Android phone, with every decision in an ADR and every layer explained in a guide.

**Status:** implemented (uncommitted) @ 2026-12-10T17:09:06Z

**Architecture:** One Godot project at the repository root, grouped by feature (`features/<feature>/` + `shared/`, ADR 0010), living on a case-sensitive APFS volume (ADR 0026). Five autoloads own all state and platform glue (`Clock`, `Settings`, `Save`, `Lifecycle`, `DebugInfo`); the Sky is the only scene the player sees and hosts Overlays on top of itself (ADR 0006). Built from Godot built-ins only (ADR 0011); packages only for tooling (formatter, linter, gdUnit4, CI actions).

**Tech Stack:** Godot 4.7.2-stable (or the newest stable gdUnit4 supports, Task 1), GDScript, gdUnit4 6.2.3, GDQuest GDScript-formatter 0.28.0, gdtoolkit 4.5.0 (gdlint, gdradon), prek 0.6.1, GitHub Actions (`chickensoft-games/setup-godot@v2`), Git LFS.

**Spec:** `docs/superpowers/specs/2026-12-10-alone-in-the-sky-foundation-design.md` (§12 holds the gap-review decisions) — read it, `CONTEXT.md` and `docs/adr/` before Task 0. The research behind every value is in `docs/research/2026-12-10-*.md`; "research-quality §N" means `docs/research/2026-12-10-gdscript-quality-gates.md` section N, "research-ci" the CI/addons file, "research-platform" the platform file.

## Global Constraints

- English everywhere: code, comments, docs, commits. Player-visible text only through `tr()` (ADR 0009).
- Words follow `CONTEXT.md`: Sky, Overlay, Menu button, Overlay button, Back, Settings, Save, Server time. Never "screen", "menu item", "popup", "options", "savegame".
- Every declaration statically typed with an explicit type; `:=` is a compile error (ADR 0002, `inferred_declaration=2`). The idioms that compile under the full warning set are recorded in `AGENTS.md` by the Task 4 spike; follow them.
- Never write `@warning_ignore`, `@warning_ignore_start`, `# gdlint: disable`, `# gdlint-ignore`, `# fmt: off` (hook `no-lint-suppressions`). The only way past a wrong gate is the per-file escape valve of ADR 0012: exclude that file from that rule in the tool's config, with a comment naming the ADR that records why.
- Only the `Clock` autoload reads time. Times are integer milliseconds UTC; progress is `now - start`, never a sum of frame deltas (ADR 0025, hook `no-direct-time`).
- The Save refers to content by stable string IDs (`"planet.mars"`), never by `res://` path, UID or index; no player or install identity in the Save (ADR 0008).
- Every new `.gd` gets its `.uid` by running `tools/godot.sh --headless --path . --import` before the task ends; never hand-edit `uid=` in `.tscn` (ADR 0023).
- Check every Godot API you use against Context7 `/websites/godotengine_en_stable` before writing it (ADR 0023); the names in this plan were checked on 2026-12-10 against 4.7 docs.
- gdlint limits: 100 columns, 400 lines per file, ≤ 5 arguments, ≤ 4 returns, ≤ 12 public methods, complexity rank ≤ B (ADR 0012).
- An autoload script's `class_name` always differs from its autoload name (equal names make the class hide the singleton): `GameClock` → `Clock`, `SettingsStore` → `Settings`, `SaveStore` → `Save`, `AppLifecycle` → `Lifecycle`, `DebugInfoLayer` → `DebugInfo`. Tests create their own instances through the `class_name`; game code uses the autoload.
- Each feature's tests live in its own `tests/` folder and are excluded from exports (ADR 0014). Every `Node` a test creates is wrapped in `auto_free(...)` (gdUnit4 reports orphans as warnings, exit 101, which counts as failure); the spike decides how its `Object` return is narrowed to `Node`.
- Text the player sees is set from code with `tr()` inside a private `_retranslate()` called from `_ready()` and from `_notification(NOTIFICATION_TRANSLATION_CHANGED)`; those nodes have `auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED`.
- Full-rect containers that only lay things out set `mouse_filter = Control.MOUSE_FILTER_IGNORE`; only real controls stop input. Every tappable control has `custom_minimum_size` of at least 96×96 at the 720 base (≈ 48 dp on a 1080-px-wide 420-dpi phone; a theme cannot set minimum sizes).
- Every CI step that pipes Godot output uses `shell: bash` and `2>&1 | tee <log>`; every `uses:` is pinned to a commit SHA with the tag as a comment; checkouts use `persist-credentials: false`.
- No secret, keystore, profile, real Team ID, IP or token in git, docs or logs; placeholders only — the repo is public (ADR 0001).
- Every guide ends with `## History and gotchas` (one dated line each: symptom, cause, fix), like allonfire's `docs/guides/writing.md`.
- **Branches:** Tasks 0–3 run on `dev` before the first commit. After checkpoint A, `git switch -c feat/foundation`; every later task stays on that one branch, and the whole foundation lands as **one pull request**: opened early with `/iso-push --no-merge` (checkpoint B) so CI runs on it, merged at the end (checkpoint C).
- Commits are the owner's: **this plan contains no commit steps**. Steps marked **🧑 Owner** are outward or credentialed actions only the owner runs (`/iso-commit`, `/iso-init-repo`, `/iso-push`, `gh secret set`, moving the repo, installing on the phone, archiving quitestars). The implementer stops at each one and says so.

## Review Focus

1. **App killed between writing `.tmp` and the rename** — a leftover `save.json.tmp` must be ignored and the previous good file still load. Task 6 (`test_leftover_tmp_is_ignored`).
2. **A corrupt Save recovered from `.bak`, then saved again** — the good backup must survive. Task 6 (`test_save_after_recovery_keeps_good_backup`).
3. **A Save written by a newer game version** (player downgrades) — loads read-only, never overwritten. Task 6 (`test_newer_version_is_read_only`).
4. **Device clock set backwards** — elapsed time must never go negative. Task 5 (`test_elapsed_never_negative`).
5. **Back pressed with Overlay buttons revealed but no Overlay open** — hides the buttons, does not quit. Task 10 (`test_back_hides_revealed_buttons`).

---

## File Structure

```text
.godot-version                 the one engine pin                       (Task 1)
VERSION  .iso/release-hook     canonical version + mirror into project   (Task 4)
.gitignore .gitattributes .editorconfig                                  (Task 2)
AGENTS.md CLAUDE.md README.md                                            (Task 2; README done Task 16)
.pre-commit-config.yaml gdlintrc .commitlintrc.yaml _typos.toml .yamllint.yaml .rumdl.toml  (Task 3)
.claude/settings.json          PostToolUse + Stop hooks                  (Task 3)
tools/godot.sh                 runs the pinned Godot                     (Task 1)
tools/test.sh                  gdUnit4 with a throwaway user folder      (Task 4)
tools/agent/check-gd.sh stop-gate.sh .gdignore                           (Task 3)
tools/hooks/godot-features.sh formatter-version.sh                       (Task 3)
tools/ci/load_all.tscn/.gd     the load gate (ADR 0013)                  (Task 4)
tools/ci/check-apk.sh          APK inspection (ADR 0017)                 (Task 14)
project.godot default_bus_layout.tres icon.svg export_presets.cfg
addons/gdUnit4/ addons/GDQuest_GDScript_formatter/ addons/VERSIONS.md            (Task 4)
app/build_info.json            CI-written, git-ignored                   (Tasks 12, 14)
shared/
  components/safe_area_container.gd   SafeAreaContainer                 (Task 9)
  components/overlay.tscn/.gd         Overlay base                       (Task 9)
  utils/atomic_file.gd                AtomicFile                         (Task 6)
  utils/build_info.gd                 BuildInfo                          (Task 12)
  translations/messages.pot en.po it.po                                  (Task 7)
  assets/theme.tres                                                      (Task 4)
  tests/
features/
  clock/game_clock.gd                 GameClock, autoload Clock          (Task 5)
  save/save_store.gd                  SaveStore, autoload Save           (Task 6)
  settings/settings_store.gd          SettingsStore, autoload Settings   (Task 7)
  settings/settings_overlay.tscn/.gd  Settings Overlay                   (Task 11)
  lifecycle/app_lifecycle.gd          AppLifecycle, autoload Lifecycle   (Task 8)
  sky/sky.tscn/.gd                    main scene                         (Task 10)
  sky/components/menu_buttons.tscn/.gd    Menu button + Overlay buttons      (Task 10)
  sky/components/overlay_host.gd      holds the open Overlay             (Task 10)
  sky/utils/haptics.gd                Haptics                            (Task 10)
  debug_info/debug_info_layer.gdDebugInfoLayer, autoload DebugInfo (Task 12)
  <each>/tests/*_test.gd
.github/workflows/ci.yml android.yml                                     (Tasks 13–14)
docs/.gdignore docs/guides/*.md                                          (spread over tasks)
```

---

## Phase 0 — Home, toolchain and repository

### Task 0: Move the repository to a case-sensitive APFS volume

**Files:** none in the repo; `docs/guides/tooling.md` § Home is written in Task 1.

**Interfaces:**

- Produces: repository root `/Volumes/Crucial-4T-APFS/alone-in-the-sky` (every later path is relative to it); image `/Volumes/Crucial-4T/repo/Crucial-4T-APFS.sparsebundle`, shared by every future code project, one folder each (ADR 0026); the old `repo/alone-in-the-sky/` folder is removed in Step 2.
- [x] **Step 1: 🧑 Owner — create and mount the image:** `hdiutil create -size 1t -type SPARSEBUNDLE -fs "Case-sensitive APFS" -volname Crucial-4T-APFS /Volumes/Crucial-4T/repo/Crucial-4T-APFS.sparsebundle`, then `hdiutil attach /Volumes/Crucial-4T/repo/Crucial-4T-APFS.sparsebundle` → the disk `/Volumes/Crucial-4T-APFS` appears. Add the image to System Settings → General → Login Items so it mounts at login. (1 TB is a ceiling, not a reservation: it takes only the space used. `hdiutil compact` gives back space after deletions.)
- [x] **Step 2: 🧑 Owner — move the folder:** `rsync -a --exclude '._*' /Volumes/Crucial-4T/repo/alone-in-the-sky/ /Volumes/Crucial-4T-APFS/alone-in-the-sky/`, check `diff -rq` shows only `._*` files, then remove the old folder. Re-open this plan from the new path.
- [x] **Step 3: Fix git's view of the new file system:** `git config core.ignorecase false` and `git config core.filemode true`. Verify: `touch Aa aa && ls | grep -c '^[Aa]a$'` prints `2`; delete both. `find . -name '._*' | wc -l` prints `0`.
- [x] **Step 4: Re-attach work tracking** (the iso skills' Multica board, separate from the GitHub issue tracker of `docs/agents/issue-tracker.md`): run the tracker's `ticket-for-branch` from the new path; if it no longer finds FIRE-54, `adopt-plan` this plan onto it (`--key FIRE-54`).

### Task 1: Engine pin and local toolchain

**Files:**

- Create: `.godot-version`, `tools/godot.sh`, `docs/guides/tooling.md` (§ Home, § Engine, § Install)
- Modify: `docs/adr/0003-the-engine-is-the-newest-stable-godot-our-test-framework-supports.md` (record the result)

**Interfaces:**

- Produces: `.godot-version` — one line, e.g. `4.7.2`. `tools/godot.sh [args…]` — runs `${GODOT_BIN:-godot}` after checking `--version` starts with `<pin>.stable` (so a `4.8` pin never accepts `4.8.1.stable`); exits 1 with `godot.sh: expected <pin>, found <x>` otherwise. Every later Godot call, local and CI, goes through it.
- [x] **Step 1: Resolve the pin.** Newest `-stable` on <https://godotengine.org/download/archive/>; newest gdUnit4 release (<https://github.com/godot-gdunit-labs/gdUnit4/releases>) whose notes support that minor. Research says 6.2.x was tested up to 4.7.1, so **prove** it in Task 4 Step 5 (the spike runs on the pinned engine); if it fails there, step back one patch, redo Steps 2, 3 and 5 of this task, and say so in ADR 0003. Never an rc.
- [x] **Step 2: Write `.godot-version`.** (ADR 0003 records the result in Task 4 Step 5, once the spike has proved it.)
- [x] **Step 3: Install Godot** (`Godot_v<x>-stable_macos.universal.zip` from <https://github.com/godotengine/godot-builds/releases>) into `~/Applications` plus matching export templates (Editor → Manage Export Templates). Export `GODOT_BIN=~/Applications/Godot.app/Contents/MacOS/Godot`.
- [x] **Step 4: Write `tools/godot.sh`** (bash, `set -euo pipefail`, shellcheck-clean, executable).
- [x] **Step 5: Verify** `tools/godot.sh --version` → `4.7.2.stable.official…`; `GODOT_BIN=/usr/bin/true tools/godot.sh --version` → exit 1 with the `expected` message.
- [x] **Step 6: Install the rest** — nothing is assumed present:
  - `brew install prek git-lfs jq`
  - GDQuest `gdscript-formatter` binary `0.28.0` on `PATH` (<https://github.com/GDQuest/GDScript-formatter/releases>) — the same release as the prek `rev` and the editor add-on (ADR 0012).
  - JDK 17 (`brew install openjdk@17`: the `temurin@17` cask is a `.pkg` that needs an administrator password), Android SDK (Android Studio's `~/Library/Android/sdk` when present, else `brew install --cask android-commandlinetools`), then `sdkmanager "platform-tools" "build-tools;36.1.0" "platforms;android-36" "emulator" "system-images;android-36;google_apis;arm64-v8a"`. Export `JAVA_HOME` and `ANDROID_HOME` (Godot 4.7 reads both as default SDK paths). This gives `keytool`, `adb`, `apksigner`, `aapt2` and the tablet emulator of Task 15.
  - Verify each: `prek --version`, `git lfs version`, `jq --version`, `gdscript-formatter --version`, `keytool -help`, `adb version`, `"$ANDROID_HOME"/build-tools/36.1.0/aapt2 version`.
- [x] **Step 7: `docs/guides/tooling.md`** § Home (the APFS image, why — ADR 0026, how to mount), § Engine (pin, `tools/godot.sh`, bump rule — ADR 0003), § Install (Step 6 list, split into "full" and "music only: Godot + git-lfs + a git client"). End with `## History and gotchas` (first entry: exFAT broke permissions/case/sidecars).

### Task 2: Repository hygiene and agent guide

**Files:**

- Create: `.gitattributes`, `.editorconfig`, `docs/.gdignore`, `AGENTS.md`, `CLAUDE.md`, `README.md` (stub)
- Modify: `.gitignore` (exists with `._*` and `.DS_Store`)
- Modify: `docs/adr/0020-binary-assets-go-through-git-lfs.md` (quota)

**Interfaces:**

- Produces: `AGENTS.md` as the single agent rule file; later tasks add rows to its "Commands" and "Idioms" tables.
- [x] **Step 1: `.gitignore`** — `.godot/`, `/android/`, `build/`, `reports/` (gdUnit4's default report folder), `app/build_info.json`, `override.cfg`, `*.tmp`, `._*`, `.DS_Store`, `export_credentials.cfg`.
- [x] **Step 2: `.gitattributes`** — research-quality §4 block verbatim, plus `*.flac *.aif *.aiff *.m4a *.opus *.psd *.kra *.exr *.hdr *.woff2 *.mp4 *.ogv` through LFS (ADR 0020). `git lfs install --local`. Verify `git check-attr filter -- a.flac` → `lfs`, `git check-attr filter -- a.tscn` → `unspecified`.
- [x] **Step 3: Record the LFS quota** — read GitHub's current LFS storage/bandwidth allowance for a free personal account on <https://docs.github.com/en/billing> and write it, with the date, under ADR 0020's amendment.
- [x] **Step 4: `.editorconfig`** — research-quality §1 block verbatim, plus `[*.sh]` `indent_style = space`, `indent_size = 2`.
- [x] **Step 5: `docs/.gdignore`** — empty file (ADR 0010).
- [x] **Step 6: `AGENTS.md`** — what this is (two sentences); Always (Global Constraints, one line each); Commands table; Idioms table (empty, filled by Task 4); Guides table (allonfire `AGENTS.md` shape); domain words → `CONTEXT.md`; decisions → `docs/adr/`.
- [x] **Step 7: `CLAUDE.md`** — one line: `@AGENTS.md`.
- [x] **Step 8: `README.md` stub** — name, one sentence, "Status: foundation in progress", link to `AGENTS.md`.

### Task 3: Quality gates — commit, push and agent hooks

**Files:**

- Create: `.pre-commit-config.yaml`, `gdlintrc`, `.commitlintrc.yaml`, `_typos.toml`, `.yamllint.yaml`, `.rumdl.toml`, `.claude/settings.json`, `tools/agent/check-gd.sh`, `tools/agent/stop-gate.sh`, `tools/agent/.gdignore`, `tools/hooks/godot-features.sh`, `tools/hooks/formatter-version.sh`, `tools/hooks/godot-gate.sh`, `tools/hooks/.gdignore`
- Modify: `docs/guides/tooling.md` (§ Gates, § Agent loop), `AGENTS.md` (Commands)

**Interfaces:**

- Produces: `prek run --all-files` (commit stage) and `prek run --all-files --hook-stage pre-push` (push stage). Hook ids: `gdscript-formatter`, `gdlint`, `gdradon-cc`, `no-lint-suppressions`, `no-direct-time`, `forbid-signing-material`, `uid-sidecar`, `godot-features`, `formatter-version`, `godot-gate` (pre-push). `tools/hooks/godot-gate.sh [--with-tests]` runs import (`tools/godot.sh --headless --path . --import`), then the load gate, then (with the flag) `tools/test.sh`; it exits 0 with a note while `project.godot` or `tools/ci/load_all.tscn` does not exist yet, so checkpoint A's push and the agent's stops are not blocked before Task 4.
- [x] **Step 1: `.pre-commit-config.yaml`** — research-quality §4 verbatim, then: (a) `gdscript-formatter` args `[--check]`; (b) top-level `exclude: ^(\.godot/|addons/)`; (c) drop `no-commit-to-branch` (`/iso-init-repo`'s pre-push guard and branch protection cover it); (d) `uid-sidecar` skips `addons/`; (e) every `rev` pinned to a commit SHA, tag as comment; (f) `commitlint` gets `pass_filenames: true` (its own definition reads only `.git/COMMIT_EDITMSG`, so CI could not lint a given message); (g) add local hooks:
  - `no-direct-time` — `language: pygrep`, `types: [gdscript]`, `exclude: ^features/clock/`, entry `Time\.get_(unix_time_from_system|datetime|date|time|ticks_msec|ticks_usec)|OS\.get_unix_time` (ADR 0025).
  - `godot-features` — `tools/hooks/godot-features.sh`: fails unless `project.godot`'s `config/features` contains the `major.minor` of `.godot-version` (passes while `project.godot` does not exist yet).
  - `formatter-version` — `tools/hooks/formatter-version.sh`: when `gdscript-formatter` is on `PATH`, fails if its version differs from the tag in the comment after the formatter's pinned SHA in `.pre-commit-config.yaml`; passes silently when absent (CI).
  - `godot-gate` — `stages: [pre-push]`, `pass_filenames: false`, `always_run: true`, `language: system`, entry `tools/hooks/godot-gate.sh --with-tests` (ADR 0015: import, load gate, tests).
- [x] **Step 2: Lint configs** — `gdlintrc`, `.commitlintrc.yaml`, `_typos.toml`, `.yamllint.yaml` from research-quality §1/§4 verbatim. `_typos.toml` also excludes `*.po`, `*.pot`. `.rumdl.toml`: turn off the line-length rule (prose is not hard-wrapped; existing docs have 700+ long lines) — look up the exact key in rumdl's README. Run `prek run typos rumdl --all-files`; add every false positive (package names in `docs/research/`) to `_typos.toml` `[default.extend-words]`, never exclude whole folders.
- [x] **Step 3: Install hooks:** `prek install --hook-type pre-commit --hook-type commit-msg --hook-type pre-push`.
- [x] **Step 4: Prove the gates fail.** Probe `tmp_gate_probe.gd` with `@warning_ignore("unused_variable")`, a 120-character line and `var t: float = Time.get_unix_time_from_system()` → `prek run --files tmp_gate_probe.gd` FAILS on `no-lint-suppressions`, `gdlint`, `no-direct-time`, `uid-sidecar`. Empty `debug.keystore` → `forbid-signing-material` FAILS. `bad message` in a temp file → `prek run commitlint --hook-stage commit-msg --commit-msg-filename <file>` FAILS. Delete the probes.
- [x] **Step 5: `prek run --all-files`** → PASS.
- [x] **Step 6: Agent hooks.** `tools/agent/check-gd.sh` (PostToolUse): reads the JSON on stdin with `jq`, takes `.tool_input.file_path` and makes it relative to the repository root (`${file#"${root}"/}`; macOS has no `realpath --relative-to`), so the hooks' path excludes match; ignores anything but `.gd` outside `addons/`; runs `prek run gdscript-formatter gdlint no-lint-suppressions no-direct-time --files "$file"`; on failure prints the output plus `fix formatting with: gdscript-formatter --safe <file>` to stderr and exits 2. It never rewrites the file (ADR 0023). `tools/agent/stop-gate.sh` (Stop): when any `.gd`/`.tscn` changed (`git status --porcelain`), runs `tools/hooks/godot-gate.sh --with-tests` (load gate **and** tests — spec §12, ADR 0023); on failure prints the log tail to stderr and exits 2. `.claude/settings.json` registers both (PostToolUse matcher `Edit|Write|MultiEdit`).
- [x] **Step 7: Verify the agent hook** with the probe recreated (pass its absolute path) → exit 2 with the expected messages; an absolute path to a file under `features/clock/` containing a `Time.` call is **not** rejected by `no-direct-time`; delete the probes. `tools/agent/.gdignore` and `tools/hooks/.gdignore` are empty files (ADR 0010).
- [x] **Step 8: Docs** — `tooling.md` § Gates (table: hook → stage → what it stops → ADR, incl. the escape valve of ADR 0012) and § Agent loop (both hooks, Context7 id, why no MCP server); `AGENTS.md` Commands rows.
- [x] **Step 9: 🧑 Owner checkpoint A** — first commit, then governance: `/iso-commit`, `/iso-init-repo` (name `alone-in-the-sky`, **public**, in the `studioonfire` organization the owner creates first — ADR 0028). Implementer waits.
- [x] **Step 10: Branch and re-gate** — `git switch -c feat/foundation`; `prek run --all-files`. If a file `/iso-init-repo` generated fails `zizmor`/`actionlint`/`shellcheck`, exclude that file from that hook by path with a comment `# generated by /iso-init-repo; ADR 0015` — never edit it. → PASS.

---

## Phase 1 — Godot project

### Task 4: Project settings, strict-warning spike, load gate, test runner, version mirror

**Files:**

- Create: `project.godot`, `default_bus_layout.tres`, `icon.svg`, `shared/assets/theme.tres`, `VERSION`, `.iso/release-hook`, `tools/ci/load_all.tscn`, `tools/ci/load_all.gd`, `tools/ci/error_counter.gd`, `tools/test.sh`, `addons/gdUnit4/`, `addons/GDQuest_GDScript_formatter/` (upstream folder name; its scripts use absolute paths), `addons/VERSIONS.md`, `shared/tests/version_test.gd`, `shared/tests/strict_idioms_test.gd`, `docs/guides/layout.md`
- Modify: `AGENTS.md` (Commands, Idioms), `docs/guides/tooling.md` (§ Tests)

**Interfaces:**

- Produces: autoload order `Clock`, `Settings`, `Save`, `Lifecycle`, `DebugInfo` (each registered by its task). Main scene `res://features/sky/sky.tscn` (Task 10). `tools/test.sh` runs every suite under `res://features` and `res://shared`. Gate: `tools/godot.sh --headless --path . res://tools/ci/load_all.tscn`.
- [x] **Step 1: `project.godot`** with exactly these values (Step 2 creates the resources it names; normalise with `tools/godot.sh --headless --path . --import` after Step 2):
  - `[application]` `config/name="Alone in the Sky"`, `config/version="0.0.0"`, `config/icon="res://icon.svg"`, `config/quit_on_go_back=false` (ADR 0007), `run/max_fps=30`, `run/low_processor_mode=false` (ADR 0024). `run/main_scene` set in Task 10.
  - `[display]` `window/size/viewport_width=720`, `window/size/viewport_height=720`, `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`, `window/handheld/orientation=6` (ADR 0005), `window/energy_saving/keep_screen_on=false` (ADR 0024).
  - `[rendering]` `renderer/rendering_method="mobile"`, `rendering_device/fallback_to_opengl3=true`, `textures/vram_compression/import_etc2_astc=true` (ETC2/ASTC are the GPU texture formats Android and iOS read; explained in `layout.md` § Imports).
  - `[debug]` research-quality §2 block, plus `gdscript/warnings/property_used_as_function=2`, `constant_used_as_function=2`, `function_used_as_property=2` (ADR 0002). `directory_rules`: set once in the editor (`res://addons` = Exclude), keep what it writes. File logging on in debug builds only: `file_logging/enable_file_logging.debug=true` (a feature-tag override, like the default `.pc` one) — logs land in `user://logs/`; explained in `tooling.md` § Logs.
  - `[input_devices]` `pointing/emulate_touch_from_mouse=true` (desktop clicks act as touches, so the Sky behaves the same in the editor; noted in `tooling.md`). `[gui]` `theme/custom="res://shared/assets/theme.tres"`.
- [x] **Step 2: Resources** — `default_bus_layout.tres` with `Master`, `Music`, `SFX` (ADR 0022: silent until the collaborator's audio). `theme.tres`: `default_font_size = 28`, label colour `#E6E8EF` (contrast > 15:1 on `#05060a`). Minimum touch size is set per control (Global Constraints), not here. Then run the import. `icon.svg`: Godot's default.
- [x] **Step 3: Vendor addons** — gdUnit4 at Task 1's tag, the GDQuest formatter add-on at `0.28.0`; enable both; `addons/VERSIONS.md` table `addon | repository | tag | commit | why` (ADR 0016).
- [x] **Step 4: `tools/test.sh`** — writes a temporary `override.cfg` (`[application]` `config/use_custom_user_dir=true`, `config/custom_user_dir_name="alone-in-the-sky-tests"`), deletes that test user folder first, removes `override.cfg` on exit (`trap`), runs `addons/gdUnit4/runtest.sh` with `GODOT_BIN` resolved like `tools/godot.sh`, Godot started `--headless`, `--ignoreHeadlessMode` (gdUnit4 6.x needs both), `-a res://features -a res://shared`, and fails on **any** non-zero exit code (ADR 0014). While no suite exists yet it reports 0 tests and exits 0.
- [x] **Step 5: Strict-warning spike** — write `shared/tests/strict_idioms_test.gd` that compiles under the full warning set and passes, exercising exactly what later tasks need: `auto_free` of a `Node` subclass then `add_child`; `scene_runner` on a tiny scene with `simulate_mouse_button_pressed` and a property read; `monitor_signals` + `assert_signal`; parsing JSON into a typed `Dictionary` and reading an `int` from it; `ConfigFile.get_value` into a typed variable; calling a `Callable` and typing its result. Record each working pattern as a row in `AGENTS.md` § Idioms (pattern → snippet → why). If gdUnit4 forces an exception to the strict rules in *test* code, write a new ADR for it (spec §10) before using it. This step also proves gdUnit4 runs on the pinned engine: append to ADR 0003 `Resolved on <date>: Godot <x>-stable, gdUnit4 <y>.`
- [x] **Step 6: `VERSION`** — `0.0.0`.
- [x] **Step 7: Write the failing test** `shared/tests/version_test.gd`: `test_project_version_matches_version_file` — `res://VERSION` stripped equals `ProjectSettings.get_setting("application/config/version")`. Set `config/version="9.9.9"` → `tools/test.sh` FAILS; restore `0.0.0` → PASS.
- [x] **Step 8: `.iso/release-hook <previous> <next> <from>`** (bash, executable) — replaces the `config/version="…"` line with `<next>`, prints `project.godot`, exits 1 when the line is missing. Verify with `0.0.0 0.1.0 ''` then restore with `0.1.0 0.0.0 ''` (ADR 0019).
- [x] **Step 9: Load gate** — `tools/ci/load_all.gd` (`extends Node`, root of `load_all.tscn`) plus `tools/ci/error_counter.gd` (`class_name ErrorCounter extends Logger`; counts `_log_error` calls under a `Mutex`; registered with `OS.add_logger()` in `load_all.gd`'s `_init`). `_log_error` is an engine virtual with eight parameters, above gdlint's five, so `error_counter.gd` alone is excluded from `gdlint` in `.pre-commit-config.yaml` with the comment `# ADR 0027` (ADR 0012's escape valve). In `_ready`: walk `res://` skipping `res://addons` and `res://.godot`; `ResourceLoader.load` every `.gd`, `.tscn`, `.tres`; failure = `null` or a `Script` with `can_instantiate() == false`; every `PackedScene` except `load_all.tscn` itself is instantiated, added as a child for one frame (so `_ready` and `@onready` paths run), then freed; failures += the ErrorCounter's count (catches `SCRIPT ERROR`s raised while instantiating or readying); print `load_all: <n> failures`; `get_tree().quit(1 if n > 0 else 0)` (ADR 0013).
- [x] **Step 10: Prove the gate** — probe `features/probe/probe.gd` with `var n: int = "x"` → exit `1`; probe scene whose script errors at runtime in `_ready` (e.g. `get_node("Missing")`) → exit `1`; delete probes → exit `0`.
- [x] **Step 11: `docs/guides/layout.md`** — spec §6 rules worded for Godot (main scene + script at feature root; closed kind list; deepest common reader; `shared/` by kind; autoload `class_name` ≠ autoload name; tests in `tests/`, excluded from export). End with `## History and gotchas`.
- [x] **Step 12: Docs** — `tooling.md` § Tests (runner, throwaway user folder, exit codes, no coverage tool — ADR 0014); `AGENTS.md` Commands: import, load gate, `tools/test.sh`.
- [x] **Step 13: Run every stage** — `prek run --all-files` and `prek run --all-files --hook-stage pre-push` → PASS (the first real run of `godot-gate`).
- [x] **Step 14: Explain what has no ADR** — `layout.md` § Imports (ETC2/ASTC), `tooling.md` § Logs (debug file logging, where logs land, how to pull them) and § Editor (`emulate_touch_from_mouse`), so every setting is explainable (spec §2 anti-goals).

### Task 5: The Clock

**Files:**

- Create: `features/clock/clock.gd`, `features/clock/tests/clock_test.gd`
- Modify: `project.godot` (autoload `Clock="*res://features/clock/clock.gd"`, first)

**Interfaces:**

- Produces `class_name GameClock extends Node`, autoload `Clock` (ADR 0025):
  - `func _init(source: Callable = Callable()) -> void` — `source` returns `int` ms; when empty, the device clock: `int(Time.get_unix_time_from_system() * 1000.0)` (this file is the one place allowed to call it).
  - `func now_ms() -> int`
  - `static func elapsed_ms(start_ms: int, now: int) -> int` — `maxi(now - start_ms, 0)`.
- [x] **Step 1: Failing tests** `clock_test.gd`: `test_now_uses_injected_source` (`GameClock.new(func() -> int: return 1_700_000_000_000).now_ms() == 1_700_000_000_000`); `test_default_source_is_plausible` (between `1_700_000_000_000` and `4_000_000_000_000`); `test_elapsed_counts_forward` (`elapsed_ms(1000, 4500) == 3500`); `test_elapsed_never_negative` (Review Focus 4: `elapsed_ms(5000, 1000) == 0`).
- [x] **Step 2: Run** → FAIL. **Step 3: Implement**, register first. **Step 4: tests, load gate, prek** → PASS.

### Task 6: Atomic files and the Save

**Files:**

- Create: `shared/utils/atomic_file.gd`, `shared/tests/atomic_file_test.gd`, `features/save/save_store.gd`, `features/save/tests/save_store_test.gd`
- Modify: `project.godot` (autoload `Save="*res://features/save/save_store.gd"`, after `Settings` — Task 7 inserts `Settings` before it)

**Interfaces:**

- Consumes: `GameClock.now_ms()` (Task 5), injected.
- Produces `class_name AtomicFile extends RefCounted` (static only):
  - `static func write_text(path: String, text: String, rotate_backup: bool = true) -> Error` — creates the parent folder (`DirAccess.make_dir_recursive_absolute`), writes `path.tmp`, copies the current `path` to `path.bak` only when `rotate_backup`, renames `.tmp` over `path`.
  - `static func read_text(path: String) -> String` (`""` when missing), `static func exists(path: String) -> bool`, `static func backup_of(path: String) -> String`.
- Produces `class_name SaveStore extends Node`, autoload `Save` (it owns the Save):
  - `enum LoadSource { FRESH, MAIN, BACKUP, DEFAULTS }`
  - `const PATH: String = "user://save.json"`, `const CURRENT_VERSION: int = 1`, `const SAVE_DELAY_SEC: float = 2.0`
  - `var payload: Dictionary`, `var read_only: bool`, `var load_source: LoadSource`
  - `func _init(path: String = PATH, migrations: Array[Callable] = [], clock: GameClock = null) -> void`; `_ready()` falls back to the `Clock` autoload when `clock` is `null`, then calls `load_from_disk()` (ADR 0014: clocks are passed in).
  - `func load_from_disk() -> void` — missing file → `FRESH`, no log; parses main → `MAIN`; main corrupt → `.bak` → `BACKUP` + `push_error("Save: …")`; both corrupt → `DEFAULTS` + `push_error`; migrates; `read_only` when the file's version > `CURRENT_VERSION`.
  - `func save_to_disk() -> Error` — `ERR_UNAVAILABLE` when `read_only`; else writes `{"version": CURRENT_VERSION, "saved_at_ms": clock.now_ms(), "payload": payload}` with `JSON.stringify(doc, "\t")`, `rotate_backup = load_source != LoadSource.BACKUP` (then sets `load_source = MAIN`).
  - `func request_save() -> void` — (re)starts a one-shot `SAVE_DELAY_SEC` timer whose timeout calls `save_to_disk()`; `func has_pending_save() -> bool` (ADR 0007).
  - `static func migrate(doc: Dictionary, migrations: Array[Callable], target: int) -> Dictionary` — version read as `int(doc.get("version", 0))`; while below `target` apply `migrations[version]`; returns an empty `Dictionary` when a needed migration does not exist (e.g. version 0 with no migrations), which `load_from_disk()` treats as corrupt.
- [x] **Step 1: Failing tests** `atomic_file_test.gd`: `test_write_then_read_round_trips`; `test_second_write_keeps_backup`; `test_write_without_rotation_keeps_old_backup` (write a, write b, write c with `rotate_backup=false` → `.bak` still `a`); `test_missing_file_reads_empty`; `test_creates_parent_folder`.
- [x] **Step 2: Failing tests** `save_store_test.gd` (instances via `SaveStore.new("user://test_save/save.json", [], GameClock.new(<fixed source>))`, the spike's `auto_free` idiom):
  - `test_fresh_install_is_fresh_and_writable` — `load_source == FRESH`, `payload.is_empty()`, `read_only == false`.
  - `test_round_trip`; `test_ready_loads_from_disk` (file written first, instance added to tree → payload loaded).
  - `test_corrupt_file_falls_back_to_backup` → `load_source == BACKUP`, payload of the previous save.
  - `test_save_after_recovery_keeps_good_backup` (Review Focus 2) — after a `BACKUP` load, `save_to_disk()`, then corrupt main again → a new instance still recovers the good payload.
  - `test_corrupt_without_backup_gives_defaults` → `DEFAULTS`, no crash.
  - `test_leftover_tmp_is_ignored` (Review Focus 1).
  - `test_newer_version_is_read_only` (Review Focus 3) — `save_to_disk() == ERR_UNAVAILABLE`, file bytes unchanged.
  - `test_saved_at_is_integer_ms` — store built with `GameClock.new(func() -> int: return 1_700_000_000_123)`; after save, the parsed `saved_at_ms` is `int` and equals `1_700_000_000_123`.
  - `test_unmigratable_version_is_treated_as_corrupt` — file `{"payload": {}}` (no version) and no backup → `load_source == DEFAULTS`, no crash.
  - `test_request_save_debounces` — two `request_save()` calls → `has_pending_save() == true`, one write after the timer (use gdUnit4's `await` on the timer).
  - `test_migrate_applies_in_order`.
- [x] **Step 3: Run** → FAIL. **Step 4: Implement**, register the autoload. **Step 5: tests, load gate, prek** → PASS.

### Task 7: Settings and translations

**Files:**

- Create: `features/settings/settings.gd`, `features/settings/tests/settings_test.gd` (on disk), `features/settings/tests/settings_apply_test.gd` (locale, buses, setters; split off because gdlint allows 12 public methods per file), `shared/translations/messages.pot`, `en.po`, `it.po`, `shared/tests/translations_test.gd`
- Modify: `project.godot` (autoload `Settings` after `Clock`, before `Save`; `[internationalization]` `locale/translations=PackedStringArray("res://shared/translations/en.po", "res://shared/translations/it.po")`, `locale/fallback="en"`), `docs/guides/tooling.md` (§ Translations)

**Interfaces:**

- Produces `class_name SettingsStore extends Node`, autoload `Settings`:
  - `signal changed`; `const PATH: String = "user://settings.cfg"`, `const LOCALES: Array[String] = ["en", "it"]`, `const FALLBACK_LOCALE: String = "en"`, `const DEFAULT_VOLUME: float = 0.8`
  - `var music_volume: float`, `var sfx_volume: float` (0–1), `var locale: String` (`""` = system), `var haptics_enabled: bool` (default `true`)
  - `func _init(path: String = PATH) -> void`; `_ready()` → `load_from_disk()`, `apply()`.
  - `var load_source: SaveStore.LoadSource`; `func load_from_disk() -> void` — same missing/corrupt/backup rules as the Save (section `"settings"`; values clamped and type-checked; `push_error("Settings: …")` only on corruption).
  - `func save_to_disk() -> Error` — `ConfigFile.encode_to_text()` through `AtomicFile`, `rotate_backup = load_source != SaveStore.LoadSource.BACKUP` (ADR 0008).
  - `func set_music_volume(value: float) -> void`, `set_sfx_volume`, `set_locale(value: String)`, `set_haptics_enabled(value: bool)` — validate, apply, emit `changed`, then `request_save()`.
  - `func request_save() -> void`, `func has_pending_save() -> bool` — same 2 s debounce as the Save.
  - `func apply() -> void` — bus volumes (muted at `0.0`) and `TranslationServer.set_locale(pick_locale(locale, OS.get_locale_language()))`; also called on `NOTIFICATION_APPLICATION_RESUMED`, so a system language change made while in the background is picked up.
  - `static func pick_locale(saved: String, system: String) -> String`, `static func bus_volume_db(linear: float) -> float`.
- Catalogue (English → Italian): `Alone in the sky` → `Solo nel cielo`; `Settings` → `Impostazioni`; `Music` → `Musica`; `Sound effects` → `Effetti sonori`; `Language` → `Lingua`; `System` → `Sistema`; `Haptics` → `Vibrazione`; `Version` → `Versione`; `Close` → `Chiudi`; `Menu` → `Menu`; `Debug info` → `Info debug`; `Pseudolocalization` → `Pseudolocalizzazione`; `English` → `English`; `Italiano` → `Italiano`.
- [x] **Step 1: Failing tests** `settings_test.gd`: `test_defaults_on_fresh_install`; `test_round_trip`; `test_out_of_range_volume_is_clamped`; `test_unknown_saved_locale_is_dropped`; `test_pick_locale_prefers_saved`; `test_pick_locale_follows_supported_system`; `test_pick_locale_falls_back_to_english` (`pick_locale("", "fr") == "en"`, `pick_locale("de", "fr") == "en"`); `test_zero_volume_mutes_bus`; `test_bus_volume_db` (`1.0 → 0.0`, `0.5 ≈ -6.02`, `2.0 → 0.0`); `test_setter_requests_save`; `test_changed_is_emitted`; `test_each_setter_applies` (`set_sfx_volume`, `set_locale("it")` → `TranslationServer.get_locale() == "it"`, `set_haptics_enabled(false)` → field false); `test_resume_reapplies_locale` (`notification(NOTIFICATION_APPLICATION_RESUMED)` re-runs `apply()`, checked through the locale); `test_save_after_recovery_keeps_good_backup` (as Task 6).
- [x] **Step 2: Failing test** `translations_test.gd`: `test_every_msgid_translated` — parses `messages.pot` and each `.po` as text; every msgid of the `.pot` exists in each `.po`, and in `it.po` has a non-empty msgstr; `test_italian_catalogue_loads` (`tr("Settings") == "Impostazioni"` under `it`, reset after).
- [x] **Step 3: Run** → FAIL. **Step 4: Implement** `settings.gd` and the catalogues (`.pot` hand-written now, regenerated by the editor in Task 11; PO headers `Language`, `Content-Type: text/plain; charset=UTF-8`, `Plural-Forms: nplurals=2; plural=(n != 1);`). **Step 5: tests, load gate, prek** → PASS.
- [x] **Step 6: `tooling.md` § Translations** — add a string (`tr()` with English text, Template Generation, both `.po`), the debug-build pseudolocalization switch (Task 12), the completeness test (ADR 0009).

### Task 8: Lifecycle (background save, Back, quitting)

**Files:**

- Create: `features/lifecycle/lifecycle.gd`, `features/lifecycle/tests/lifecycle_test.gd`, `docs/guides/app-lifecycle.md`
- Modify: `project.godot` (autoload `Lifecycle` after `Save`)

**Interfaces:**

- Consumes: `Settings.save_to_disk()`, `Save.save_to_disk()`.
- Produces `class_name AppLifecycle extends Node`, autoload `Lifecycle`:
  - `signal back_requested`
  - `func add_saver(saver: Callable) -> void`; `func save_all() -> void` (every saver runs; a non-`OK` result is logged and the rest continue)
  - `func quit(quitter: Callable = Callable()) -> void` — `save_all()`, then `quitter.call()` or `get_tree().quit()` (ADR 0007).
  - `_ready()` adds `Settings.save_to_disk`, `Save.save_to_disk`. `_notification`: `APPLICATION_PAUSED` and `WM_CLOSE_REQUEST` → `save_all()`; `WM_GO_BACK_REQUEST` → `back_requested.emit()`. `_unhandled_input`: `ui_cancel` → `back_requested.emit()`, handled. Nothing pauses the tree (ADR 0006).
- [x] **Step 1: Failing tests** (instance not in the tree; savers append to an `Array[String]`): `test_paused_saves_all_in_order`; `test_close_request_saves`; `test_failing_saver_does_not_stop_others`; `test_go_back_emits_back_requested`; `test_quit_saves_before_quitting`; `test_focus_out_does_not_save`; `test_escape_emits_back_requested` (an `InputEventAction` `ui_cancel` pressed, sent to `_unhandled_input` → `back_requested` once).
- [x] **Step 2: Run** → FAIL. **Step 3: Implement**, register. **Step 4: tests, load gate, prek** → PASS.
- [x] **Step 5: `docs/guides/app-lifecycle.md`** — launch (boot splash → autoloads `_init`/`_ready` in registration order → main scene), foreground, focus out, background (`APPLICATION_PAUSED`: the one guaranteed save; iOS ~5 s), debounced saves, kill without notice, resume (`apply()` re-reads the system language), Back, the game quitting itself; each step names its file. Link Godot's "Handling quit requests". Plain-arrow diagram. `## History and gotchas`.

### Task 9: Safe area and the Overlay base

**Files:**

- Create: `shared/components/safe_area_container.gd`, `shared/components/overlay.tscn`, `shared/components/overlay.gd`, `shared/tests/safe_area_container_test.gd`, `shared/tests/overlay_test.gd`, `shared/tests/support/taps.gd` (`Taps.tap(viewport, at)`, `Taps.tap_control(control)`: the spike's `_tap()`, shared by every suite that taps)

**Interfaces:**

- Produces `class_name SafeAreaContainer extends MarginContainer` (`mouse_filter = IGNORE`):
  - `static func margins(safe: Rect2i, window: Vector2i, viewport: Vector2) -> Vector4` — left, top, right, bottom in viewport units, each clamped ≥ 0; `Vector4.ZERO` when `safe` has zero size.
  - Applies on `_ready` and `get_viewport().size_changed`, only when `OS.has_feature("mobile")` (desktop's safe area is the usable screen rect), as `roundi` theme constant overrides.
- Produces `class_name Overlay extends Control` — `overlay.tscn`: full-rect root → `Backdrop` `ColorRect` (black, alpha 0.6, `mouse_filter = STOP`) → `SafeAreaContainer` → `Panel` (4 % margins) → `VBoxContainer` → `Header` (`Title` `Label`; `CloseButton` with `tr("Close")`) and `Content` `MarginContainer`. `signal closed`; `@export var title: String` (translated in `_retranslate()`); `func close() -> void` (emits once, `queue_free()`); closes on `CloseButton`, and on a press on `Backdrop` outside `Panel`.
- [x] **Step 1: Failing tests** `safe_area_container_test.gd`: `test_margins_scale_to_viewport` (`Rect2i(0, 100, 1080, 2250)`, `Vector2i(1080, 2400)`, `Vector2(720, 1600)` ≈ `Vector4(0, 66.67, 0, 33.33)`); `test_landscape_cutout_on_left` (≈ `Vector4(60, 0, 0, 0)` for `Rect2i(90, 0, 2310, 1080)`, `Vector2i(2400, 1080)`, `Vector2(1600, 720)`); `test_margins_never_negative`; `test_no_safe_area_means_no_margins`.
- [x] **Step 2: Failing tests** `overlay_test.gd` (`scene_runner`): `test_close_button_emits_closed_once`; `test_tap_on_backdrop_closes`; `test_tap_inside_panel_does_not_close` **paired with** `test_tap_inside_panel_reaches_panel` (a press inside the panel is received by it — proves the negative test is not passing only because input never arrives headless).
- [x] **Step 3: Run** → FAIL. **Step 4: Implement.** **Step 5: tests, load gate, prek** → PASS.

### Task 10: The Sky, the Menu button, Back

**Files:**

- Create: `features/sky/sky.tscn`, `sky.gd`, `features/sky/components/menu_buttons.tscn`, `menu_buttons.gd`, `features/sky/components/overlay_host.gd`, `features/sky/utils/haptics.gd`, `features/sky/tests/sky_test.gd`, `menu_buttons_test.gd`, `overlay_host_test.gd`, `docs/guides/node-lifecycle.md`
- Modify: `project.godot` (`run/main_scene="res://features/sky/sky.tscn"`)

**Interfaces:**

- Consumes: `Overlay`, `SafeAreaContainer` (Task 9), `Settings.haptics_enabled` (Task 7), `Lifecycle.back_requested`, `Lifecycle.quit()` (Task 8).
- Produces `class_name Haptics extends RefCounted` (`features/sky/utils/haptics.gd`) — `static func tap(enabled: bool) -> void` (`Input.vibrate_handheld(15)` when enabled; no test).
- Produces `class_name OverlayHost extends Control` (full rect, `mouse_filter = IGNORE`): `func open(scene: PackedScene) -> Overlay` (closes any open one first), `func close_top() -> bool`, `func has_open() -> bool`.
- Produces `class_name MenuButtons extends Control` (full rect; it and `SafeAreaContainer`, `MenuButtonAnchor`, `OverlayButtons` all `IGNORE`): `signal overlay_requested(scene_path: String)`; `const SETTINGS_OVERLAY_PATH: String = "res://features/settings/settings_overlay.tscn"`; `func toggle() -> void`, `func hide_buttons() -> void`, `func is_revealed() -> bool`. Menu button bottom-right, `custom_minimum_size` 96×96, `accessibility_name` `tr("Menu")`; Overlay buttons along the bottom edge (one scene the owner will rearrange). Every tap → `Haptics.tap(Settings.haptics_enabled)`.
- Produces `sky.gd` (`extends Control`, full rect, no `class_name`): children `Background` (`ColorRect` `#05060a`, `STOP`), `Title` (`Label`, centred, `IGNORE`, `tr("Alone in the sky")` in `_retranslate()`), `MenuButtons`, `OverlayHost`. `func handle_back() -> bool` — close Overlay → `true`; else hide revealed buttons → `true`; else `false`. `_ready`: `Lifecycle.back_requested` → `Lifecycle.quit()` when `handle_back()` is `false`; `overlay_requested` → `OverlayHost.open(load(path) as PackedScene)`; press on `Background` → `MenuButtons.hide_buttons()`.
- [x] **Step 1: Failing tests** — `overlay_host_test.gd`: `test_open_then_close_top`, `test_close_top_without_overlay_is_false`, `test_opening_second_replaces_first`. `menu_buttons_test.gd`: `test_starts_hidden`, `test_toggle_reveals_and_hides`, `test_settings_button_requests_settings_overlay`. `sky_test.gd` (`scene_runner`): `test_back_closes_open_overlay_first`, `test_back_hides_revealed_buttons` (Review Focus 5), `test_back_with_nothing_open_returns_false`, `test_tap_on_sky_hides_buttons`, `test_title_follows_language`.
- [x] **Step 2: Run** → FAIL. **Step 3: Implement**; set the main scene. **Step 4: tests, load gate, prek** → PASS. **Step 5: Run** `tools/godot.sh --path .` → dark Sky, title, Menu button; resize tall ↔ wide → nothing clipped. (Checked 2026-12-10 by rendering the Sky at 360×800 and 800×360 windows from a throwaway `SceneTree` script; the Movie Maker's `--write-movie` ignores `--resolution`.)
- [x] **Step 6: `docs/guides/node-lifecycle.md`** — `_init` → exports → `_enter_tree` (top-down) → `_ready` (bottom-up: `MenuButtons` before `Sky`) → `_process` (30 fps cap) → `_exit_tree`; autoloads under `/root` before the main scene; signals vs calls here; link "Godot notifications" and "Scene tree". `## History and gotchas`.

### Task 11: The Settings Overlay

**Files:**

- Create: `features/settings/settings_overlay.tscn` (inherits `overlay.tscn`), `settings_overlay.gd`, `features/settings/tests/settings_overlay_test.gd`
- Modify: `shared/translations/messages.pot` (Godot 4.7 has no command-line template generation, so the template stays hand-written; `project.godot` lists the `tr()` sources under `locale/translations_pot_files` for the editor's Template Generation, and `test_every_tr_literal_is_in_template` in `shared/tests/translations_test.gd` fails when a `tr("…")` literal is missing from it), `shared/assets/theme.tres` (opaque `PanelContainer` panel, 24 px content margins: the default panel is translucent and the Sky title showed through)

**Interfaces:**

- Consumes: `Overlay`, `SettingsStore` (Task 7), `BuildInfo.commit()` (Task 12; until then a private method returning `"dev"`).
- Produces `settings_overlay.gd` (`extends Overlay`): `title = "Settings"`; `GridContainer` (2 columns): `Music` `HSlider` (0–1, step 0.05), `Sound effects` `HSlider`, `Language` `OptionButton` (`System`/`English`/`Italiano` → `""`/`"en"`/`"it"`), `Haptics` `CheckButton`, `Version` `Label`, an empty `DebugRows` container that Task 12 fills, all inside a `ScrollContainer` so a short landscape window scrolls instead of clipping; every control at least 96 tall; the version label = `"%s (%s)" % [version, commit]`. `var settings: SettingsStore` — `_ready()` falls back to the `Settings` autoload only when `null`; tests set it before the node enters the tree.
- [x] **Step 1: Failing tests** (instantiate, set `settings`, then `scene_runner(instance)`): `test_controls_show_current_values`; `test_slider_updates_settings`; `test_language_choice_sets_locale` (title reads `Impostazioni`); `test_version_label_shows_version_and_commit` (`"<ProjectSettings version> (dev)"`).
- [x] **Step 2: Run** → FAIL. **Step 3: Implement**; regenerate `messages.pot`; `test_every_msgid_translated` still passes. **Step 4: tests, load gate, prek** → PASS. **Step 5: Run the game** — Menu → Settings → language switches live (Overlay and Sky title); close by X, Escape, click outside; Escape on bare Sky quits; restart → values kept.

### Task 12: Debug info and build info

**Files:**

- Create: `shared/utils/build_info.gd`, `shared/tests/build_info_test.gd`, `features/debug_info/debug_info.gd`, `features/debug_info/tests/debug_info_test.gd`
- Modify: `project.godot` (autoload `DebugInfo`, last; `internationalization/pseudolocalization/expansion_ratio=0.3`, since the default ratio leaves strings their own length), `features/settings/settings_overlay.gd` and its test (`BuildInfo.commit()`; debug rows)

**Interfaces:**

- Produces `class_name BuildInfo extends RefCounted`: `const PATH: String = "res://app/build_info.json"`; `static func commit(path: String = PATH) -> String` — first 7 characters of `"commit"`, else `"dev"`.
- Produces `class_name DebugInfoLayer extends CanvasLayer` (`layer = 100`), autoload `DebugInfo` (not an Overlay in the `CONTEXT.md` sense): frees itself when not a debug build; public contract: the inherited `visible` property, which the Settings switch sets; otherwise a `SafeAreaContainer` → top-left `Label` (font 16, alpha 0.7, `IGNORE`) refreshed by a 0.5 s `Timer`. `static func describe(info: Dictionary[String, String]) -> String` — lines in order: `fps <fps>`, `v<version> <commit>`, `driver <driver>`, `<orientation> <size>`, `safe <safe>`, `log user://logs/`. Driver from `RenderingServer.get_current_rendering_driver_name()`.
- Produces in the Settings Overlay, debug builds only (`OS.is_debug_build()`), inside `DebugRows` (rows declared in `settings_overlay.tscn`, hidden in release builds; `var debug_layer: CanvasLayer` falls back to the `DebugInfo` autoload): `Debug info` `CheckButton` (sets `DebugInfo.visible`, session only) and `Pseudolocalization` `CheckButton` (sets `TranslationServer.pseudolocalization_enabled`, session only — ADR 0009).
- [x] **Step 1: Failing tests**: `test_missing_file_is_dev`, `test_reads_short_commit`, `test_garbage_is_dev`; `test_describe_formats_fixed_order` (exact string); in `settings_overlay_test.gd`, `test_debug_rows_toggle` (toggling `Debug info` flips an injected layer's `visible`).
- [x] **Step 2: Run** → FAIL. **Step 3: Implement**; register; switch the Overlay to `BuildInfo`. **Step 4: tests, load gate, prek (both stages)** → PASS. **Step 5: Run** → overlay shows `driver vulkan`/`metal`/`opengl3`; the Settings "Debug info" switch hides it; "Pseudolocalization" turns texts into accented, longer strings.

---

## Phase 2 — CI and the Android build

### Task 13: `ci.yml` — gates and tests on every pull request

**Files:**

- Create: `.github/workflows/ci.yml`, `docs/guides/ci-and-builds.md`

**Interfaces:**

- Produces: required checks `ci / gates`, `ci / commits`, `ci / godot`.
- [x] **Step 1: `ci.yml`** — `on: pull_request` and `push` to `dev`; `permissions: {}` top, `contents: read` per job; `concurrency` per ref, cancel-in-progress.
  - `gates`: checkout with `lfs: false`; `j178/prek-action` → `prek run --all-files`; prek-action v3 caches prek's environments itself (`cache: true` by default), so no separate cache step.
  - `commits` (pull requests only): checkout with full history; `env: BASE_REF: ${{ github.base_ref }}`; for each commit in `"origin/$BASE_REF"..HEAD` (merge commits skipped), write its message to a file and run `prek run commitlint --hook-stage commit-msg --commit-msg-filename <file>` (ADR 0015).
  - `godot`: checkout with `lfs: false`; `git lfs ls-files -l > .lfs-ids`; restore `actions/cache` on `.git/lfs` keyed on `hashFiles('.lfs-ids')`; `git lfs pull` (ADR 0020); `chickensoft-games/setup-godot@v2` (`version` from `.godot-version`, `use-dotnet: false`, `include-templates: false`); `GODOT_BIN=godot` to `$GITHUB_ENV`; `tools/godot.sh --headless --path . --import || true`; `shell: bash` load gate `2>&1 | tee load.log` then `! grep -E 'SCRIPT ERROR|Parse Error' load.log`; `tools/test.sh`; upload gdUnit4's report folder as an artifact `if: always()`.
- [x] **Step 2: Verify locally** — `prek run --all-files` (actionlint, zizmor pedantic, yamllint) → PASS.
- [x] **Step 3: 🧑 Owner checkpoint B** — *Done differently (2026-12-10): the owner ran `/iso-push --pr`, so PR #1 merged into `dev` after Task 13 instead of staying open; `gates`, `commits` and `godot` are required checks on `dev` (GitHub Actions app). Tasks 14–16 land through their own branch and pull request.* Original: `/iso-commit`, `/iso-push --no-merge`: pushes `feat/foundation` and opens **the** foundation pull request without merging; `gates`, `commits`, `godot` run on it. Add the three as required checks on `dev`. From now on every task ends with the owner pushing to this same PR.
- [x] **Step 4: 🧑 Owner — prove the gate in CI on a throwaway branch:** *Done 2026-12-10, PR #2: the local pre-push hook refused the push first; pushed with `SKIP=godot-gate`, `godot` failed at the load gate (`load_all: 4 failures`), `gates` and `commits` passed, the PR read BLOCKED; closed unmerged, branch deleted.* `git switch -c probe/load-gate`, add the Task 4 probe, `/iso-commit`, `/iso-push --no-merge` → that PR's `godot` job FAILS at the load gate; close it, delete the branch, `git switch feat/foundation`. The foundation PR never carries the probe.
- [x] **Step 5: `docs/guides/ci-and-builds.md`** § Checks — what each job proves, why the log grep, why the gates job skips LFS, how to read the report. `## History and gotchas`.

### Task 14: Android — preset, stable debug key, APK inspection, `android.yml`

**Files:**

- Create: `export_presets.cfg` (`Android`, `Android (OpenGL check)`), `.github/workflows/android.yml`, `tools/ci/check-apk.sh`
- Modify: `docs/adr/0004-the-mobile-renderer-draws-the-game-with-the-opengl-fallback-on.md` (only if the template's min SDK differs)
- Modify: `docs/guides/ci-and-builds.md` (§ Android)

**Interfaces:**

- Consumes: decision G4 — `<APP_ID>` is `com.studioonfire.aloneinthesky` (ADR 0028).
- Produces: artifact `alone-in-the-sky-android-debug` (`alone-in-the-sky-debug.apk`); secrets `ANDROID_DEBUG_KEYSTORE_B64`, `ANDROID_DEBUG_KEYSTORE_PASSWORD`; `tools/ci/check-apk.sh <apk> <expected-package> <expected-version-code>`.
- [x] **Step 1: Preset `Android`** (editor: Project → Export): `gradle_build/use_gradle_build=false`; `package/unique_name="com.studioonfire.aloneinthesky.debug"`; `package/name="Alone in the Sky (debug)"`; `version/name=""`; `version/code=1` (CI overrides); `permissions/vibrate=true` and no other permission; `architectures/arm64-v8a=true`, others false (every phone in scope is 64-bit ARM; smaller APK; explained in `ci-and-builds.md`); `user_data_backup/allow=false` (ADR 0008); `screen/immersive_mode=true` (bars hidden so the Sky has the whole window, ADR 0006); `exclude_filter="*/tests/*, addons/gdUnit4/*, addons/GDQuest_GDScript_formatter/*, tools/*"`; `include_filter="app/build_info.json"`; keystore fields empty. Preset `Android (OpenGL check)`: a copy with `command_line/extra_args="--rendering-method gl_compatibility"`, `package/unique_name="com.studioonfire.aloneinthesky.debug.gl"` (ADR 0017's `.debug` suffix), name `Alone in the Sky (GL)` — local only, for Task 15. `grep -i password export_presets.cfg` → only empty values.
- [x] **Step 2: `tools/ci/check-apk.sh`** (bash): `"$ANDROID_HOME"/build-tools/36.1.0/aapt2 dump badging` (not on `PATH` after setup-android) must show `package: name='<pkg>'`, `versionCode='<code>'`, `sdkVersion:'24'` (if the prebuilt template reports another value, record it in ADR 0004 and assert that one), `targetSdkVersion:'36'`, and exactly the `uses-permission` lines for `VIBRATE`; `unzip -l` must list no path containing `/tests/` or `gdUnit4`; prints the APK size in MiB and fails above 60 MiB. Each failure prints what it found.
- [x] **Step 3: 🧑 Owner — the stable debug key, outside the repo:** `keytool -genkeypair -v -keystore "$HOME/secure/alone-in-the-sky-debug.keystore" -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -storepass <pw> -keypass <pw> -dname "CN=Android Debug,O=Android,C=US"` (same password twice — Godot requires it); password in the password manager; `base64 -i <keystore> | gh secret set ANDROID_DEBUG_KEYSTORE_B64`; `gh secret set ANDROID_DEBUG_KEYSTORE_PASSWORD`.
- [x] **Step 4: `android.yml`** — `on: pull_request`, `push` to `dev`, `workflow_dispatch`; Task 13's hardening; the job runs only where secrets exist (`if: github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository` — forks get none); LFS exactly as Task 13; Temurin 17; `android-actions/setup-android` with `platform-tools`, `build-tools;36.1.0`, `platforms;android-36`; setup-godot (`.godot-version`, `use-dotnet: false`, `include-templates: true`), `GODOT_BIN=godot`; import + load gate as Task 13; `app/build_info.json` = `{"commit": "${GITHUB_SHA}"}`; version code from `VERSION` = `max(1, major*1000000 + minor*1000 + patch)` (`0.0.0` would give 0) written into the preset with `sed`, then `grep` that it changed; keystore decoded into `$RUNNER_TEMP`; `mkdir -p build/android` (the target folder must exist), then `tools/godot.sh --headless --path . --export-debug "Android" build/android/alone-in-the-sky-debug.apk` with `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `_USER=androiddebugkey`, `_PASSWORD`; `tools/ci/check-apk.sh build/android/alone-in-the-sky-debug.apk com.studioonfire.aloneinthesky.debug <code>`; size into `$GITHUB_STEP_SUMMARY`; upload the artifact.
- [x] **Step 5: Verify locally** — `prek run --all-files` → PASS; `mkdir -p build/android`, a local export + `tools/ci/check-apk.sh` → PASS; break it on purpose (temporarily drop `*/tests/*` from the filter) → `check-apk.sh` FAILS naming a test file; restore.
- [ ] **Step 6: 🧑 Owner** — push to the PR; download the artifact from two runs; `"$ANDROID_HOME"/build-tools/36.1.0/apksigner verify --print-certs` shows the same SHA-256 on both (ADR 0017).
- [x] **Step 7: `ci-and-builds.md` § Android** — toolchain and why, the stable key, the `.debug` package, version-code formula and its 999 ceiling per part, APK checks, the OpenGL preset, the arm64-only and immersive choices; gotcha: docs vs template SDK versions (research-platform "Discrepancies" 1). Also § iOS (one paragraph: none until the Apple account — ADR 0018).

---

## Phase 3 — On the phone, docs, landing

**Done differently (2026-12-10):** the preset also excludes `reports/*` (gdUnit4's HTML report was being exported); `app/build_info.json` takes the pull request's head SHA rather than `GITHUB_SHA`, which on a pull request is a merge commit no clone has. `minSdkVersion` is 24 as ADR 0004 says; the first APK is 27 MiB. Renamed on the owner's word (ADRs 0017 and 0028 amended): `.dev` where this task says `.debug`, `alone-in-the-sky-dev.apk`, artifact `alone-in-the-sky-android-dev`, secrets `ANDROID_DEV_KEYSTORE_B64` and `_PASSWORD`, key alias `dev`. The owner let the agent run Step 3: the password was generated and kept in the macOS Keychain. CI and laptops build through `tools/export.sh dev`, the one file with Godot's `debug` names.

### Task 15: Device test

**Files:**

- Create: `docs/guides/device-testing.md`
- [x] **Step 1: Write `device-testing.md`** — install (`adb install -r …`), logs (`adb logcat -s godot`, `adb shell run-as com.studioonfire.aloneinthesky.debug ls files/logs`), and this checklist with each line's expected result:
  1. Launch → dark Sky, title, Menu button; overlay `driver vulkan`.
  2. Rotate, with and without Settings open → layout follows; nothing under notch, cutout or navigation bar.
  3. Menu button → Settings button appears; tap the Sky → hides; Back with it revealed → hides, game stays.
  4. Settings → Music 0, Italiano, haptics off → texts switch live, no vibration on taps.
  5. Back with Settings open → closes; Back on bare Sky → game closes. Repeat with **gesture** navigation and with **3-button** navigation.
  6. Reopen → Italiano, Music 0, haptics off kept.
  7. Change a setting, wait 3 s, `adb shell am kill com.studioonfire.aloneinthesky.debug` while in the background → reopen → kept (real kill, ADR 0007). Repeat with Developer options → "Don't keep activities" on.
  8. System language → English while the game is in the background, Settings language = System → on resume the game is English.
  9. Largest system font and display size → nothing overlaps or clips.
  10. Leave the game open 30 min, screen allowed to sleep → note battery % used and whether the phone is warm (ADR 0024).
  11. Settings shows `0.1.0-or-current (<7-char commit>)` matching the CI run.
  12. **OpenGL path once:** `mkdir -p build/android`, export `Android (OpenGL check)` locally, install, run lines 1–4; overlay says `driver opengl3` (ADR 0004).
  13. **Tablet once:** an Android 36 tablet emulator (`avdmanager create avd … -d pixel_tablet`), lines 1–3 in both orientations (ADR 0005).
- [ ] **Step 2: 🧑 Owner** — run the checklist on the Android 10+ phone; each failing line becomes a `History and gotchas` entry and a fix with a regression test in the owning task's files, pushed to the PR.

**Found on the tablet emulator (2026-12-10):** one Back press reached the game twice (Godot #123454, Android 16 with a Back key), so Back with Settings open quit the game. `AppLifecycle` now counts one Back per `KEY_BACK` press, with three tests (Task 8's files); a first guard that counted process frames was wrong, because the second delivery arrives on key release. Checked with a held key on Android 16 and 15 emulators. The owner's Step 2 stays open.

### Task 16: Remaining guides, README, landing, quitestars

**Files:**

- Create: `docs/guides/game-lifecycle.md`, `docs/guides/getting-started.md`
- Modify: `README.md`, `AGENTS.md` (Guides table complete)
- [x] **Step 1: `game-lifecycle.md`** (short: one paragraph per phase) — concept → pre-production → vertical slice → production → alpha → beta → launch → live ops (spec §9); what each produces, what ends it, where this repo is now (end of the foundation; next: a vertical slice of one trip using the Clock). Link ADRs 0021–0022 as the "later" list. `## History and gotchas`.
- [x] **Step 2: `getting-started.md`** — two paths: **full** (APFS home, install list, prek, run, gates) and **music only** (Godot + git-lfs + a git client; where game-ready audio goes; buses Music/SFX; what not to commit — ADR 0020); how a change reaches `dev` (PR-only). `## History and gotchas`.
- [x] **Step 3: `README.md`** — allonfire `writing.md` shape: centred header, two sentences, three run commands, where-things-are table, links to guides and `CONTEXT.md`.
*Step 3 done differently (2026-12-10): a plain Markdown header, because `rumdl` rejects the HTML of a centred one and an exception would need an ADR.*
- [ ] **Step 4: Verify** — `grep -L '## History and gotchas' docs/guides/*.md` prints nothing; `prek run --all-files` and the pre-push stage → PASS; the PR is green.
- [ ] **Step 5: 🧑 Owner checkpoint C — land it:** *Now the Tasks 14–16 pull request; it cuts `0.1.0`, since PR #1 introduced `VERSION` and so left nothing to release.* Original: `/iso-push` merges the foundation PR into `dev` (cuts `0.1.0`, runs `.iso/release-hook`).
- [ ] **Step 6: 🧑 Owner — retire quitestars:** one line at the top of its `README.md` — "Archived. Continued as alone-in-the-sky." with the link — through its own `/iso-commit` + `/iso-push`, then `gh repo archive IsaiaScope/quitestars`. Nothing is copied from it (ADR 0001).

---

**Moved after Task 16 (2026-12-10):** the owner asked for the game's code under `src/`; the paths in this plan are the ones from before the move (ADR 0010, amended).

## Review fixes (2026-12-10)

A review of Tasks 4–13 against the official docs and the GodotPrompter skills (ADR 0029) changed these interfaces after their tasks were ticked; later tasks use the new names.

| Was | Now | Why |
|---|---|---|
| `features/clock/clock.gd`, `settings/settings.gd`, `lifecycle/lifecycle.gd`, `debug_info/debug_info.gd`, `sky/sky.gd` | `game_clock.gd`, `settings_store.gd`, `app_lifecycle.gd`, `debug_info_layer.gd`, `game_sky.gd` (`class_name GameSky`: Godot has a `Sky` class) | style guide: file name = `class_name` in snake_case (`class-name-file` hook) |
| `SaveStore.LoadSource`, copied load/debounce logic in `SettingsStore` | `PersistentStore` (`shared/utils/persistent_store.gd`): `LoadSource`, `SAVE_DELAY_SEC`, `request_save()`, `has_pending_save()`, `_read_with_backup()`, `_write()`; both stores extend it and take `save_delay_sec` | one implementation; tests no longer wait real seconds |
| `SettingsStore.LOCALES` and the Overlay's own lists | `SettingsStore.LANGUAGES: Dictionary[String, String]` (`"en": "English"`, `"it": "Italiano"`); the language menu is built from it; language names are not translated | one list |
| `Overlay.title` export, labels translated through a dictionary | `Overlay._title() -> String` overridden with a literal `tr()`; every label set with a literal `tr()` | the template generator finds only literals (`literal-tr` hook) |
| `MenuButtons.overlay_requested(scene_path: String)`, `SETTINGS_OVERLAY_PATH`, `load()` at tap time, `Settings.haptics_enabled` read inside | `overlay_requested(scene: PackedScene)`, `const SETTINGS_OVERLAY: PackedScene = preload(...)`, `signal button_tapped`; `GameSky` does the haptics | preload what is known at edit time; components read no autoload |
| `settings_overlay.gd` without `class_name`, tests using `call()`/`set()` | `class_name SettingsOverlay`; typed tests | static typing |
| `DebugInfoLayer` freed in release builds | hidden and disabled; nodes created only after the debug check; commit read once | no orphan nodes, no freed autoload |
| `Lifecycle.quit()` saved directly | sends `NOTIFICATION_WM_CLOSE_REQUEST` to every node, then quits | Godot docs: Handling quit requests |
| `tools/test.sh` emptied `Godot/app_userdata/alone-in-the-sky-tests` | empties `~/Library/Application Support/alone-in-the-sky-tests` (Linux `~/.local/share/…`) | test data survived between runs |

Also: `##` doc comments after `extends` on every script, the style guide's member order, locale restored in `after_test()`, `Overlay.close()` guarded by `is_queued_for_deletion()`. New: `docs/guides/gdscript-style.md`, ADR 0029, hooks `class-name-file`, `literal-tr`, `no-runtime-load`. Task 14 Step 1 already sets `permissions/vibrate=true`, which `Haptics.tap()` needs on Android.

### Second review: GodotPrompter skills (2026-12-10)

| Found | Now | Skill |
|---|---|---|
| `SettingsOverlay` fell back to the `Settings` and `DebugInfo` autoloads | `OverlayHost.open(scene, setup)`; the Sky sets both before the Overlay enters the tree | `scene-organization`, `component-system` |
| Debug rows inline in the Settings Overlay | `features/settings/components/debug_rows.tscn` (`DebugRows.show_layer()`), own test | `scene-organization` |
| Migrations indexed from version 0, none shipped by default | versions start at 1; `SaveStore.shipped_migrations()` with a test that counts N − 1 steps; tests split into `save_migrations_test.gd` | `save-load` |
| Language `OptionButton` items could be translated again by the engine | `auto_translate_mode` disabled | `localization` |
| `match` without a default branch in `AppLifecycle._notification` | `_: pass` | `gdscript-patterns` |
| Debug corner refreshed while hidden | `_refresh()` returns when hidden | `godot-optimization` |

Not changed: accepting `InputEventScreenTouch` too, because `emulate_mouse_from_touch` (on by default) already turns a touch into a mouse event and both would handle each tap twice; setters on the `SettingsStore` fields, because the `set_*` methods already validate and only tests write the fields directly. Recorded in `gdscript-style.md` (Input, Saved data, skill disagreements) and ADR 0008 (amended).

### Third review: `godot-prompter:godot-code-reviewer` agent (2026-12-10)

| Found | Now | Skill |
|---|---|---|
| `debug_rows.gd` missing from `translations_pot_files`: "Generate POT" would drop its strings | listed; `translations_test` fails for any translating script not listed | `localization` |
| A wheel step or right-click on the backdrop closed the Overlay and hid the Sky's buttons | taps require `MOUSE_BUTTON_LEFT`; `Taps.tap()` takes a button | `input-handling` |
| Language popup rows about 46 tall, under the 96 minimum | `PopupMenu/constants/v_separation = 56` in `theme.tres`, with a test | `responsive-ui` |
| Saving on pause left the debounce timer running, so the same data was written again on resume | `_write()` stops the timer on success | `save-load` |
| A read-only Save logged a save failure on every pause | `save_all()` does not log `ERR_UNAVAILABLE` | `save-load` |
| `tooling.md` claimed `emulate_touch_from_mouse` changed the Sky on desktop | reason corrected: no code reads touch events yet; kept for future touch-only code | `input-handling` |

## Documentation checked

- `AGENTS.md` — applied: written in Task 2; its Always rules hold for every later task, Commands and Idioms grow in Tasks 3–4
  > Never commit, push or open a pull request unless the owner asks.
- `docs/adr/0029-plans-and-code-are-checked-against-the-godot-skills-then-the-docs.md` — applied: § Review fixes; skills loaded for this review: `godot-code-review`, `gdscript-patterns`, `scene-organization`, `save-load`, `localization`, `mobile-development`, `responsive-ui`, `godot-testing`, `input-handling`, `godot-ui`; Tasks 14–15 also `export-pipeline` and `mobile-development`
  > every plan and every review checks each task, in this order, against:
- `docs/guides/gdscript-style.md` — applied: § Review fixes; Tasks 14–16 follow it
  > A component reads no autoload.
- `docs/guides/app-lifecycle.md` — applied: written in Task 8; Tasks 10–15 follow its Back and save order
  > The game quits itself only through `Lifecycle.quit()`
- `docs/guides/node-lifecycle.md` — applied: written in Task 10; every later scene wires itself as it says
  > A parent never needs to wait a frame for its children.
- `docs/guides/ci-and-builds.md` — applied: written in Task 13; Task 14 adds § Android
  > Every `uses:` names a full commit SHA with its tag in a comment
- `CLAUDE.md` — applied: only imports `AGENTS.md` (Task 2)
  > @AGENTS.md
- `docs/guides/tooling.md` — applied: written in Task 1, extended in Tasks 3, 4 and 7
  > Every Godot call, local and CI, goes through it
- `docs/guides/layout.md` — applied: written in Task 4; every later file goes where its rules say (Tasks 5–12)
  > Code lives in the deepest feature that contains every reader
- `CONTEXT.md` — applied: every name uses its terms; the `Save` autoload (class `SaveStore`) owns the Save, `MenuButtons` holds the Menu button, Back follows the three-step rule
  > else hides the revealed Overlay buttons, else is left to the platform, which
- `docs/adr/0001-the-game-starts-from-an-empty-repository.md` — applied: nothing copied; archive in Task 16
  > copies no code, asset, setting or document from quitestars
- `docs/adr/0002-gdscript-with-every-warning-as-an-error.md` — applied: warning block + the three extra keys in Task 4
  > Suppressions (`@warning_ignore`, `@warning_ignore_start`) are banned by a hook, so the rule cannot be bypassed silently.
- `docs/adr/0003-the-engine-is-the-newest-stable-godot-our-test-framework-supports.md` — applied: Task 1 resolves the pin, Task 4 spike proves gdUnit4 on it
  > Release candidates are never used.
- `docs/adr/0004-the-mobile-renderer-draws-the-game-with-the-opengl-fallback-on.md` — applied: renderer keys (Task 4), driver line (Task 12), OpenGL check preset and device line 12 (Tasks 14–15)
  > The debug info layer shows the active rendering driver so a test run says which path it exercised
- `docs/adr/0005-the-window-is-square-based-and-follows-the-device-rotation.md` — applied: window keys (Task 4), SafeAreaContainer (Task 9), tablet emulator line (Task 15)
  > once per foundation on a tablet-size Android emulator
- `docs/adr/0006-the-sky-is-the-only-screen-and-everything-else-is-an-overlay.md` — applied: Tasks 9–11
  > No game state may live in an Overlay; Overlays only show and edit what the autoloads own.
- `docs/adr/0007-the-game-saves-when-the-app-goes-to-the-background.md` — applied: Task 8 notifications and `quit()`, `request_save()` in Tasks 6–7
  > debounced to at most one write every two seconds (`request_save()`)
- `docs/adr/0008-settings-live-in-a-configfile-and-the-save-in-versioned-json.md` — applied: Task 6 load sources, backup rotation, integer `saved_at_ms`; ID rule in Global Constraints
  > A missing file is a fresh install: defaults, no error logged.
  > After a load that came from `.bak`, the next write does not rotate the backup.
- `docs/adr/0009-player-text-is-translated-with-gettext.md` — applied: Task 7 catalogues and completeness test, Template Generation in Task 11
  > The locale is the player's saved choice, else `OS.get_locale_language()`, falling back to English.
- `docs/adr/0010-the-project-follows-allonfire-s-feature-layout.md` — applied: File Structure, `.gdignore` files, `layout.md`
  > Code lives in the deepest feature that contains every reader
- `docs/adr/0011-the-skeleton-is-built-from-godot-built-ins-not-a-game-template.md` — applied: only tooling addons vendored
  > Packages are still preferred wherever they solve a real problem
- `docs/adr/0012-gdscript-is-formatted-by-gdquest-and-linted-by-gdlint.md` — applied: Task 3 hooks, `formatter-version` hook, escape valve in Global Constraints
  > that one file may be excluded from that one rule, by path, in the tool's config, with a comment naming the ADR that records why.
- `docs/adr/0013-ci-proves-every-script-and-scene-loads.md` — applied: Task 4 load gate instantiates scenes; log grep in Tasks 13–14
  > instantiates and frees every scene
- `docs/adr/0014-tests-use-gdunit4-at-full-strictness.md` — applied: `tools/test.sh` with `override.cfg` user folder, same runner in CI and pre-push
  > Tests run with a throwaway user folder
- `docs/adr/0015-git-hooks-run-through-prek-without-node.md` — applied: Task 3 hook set incl. pre-push, `godot-features`, generated-file exclusions; `commits` job in Task 13
  > A **pre-push** stage runs what local commits cannot
- `docs/adr/0016-addons-are-vendored-at-tagged-releases.md` — applied: Task 4 Step 3
  > An update is its own commit.
- `docs/adr/0017-ci-is-one-workflow-per-platform.md` — applied: Tasks 13–14, `check-apk.sh`, `.debug` package
  > **CI inspects the APK it ships**
- `docs/adr/0018-there-is-no-ios-ci-until-the-apple-account-exists.md` — applied: no iOS preset or workflow; one paragraph in `ci-and-builds.md`
  > So the foundation has no iOS preset and no iOS workflow.
- `docs/adr/0019-version-is-the-one-version-and-the-project-mirrors-it.md` — applied: Task 4 mirror and test, Task 14 version code
  > major × 1,000,000 + minor × 1,000 + patch
- `docs/adr/0020-binary-assets-go-through-git-lfs.md` — applied: Task 2 patterns and quota, LFS off in the gates job
  > Only game-ready files enter the repository
- `docs/adr/0022-platform-services-wait-for-their-feature.md` — applied: buses Master/Music/SFX silent, no audio work
  > Until then the buses are Master, Music and SFX, silent.
- `docs/adr/0023-agents-are-held-to-the-same-gates-as-people.md` — applied: Task 3 check-only PostToolUse hook and Stop hook (load gate and tests)
  > The per-edit hook only *checks* formatting and lint
  > runs the load gate (ADR 0013) and the tests before the agent may finish
- `docs/adr/0024-the-game-runs-at-30-fps-and-lets-the-screen-sleep.md` — applied: Task 4 keys, device line 10
  > The game therefore caps `application/run/max_fps` at 30 and sets `keep_screen_on` to `false`
- `docs/adr/0025-the-clock-is-the-only-code-that-reads-time.md` — applied: Task 5, `no-direct-time` hook, `saved_at_ms`
  > Progress is always computed from a start time and now (`now - start`), never by adding up frame deltas
- `docs/adr/0027-an-engine-virtual-with-more-than-five-parameters-is-excluded-from-gdlint.md` — applied: `tools/ci/error_counter.gd` excluded from gdlint only (Task 4 Step 9)
  > excluded from gdlint, and from gdlint only
- `docs/adr/0028-the-game-belongs-to-the-studioonfire-organization.md` — applied: checkpoint A creates the repository in `studioonfire`; the Android package in Tasks 14–15
  > the Android application ID is `com.studioonfire.aloneinthesky`
- `docs/adr/0026-the-repository-lives-on-a-case-sensitive-apfs-volume.md` — applied: Task 0
  > The repository therefore lives in a case-sensitive APFS disk image stored on the same drive and mounted as a disk
- `docs/agents/domain.md` — applied: glossary words for every name; ADR conflicts surfaced in the spec §12
  > When your output names a domain concept (an issue title, a test name, a
- `docs/research/2026-12-10-gdscript-quality-gates.md`, `docs/research/2026-12-10-ci-and-addons.md`, `docs/research/2026-12-10-godot-mobile-platform.md` — applied: configs copied in Tasks 2–4, CI steps in Tasks 13–14
  > **Recommended gate:**
- `docs/guides/device-testing.md` — applied: written in Task 15; the owner's checklist, and the tablet run uses the OpenGL build
  > Run it on a phone with Android 10 or newer.
- `docs/guides/getting-started.md` — applied: written in Task 16
  > Nothing is pushed to `dev`, `test` or `prod` directly.
- `docs/guides/game-lifecycle.md` — applied: written in Task 16; it carries the dev and test environment names
  > **Vertical slice** is next: one trip, from choosing a destination to arriving, measured with the Clock (ADR 0025).
- Not applicable: `docs/adr/0021-server-time-is-the-authority-and-the-game-plays-offline.md` — no network code; only its rules travel through ADR 0025
- Not applicable: `docs/agents/issue-tracker.md`, `docs/agents/triage-labels.md` — the plan files no GitHub issues and applies no labels; FIRE-54 lives on the iso skills' separate work-tracking board

## Compliance review

Reviewer: fresh subagent (first pass, 27 findings) and a second fresh gap review (20 findings), both on 2026-12-10

- [x] First pass: 27 findings (formatter mode, checkpoint order, file placement, POT generation, `tr()` coverage, Save never loading, Settings logging, quit without save, scene-runner coverage, autoload mutation in tests, CI setup-godot options, warning levels, missing installs, iOS names, mouse filters, desktop safe area, int narrowing, unsafe `load`, auto-translate, orphans, JSON floats, missing folders, stderr log grep, interface ownership, command mismatches) — all fixed in the previous revision and carried over
- [x] Gap review, decided by the owner: APFS home (ADR 0026, Task 0); 30 fps + screen sleep (ADR 0024); Clock now (ADR 0025, Task 5); one PR (Global Constraints, checkpoints B–C); no iOS CI (ADR 0018 rewritten); audio later (ADR 0022)
- [x] Gap review, fixed: missing-vs-corrupt and backup rotation (ADR 0008, Task 6); IDs and no identity in the Save; debounced saves (ADR 0007); version code (ADR 0019); APK inspection (Task 14); pre-push + Stop hooks, check-only edit hook (ADRs 0015, 0023); one test runner with throwaway user folder (ADR 0014); strict-warning spike (Task 4); escape valve (ADR 0012); doc-lint config (Task 3); LFS patterns/quota/CI (ADR 0020); load gate instantiation (ADR 0013); translation completeness (Task 7); debug file logging and overlay toggle (Tasks 4, 11–12); device checklist lines 2, 5, 7–10, 12–13 (Task 15); commit lint in CI and Godot-version drift hook (ADR 0015); formatter version check (ADR 0012); touch targets and contrast (Task 4); generated files excluded, not edited (Task 3); short game-lifecycle guide
- [x] Third pass (fresh reviewer, 30 findings), all fixed: tracker wording; `godot-gate` pre-push hook with import, guarded until Task 4 (also unblocks checkpoint A and early agent stops); Stop hook runs tests (ADR 0023 amended); clock injected into `SaveStore`; Settings backup rotation and its test; 96-px touch minimum through `custom_minimum_size` (themes cannot set it); new-ADR rule for gdUnit4 exceptions; debug pseudolocalization switch; `.debug.gl` package; vertical-slice phase; unexplained settings documented; load gate no longer skips `tools/ci`; tests for every setter, resume and Escape; `SkyMenu` → `MenuButtons`, `DebugOverlay` → `DebugInfo` (glossary); load gate counts runtime errors through a `Logger` and puts scenes in the tree (ADR 0027 escape valve); `--headless` and any-non-zero in `tools/test.sh`; `reports/` ignored; `mkdir -p` before exports; LFS cache order; `BASE_REF` through `env`; `--rendering-method gl_compatibility`; exact `<pin>.stable` match; full `aapt2`/`apksigner` paths; fork guard; version code ≥ 1; Debug info switch moved to Task 12; CI probe on a throwaway branch by the owner; `tools/ci/check-apk.sh` path; `tools/hooks/.gdignore`; ADR 0003 recorded after the spike; resources before import; runner before spike; `.gitignore` modified not created; formatter version read from the tag comment; agent-hook paths made relative; unmigratable Save treated as corrupt

Tasks 14–16: fresh subagent `godot-prompter:godot-code-reviewer`, 2026-12-10

- [x] features/lifecycle/app_lifecycle.gd:1 frame-count Back guard failed on a real press (second delivery on key release); Godot #123454; fixed, keyed on the KEY_BACK press
- [x] README.md:12 and docs/guides/getting-started.md:21 a fresh clone cannot run before an import; docs/guides/tooling.md; fixed
- [x] docs/guides/ci-and-builds.md:19 claimed nobody can merge past the checks; branch protection has enforce_admins off; fixed (text; protection unchanged)
- [x] docs/guides/tooling.md:124 package still `.debug`; ADR 0017 amendment; fixed
- [x] docs/guides/device-testing.md:11 `gh run download` does not overwrite; gh manual; fixed
- [x] docs/guides/ci-and-builds.md:57 key recipe never stored the password in the Keychain; AGENTS.md Always rules; fixed
- [x] docs/guides/device-testing.md:46 and ci-and-builds.md local export skipped the load gate; ADR 0013; fixed
- [x] docs/guides/getting-started.md:43 only the hooks named for commit messages; ADR 0015; fixed
- [x] docs/guides/game-lifecycle.md:9 phase table contradicted its own paragraphs; docs/adr/0018; fixed
- [x] docs/guides/device-testing.md:69 debug-corner gotcha lacked cause and fix; AGENTS.md Always rules; fixed
- [x] docs/superpowers/plans/2026-12-10-alone-in-the-sky-foundation.md:492 export and mobile skills unrecorded; ADR 0029; fixed

## Open decisions

- None. G4 was decided on 2026-12-10: organization `studioonfire`, public repository, application ID `com.studioonfire.aloneinthesky` (ADR 0028).

## Implementation Log

- Implemented: 2026-12-10T17:09:15Z
- Workspace: branch — feat/android
- Committed: no — awaiting user review
