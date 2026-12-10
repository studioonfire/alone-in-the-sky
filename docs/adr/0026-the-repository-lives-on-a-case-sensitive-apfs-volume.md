# The repository lives on a case-sensitive APFS volume

The owner's projects live on an exFAT external drive. exFAT cannot store the executable bit (git records scripts as non-executable, so CI fails with "Permission denied"), ignores letter case (a path with a wrong capital works on the Mac and fails on Android, which is case-sensitive), and makes macOS write `._` sidecar files that Godot tries to load. The repository therefore lives in a case-sensitive APFS disk image stored on the same drive and mounted as a disk, the setup Google's AOSP guide recommends for building Android on a Mac. One image, `Crucial-4T-APFS.sparsebundle` in the drive's `repo/` folder and mounted as `/Volumes/Crucial-4T-APFS`, holds every code project of the owner, one folder per repository, so a future app needs no new image. It is a sparse bundle (a folder of 8 MB bands) rather than one large file, so a backup copies only the bands that changed. It matches Android on case, keeps permissions, and creates no sidecars.

## Considered Options

- **Stay on exFAT with guards** (manual `chmod` in git, `dot_clean`, a path-case checker): patches that have to be repeated forever.
- **The Mac's internal disk**: simple and common, but APFS there ignores case by default, so the Android-only case bugs remain.
- **Reformat the external drive as APFS** (one case-sensitive volume for code beside a normal one): the cleanest end state, but 1.4 TB would have to be parked on another drive first, and Windows could no longer read it. Moving the repositories out of the image later is a plain copy.
- **One image per project**: a new mount and Login Item for every app.

Sources: <https://groups.google.com/g/android-building/c/LGEe37-JV6k>, <https://lpaimen.github.io/mac-and-aosp.html>.
