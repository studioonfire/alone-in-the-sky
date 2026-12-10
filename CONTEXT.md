# Alone in the Sky

A calm, ASMR-like idle mobile game: a lone ship travels in real time towards a
chosen destination while the player keeps it alive. Travel time is kept by a
server and shortened by a time-compression formula, so far planets are reachable
in a reasonable time. This glossary names the things the game and its code talk
about.

## Language

### Navigation

**Sky**:
The one place the player is in: the live view of the ship, the stars and the
planets. It is shown from launch to exit and is never unloaded or paused.
_Avoid_: game screen, world, level, main menu

**Overlay**:
A near-full-window panel drawn over the Sky, such as Settings. It closes from
its close button, from Back, or from a tap on the Sky around it. The Sky keeps
running under it but takes no input while it is open.
_Avoid_: popup, modal, dialog, sheet, screen, page

**Menu button**:
The single control shown on the Sky. Tapping it reveals the Overlay buttons
along the window's edges and corners; tapping it again, or tapping the Sky,
hides them, so the Sky keeps the whole window.
_Avoid_: hamburger, FAB, HUD

**Overlay button**:
A button revealed by the Menu button that opens one Overlay.
_Avoid_: menu item, shortcut

**Back**:
The platform's own request to leave: the Android back gesture or button, or
Escape on desktop. The game draws no back button. Back closes the open Overlay,
else hides the revealed Overlay buttons, else is left to the platform, which
closes the game.
_Avoid_: cancel, return

### Player data

**Settings**:
The player's choices about how the game behaves on this device: volumes,
language, haptics. Kept on the device, never synced.
_Avoid_: options, preferences, config

**Save**:
The player's progress, stored on the device and, later, reconciled with the
server. Settings are not part of it.
_Avoid_: savegame, profile, progress file

### Time

**Server time**:
The clock travel is measured against. The device may run ahead offline from the
last known Server time, and the server corrects it on reconnect; the phone's own
clock is never trusted.
_Avoid_: device time, local time, real time
