#!/usr/bin/env bash
# Import, then the load gate (ADR 0013), then with --with-tests the test suite
# (ADR 0014). The one definition of the gate: CI, tools/export.sh, the pre-push
# hook and the agent's Stop hook all call it.
set -euo pipefail

with_tests=false
[[ "${1:-}" == "--with-tests" ]] && with_tests=true

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
log="$(mktemp)"
trap 'rm -f "${log}"' EXIT

# A first import can exit non-zero on harmless warnings; the load gate decides.
tools/godot.sh --headless --path . --import >/dev/null 2>&1 || true
tools/godot.sh --headless --path . res://tools/ci/load_all.tscn 2>&1 | tee "${log}"
# Godot exits 0 after a script error: a second net over the gate's own count.
if grep -qE 'SCRIPT ERROR|Parse Error' "${log}"; then
  echo "godot-gate: a script error in the load gate's output" >&2
  exit 1
fi

if "${with_tests}"; then
  tools/test.sh
fi
