# App lifecycle

What happens from the moment the player taps the icon to the moment the OS takes the app away, and which file handles each step. The decisions are ADR 0006 (one Sky, Overlays on top, nothing pauses the tree) and ADR 0007 (when the game saves, how it quits).

## The path

```text
tap icon
  -> boot splash (project.godot: application/boot_splash)
  -> autoloads, in registration order: Clock, Settings, Save, Lifecycle, DebugInfo
       all are created first, then each joins /root and runs _ready, in that order
  -> main scene: features/sky/sky.tscn
  -> foreground: the Sky runs, Overlays open and close on top of it
  -> focus out: a system dialog or the notification shade covers the app; nothing is saved
  -> background (APPLICATION_PAUSED): Lifecycle saves everything
  -> resume (APPLICATION_RESUMED): Settings re-applies volumes and the language
  -> killed by the OS without notice: the last background save is what the player gets
```

## Each step

- **Launch.** Godot shows the boot splash, creates every autoload under `/root` in the order of `project.godot` `[autoload]`, then loads the main scene. `Settings` (`features/settings/settings_store.gd`) and `Save` (`features/save/save_store.gd`) read their files in `_ready`; `Lifecycle` (`features/lifecycle/app_lifecycle.gd`) registers both stores' `flush()` as savers in its `_ready`; keeping it after them means both have loaded their files before anything can save.
- **Foreground.** The game runs at the 30 fps cap (`application/run/max_fps`). Settings changes and Save changes call `request_save()`, which writes at most once every two seconds (`PersistentStore.SAVE_DELAY_SEC`, `shared/utils/persistent_store.gd`); the debounce exists so a slider drag does not write a file per frame.
- **Focus out.** `NOTIFICATION_APPLICATION_FOCUS_OUT` arrives when something covers the app without sending it to the background. Nothing is saved: the app is still alive, and the background step follows if the player leaves.
- **Background.** `NOTIFICATION_APPLICATION_PAUSED` is the one save the OS guarantees time for. `Lifecycle.save_all()` runs every saver in order. Each is a store's `PersistentStore.flush()`, which logs a failed write itself, so one failure never stops the rest. iOS gives about five seconds before suspending the process; Android gives no fixed budget but may kill a background process at any time.
- **Kill without notice.** The OS can end a background process with no further callback, and the player can swipe the app away. The atomic write (`shared/utils/atomic_file.gd`: `.tmp`, then `.bak`, then rename) means the file on disk is always the last complete save; a leftover `.tmp` is ignored on the next launch.
- **Resume.** `NOTIFICATION_APPLICATION_RESUMED` reaches `Settings`, which calls `apply()` again: a system language changed while the app was in the background takes effect when the saved choice is "System".
- **Back.** Android's Back button arrives as `NOTIFICATION_WM_GO_BACK_REQUEST` (`application/config/quit_on_go_back=false` stops Godot quitting on its own); Escape on desktop arrives as the `ui_cancel` action in `_unhandled_input`. Both become `Lifecycle.back_requested`. The Sky handles it: close the open Overlay, else hide the revealed Overlay buttons, else quit.
- **Quitting.** The game quits itself only through `Lifecycle.quit()`, which sends `NOTIFICATION_WM_CLOSE_REQUEST` to every node (so everything saves, as when the window closes) and then calls `get_tree().quit()`. Closing the desktop window sends `NOTIFICATION_WM_CLOSE_REQUEST`, which saves too. iOS apps never quit themselves.

See Godot's [Handling quit requests](https://docs.godotengine.org/en/stable/tutorials/inputs/handling_quit_requests.html) and the [notifications reference](https://docs.godotengine.org/en/stable/classes/class_mainloop.html#constants) for the engine side.

## History and gotchas

- 2026-12-10: a Save written by a newer game version logged `Lifecycle: save_to_disk failed (Unavailable)` on every background save, and `write failed` on every debounced save. Cause: the Save is read-only then and refuses to write (ADR 0008), and the two save paths each judged the error code themselves. Fix: `PersistentStore.flush()` is the one place that judges it; `ERR_UNAVAILABLE` means "chose not to write" and is not logged.
