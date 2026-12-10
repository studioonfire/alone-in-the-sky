# The game saves when the app goes to the background

On Android and iOS the operating system may kill a suspended app at any moment without telling it, so a mobile game never gets a dependable quit hook. Following Godot's "Handling quit requests" page, the lifecycle autoload writes Settings and the Save on `NOTIFICATION_APPLICATION_PAUSED`, which is the only place code can run before a kill; it also saves on `NOTIFICATION_WM_CLOSE_REQUEST` for desktop runs. The write must be fast and synchronous: iOS allows about five seconds before it kills an app that has not finished pausing. `application/config/quit_on_go_back` is `false`, so Android Back reaches the game first (ADR 0006).

Source: <https://docs.godotengine.org/en/stable/tutorials/inputs/handling_quit_requests.html>.

## Amended 2026-12-10 (gap review)

Saving only on background loses whatever happened since the last background if the game crashes. Each store therefore also saves on its own after a meaningful change, debounced to at most one write every two seconds (`request_save()`), and the background save stays as the guaranteed last write. `SceneTree.quit()` sends no notification, so when the game closes itself (Back on the bare Sky) it goes through `Lifecycle.quit()`, which saves first.
