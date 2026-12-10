# CI and builds

What runs on GitHub, what each run proves, and how to read a failure. The decisions are ADR 0013 (the load gate), ADR 0014 (tests), ADR 0015 (the commit and branch gates), ADR 0017 (one workflow per platform), ADR 0018 (no iOS CI yet), ADR 0019 (the version) and ADR 0020 (Git LFS).

## Checks

`.github/workflows/ci.yml` runs on every pull request and on every push to `dev`. Its three jobs are the required checks on `dev`.

| Job | Proves | Needs |
|---|---|---|
| `gates` | every commit hook passes on every tracked file: formatter, gdlint, complexity, no suppressions, no direct time, uid sidecars, Markdown, YAML, shell, workflows, typos, secrets | the repository without LFS objects |
| `commits` (pull requests only) | every commit message in the pull request follows `.commitlintrc.yaml`; merge commits are skipped | full history |
| `godot` | every script, scene and resource loads and runs one frame without an engine error, and every gdUnit4 suite passes | the pinned Godot and the LFS objects |

- **Why `gates` skips LFS.** No hook reads the content of a binary asset, and LFS bandwidth is the scarce quota (ADR 0020): only `godot`, which imports the assets, pulls them, and it caches `.git/lfs` keyed on the list of LFS objects so an unchanged asset set costs nothing.
- **One load gate.** `tools/hooks/godot-gate.sh` is the only place it is defined: the `godot` job, `tools/export.sh`, the pre-push hook and the agents' Stop hook call it.
- **Why the load gate's log is grepped.** Godot exits 0 after a script error. `tools/ci/load_all.gd` counts engine errors itself and exits 1, and `godot-gate.sh` also fails on any `SCRIPT ERROR` or `Parse Error` line in its output, as a second net in case an error reaches stdout without passing through the logger.
- **Why the import may fail.** `godot-gate.sh` runs `--import || true`: a first import can exit non-zero on harmless warnings, so it only prepares `.godot/`. The load gate after it is what proves every resource imports and loads.
- **Why the load-gate and test steps use `shell: bash`.** GitHub then runs it with `-eo pipefail`, so `… 2>&1 | tee load.log` fails when Godot fails, not only when `tee` does.
- **Required on `dev`.** Branch protection makes `gates`, `commits` and `godot` required checks on `dev`, pinned to the GitHub Actions app so no other app's status can satisfy them; `test` and `prod` require `Verify Source Branch` (`/iso-init-repo`). All three branches take pull requests only. Administrators are not bound by these rules (`enforce_admins` is off): an admin can push or merge past them, so the owner holds that line.
- **If the repository turns private.** On GitHub Free a private repository loses branch protection (the API answers 403): pull requests and required checks stop being enforced, the branch gate only annotates, and `/iso-init-repo` falls back to a local pre-push guard. Actions minutes also become metered (2,000 a month on Free). Keeping the rules on a private repository needs the Team plan.
- **Same commands as on a laptop.** The jobs call `tools/godot.sh`, `tools/test.sh` and `prek` exactly as `AGENTS.md` § Commands does; `GODOT_BIN=godot` points the wrapper at the engine `chickensoft-games/setup-godot` installed from `.godot-version`.
- **Reading a failure.** The `godot` job uploads `gdunit4-report` even when it fails: `reports/` holds gdUnit4's HTML report (open `index.html`), `load.log` the load gate's output, `test.log` the test run. A `gates` failure prints the hook's name and its diff in the job log; run `prek run --all-files` locally to reproduce it.
- **Pinning.** Every `uses:` names a full commit SHA with its tag in a comment, and every checkout sets `persist-credentials: false`; zizmor rejects anything else.

## Android

`.github/workflows/android.yml` runs on every pull request, on every push to `dev` and by hand (`workflow_dispatch`). It uploads one artifact, `alone-in-the-sky-android-dev`, holding `alone-in-the-sky-dev.apk`. A pull request from a fork is skipped: it gets no secrets, so it could not sign. The job is not a required check on `dev`.

| Piece | Value | Why |
|---|---|---|
| Engine | `.godot-version`, with export templates | the same pin as everywhere (ADR 0003) |
| Java | Temurin 17 | what Godot's Android export asks for |
| Android SDK | `platform-tools`, `build-tools;36.1.0`, `platforms;android-36` | what the 4.7.2 template builds against; Godot's export page still lists 35, and the engine source wins |
| Build | prebuilt export template, no Gradle | no plugin or store build needs Gradle yet (ADR 0017) |

Godot finds Java and the SDK through `JAVA_HOME` and `ANDROID_HOME`, which the two setup actions set. The job writes `src/app/build_info.json`, so the game can show which commit it is; on a pull request that is the branch's head commit, not the temporary merge commit GitHub builds. `tools/export.sh` runs the load gate before exporting (ADR 0013).

### The stable dev key

Godot signs a debug export with a new key on every fresh machine, and a phone refuses to install a build signed differently from the one it has. So one dev keystore lives outside the repository, and reaches CI as two repository secrets:

| Secret | Holds |
|---|---|
| `ANDROID_DEV_KEYSTORE_B64` | the keystore file, base64 |
| `ANDROID_DEV_KEYSTORE_PASSWORD` | its password, which is also the key's password (Godot needs them equal) |

The key alias is `dev`. The workflow runs `tools/export.sh dev` with `ANDROID_DEV_KEYSTORE` (the decoded file) and `ANDROID_DEV_KEYSTORE_PASSWORD`; the script hands them to Godot, which overrides the preset, whose keystore fields stay empty. Godot's own names for this say `debug` (`GODOT_ANDROID_KEYSTORE_DEBUG_*`, `--export-debug`) and cannot be renamed, so they appear only in that script.

The keystore is `~/secure/alone-in-the-sky-dev.keystore` on the owner's Mac, and its password is in the macOS Keychain under `alone-in-the-sky-dev-keystore`:

```bash
security find-generic-password -a "$USER" -s alone-in-the-sky-dev-keystore -w
```

Back up both: a new keystore means uninstalling the app from the phone once before the next install. To make them again, with the password in `KSPW` (never on a command line):

```bash
read -rs KSPW && export KSPW                 # type the new password
mkdir -p -m 700 "$HOME/secure"
security add-generic-password -U -a "$USER" -s alone-in-the-sky-dev-keystore -w   # asks again
keytool -genkeypair -keystore "$HOME/secure/alone-in-the-sky-dev.keystore" \
  -alias dev -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass:env KSPW -keypass:env KSPW -dname "CN=Alone in the Sky Dev,O=studioonfire"
base64 -i "$HOME/secure/alone-in-the-sky-dev.keystore" | gh secret set ANDROID_DEV_KEYSTORE_B64
printf '%s' "$KSPW" | gh secret set ANDROID_DEV_KEYSTORE_PASSWORD
```

### The presets

`export_presets.cfg` is committed: Godot keeps passwords in `.godot/export_credentials.cfg`, which is not.

| Preset | Package | Used by |
|---|---|---|
| `Android` | `com.studioonfire.aloneinthesky.dev` | CI and the phone |
| `Android (OpenGL check)` | `com.studioonfire.aloneinthesky.dev.gl` | by hand, once, to exercise the OpenGL path (ADR 0004); starts with `--rendering-method gl_compatibility` |

- **`.dev` suffix** (ADR 0017): a dev build and a future store build can live side by side.
- **arm64 only**: every phone in scope is 64-bit ARM, and one architecture keeps the APK small.
- **Immersive mode**: the system bars are hidden, so the Sky has the whole window (ADR 0006).
- **`VIBRATE` is the only permission**: without it `Input.vibrate_handheld()` does nothing.
- **Backup off**: until cloud save is designed (ADR 0008).
- **Left out of the APK**: every `tests/` folder, the two add-ons, `tools/` and gdUnit4's `reports/`.

### Version code

`tools/export.sh` writes `version/code` into the preset from `VERSION`, and puts the preset back afterwards: major × 1,000,000 + minor × 1,000 + patch (ADR 0019), with a floor of 1 because Android refuses 0. Minor and patch have a ceiling of 999 each. The version name stays empty, so Android shows `application/config/version`.

### APK checks

`tools/ci/check-apk.sh <apk> <package> <version-code>` runs on the APK that is about to be uploaded:

- package and version code are the expected ones;
- `minSdkVersion` is 24 (ADR 0004's OpenGL fallback allows it) and `targetSdkVersion` is 36;
- the only permission is `VIBRATE`;
- no path holds `/tests/` or `gdUnit4`;
- it is at most 60 MiB. The first one was 27 MiB; the size goes into the job summary.

To build and check on a laptop, with `GODOT_BIN`, `JAVA_HOME` and `ANDROID_HOME` set (without the two `ANDROID_DEV_*` variables the editor's own key signs it, so a phone holding a CI build refuses it):

```bash
tools/export.sh dev
tools/ci/check-apk.sh build/android/alone-in-the-sky-dev.apk com.studioonfire.aloneinthesky.dev 1
```

## iOS

There is no iOS preset and no iOS workflow (ADR 0018): Godot's templates no longer run in the Simulator, so an iPhone build needs a paid Apple Developer account. Both arrive with the account, in their own plan.

## History and gotchas

- 2026-12-10: `prek run commitlint --hook-stage commit-msg` refused to run in the working checkout with "Configuration file `.pre-commit-config.yaml` is not staged". Cause: prek reads the staged config for commit-message hooks. Fix: none needed in CI, where the checkout is clean; to try the command locally, run it in a fresh clone.
- 2026-12-10: gdUnit4's `reports/` folder was exported into the APK. Cause: Godot imports the images of the HTML report, and the preset exports all resources; git ignoring a folder does not hide it from the export. Fix: `reports/*` in the preset's `exclude_filter`.
