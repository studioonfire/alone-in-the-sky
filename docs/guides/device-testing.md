# Device testing

How to put a build on a phone, read its logs, and the checklist the foundation passes before it lands. The build comes from CI (`ci-and-builds.md` § Android).

## Get a build onto the phone

Once per phone: turn on Developer options and USB debugging, plug it in and accept the prompt. `adb devices` must list it as `device`.

```bash
gh run list --workflow android --limit 5
rm -rf build/ci   # gh does not overwrite
gh run download <run-id> --name alone-in-the-sky-android-dev --dir build/ci
adb install -r build/ci/alone-in-the-sky-dev.apk
```

`install -r` keeps the Settings and the Save. It fails with `INSTALL_FAILED_UPDATE_INCOMPATIBLE` when the phone holds a build signed with another key (a laptop export, for one): `adb uninstall com.studioonfire.aloneinthesky.dev` first.

## Logs

```bash
adb logcat -s godot
adb shell run-as com.studioonfire.aloneinthesky.dev ls files/logs
adb exec-out run-as com.studioonfire.aloneinthesky.dev cat files/logs/godot.log
```

## Checklist

Run it on a phone with Android 10 or newer. A line that fails becomes an entry under History and gotchas, and a fix with a regression test.

| # | Do | Expect |
|---|---|---|
| 1 | Launch | a dark Sky, the title, the Menu button; the debug corner says `driver vulkan` |
| 2 | Rotate, with Settings closed and open | the layout follows; nothing sits under the notch, the cutout or the navigation bar |
| 3 | Tap the Menu button, tap the Sky; tap the Menu button, press Back | the Settings button appears; the tap hides it; Back hides it and the game stays |
| 4 | In Settings set Music to 0, Language to Italiano, Haptics off | the texts switch at once; taps no longer vibrate |
| 5 | Back with Settings open, then Back on the bare Sky. Once with gesture navigation, once with 3-button navigation | Settings closes; then the game closes. With 3-button navigation, both a quick tap and a long press do one step only |
| 6 | Reopen | Italiano, Music 0 and haptics off are kept |
| 7 | Change a setting, wait 3 seconds, go home, `adb shell am kill com.studioonfire.aloneinthesky.dev`, reopen. Repeat with Developer options "Don't keep activities" on, then turn it off | the change is kept (ADR 0007) |
| 8 | Language = System; with the game in the background, set the phone to English; return | the game is in English |
| 9 | Set the largest system font and display size | nothing overlaps or clips |
| 10 | Leave the game open 30 minutes, letting the screen sleep as it wants | note the battery used and whether the phone is warm (ADR 0024) |
| 11 | Read Version in Settings | `<VERSION> (<first 7 characters of the commit the CI run built>)` |

### The OpenGL path, once

On a laptop, with the phone plugged in (ADR 0004):

```bash
tools/export.sh dev gl
adb install -r build/android/alone-in-the-sky-gl.apk
```

Run lines 1 to 4 in "Alone in the Sky (GL)"; the debug corner must say `driver opengl3`. Then `adb uninstall com.studioonfire.aloneinthesky.dev.gl`.

### A tablet, once

An Android 36 tablet emulator (ADR 0005), then lines 1 to 3 in both orientations. Use the OpenGL build: the emulator's Vulkan is software and shows a black screen, so only a phone proves `driver vulkan`. The first frame takes about ten seconds.

```bash
"$ANDROID_HOME"/cmdline-tools/latest/bin/avdmanager create avd -n tablet36 -d pixel_tablet \
  -k "system-images;android-36;google_apis;arm64-v8a"
"$ANDROID_HOME"/emulator/emulator -avd tablet36
adb -e install -r build/android/alone-in-the-sky-gl.apk
```

## History and gotchas

- 2026-12-10: the Mobile build showed a black screen on the tablet emulator, with `Couldn't present to Vulkan queue` in the log. Cause: the emulator renders Vulkan with `llvmpipe` in software. Fix: check layouts there with the OpenGL build.
- 2026-12-10: checklist line 2 is not proven: the tablet emulator did not rotate. Cause: not found. Fix: check rotation on the phone.
- 2026-12-10: the debug corner covers the Settings title. Cause: it draws over every Overlay by design, in the corner the title uses. Fix: none, it is dev-only; turn Debug info off in Settings before line 9.
