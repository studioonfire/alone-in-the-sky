#!/usr/bin/env bash
# Import, then the load gate (ADR 0013), then with --with-tests the test suite
# (ADR 0014). The pre-push hook and the agent's Stop hook both call it.
# Passes with a note until the Godot project exists (plan Task 4).
set -euo pipefail

with_tests=false
[[ "${1:-}" == "--with-tests" ]] && with_tests=true

if [[ ! -f project.godot ]] || [[ ! -f tools/ci/load_all.tscn ]]; then
  echo "godot-gate: no Godot project yet, nothing to check"
  exit 0
fi

tools/godot.sh --headless --path . --import >/dev/null 2>&1 || true
tools/godot.sh --headless --path . res://tools/ci/load_all.tscn

if "${with_tests}"; then
  tools/test.sh
fi
