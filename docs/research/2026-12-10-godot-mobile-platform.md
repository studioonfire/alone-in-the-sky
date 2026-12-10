# Godot 4 mobile platform research: infrastructure decisions (verified 2026-12-10)

Scope: a new, empty Godot 4 project in GDScript for Android and iOS, with both orientations supported.
Sources: official pages only. These are docs.godotengine.org/en/stable (which currently serves **4.7** docs), godotengine.org, developer.android.com, and developer.apple.com.
Where the docs were silent, I read the engine source at the `4.7.2-stable` tag on github.com/godotengine/godot, which is the official repository. Those findings are marked **[source]**.
Anything I could not verify is marked **UNVERIFIED**.

---

## 1. Godot version, release status, support policy

### Answer

- **Latest stable is Godot 4.7.2-stable, released 18 August 2026.** 4.7-stable came out 18 June 2026 and 4.7.1 on 14 July 2026. No 4.7.3 or 4.6.4 exists yet.
- **Next release is 4.8.** It reached **4.8-rc3 on 8 December 2026**, described as "leading up to the imminent stable release". No date is given. The release policy estimates 4.8 for "Q4 2026".
- **Support table** (from docs/about/release_policy):
  - 4.7 and 4.6 have **full support**: "Receives fixes for bugs and security issues, as well as patches that enable platform support."
  - 4.5 has **partial support**: "Receives fixes for security and platform support issues only."
  - 4.4 and older are **end of life**.
  - The 3.6 branch has full support. 3.7 is in beta with no ETA.

### Recommendation

- Pin **4.7.2-stable** exactly, in one place: a version file plus CI, with export templates of the same version.
- Plan a deliberate minor upgrade to **4.8.x** soon after 4.8-stable ships, ideally at 4.8.1, while the project is still small.
- Always take patch releases. The docs say they matter especially for mobile.
- Don't start on an RC.

### URLs and quotes

- <https://godotengine.org/download/archive/> lists 4.7.2-stable as "18 August 2026" and 4.8-rc3 as "8 December 2026".
- <https://godotengine.org/article/maintenance-release-godot-4-7-2/> says: "We encourage all users to upgrade to 4.7.2."
- <https://godotengine.org/article/release-candidate-godot-4-8-rc-3/> says: "leading up to the imminent stable release".
- <https://docs.godotengine.org/en/stable/about/release_policy.html> says:
  - "Stable branches are supported at least until the next stable branch is released"
  - "In a given minor release series, only the latest patch release receives support."
  - "The general recommendation is to upgrade your project to follow new patch releases ... This ensures you get bug fixes, security updates and platform support updates (which is especially important for mobile platforms)."

---

## 2. Renderer: Mobile vs Compatibility (2D drawn over 3D)

### Answer

- **Defaults.** The default is `rendering/renderer/rendering_method.mobile = "mobile"`.
  - Android uses `rendering_device/driver.android = "vulkan"`, and that is the only option.
  - iOS uses `rendering_device/driver.ios = "metal"`, with MoltenVK/Vulkan as an optional alternative.
- **Official guidance:**
  - Choose **Mobile** for "newer mobile devices" and 3D with advanced features.
  - Choose **Compatibility** for "older mobile devices", for "a 2D game, or a 3D game which does not need advanced rendering features", or when you "want the best performance possible on all devices".
  - The comparison table says that for 2D games, "Compatibility is usually good enough for 2D".
  - Forward+ on mobile is "Supported, but poorly optimized".
- **Hardware minimums for exported projects** (system requirements page):
  - Mobile renderer: Android 9.0 with Vulkan 1.0, or iOS 16.0 on Metal (A12 or newer).
  - Compatibility renderer: Android 7.0 with OpenGL ES 3.0, or an Apple A7.
- **iOS Metal status.**
  - Metal is the default iOS driver.
  - The exporter rejects Metal with `min_ios_version` below 14 ("Metal renderer require iOS 14+.") **[source]**. The system-requirements page lists iOS 16.0 for Metal.
  - **The iOS Simulator only supports Compatibility.**
- **Android Vulkan fallback.**
  - `rendering/rendering_device/fallback_to_opengl3 = true` by default. The note says "implemented on Windows, Android, macOS, iOS, and Linux/X11".
  - When the RenderingDevice backend is unsupported, the engine falls back to Compatibility.
  - Its description text mentions Forward+, but the renderers page applies it to "Forward+ or Mobile".
- 4.7 release notes say the Vulkan Mobile renderer "matches or even outperforms our Compatibility renderer in a number of benchmarks". That claim is in the XR/foveation context.

### Recommendation

- For 2D drawn over 3D, the decisive questions are which 3D features you need and how low-end your device floor is.
- **Default: Mobile renderer, with `fallback_to_opengl3 = true` left on.** Test the Compatibility fallback path on a low-end device, because both visual paths must look acceptable.
- Choose Compatibility only if the 3D is simple and you want the widest reach, down to Android 7 devices without Vulkan. Make that call early, because switching between Compatibility and Mobile "will require fewer adjustments" only between Mobile and Forward+.
- Use a physical iOS device for Metal testing. The simulator only runs Compatibility.

### URLs and quotes

- <https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html> says:
  - "Choose Compatibility if: You are developing for older mobile devices ... You are developing a 2D game, or a 3D game which does not need advanced rendering features."
  - "Since Godot 4.4, when using Forward+ or Mobile, if Vulkan is not supported, the engine will fall back to Direct3D 12 and vice versa. If the attempted fallback driver is not supported either, the engine will then fall back to Compatibility when the RenderingDevice backend is not supported."
- <https://docs.godotengine.org/en/stable/classes/class_projectsettings.html> has these entries:
  - `driver.ios = "metal"`: "metal (default), Metal from native drivers. vulkan, Vulkan over Metal via MoltenVK."
  - `driver.android = "vulkan"`: "Only one option is supported: vulkan".
  - `fallback_to_opengl3 = true`.
- <https://docs.godotengine.org/en/stable/about/system_requirements.html> says: "For native exports: Android 7.0 (Compatibility), Android 9.0 (Forward+/Mobile), iOS 12.0 (Forward+/Mobile, Vulkan), iOS 16.0 (Forward+/Mobile, Metal)".
- <https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html> says: "The iOS simulator only supports the Compatibility renderer."

---

## 3. Android export, end of 2026

### Answer

- **Play target API.**
  - Since 31 Aug 2026, new apps and updates must target **API 36 (Android 16)**. An extension to 1 Nov 2026 was available.
  - Existing apps must target 35 or higher to stay visible to new users on newer OS versions.
  - Godot 4.7.2 defaults to **targetSdk 36, compileSdk 36, buildTools 36.1.0, NDK 29.0.14206865** **[source: config.gradle, export_plugin.cpp `DEFAULT_TARGET_SDK_VERSION = 36`]**.
- **Min SDK.**
  - The Godot library minimum is **24**: "Min SDK cannot be lower than 24, which is the version needed by the Godot library" **[source]**.
  - When the project uses the Mobile renderer with Vulkan, the Gradle export defaults minSdk to **29** (`VULKAN_MIN_SDK_VERSION`). Going below 29 is only allowed while `fallback_to_opengl3` is on **[source]**.
  - Changing min or target SDK requires a Gradle build.
- **16 KB page size.**
  - Play requires apps targeting 35 or higher to support 16 KB pages on 64-bit devices. "Starting February 1, 2027, if your app updates don't support 16 KB memory page sizes, you won't be able to release these updates."
  - Godot 4.5 release notes say "Godot 4.5 supports this feature out of the box". 4.7.2 is newer and its NDK is r29. NDK r28 or later aligns by default.
  - Third-party native plugins (GDExtension or .so files) must be checked separately.
- **Gradle build vs prebuilt template.** AAB requires Gradle: "Export AAB is only valid when Use Gradle Build is enabled" **[source]**. Gradle also enables min/target SDK overrides, the splash/theme options and v2 plugins.
- **AAB vs APK.** "All new apps uploaded to Google Play after August 2021 must be an AAB." Use APK for local and sideload testing.
- **Keystore from environment variables** (these override preset values during export):
  - `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `GODOT_ANDROID_KEYSTORE_DEBUG_USER`, `GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD`
  - `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`
  - `GODOT_SCRIPT_ENCRYPTION_KEY`
  - Caveat: "the keystore password and the key password currently have to be the same."
- **Android plugin v2 system.**
  - v1 (`.gdap`) is deprecated since 4.2.
  - A v2 plugin is an Android library (AAR) that depends on `org.godotengine:godot` from Maven Central. It is packaged as an `EditorExportPlugin` (editor plugin) and uses manifest meta-data `org.godotengine.plugin.v2.[PluginName]`.
  - It can include JNI and GDExtension. It requires Gradle builds.
- **Toolchain docs vs source.** The export docs list JDK 17, SDK Platform 35, Build-Tools 35.0.1 and NDK r28b. The 4.7.2 Gradle template actually uses compile/target 36, buildTools 36.1.0 and NDK 29.0.14206865 **[source]**. The doc page appears to lag, so install what the template uses.
- **Defaults worth knowing [source]:**
  - `package/app_category` defaults to Game, and the template sets `appCategory="game"` and `isGame="true"`.
  - `user_data_backup/allow` defaults to false.
  - `screen/immersive_mode` defaults to true and `screen/edge_to_edge` to false.

### Recommendation

- Turn on Gradle build. Export **AAB** for Play and **APK** for QA.
- Leave target SDK at the default 36 so it tracks the engine.
- Set minSdk deliberately:
  - 29 for Vulkan only.
  - 24 if you keep the OpenGL fallback and test it.
- Inject signing only through the `GODOT_ANDROID_KEYSTORE_RELEASE_*` variables in CI. Never commit the keystore or passwords.
- Add a CI gate that runs `zipalign -c -P 16 -v 4` on the APK built from the AAB, or `bundletool dump config | grep alignment`, to catch non-16 KB plugin libraries before the 1 Feb 2027 enforcement date.
- Use v2 plugins only.

### URLs and quotes

- <https://developer.android.com/google/play/requirements/target-sdk> says: "Starting August 31 2026: New apps and app updates must target Android 16 (API level 36) or higher to be submitted to Google Play".
- <https://developer.android.com/guide/practices/page-sizes> says:
  - "all apps targeting Android 15 (API level 35) and higher must support 16 KB memory page sizes on 64-bit devices on Google Play. Starting February 1, 2027, if your app updates don't support 16 KB memory page sizes, you won't be able to release these updates."
  - "NDK version r28 and higher compile 16 KB-aligned by default."
- <https://godotengine.org/releases/4.5/> says: "Godot 4.5 supports this feature out of the box." Also: ".NET 9 (or higher) is required for 16KB page support" (does not affect GDScript).
- <https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html> covers the AAB quote, the environment variable table and the same-password caveat. It also says: "You can use the following environment variables to set export options outside of the editor. During the export process, these override the values that you set in the export menu."
- <https://docs.godotengine.org/en/stable/tutorials/export/android_gradle_build.html> says: "Export an AAB file for Google Play."
- <https://docs.godotengine.org/en/stable/classes/class_editorexportplatformandroid.html> covers `gradle_build/min_sdk`, `target_sdk`, `export_format` and `screen/edge_to_edge`.
- <https://docs.godotengine.org/en/stable/tutorials/platform/android/android_plugin.html> says: "Starting in Godot 4.2, Android plugins built on the v1 architecture are now deprecated. Instead, Godot 4.2 introduces a new Version 2 (v2) architecture".
- Source: <https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/app/config.gradle> and <https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/export/export_plugin.cpp> (lines 303–305, 2140, 3878–3880).

---

## 4. iOS export

### Answer

- **How export works.** Godot exports an **Xcode project** from macOS with Xcode installed. With `application/export_project_only = false` it also builds an XCArchive and .ipa. Set it to true for Fastlane or other pipelines.
  - The App Store Team ID (10 characters) and bundle identifier are required.
  - "The iOS simulator only supports the Compatibility renderer."

- **Apple SDK and Xcode requirements.**
  - **Since 28 April 2026**, uploads "must be built with Xcode 26 or later using an SDK for iOS 26".
  - **From April 2027**: "built with the iOS & iPadOS 27 SDK or later, and target iOS 15 or later".
  - Since 9 Sep 2026, apps must target iOS 13 or later.

- **Xcode version Godot needs.** **UNVERIFIED in the docs.** The Godot docs name no Xcode version. Godot 4.7.2's official iOS templates are built on GitHub's `macos-26` runner **[source: .github/workflows/ios_builds.yml]**. In practice you need Xcode 26 or later, because Apple requires it anyway.

- **Minimum iOS.** `application/min_ios_version` defaults to **15.0** **[source: platform/ios/export/export_plugin.h `get_minimum_deployment_target() return "15.0"`]**. The docs' system requirements page says iOS 16.0 for Metal. A 15.0 floor already meets Apple's April 2027 "target iOS 15 or later" rule.

- **Signing options.** These are `application/code_sign_identity_debug/release` (default "Apple Development" / "Apple Distribution"), `provisioning_profile_uuid_*`, `provisioning_profile_specifier_*` and `export_method_*` (app-store, development, ad-hoc, enterprise). Automatic signing is used unless a UUID or specifier is set.

- **Signing environment variables.** The class reference and source use:
  - `GODOT_APPLE_PLATFORM_PROVISIONING_PROFILE_UUID_DEBUG` / `_RELEASE`
  - `GODOT_APPLE_PLATFORM_PROFILE_SPECIFIER_DEBUG` / `_RELEASE`

  Two problems with these:
  - The tutorial page still lists the old names `GODOT_IOS_PROVISIONING_PROFILE_UUID_*`, so it is stale.

  - **Bug [source, 4.7.2 and master]:** the release profile UUID is read from the **DEBUG** variable:

    ```text
    release_provisioning_profile_uuid = p_preset->get_or_env("application/provisioning_profile_uuid_release", ENV_APPLE_PLATFORM_PROFILE_UUID_DEBUG)
    ```

    Use `GODOT_APPLE_PLATFORM_PROFILE_SPECIFIER_RELEASE` in CI instead; that one is read correctly.

- **Privacy manifest.** Godot **generates `PrivacyInfo.xcprivacy`** from `privacy/*` export options:
  - required-reason APIs: `file_timestamp`, `system_boot_time`, `disk_space`, `active_keyboard` and `user_defaults` access reasons
  - `privacy/tracking_enabled` and tracking domains
  - `privacy/collected_data/<type>/{collected, linked_to_user, used_for_tracking, collection_purposes}`

  This is confirmed in the class reference and in the source (`NSPrivacyAccessedAPICategory*` table, `files_to_parse.insert("PrivacyInfo.xcprivacy")`). Plugins must ship their own manifests.

### Recommendation

- Use Xcode 26 or later now, and plan Xcode 27 / iOS 27 SDK by April 2027.
- Keep min iOS at 15.0, or raise it to 16.0 to match the documented Metal floor.
- Build in CI with `godot --headless --export-release "iOS" <path>` on a macOS runner, with `export_project_only=true` followed by `xcodebuild`/Fastlane. Alternatively let Godot build the .ipa.
- Fill in the `privacy/*` options truthfully. They feed both the privacy manifest and your App Store privacy label.
- Use profile *specifier* environment variables rather than UUID variables until the bug is fixed.

### URLs and quotes

- <https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html> says: "You must export for iOS from a computer running macOS with Xcode installed." and "The App Store Team ID and (Bundle) Identifier options in the Application category are required."
- <https://docs.godotengine.org/en/stable/classes/class_editorexportplatformios.html> covers:
  - `export_project_only`: "If true, exports iOS project files without building an XCArchive or .ipa file ... When combining Godot with Fastlane or other build pipelines, you may want to set this to true."
  - `privacy/tracking_enabled`: "Indicates whether your app uses data for tracking. See Privacy manifest files."
  - `provisioning_profile_specifier_debug`: "Can be overridden with the environment variable GODOT_APPLE_PLATFORM_PROFILE_SPECIFIER_DEBUG."
- <https://developer.apple.com/news/upcoming-requirements/> says: "Apps uploaded to App Store Connect must be built with Xcode 26 or later using an SDK for iOS 26, iPadOS 26, tvOS 26, visionOS 26, or watchOS 26." (since April 28, 2026)
- <https://developer.apple.com/app-store/submitting/> says: "Starting April 2027 ... iOS and iPadOS apps must be built with the iOS & iPadOS 27 SDK or later, and target iOS 15 or later".
- Source:
  - <https://github.com/godotengine/godot/blob/4.7.2-stable/platform/ios/export/export_plugin.h>
  - <https://github.com/godotengine/godot/blob/4.7.2-stable/editor/export/editor_export_platform_apple_embedded.h> (env vars and the bug)
  - <https://github.com/godotengine/godot/blob/4.7.2-stable/editor/export/editor_export_platform_apple_embedded.cpp> (privacy manifest)

---

## 5. App lifecycle on mobile and the node lifecycle

### Answer

- **`NOTIFICATION_APPLICATION_PAUSED` (2015) and `NOTIFICATION_APPLICATION_RESUMED` (2014)** are "Specific to the Android and iOS platforms". On iOS you have about 5 seconds in PAUSED.
- **`NOTIFICATION_APPLICATION_FOCUS_IN` (2016) and `FOCUS_OUT` (2017)** are "Implemented on desktop and mobile platforms".
- **`NOTIFICATION_WM_CLOSE_REQUEST` (1006)** is "Implemented on desktop platforms". There is **no mobile equivalent**.
- **`NOTIFICATION_WM_GO_BACK_REQUEST` (1007)** is "Implemented only on Android".
  - `application/config/quit_on_go_back = true` by default: "the application quits automatically when navigating back".
  - Godot routes back presses through AndroidX `onBackPressedDispatcher` **[source: GodotActivity.kt]**. That is the API Android 16's predictive-back change expects.
- **`application/config/auto_accept_quit = true`** by default. Use `SceneTree.set_auto_accept_quit(false)` for custom quit flows on desktop.
- **`NOTIFICATION_OS_MEMORY_WARNING` (2009)** is iOS only.
- **Do this on pause:** save. The docs say the paused notification is "the only place that you can run code prior to quitting", because the OS can kill a suspended app at any time.
- **Node lifecycle:**
  - `_init()` runs when the object is created, before tree entry.
  - `_enter_tree()` runs top-down (pre-order).
  - `_ready()` runs bottom-up (post-order): a parent's `_ready` runs after all its children's, and only once.
  - `_process(delta)` runs every frame and `_physics_process(delta)` every physics tick, both in tree order and adjustable with `process_priority`.
  - `_exit_tree()` runs on removal.
  - Exported Inspector values are assigned after `_init()`.
- **SceneTree** is the default `MainLoop` implementation and owns the root Viewport.

### Recommendation

- Put one autoload, such as `AppLifecycle`, in charge of:
  - saving synchronously, quickly and atomically on `NOTIFICATION_APPLICATION_PAUSED`, staying well under 5 seconds on iOS;
  - pausing audio and gameplay on `FOCUS_OUT` or `PAUSED` and resuming on `RESUMED`;
  - handling `NOTIFICATION_WM_GO_BACK_REQUEST` with `quit_on_go_back = false`, so the back button can close menus instead of killing the game.
- Never rely on a quit hook on mobile.

### URLs and quotes

- <https://docs.godotengine.org/en/stable/tutorials/inputs/handling_quit_requests.html> says:
  - "There is no direct equivalent to NOTIFICATION_WM_CLOSE_REQUEST on mobile platforms. Due to the nature of mobile operating systems, the only place that you can run code prior to quitting is when the app is being suspended to the background. On both Android and iOS, the app can be killed while suspended at any time by either the user or the OS. A way to plan ahead for this possibility is to utilize NOTIFICATION_APPLICATION_PAUSED in order to perform any needed actions as the app is being suspended."
  - "On iOS, you only have approximately 5 seconds to finish a task started by this signal. If you go over this allotment, iOS will kill the app instead of pausing it."
  - "On Android, pressing the Back button will exit the application if Application > Config > Quit On Go Back is checked in the Project Settings (which is the default). This will fire NOTIFICATION_WM_GO_BACK_REQUEST."
- <https://docs.godotengine.org/en/stable/classes/class_node.html> has the notification constants above.
- <https://docs.godotengine.org/en/stable/classes/class_mainloop.html> covers APPLICATION_* and OS_MEMORY_WARNING.
- <https://docs.godotengine.org/en/stable/tutorials/scripting/scene_tree.html> says: "each parent node has its _ready() function called only after all its child nodes have their _ready() functions called ... post-order traversal." It also says "The scene system provides its own main loop to OS, SceneTree."
- <https://docs.godotengine.org/en/stable/tutorials/best_practices/godot_notifications.html> says: "_init() triggers before _enter_tree() or _ready(), but after a script creates and initializes its properties."
- <https://docs.godotengine.org/en/stable/tutorials/scripting/idle_and_physics_processing.html> covers `_process` and `_physics_process`.
- <https://docs.godotengine.org/en/stable/classes/class_projectsettings.html> says `quit_on_go_back`: "If true, the application quits automatically when navigating back (e.g. using the system "Back" button on Android)." It also says `auto_accept_quit`: "If true, the application automatically accepts quitting requests."

---

## 6. Multiple resolutions and orientation (portrait and landscape)

### Answer

- **Stretch settings.** Recommended mobile settings are stretch mode **`canvas_items`** and aspect **`expand`**. These are also the defaults for projects created in Godot 4.7 or later.
- **Base resolution for both orientations.** For both orientations the docs say to use a **square base resolution**, for example 720×720 for a 1280×720 design. Set **Orientation = sensor**. Raise the default theme scale to 1.5–2.0 for readability.
- **`display/window/handheld/orientation`** takes `ScreenOrientation` values:
  - 0 `LANDSCAPE` (default)
  - 1 `PORTRAIT`
  - 2 `REVERSE_LANDSCAPE`
  - 3 `REVERSE_PORTRAIT`
  - 4 `SENSOR_LANDSCAPE`
  - 5 `SENSOR_PORTRAIT`
  - 6 `SENSOR`
- **Safe area APIs.**
  - `DisplayServer.get_display_safe_area()` is implemented on Android and iOS.
  - `DisplayServer.get_display_cutouts()` is **Android only**.
- **Android edge-to-edge.**
  - Godot export options are `screen/immersive_mode` (default true; hides the bars) and `screen/edge_to_edge` (default false; translucent bars with content behind them, added in 4.5).
  - Android 15 enforced edge-to-edge for apps targeting 35. Android 16 removes the opt-out when targeting 36.
  - Android 16 ignores orientation, resizability and aspect-ratio locks on screens of at least sw600dp. **Games are exempt via `android:appCategory`**, and Godot sets `appCategory="game"` by default **[source]**.

### Recommendation

- Use a square base size (for example 1080×1080 or 720×720), `canvas_items` + `expand`, orientation `sensor` (6), and anchored Control layouts.
- On every resize or orientation change, recompute a root `MarginContainer` from `get_display_safe_area()` (converted to viewport coordinates).
- Keep immersive mode for gameplay, and still apply safe-area margins for notches and cutouts.
- Keep the `game` app category so the Android 16 large-screen exemption applies. Even so, test on tablets and foldables, because Android says the exemption cannot be relied on when targeting 37.

### URLs and quotes

- <https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html> says:
  - "To support both portrait and landscape mode with a similar automatically determined scale factor, set your project's base resolution to be a square (1:1 aspect ratio) instead of a rectangle ... remember to set Display > Window > Handheld > Orientation to sensor."
  - "Set the stretch mode to canvas_items. Set the stretch aspect to expand. This allows for supporting multiple aspect ratios and makes better use of tall smartphone displays."
- <https://docs.godotengine.org/en/stable/classes/class_projectsettings.html> says of `expand`: "This is the default for projects created starting in Godot 4.7."
- <https://docs.godotengine.org/en/stable/classes/class_displayserver.html> covers:
  - `SCREEN_SENSOR = 6`: "Automatic landscape or portrait orientation".
  - `get_display_safe_area`: "Currently only implemented on Android and iOS."
  - `get_display_cutouts`: "Currently only implemented on Android."
- <https://docs.godotengine.org/en/stable/classes/class_editorexportplatformandroid.html> says of `screen/edge_to_edge`: "You should ensure that none of the application content is occluded by system elements by using the DisplayServer.get_display_safe_area() and DisplayServer.get_display_cutouts() methods."
- <https://developer.android.com/about/versions/16/behavior-changes-16> says:
  - "For apps targeting Android 16 (API level 36), R.attr#windowOptOutEdgeToEdgeEnforcement is deprecated and disabled, and your app can't opt-out of going edge-to-edge."
  - "orientation, resizability, and aspect ratio restrictions no longer apply on displays with smallest width >= 600dp"
  - Exceptions: "Games (based on the android:appCategory flag)"

---

## 7. Persistence

### Answer

- **Settings and save format.**
  - Use **ConfigFile** for user settings.
  - The saving-games tutorial uses **FileAccess + JSON**, with one object per line, for save games.
  - It notes JSON's limits: no Vector2, Vector3, Color, Rect2 or Quaternion; larger files; custom encoding needed.
  - It offers **binary serialization** (`FileAccess.store_var`/`get_var`) as the alternative.
- **Security warnings.**
  - `FileAccess.get_var(allow_objects)` carries a warning that deserialized objects can contain code that runs.
  - JSON's `from_native`/`to_native` ignore objects "for security reasons" by default.
  - **UNVERIFIED:** I found no current English docs page with an explicit warning against loading `.tres`/`.res` from untrusted sources. The risk is well known (embedded scripts run on load) but my source for it is community material, not docs.godotengine.org. Treat saves as data and never `load()` a user-writable Resource.
- **user:// on mobile.**
  - Android: `Context.getFilesDir()` **[source: GodotIO.java `getDataDir()`]**.
  - iOS: the app's **Documents** directory **[source: os_apple_embedded.mm `NSDocumentDirectory`]**.
  - Docs: "On mobile platforms, this path is unique to the project and is not accessible by other applications."
- **Cloud backup.**
  - **Android:** Auto Backup covers `getFilesDir()`, with a 25 MB quota, but only if `allowBackup` is true. **Godot's export option `user_data_backup/allow` defaults to false** and the template manifest has `allowBackup="false"` **[source]**. So saves are not backed up unless you opt in.
  - **iOS:** iCloud Backup excludes only `/tmp` and `Library/Caches` by default, so `user://` (Documents) **is backed up**.

### Recommendation

- Settings go in ConfigFile at `user://settings.cfg`.
- Save games use versioned JSON (or `store_var` without objects) at `user://save.json`. Write a temp file and rename it, and keep a `.bak`.
- Never use `ResourceLoader` on user-writable files.
- Decide on Android backup explicitly. If you want parity with iCloud, enable `user_data_backup/allow`.

### URLs and quotes

- <https://docs.godotengine.org/en/stable/tutorials/io/saving_games.html> says:
  - "If you're looking to save user configuration, you can use the ConfigFile class for this purpose."
  - "For simple game state, JSON may work ... If you need to store more complex game state or a lot of it, binary serialization may be a better approach."
- <https://docs.godotengine.org/en/stable/classes/class_fileaccess.html> says of `get_var`: "Warning: Deserialized objects can contain code which gets executed. Do not use this option if the serialized object comes from untrusted sources to avoid potential security threats such as remote code execution."
- <https://docs.godotengine.org/en/stable/classes/class_json.html> says: "By default, objects are ignored for security reasons, unless allow_objects is true."
- <https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html> says: "Unlike res://, the directory pointed at by user:// is created automatically and guaranteed to be writable to, even in an exported project."
- <https://docs.godotengine.org/en/stable/classes/class_editorexportplatformandroid.html> says of `user_data_backup/allow`: "If true, allows the application to participate in the backup and restore infrastructure."
- <https://developer.android.com/identity/data/autobackup> says: "Files saved to your app's internal storage and accessed by getFilesDir()" are included. It also says "Every app can allocate up to 25 MB of backup data per app user."
- <https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup> says: "The system periodically purges these directories [/tmp, /Library/Caches], so iCloud Backup excludes them by default."

---

## 8. Localization

### Answer

- Two officially supported formats:
  - **CSV** (UTF-8 without BOM): columns `keys,en,es,...`, rows of KEYS.
  - **gettext PO/MO**, which supports plurals via `tr_n()` and contexts via `tr(msg, ctx)`. The editor generates a POT file from scenes and scripts (Project Settings > Localization > Template Generation).
- The docs list PO's advantages: standard tools (Poedit, Weblate), better behaviour with Git (one file per locale), and multiline strings.
- Controls auto-translate when their text matches a key. In code, use `tr()`.
- Runtime locale: `TranslationServer.set_locale(OS.get_locale_language())`, with a fallback locale set in project settings, plus an in-game language picker.
- React to `NOTIFICATION_TRANSLATION_CHANGED`.
- **Pseudolocalization** is controlled by the `internationalization/pseudolocalization/use_pseudolocalization` project setting, or `TranslationServer.pseudolocalization_enabled` at runtime.

### Recommendation

- Use **gettext PO** with English source strings and contexts, a POT generated by the editor, one `.po` file per locale under `res://locale/`, and plurals through `tr_n`.
- Turn on pseudolocalization in a debug build profile to catch hardcoded strings and text overflow, which matters more because layouts have to work in both orientations.

### URLs and quotes

- <https://docs.godotengine.org/en/stable/tutorials/i18n/localization_using_gettext.html> says:
  - "Compared to CSV, gettext files work better with version control systems like Git, as each locale has its own messages file."
  - "This POT generation also supports translation contexts and pluralization if used in a script, with the optional second argument of tr() and the tr_n() method."
- <https://docs.godotengine.org/en/stable/tutorials/i18n/localization_using_spreadsheets.html> says: "The CSV files must be saved with UTF-8 encoding without a byte order mark."
- <https://docs.godotengine.org/en/stable/tutorials/i18n/internationalizing_games.html> says: "It is recommended to default to the user's preferred language which can be obtained via OS.get_locale_language()" and "letting players change the language in game is recommended".
- <https://docs.godotengine.org/en/stable/tutorials/i18n/pseudolocalization.html> says: "Godot offers pseudolocalization as a way to test how robust the project is when it comes to locale changes."
- <https://docs.godotengine.org/en/stable/classes/class_translationserver.html> covers `set_locale`.

---

## 9. Platform services and mobile utilities

### Answer

- **Google Play Billing:** the first-party **GodotGooglePlayBilling** plugin, a v2 plugin for 4.2+ that requires Gradle. Latest release is **3.3.0 (2026-07-27)**, at github.com/godot-sdk-integrations/godot-google-play-billing.
- **Google Play Games Services:** the `godot-play-game-services` plugin in the same official `godot-sdk-integrations` org. Latest release is v3.4.0 (2026-07-20).
- **iOS plugins:**
  - `godot-sdk-integrations/godot-ios-plugins` contains `apn`, `arkit`, `camera`, `gamecenter`, `icloud`, `inappstore` (StoreKit 1) and `photo_picker`. It has had **no tagged release since 3.5-stable (2022)**, so you build from master.
  - `godot-sdk-integrations/godot-storekit2` has releases v0.2 (2025-09) and its README says "the API isn't stable".
  - The iOS plugin docs page carries a "not yet updated for Godot 4.7" banner and still uses the `.gdip` system.
- **Local notifications:** **no official plugin.** The most visible one is the community **Notification Scheduler** plugin pair by cengiz-pz (Android and iOS), listed on the Godot Asset Library and Asset Store. **UNVERIFIED** as the "most used", because there are no download statistics.
- **Haptics:** `Input.vibrate_handheld(duration_ms=500, amplitude=-1.0)` works on Android, iOS and Web. On Android it **needs the VIBRATE permission** in the export preset. On iOS, duration requires iOS 13 or later.
- **Logging:**
  - The **`Logger`** class (4.5+) is registered with `OS.add_logger()`, ideally from an autoload's `_init()`. You implement `_log_message` and `_log_error`. These are called from multiple threads, so use a Mutex.
  - `debug/file_logging/enable_file_logging` defaults to false on mobile (true on desktop), and the log path is `user://logs/godot.log`.
- **Battery and performance:**
  - `application/run/low_processor_mode` is "intended for editors or mobile applications", but "For most games ... recommended to keep this setting disabled".
  - `application/run/max_fps` "improves battery life on mobile devices".
  - iOS has `display/window/ios/allow_high_refresh_rate` (default true).
  - **There is no dedicated official "mobile best practices" page.** The performance section, the renderers page and the multiple-resolutions page are the official guidance. That this page doesn't exist is **UNVERIFIED** in the sense that I searched the docs index and didn't find one.

### Recommendation

- Use the official Billing and Play Games plugins on Android.
- On iOS, prefer `godot-storekit2` for new IAP work, but budget time for its unstable API, or wrap StoreKit yourself.
- Use `gamecenter` from godot-ios-plugins, built from source.
- Pick a notifications plugin only once there's a real need.
- Hide all platform services behind your own GDScript interface autoload, guarded with `Engine.has_singleton` / `ClassDB.class_exists`, so desktop and editor runs still work.
- Add a custom `Logger` early to collect errors in a crash/bug-report sink.
- Cap FPS (for example 60) and leave low_processor_mode off during gameplay. Consider turning it on only for static menus.

### URLs and quotes

- <https://docs.godotengine.org/en/stable/tutorials/platform/android/android_in_app_purchases.html> says: "Godot offers a first-party GodotGooglePlayBilling Android plugin compatible with Godot 4.2+ which uses the Google Play Billing library."
- <https://docs.godotengine.org/en/stable/tutorials/platform/ios/ios_plugin.html> says: "iOS plugins allow you to use third-party libraries and support iOS-specific features like In-App Purchases, GameCenter integration, ARKit support, and more."
- <https://github.com/godot-sdk-integrations> covers the repos, releases and push dates (via the GitHub API on 2026-12-10).
- <https://docs.godotengine.org/en/stable/classes/class_input.html> says of `vibrate_handheld`: "For Android, vibrate_handheld() requires enabling the VIBRATE permission in the export preset. Otherwise, vibrate_handheld() will have no effect."
- <https://docs.godotengine.org/en/stable/classes/class_logger.html> says: "Custom logger to receive messages from the internal error/warning stream. Loggers are registered via OS.add_logger()."
- <https://docs.godotengine.org/en/stable/tutorials/scripting/logging.html> says: "Since Godot 4.5, it is possible to create custom loggers."
- <https://docs.godotengine.org/en/stable/classes/class_projectsettings.html> says of `low_processor_mode`: "This may lower power consumption, and is intended for editors or mobile applications. For most games, because the screen needs to be redrawn every frame, it is recommended to keep this setting disabled." It also says of `max_fps`: "Limiting the FPS can be useful to reduce system power consumption ... (and improves battery life on mobile devices)."
- Community notification plugin: <https://store.godotengine.org/asset/cengiz/notification-scheduler-plugin/> (not official).

---

## 10. AI-assisted coding: official Godot stance and tooling

### Answer

- **No official Godot MCP server exists.** `github.com/godotengine/godot-mcp` returns 404. Every MCP server on the Godot Asset Library or Asset Store is a third-party submission.
- **No official `llms.txt`.** These all return 404: `docs.godotengine.org/llms.txt`, `/en/stable/llms.txt` and `godotengine.org/llms.txt`.
- **Official tooling an AI agent can use:**
  - the built-in **GDScript Language Server**: editor setting `network/language_server/remote_port`, default **6005** **[source: editor_settings.cpp]**, overridable with `--lsp-port`;
  - the Debug Adapter Protocol, via `--dap-port`;
  - `--headless --check-only --script` for parse checks;
  - `--doctool` / `--gdscript-docs` to dump the API reference as XML;
  - `--export-release`/`--export-debug` and `--install-android-build-template` for CI.
- **Official AI statement:** the Godot Foundation's **"Changes to our Contribution Policies" (30 June 2026)** covers **contributions to the engine only**, not games made with Godot. It says: "We require all code to be human authored." AI use is limited to "menial things (like code completion, regex, or find and replace)". Autonomous-agent PRs lead to a ban.

### Recommendation

- No policy restricts AI use in your own game.
- For agents, use the headless CLI (`--check-only`, export commands) and the GDScript LSP on port 6005 when the editor is running, plus Context7 or the official docs.
- Treat third-party MCP servers as optional and unvetted.
- Don't let agents open PRs to godotengine repositories.

### URLs and quotes

- <https://godotengine.org/article/contribution-policy-2026/> says: "We require all code to be human authored." It also says: "When our maintainers volunteer their time to review your issue, PR, or proposal, they do not want to talk to a machine."
- <https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html> says:
  - "--lsp-port <port> Use the specified port for the GDScript Language Server Protocol."
  - "--check-only Only parse for errors and quit (use with --script)."
  - "--export-release <preset> <path> Export the project in release mode using the given preset and output path."
- <https://docs.godotengine.org/en/stable/classes/class_editorsettings.html> says of `network/language_server/remote_port`: "The port used to listen for language server clients. Note: A port configured with command-line options will take priority over this setting: --lsp-port <port>"
- <https://docs.godotengine.org/en/stable/tutorials/editor/external_editor.html> covers external editor integration.

---

## Discrepancies and bugs found (worth acting on)

1. **Android SDK requirements in the docs are behind the engine source.** The Android export docs list Build-Tools 35.0.1, Platform 35 and NDK r28b. The 4.7.2 Gradle template uses compile/target 36, buildTools 36.1.0 and NDK 29.0.14206865.
2. **The iOS environment variable names in the tutorial are stale.** It lists `GODOT_IOS_PROVISIONING_PROFILE_UUID_*`. The real names are `GODOT_APPLE_PLATFORM_*`.
3. **Release provisioning UUID bug.** In 4.7.2 and master, `provisioning_profile_uuid_release` reads `GODOT_APPLE_PLATFORM_PROVISIONING_PROFILE_UUID_DEBUG`. Use the specifier environment variable instead.
4. **Metal minimum iOS version disagrees.** The exporter checks for iOS 14 or higher, while the system requirements page says iOS 16.0.
5. **Android min SDK depends on the renderer.** With Mobile renderer + Vulkan the min SDK is effectively 29, not 24, unless the OpenGL fallback is kept.
