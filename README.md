# Alone in the Sky

![ci](https://github.com/studioonfire/alone-in-the-sky/actions/workflows/ci.yml/badge.svg?branch=dev) ![android](https://github.com/studioonfire/alone-in-the-sky/actions/workflows/android.yml/badge.svg?branch=dev)

A calm mobile game about travelling alone between distant planets, made with Godot.

A ship travels in real time while you keep it alive. The foundation is in place: the Sky, a Menu button, Settings and safe saves, in English and Italian. There is no gameplay yet.

## 🚀 Run

```bash
git lfs install --local && git lfs pull        # once, on a fresh clone
tools/godot.sh --headless --path . --import   # once, on a fresh clone
tools/godot.sh --path .      # play on the desktop
tools/test.sh                # tests
prek run --all-files         # every commit check
```

First time here: [getting started](docs/guides/getting-started.md).

## 🗺️ Where things are

| Path | Holds |
|---|---|
| `src/features/` | one folder per feature, with its tests |
| `src/shared/` | what more than one feature reads |
| `tools/` | the engine wrapper, tests, CI and hook scripts |
| `addons/` | vendored add-ons |
| `docs/adr/` | decisions |
| `docs/guides/` | how each layer works |

## 📚 Read next

| For | Read |
|---|---|
| the words the game uses | [`CONTEXT.md`](CONTEXT.md) |
| rules for every change, people and agents | [`AGENTS.md`](AGENTS.md) |
| where the project is going | [game lifecycle](docs/guides/game-lifecycle.md) |
| CI and the Android build | [CI and builds](docs/guides/ci-and-builds.md) |
| putting a build on a phone | [device testing](docs/guides/device-testing.md) |
