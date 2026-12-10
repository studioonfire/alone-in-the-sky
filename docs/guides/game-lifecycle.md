# Game lifecycle

The phases a game goes through from idea to running service, what each one produces, what ends it, and where this repository is.

| Phase | Produces | Ends when |
|---|---|---|
| Concept | the one-line pitch and the feeling to reach | the pitch is worth a prototype |
| Pre-production | words, decisions, tools, a project that builds and runs | an empty build passes the device checklist on a phone |
| Vertical slice | one small piece of the real game, finished to shipping quality | the slice is fun to leave running |
| Production | the content and systems the slice proved | every planned feature is in |
| Alpha | a complete game with rough edges | no feature is missing |
| Beta | a stable game in testers' hands | no known crash or lost Save |
| Launch | store listing, release builds, the release key | the game is public |
| Live ops | updates, support, server | the game is retired |

**Concept** is done: a lone ship travels in real time while the player keeps it alive (`CONTEXT.md`).

**Pre-production** is where this repository is: the foundation. The Sky, the Menu button, the Settings Overlay, safe saves, one Clock, the gates, CI and a dev APK. It ends when the checklist of `device-testing.md` passes on a phone.

**Vertical slice** is next: one trip, from choosing a destination to arriving, measured with the Clock (ADR 0025). It decides what the game feels like before anything is built in quantity.

**Production** adds destinations, ship care and audio on the shape the slice proved. Content is referenced by stable string IDs (ADR 0008).

**Alpha and beta** are when the `test` environment starts to matter: builds for testers, apart from the dev ones and signed with their own key, never the dev key.

**Launch** needs what the foundation leaves out: a release key, an Android App Bundle, the iOS preset and the Apple account (ADR 0018).

**Live ops** keeps it running.

Waiting for a feature to need them: Server time and offline play ([ADR 0021](../adr/0021-server-time-is-the-authority-and-the-game-plays-offline.md)), and platform services such as purchases, ads, notifications, analytics and crash reports ([ADR 0022](../adr/0022-platform-services-wait-for-their-feature.md)).

## History and gotchas

- 2026-12-10: nothing yet.
