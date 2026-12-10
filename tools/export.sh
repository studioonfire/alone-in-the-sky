#!/usr/bin/env bash
# Builds the Android APK of one environment: tools/export.sh dev [gl]
# Godot has two kinds of Android export, debug and release, with those words in
# its flags and variables. The dev environment is its debug kind (ADR 0017), and
# only this script says so to Godot.
# Set ANDROID_DEV_KEYSTORE (a path) and ANDROID_DEV_KEYSTORE_PASSWORD to sign
# with the stable dev key; without them the editor's own key signs.
set -euo pipefail

usage="usage: tools/export.sh dev [gl]   (test and prod are not defined yet: issue #3)"
[[ "${1:-}" == dev ]] || { echo "${usage}" >&2; exit 2; }
case "${2:-}" in
  "") preset="Android" apk="build/android/alone-in-the-sky-dev.apk" ;;
  gl) preset="Android (OpenGL check)" apk="build/android/alone-in-the-sky-gl.apk" ;;
  *) echo "${usage}" >&2; exit 2 ;;
esac

if [[ -n "${ANDROID_DEV_KEYSTORE:-}" ]]; then
  export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="${ANDROID_DEV_KEYSTORE}"
  export GODOT_ANDROID_KEYSTORE_DEBUG_USER=dev
  export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="${ANDROID_DEV_KEYSTORE_PASSWORD:?set the password of the dev keystore}"
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."
tools/hooks/godot-gate.sh # no artifact from a project that does not load (ADR 0013)

# version/code from VERSION (ADR 0019). The preset is tracked, so it is put back.
IFS=. read -r major minor patch <VERSION
code=$((major * 1000000 + minor * 1000 + patch))
code=$((code > 0 ? code : 1)) # Android refuses 0, which is what 0.0.0 gives
backup="$(mktemp)"
cp export_presets.cfg "${backup}"
trap 'cp "${backup}" export_presets.cfg; rm -f "${backup}"' EXIT
sed -E "s/^version\/code=.*/version\/code=${code}/" "${backup}" >export_presets.cfg
[[ -z "${GITHUB_OUTPUT:-}" ]] || echo "version_code=${code}" >>"${GITHUB_OUTPUT}"

mkdir -p build/android
tools/godot.sh --headless --path . --export-debug "${preset}" "${apk}"
