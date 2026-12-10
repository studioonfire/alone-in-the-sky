# Node lifecycle

The order in which Godot calls a node's methods, shown on this game's own scenes. Read it before writing `_ready`, `@onready` or a signal connection. The app-level path (launch, background, resume) is in `app-lifecycle.md`.

## Order

```text
_init            the script's constructor; no children, no tree, @export values not set yet
@export values   set from the .tscn after _init
_enter_tree      top-down: Sky, then Background, Title, MenuButtons, ...
@onready values  resolved just before each node's _ready
_ready           bottom-up, once: children first, so MenuButtons is ready before Sky
_process         every frame while in the tree (30 fps cap: application/run/max_fps)
_exit_tree       when removed or freed; queue_free() frees at the end of the frame
```

## In this game

- **Autoloads first.** `Clock`, `Settings`, `Save`, `Lifecycle` and `DebugInfo` live under `/root` and are ready before the main scene (`src/features/sky/sky.tscn`) enters the tree, so any scene may use them in `_ready`.
- **Children before parents.** `Sky._ready` connects to `%MenuButtons` and `%OverlayHost`; it can, because both ran their own `_ready` first. A parent never needs to wait a frame for its children.
- **`_init` builds, `_ready` wires.** `SaveStore` and `SettingsStore` create their debounce `Timer` in `_init` (no tree needed) and read their files in `_ready`. `OverlayHost` sets its anchors in `_init`, since it is created from code in tests.
- **Calling down, signalling up.** A parent calls its children (`Sky` calls `OverlayHost.open()` and `MenuButtons.hide_buttons()`); a child tells its parent through a signal (`MenuButtons.overlay_requested`, `Overlay.closed`). An autoload talks to scenes only through signals (`Lifecycle.back_requested`).
- **Translations.** A node that shows text sets it in `_retranslate()`, called from `_ready()` and from `_notification(NOTIFICATION_TRANSLATION_CHANGED)` guarded by `is_node_ready()`: the notification can arrive before `_ready`, when `@onready` values are still null.
- **Freeing.** `Overlay.close()` emits `closed` and calls `queue_free()`; the node stays valid until the end of the frame, so a second `close()` in the same frame is ignored because `is_queued_for_deletion()` is already true, not by a flag of its own (`gdscript-style.md`).

See Godot's [Godot notifications](https://docs.godotengine.org/en/stable/tutorials/best_practices/godot_notifications.html) and [Using SceneTree](https://docs.godotengine.org/en/stable/tutorials/scripting/scene_tree.html).

## History and gotchas

- 2026-12-10: a probe script that called `MenuButtons.toggle()` right after `root.add_child()` inside `SceneTree._initialize()` found `@onready` values null. Cause: during `_initialize` the root is not in the tree yet, so `_ready` runs later and then hides the buttons again. Fix: await one `process_frame` before calling into a scene added from `_initialize`.
