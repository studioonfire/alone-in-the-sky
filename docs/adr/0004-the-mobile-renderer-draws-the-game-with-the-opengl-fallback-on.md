# The Mobile renderer draws the game, with the OpenGL fallback left on

The project uses Godot's Mobile renderer (Vulkan on Android, Metal on iOS), which keeps the realistic 3D sky the game needs possible. `rendering/rendering_device/fallback_to_opengl3` stays `true`, so a phone without Vulkan runs the Compatibility renderer instead of failing. That lets Android `min_sdk` stay at 24; iOS `min_ios_version` is 16.0, the documented Metal floor. The debug info layer shows the active rendering driver so a test run says which path it exercised; the owner's test phone (2019 or newer, Android 10+) exercises Vulkan.

## Considered Options

- **Compatibility only**: one render path and the widest reach, and Godot calls it "usually good enough for 2D", but it caps the 3D the sky will need.
- **Mobile without fallback**: `min_sdk` 29 and phones without Vulkan cannot run the game.

## Consequences

- Two render paths exist; visuals that rely on Mobile-only features must be checked on the fallback before they ship.
- The iOS Simulator only runs Compatibility, so Metal is only ever tested on a device.

Sources: <https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html>, <https://docs.godotengine.org/en/stable/about/system_requirements.html>.
