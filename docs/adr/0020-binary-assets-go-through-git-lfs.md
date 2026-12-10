# Binary assets go through Git LFS from the first one

Godot's version-control page recommends setting up Git LFS before binary files enter history, because moving them later means rewriting it. `.gitattributes` routes images, audio, fonts, 3D models and binary Godot resources through LFS from the first commit, so the music and sounds a collaborator will add land there directly. Text formats Godot writes (`.tscn`, `.tres`, `.gd`, `.svg`) stay in plain git, where they can be diffed and reviewed.

Source: <https://docs.godotengine.org/en/stable/tutorials/best_practices/version_control_systems.html>.

## Amended 2026-12-10 (gap review)

- `.gitattributes` also covers the formats a musician or artist produces: `*.flac`, `*.aif`, `*.aiff`, `*.m4a`, `*.opus`, `*.psd`, `*.kra`, `*.exr`, `*.hdr`, `*.woff2`, `*.mp4`, `*.ogv`.
- Only game-ready files enter the repository (OGG/WAV audio, final textures); project files and raw stems live outside it.
- GitHub's LFS storage and bandwidth quota is checked when this is set up and written here; CI jobs that do not need binaries skip LFS, and the rest cache it.
- Quota checked on 2026-12-10 (<https://docs.github.com/en/billing/concepts/product-billing/git-lfs>): a GitHub Free account includes 10 GiB of LFS storage and 10 GiB of LFS bandwidth, reset each billing cycle. Without a payment method, usage past the quota is blocked, not billed: clones still work, but new LFS files cannot be pushed, and past the bandwidth quota LFS is disabled until the next month. CI downloads count against bandwidth, which is why it caches LFS objects.
