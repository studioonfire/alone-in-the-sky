---
status: proposed
---

# Server time is the authority for travel, and the game keeps playing offline (deferred)

Travel will run in real time, shortened by a time-compression formula so far planets are reachable, and measured against Server time so changing the phone's clock cannot cheat. The game stays playable offline from the last known Server time and Save, and the server corrects it on reconnect. Nothing of this is built in the foundation: it has no backend and no network code.

When it is built, the candidate is the allonfire API, which already has accounts, sessions and a leaderboard pattern. Before a native Godot client can use it, allonfire needs a bearer-token or JWT plugin on Better Auth (its sessions are cookie-only today), a game value in its `App` enum with sign-up opened, and a schema of the game's own. Allonfire's image service is not used for game art: it serves user photos through a resizing proxy, while Godot imports and compresses art at build time and the game must work offline.
