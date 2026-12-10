# The Sky is the only screen; everything else is an Overlay over it

The game opens straight into the Sky and stays there: no main menu, no pause, no screen changes. Travel runs in real time against Server time, so there is nothing to pause, and an ASMR-like game gives the ship, the stars and the planets the whole window. The Sky shows one Menu button that reveals Overlay buttons along the window's edges; each opens a near-full-window Overlay (Settings first) that closes from its close button, Back, or a tap on the Sky around it. The game draws no back button: Back closes the open Overlay, else hides the revealed Overlay buttons, else the game quits as the platform would. Words are defined in `CONTEXT.md`.

## Considered Options

- **Screens with a main menu, pause and a navigator history**: the usual template shape; it unloads the Sky to show Settings, which the owner rejected.
- **A bottom sheet or a permanent tab bar**: the sheet hides less of the Sky, the tab bar is one tap to anything, but both take window space the Sky should keep.

## Consequences

- No game state may live in an Overlay; Overlays only show and edit what the autoloads own.
- The Sky is the main scene; there is no boot scene, because autoloads run before it.
