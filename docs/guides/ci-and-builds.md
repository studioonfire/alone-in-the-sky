# CI and builds

What runs on GitHub, what each run proves, and how to read a failure. The decisions are ADR 0013 (the load gate), ADR 0014 (tests), ADR 0015 (the commit and branch gates) and ADR 0020 (Git LFS).

## Checks

`.github/workflows/ci.yml` runs on every pull request and on every push to `dev`. Its three jobs are the required checks on `dev`.

| Job | Proves | Needs |
|---|---|---|
| `gates` | every commit hook passes on every tracked file: formatter, gdlint, complexity, no suppressions, no direct time, uid sidecars, Markdown, YAML, shell, workflows, typos, secrets | the repository without LFS objects |
| `commits` (pull requests only) | every commit message in the pull request follows `.commitlintrc.yaml`; merge commits are skipped | full history |
| `godot` | every script, scene and resource loads and runs one frame without an engine error, and every gdUnit4 suite passes | the pinned Godot and the LFS objects |

- **Why `gates` skips LFS.** No hook reads the content of a binary asset, and LFS bandwidth is the scarce quota (ADR 0020): only `godot`, which imports the assets, pulls them, and it caches `.git/lfs` keyed on the list of LFS objects so an unchanged asset set costs nothing.
- **Why the load gate's log is grepped.** Godot exits 0 after a script error. `tools/ci/load_all.gd` counts engine errors itself and exits 1, and the job also fails on any `SCRIPT ERROR` or `Parse Error` line in `load.log`, as a second net in case an error reaches stdout without passing through the logger.
- **Why the import step may fail.** It runs `--import || true`: a first import can exit non-zero on harmless warnings, so it only prepares `.godot/`. The load gate after it is what proves every resource imports and loads.
- **Why the load-gate and test steps use `shell: bash`.** GitHub then runs it with `-eo pipefail`, so `… 2>&1 | tee load.log` fails when Godot fails, not only when `tee` does.
- **Same commands as on a laptop.** The jobs call `tools/godot.sh`, `tools/test.sh` and `prek` exactly as `AGENTS.md` § Commands does; `GODOT_BIN=godot` points the wrapper at the engine `chickensoft-games/setup-godot` installed from `.godot-version`.
- **Reading a failure.** The `godot` job uploads `gdunit4-report` even when it fails: `reports/` holds gdUnit4's HTML report (open `index.html`), `load.log` the load gate's output, `test.log` the test run. A `gates` failure prints the hook's name and its diff in the job log; run `prek run --all-files` locally to reproduce it.
- **Pinning.** Every `uses:` names a full commit SHA with its tag in a comment, and every checkout sets `persist-credentials: false`; zizmor rejects anything else.

## History and gotchas

- 2026-12-10: `prek run commitlint --hook-stage commit-msg` refused to run in the working checkout with "Configuration file `.pre-commit-config.yaml` is not staged". Cause: prek reads the staged config for commit-message hooks. Fix: none needed in CI, where the checkout is clean; to try the command locally, run it in a fresh clone.
