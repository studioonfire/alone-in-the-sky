# The window is square-based, stretches to fill, and follows the device's rotation

Portrait or landscape is not decided yet, so the game works in both until a later ADR locks one. Following the official multiple-resolutions guide: base viewport 720x720 (a square gives the same scale factor in both orientations), stretch mode `canvas_items`, aspect `expand`, and `display/window/handheld/orientation` = `sensor` (6). Every Overlay and button is laid out with containers and anchors, never fixed positions, and a shared `SafeAreaContainer` re-applies `DisplayServer.get_display_safe_area()` on every size change so notches and cutouts never cover a control.

## Consequences

- Locking an orientation later is one setting plus a check of each Overlay.
- Godot marks Android exports as games (`appCategory="game"`), which exempts them from Android 16's large-screen orientation override; tablets and foldables are still checked, once per foundation on a tablet-size Android emulator.

Source: <https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html>.
