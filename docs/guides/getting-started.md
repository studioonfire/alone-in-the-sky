# Getting started

For someone new to the repository. Two paths: **full**, to work on the code and builds, and **music only**, to add audio.

Words used everywhere are in `CONTEXT.md`.

## Full

1. Clone onto a case-sensitive disk, never onto exFAT (`tooling.md` § Home).

2. Install the tools and set the environment (`tooling.md` § Install).

3. Fetch the binary files and install the hooks:

   ```bash
   git lfs install --local && git lfs pull
   prek install --hook-type pre-commit --hook-type commit-msg --hook-type pre-push
   ```

4. Run the game, then the gates:

   ```bash
   tools/godot.sh --headless --path . --import   # once, on a fresh clone
   tools/godot.sh --path .
   prek run --all-files
   prek run --all-files --hook-stage pre-push
   ```

5. Before writing code, read `AGENTS.md`: it names the guide for each area.

## Music only

1. Install Godot (the version in `.godot-version`), `git-lfs` and a git client. Nothing else.
2. Clone, then `git lfs install --local && git lfs pull`.
3. Put audio where the feature that plays it lives, in its `assets/` folder; audio more than one feature plays goes in `src/shared/assets/` (`layout.md`).
4. Commit only game-ready files, OGG or WAV (ADR 0020). Project files, stems and takes stay outside the repository.

The game has three audio buses, `Master`, `Music` and `SFX`, and plays nothing yet. Formats, loudness and loop points are decided when the first track arrives (ADR 0022).

## How a change reaches `dev`

1. Work on a branch cut from `dev`, one per change: `feat/…`, `fix/…`.
2. Commit with a Conventional Commits message; the hooks and CI check it.
3. Push and open a pull request against `dev`. Nothing is pushed to `dev`, `test` or `prod` directly.
4. The checks must pass (`ci-and-builds.md`), then the pull request is merged with a merge commit.

## History and gotchas

- 2026-12-10: nothing yet.
