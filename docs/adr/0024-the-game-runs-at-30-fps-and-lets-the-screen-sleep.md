# The game runs at 30 fps and lets the screen sleep

Alone in the Sky is a calm, ASMR-like game that players may leave open for a long time, and Godot's defaults are built for action games: `display/window/energy_saving/keep_screen_on` is `true`, and nothing caps the frame rate. Left on a nightstand, that keeps the screen on and the GPU busy for an almost still image, draining the battery and warming the phone. The game therefore caps `application/run/max_fps` at 30 and sets `keep_screen_on` to `false`, so the phone sleeps as it would for any other app. `low_processor_mode` stays off, because the Sky is redrawn every frame (Godot's docs advise against it for games). The device test includes a 30-minute battery and temperature check. A "keep screen awake" Setting can be added later if players want to watch the ship.

## Considered Options

- **60 fps**: smoother motion, roughly double the GPU work for a scene that barely moves.
- **Screen stays awake**: fits "watching the ship" but drains the battery by default.

Source: <https://docs.godotengine.org/en/stable/classes/class_projectsettings.html> (`application/run/max_fps`, `display/window/energy_saving/keep_screen_on`).
