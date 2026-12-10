#!/usr/bin/env bash
# Runs every gdUnit4 suite under res://src (ADR 0014),
# with a throwaway user folder so tests never touch the player's Save or
# Settings. The same script runs locally, in the pre-push hook and in CI.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${root}"

# Same engine check as tools/godot.sh; runtest.sh needs an absolute path.
tools/godot.sh --version >/dev/null
godot="$(command -v "${GODOT_BIN:-godot}")"

user_dir_name="alone-in-the-sky-tests"
case "$(uname -s)" in
  # use_custom_user_dir puts the folder directly under the OS data folder,
  # not under Godot/app_userdata (docs: Data paths).
  Darwin) user_root="${HOME}/Library/Application Support" ;;
  *) user_root="${XDG_DATA_HOME:-${HOME}/.local/share}" ;;
esac
rm -rf "${user_root:?}/${user_dir_name}"

cat >override.cfg <<CFG
[application]

config/use_custom_user_dir=true
config/custom_user_dir_name="${user_dir_name}"
# Uncapped: the game's 30 fps cap would make every awaited frame cost 33 ms.
run/max_fps=0
CFG
trap 'rm -f override.cfg' EXIT

# Godot would otherwise import the report's images, and export them.
mkdir -p reports && : >reports/.gdignore

status=0
addons/gdUnit4/runtest.sh --godot_binary "${godot}" --headless --ignoreHeadlessMode \
  -a res://src || status=$?

if [[ "${status}" -ne 0 ]]; then
  echo "test.sh: gdUnit4 exited with ${status} (100 = failures, 101 = warnings such as orphans)" >&2
  exit 1
fi
