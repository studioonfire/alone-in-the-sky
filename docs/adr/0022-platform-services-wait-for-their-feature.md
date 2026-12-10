---
status: proposed
---

# Platform services wait for the feature that needs them (deferred)

The foundation ships no in-app purchases, ads, notifications, in-app review, analytics or crash reporting. Each is added with the feature that needs it, choosing then among the options verified on 2026-12-10 (`docs/research/2026-12-10-ci-and-addons.md` section 3): Google Play Billing (official) and godot-storekit2 or OpenIAP's godot-iap for purchases; godot-mobile-plugins' notification scheduler and in-app review; GameAnalytics for analytics; Sentry's official Godot SDK for crashes. Every native plugin brings a Gradle build on Android and must be checked for 16 KB page alignment before Google Play's 1 February 2027 deadline.

## Amended 2026-12-10 (gap review)

Audio decisions also wait, for the collaborator who will make the music: formats, sample rate, loudness, loop points, an Ambience bus, and whether the game mixes with the player's own music on iOS. Until then the buses are Master, Music and SFX, silent.
