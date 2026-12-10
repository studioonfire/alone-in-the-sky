# Alone in the Sky — foundation (empty game) design

**Date:** 2026-12-10
**Status:** approved in chat (brainstorm); builder check done; grilled (navigation reshaped: no menu, no pause, Sky + Overlays)
**Research behind it:** `docs/research/2026-12-10-godot-mobile-platform.md`,
`docs/research/2026-12-10-gdscript-quality-gates.md`,
`docs/research/2026-12-10-ci-and-addons.md` (all verified against official
sources or Godot 4.7.2 source on 2026-12-10).

## 1. Intent and the why

Alone in the Sky is the idle space-travel mobile game first prototyped as
"quitestars": pick a destination, your ship travels in real time, you keep it
alive. Quitestars was written fast, on a train, with an agent, and its owner
no longer understands or trusts it: the last ten commits are fix-churn on HUD
panels that would not show up. Its 17 Italian design documents also claim 40
"closed decisions" that no code honours.

This project restarts from nothing. The goal of this first piece of work is
**not gameplay**. It is an *empty* game whose every infrastructure decision is
made on purpose, backed by an official source, recorded as an ADR and
explained in a guide, so the owner understands each layer of a mobile game:
how a game project lives (production lifecycle), how the app lives on a phone
(boot, loop, background, kill), and how a Godot node lives (init, tree, ready,
process, exit).

Success: the owner can install a CI-built debug build of the empty game on an
Android phone, open it, rotate it, change settings, background it, kill it,
reopen it, and find the settings kept — and can explain why each file in the
repo exists by reading its ADR or guide.

## 2. Goals, non-goals, anti-goals

### Goals

- New public repository `studioonfire/alone-in-the-sky` (ADR 0028), governed by
  `/iso-init-repo` (dev → test → prod, branch gate, PR-only).
- The newest Godot stable that a released gdUnit4 supports (4.7.2 today),
  GDScript only, statically typed everywhere.
- An empty game: launch straight into the Sky; one Menu button reveals Overlay
  buttons; a Settings Overlay; lifecycle-safe persistence; both orientations;
  safe area; EN + IT; audio buses; debug overlay; one version source.
- The strictest quality gates available for GDScript, enforced locally (hooks),
  in the agent loop (Claude Code hooks) and in CI.
- One CI workflow per platform: Android produces a debug APK installable on a
  real phone; iOS compile-checks now and signs once Apple secrets exist.
- A getting-started guide good enough for a second contributor (a friend who
  will make the music) to clone, set up the toolchain and run the game.
- One ADR per decision, plus learning guides that point at real files.

### Non-goals (this plan)

- Any gameplay: travel, ships, resources, offline progress, real-time trips,
  the time-compression formula.
- Music and the final soundscape (made later by a collaborator).
- Backend, accounts, cloud save, leaderboards, analytics, crash reporting.
- IAP / tip jar, ads, local notifications, in-app review.
- Store listing, release signing, AAB, Play Console, TestFlight.
- Art direction: screens look plain (default theme, scaled).

Each non-goal that is a known future need gets a short "deferred" ADR naming
its trigger and the chosen package, so the decision is not lost.

**Anti-goals** (it technically works but it failed)

- Code copied from quitestars "because it worked".
- Any script, setting or addon nobody can explain from an ADR or guide.
- Lint passing because of suppressions (`@warning_ignore`, `gdlint: disable`).
- A green CI that never proved the game boots (Godot exits 0 on script errors).
- Secrets or signing material in git (quitestars committed `.ci/debug.keystore`).

## 3. Constraints

- **Engine pin:** 4.7.2-stable (latest stable; 4.8 is rc3). Patch releases
  always; minor bump to 4.8.x deliberately, around 4.8.1, via its own ADR.
- **Platforms:** Android + iOS. Orientation undecided: everything must work in
  both until an ADR locks one.
- **Apple account:** not yet. iOS CI compile-checks only
  (`CODE_SIGNING_ALLOWED=NO`); Godot's official iOS templates no longer run in
  the Simulator, so an iPhone install waits for the paid account.
- **Public repo:** free unlimited Actions (incl. macOS). No real IPs, tokens,
  IDs in docs — placeholders only.
- **No Node in the repo.** Hooks run through prek (single binary).
- **exFAT drive:** macOS writes `._*` sidecars; every tool that scans folders
  ignores `**/._*`, and Godot must never import them.
- **Language:** English everywhere (docs, ADRs, code, commits). In-game text
  through `tr()` with EN and IT catalogues.
- **House style (allonfire):** `AGENTS.md` as the agent guide with `CLAUDE.md`
  importing it; `CONTEXT.md` glossary; ADRs named as sentences
  (`NNNN-sentence-title.md`); guides end with `## History and gotchas`;
  conventional commits via commitlint; `/iso-push` cuts `VERSION`.

## 4. Approaches considered

How the skeleton's menus, settings, pause and scene loading get built.

| | Approach | Trade-off | Verdict |
|---|---|---|---|
| A | Maaack's Game Template (1.8k★, MIT, 4.4+) | Ready menus, options persistence, pause, loading. Copies ~40 example scripts into the tree; they become our code and must pass strict lint; owner learns the template's architecture, not Godot's. | Rejected |
| **B** | **Godot built-ins, hand-written (~400–600 lines)** | Godot already ships the hard parts (`change_scene_to_packed`, `ResourceLoader.load_threaded_request`, `ConfigFile`, containers, `Tween`). Strict from line one, every line explainable. More writing, plain look. | **Chosen by owner** |
| C | Hybrid: built-ins + Maaack's Scene Loader addon | Saves only the loading screen, which an empty game does not need. | Rejected |

Why B: the owner's two wishes — "prefer high-star packages" and "understand
every step" — pull apart only here, and for the foundation understanding wins.
Packages still win wherever they solve a real problem: formatter, linter, test
framework, CI actions, and later IAP/notification plugins. Each hand-written
piece records in its ADR which package it passed on and why.

Other decisions taken in the brainstorm:

| Decision | Choice | Alternatives rejected |
|---|---|---|
| Repo | New public repo; quitestars archived read-only on GitHub | Rename + orphan branch; rename + wipe commit (keystore stays in history) |
| Concept | Same game, new name; skeleton shaped for it but carries no gameplay | — |
| Finish line | Runs on the owner's phone from a CI artifact | Editor + CI only; internal store tracks |
| Platforms | Android + iOS from day one | Single platform first |
| Script language | GDScript, maximum strictness | C# (.NET runtime on mobile, NativeAOT on iOS, fewer examples) |
| Docs language | English everywhere | Italian docs |
| Teaching | ADR per decision + learning guides | Tutorial mode; ADRs only |
| allonfire | Not wired. Image service is for user photos, not game art (Godot compresses textures at import); auth is cookie-only. Recorded as a deferred ADR with what wiring needs. | Reuse now |
| Folder layout | allonfire's feature layout adapted to Godot (section 6) | Godot "by type" folders |

## 5. What the empty game contains

The game has no menus, no pause and no screens to move between. It opens
straight into the **Sky** and stays there until the platform closes it; the
Sky is never unloaded or paused, because travel runs in real time against
Server time (later). Everything else is an **Overlay** drawn over the Sky.
Words follow `CONTEXT.md`.

```text
Godot boot splash
  -> Sky (main scene, never unloaded)
       dark placeholder background + a centred "Alone in the sky" label
       Menu button (one corner, inside the safe area)
         tap -> Overlay buttons appear along the edges / corners (today: Settings)
         tap again, or tap the Sky -> they hide
       Settings Overlay (near full window, close button)
         music volume, SFX volume, language (system | EN | IT), haptics on/off,
         version + commit
         closes on: close button | Back | tap on the Sky around it
```

Cross-cutting pieces, all in the skeleton:

- **Lifecycle:** save Settings and Save on `NOTIFICATION_APPLICATION_PAUSED`
  (the only reliable mobile hook; iOS allows ~5 s) and on desktop close
  request. Nothing pauses: the Sky keeps its own clock (later Server time).
- **Back:** the game draws no back button. `quit_on_go_back = false`; Back
  closes the open Overlay, and with none open the game quits as the platform
  would (`get_tree().quit()`). Escape does the same on desktop.
- **Persistence:** `user://settings.cfg` through `ConfigFile`; `user://save.json`
  through JSON with a `version` field and an ordered list of migrations (empty
  payload today). Atomic write: write `*.tmp`, rename over, keep `*.bak`.
  Corrupt file -> load the `.bak`, else defaults, log an error; never crash.
  Never `load()` a user-writable `.tres`.
- **Responsive UI:** square base resolution 720x720, `canvas_items` + `expand`,
  orientation `sensor`; the Sky fills the window; Overlays and buttons use
  containers + anchors; a shared `SafeAreaContainer` applies
  `DisplayServer.get_display_safe_area()` on every size change.
- **Localization:** gettext PO, English source strings, `shared/translations/`
  holds `messages.pot`, `en.po`, `it.po`; locale = saved choice or
  `OS.get_locale_language()` with `en` fallback; pseudolocalization switchable
  in debug builds.
- **Audio:** `default_bus_layout.tres` with Master / Music / SFX; Settings sets
  bus volumes in dB from linear sliders. Buses stay silent until the
  collaborator's music and sounds arrive; the bus set is revisited then.
- **Haptics:** `Input.vibrate_handheld` on Menu button and Overlay button taps,
  behind the Settings flag; Android `VIBRATE` permission in the preset.
- **Debug info:** a `CanvasLayer` added by an autoload only when
  `OS.is_debug_build()`: FPS, version, commit, active rendering driver,
  orientation, safe-area rect. It is not an Overlay in the `CONTEXT.md` sense.
- **Version:** `VERSION` (repo root, cut by `/iso-push`) is canonical;
  `application/config/version` mirrors it through `.iso/release-hook`, and a
  test fails when they differ. Android `version/code` derives from it in CI.
  The commit hash reaches the game through a CI-written, git-ignored
  `app/build_info.json` ("dev" when absent).

## 6. Folder layout (allonfire's feature layout, adapted)

The Godot project lives at the repo root (`project.godot` beside `docs/`), so
`godot --path .` and every CI step use the root. Non-Godot folders carry a
`.gdignore` so the editor never scans them.

```text
project.godot, default_bus_layout.tres, export_presets.cfg, icon.svg
app/                     app-wide wiring only: build_info.json (CI-written, ignored)
shared/                  read by more than one feature, by kind
  components/            reusable scenes + scripts (SafeAreaContainer)
  constants/
  utils/
  translations/          messages.pot, en.po, it.po
  assets/                the one Theme resource (theme.tres)
features/
  <feature>/             main scene + script sit at the feature root
    components/  constants/  utils/  assets/  tests/   (kind folders, all optional)
    <sub-feature>/       any non-kind folder, same shape
addons/                  vendored, pinned (gdUnit4, GDQuest formatter add-on)
tools/ci/                headless gates run by Godot (load_all.gd) + scripts
docs/  (.gdignore)       adr/, guides/, research/, superpowers/, agents/
```

Rules carried over from allonfire's `package-layout.md`, rephrased for Godot:

- Code lives in the deepest feature that contains every reader: one feature
  reads it, it lives there; two features, `shared/`.
- Kind folders are a closed list (`components`, `constants`, `utils`,
  `assets`, `tests`, `translations`); any other folder is a sub-feature.
- A feature's main scene and script sit directly in the feature folder.
- Constants live with their owner as `const` on the owner's script (GDScript
  has no module-level constants); cross-feature constants sit in
  `shared/constants/`, one script per owner.
- Tests sit in each feature's `tests/` and are excluded from exports.

Skeleton features: `sky` (the main scene; holds the Menu button and the
Overlay host), `settings` (autoload + Overlay scene), `save` (autoload),
`lifecycle` (autoload: background save, Back), `debug_info`.

## 7. Tooling decided

| Concern | Choice | Source |
|---|---|---|
| Formatter | GDQuest GDScript-formatter 0.28.0 (`--check` in CI, `--safe` locally) | research-quality §1 |
| Linter | gdlint (gdtoolkit 4.5.0) with strict `gdlintrc` (100 cols, 400 lines/file, ≤5 args, ≤4 returns, ≤12 public methods) + gdradon complexity ≤ B | research-quality §1 |
| Compiler strictness | every `debug/gdscript/warnings/*` at Error except `return_value_discarded` (Warn) | research-quality §2 |
| Boot proof | `tools/ci/load_all.gd` loads every `.gd/.tscn/.tres`, exits 1 on failure; log grep for `SCRIPT ERROR` | research-quality §2 |
| Tests | gdUnit4 v6.2.3 + gdUnit4-action, warnings-as-errors | research-quality §3 |
| Hooks | prek running `.pre-commit-config.yaml`: formatter, gdlint, gdradon, suppression ban, signing-material ban, `.uid` sidecar, editorconfig, typos, rumdl, shellcheck, actionlint, zizmor, yamllint, gitleaks, commitlint | research-quality §4 |
| Agent loop | Claude Code PostToolUse hook formats + lints each edited `.gd`; `AGENTS.md` rules; Context7 `/websites/godotengine_en_stable` | research-quality §6 |
| Large files | Git LFS from the first commit for art/audio/fonts | research-quality §4 |
| Addons | vendored in `addons/`, tagged releases only, `addons/VERSIONS.md` | research-ci §2 |
| CI | `chickensoft-games/setup-godot@v2` (`use-dotnet: false`), setup-java 17, setup-android; stable debug keystore from a secret; iOS compile-only until Apple secrets exist | research-ci §1 |

## 8. Repository creation and the old repo

1. Local folder `/Volumes/Crucial-4T/repo/alone-in-the-sky` already exists
   (git, branch `dev`, docs only, no commit).
2. The plan sets up LFS and hooks **before** the first commit, then runs
   `/iso-init-repo` (public, dev/test/prod, branch gate).
3. Quitestars gets a final README note pointing at the new repo, then is
   archived on GitHub. Nothing is copied from it. The upload key that lived in
   its history is treated as burned.

## 9. Documentation deliverables

- `AGENTS.md` (agent rules, commands, guide table), `CLAUDE.md` = `@AGENTS.md`.
- `CONTEXT.md` glossary (Sky, Overlay, Menu button, Overlay button, Back,
  Settings, Save, Server time) seeded by the grill.
- ADRs for every decision in sections 3–8, plus deferred ADRs (backend via
  allonfire, analytics/crash, IAP, notifications). The orientation lock and
  the 4.8 bump are covered by ADR 0005 and ADR 0003, which say how each happens.
- Guides: `game-lifecycle.md` (production phases: concept → pre-production →
  vertical slice → production → alpha/beta → launch → live ops, and where this
  repo is), `app-lifecycle.md` (boot → loop → background → kill on Android and
  iOS, pointing at `features/lifecycle/`), `node-lifecycle.md` (init → enter
  tree → ready → process → exit, with the Sky scene as the worked example),
  `layout.md`, `tooling.md`, `ci-and-builds.md`, `device-testing.md`,
  `getting-started.md` (for a new contributor).
- `README.md`: what it is, how to run, where things are.

## 10. Builder check — answers and calls

Owner answered:

- **Renderer:** Mobile renderer (Vulkan on Android, Metal on iOS) with
  `rendering/rendering_device/fallback_to_opengl3 = true`. Android `min_sdk`
  24 (allowed only because the fallback is on), iOS `min_ios_version` 16.0
  (documented Metal floor). Test phone: a 2019-or-newer Android 10+ device,
  so the device check exercises Vulkan. The debug overlay shows the active
  rendering driver so the path that ran is visible.

Calls made by the planner (marked so the owner can check them):

- **[call] iOS without a Team ID:** `export_presets.cfg` carries a placeholder
  Team ID (`0000000000`) and `export_project_only = true`; CI compiles the
  Xcode project with `CODE_SIGNING_ALLOWED=NO`. If Godot 4.7.2 refuses the
  placeholder, the iOS job is disabled behind the `IOS_ENABLED` repo variable
  and the ADR records it; the Android path is never blocked by iOS.
- **[call] Tests meet the same strictness as game code.** No
  `directory_rules` exclusion for `tests/`. Autoloads are written so tests
  need no mocks (file paths and clocks passed in). If gdUnit4 itself forces
  an exception, it gets its own ADR.
- **[call] Bundle / package id:** `dev.isaiascope.aloneinthesky`.
- **[call] Android build:** prebuilt template APK, no Gradle (AAB is a
  non-goal). Android backup stays at Godot's default (off) until cloud save
  is decided.
- **[call] Menu button corner:** bottom-right inside the safe area; the exact
  arrangement of Overlay buttons along edges and corners is left open by the
  owner ("we will see") and stays a single, easily moved layout scene.
- **[call] No boot scene:** autoloads run before the main scene, so the Sky is
  the main scene directly; Settings are applied in the Settings autoload.
- **[call] Local toolchain:** the plan installs Godot 4.7.2 from the official
  archive and prek, gdtoolkit and the formatter through prek's own
  environments; nothing is assumed installed.

## 11. Left to the builder

- Exact control layout and copy of each screen within the rules above.
- Internal API names of the autoloads, as long as `CONTEXT.md` terms are used.
- gdUnit4 test granularity, as long as every public method of an autoload has
  a test and every screen has a scene-runner smoke test.
- CI job split and caching details, as long as the gates in section 7 run on
  every PR and the APK artifact is produced on every push to `dev`.

## 12. Gap review (2026-12-10) — owner decisions

A second review looked for weak spots before building. The owner decided:

- **Where the repo lives:** a case-sensitive APFS sparse image on the Crucial
  drive (ADR 0026); exFAT broke script permissions, letter case and created
  `._` files.
- **Power:** 30 fps cap, the screen may sleep (ADR 0024).
- **Time:** a `Clock` autoload is the only code that reads time; integer
  milliseconds UTC; progress = now − start (ADR 0025).
- **Workflow:** one plan, one feature branch, one large pull request; the PR is
  opened early (`/iso-push --no-merge`) so CI runs on it, and merged at the end.
- **iOS:** no iOS preset and no iOS CI until the Apple account exists
  (ADR 0018 rewritten). This replaces the iOS compile check of §2 and §10.
- **Audio:** every audio decision waits for the collaborator (ADR 0022).
- **Owner and app ID:** the free GitHub organization `studioonfire`, public
  repository, application ID `com.studioonfire.aloneinthesky` (ADR 0028), so the
  game is independent of the owner's personal name.

Fixes with one right answer, applied without a question: Save loads from disk
on start and treats a missing file as a fresh install; a recovered backup is
never overwritten; content referenced by stable string IDs; debounced saves
on change; version code `major×1,000,000 + minor×1,000 + patch`; CI inspects
the APK; pre-push and agent Stop hooks run the load gate and tests; tests use
a throwaway user folder; a strict-warnings spike before real code; an escape
valve per file through an ADR; LFS patterns for audio/art formats; the load
gate instantiates scenes; translation completeness test; debug file logging;
a longer device checklist with a real background kill, a forced-OpenGL build
and a tablet emulator pass; 48 dp touch targets.
