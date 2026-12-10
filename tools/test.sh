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

# A new checkout has no class cache, and a new class_name is not in an old one:
# gdUnit4 then parses nothing, and Godot still exits 0.
tools/godot.sh --headless --path . --import >/dev/null 2>&1 || true

cat >override.cfg <<CFG
[application]

config/use_custom_user_dir=true
config/custom_user_dir_name="${user_dir_name}"
# Uncapped: the game's 30 fps cap would make every awaited frame cost 33 ms.
run/max_fps=0
CFG
log="$(mktemp)"
trap 'rm -f override.cfg "${log}"' EXIT

# Godot would otherwise import the report's images, and export them.
mkdir -p reports && : >reports/.gdignore

status=0
addons/gdUnit4/runtest.sh --godot_binary "${godot}" --headless --ignoreHeadlessMode \
  -a res://src 2>&1 | tee "${log}" || status=$?

if [[ "${status}" -ne 0 ]]; then
  echo "test.sh: gdUnit4 exited with ${status} (100 = failures, 101 = warnings such as orphans)" >&2
  exit 1
fi
if ! grep -q 'Overall Summary' "${log}"; then
  echo "test.sh: gdUnit4 printed no summary, so no test ran" >&2
  exit 1
fi
