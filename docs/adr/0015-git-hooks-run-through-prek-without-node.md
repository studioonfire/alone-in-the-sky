# Git hooks run through prek, without Node

Every gate a person or an agent can run locally lives in one `.pre-commit-config.yaml`, run by prek: a single Rust binary that installs and pins each hook's own toolchain, so the repository needs no `package.json`. The same file runs in CI with `prek run --all-files`. It holds: the GDScript formatter, gdlint and the complexity cap; bans on suppressions, signing material (`*.keystore`, `*.jks`, `*.p12`, `*.mobileprovision`, `*.apk`, `*.aab`, `*.ipa`, `export_credentials.cfg`) and Godot scripts missing their `.uid` file; editorconfig-checker, typos, rumdl, shellcheck, actionlint, zizmor, yamllint and gitleaks; and commitlint on commit messages with the conventional rules the other repositories use.

## Considered Options

- **husky + commitlint** (the house style elsewhere): needs Node and an npm install in a repository that has no JavaScript.
- **lefthook**: closest to husky, but leaves installing every linter to each machine, so versions drift.
- **pre-commit** (Python): same config file, slower; kept as the fallback runner.

Source: <https://github.com/j178/prek>.

## Amended 2026-12-10 (gap review)

- A **pre-push** stage runs what local commits cannot: import, the load gate (ADR 0013) and `tools/test.sh`, so a type error never first appears in CI.
- A hook fails when `project.godot`'s `config/features` names a Godot minor other than `.godot-version`'s, which catches an editor of another version silently upgrading the project.
- A hook bans direct time reads outside the Clock (ADR 0025).
- CI also lints every commit message of a pull request, so a contributor without hooks cannot skip commitlint.
- Files that `/iso-init-repo` generates are not hand-edited (it may regenerate them); if they fail a strict linter they are excluded from that linter by path, with a comment.
