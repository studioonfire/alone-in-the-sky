#!/usr/bin/env bash
# Claude Code Stop hook (ADR 0023): when a script or scene changed, the agent
# may finish only after the load gate and the tests pass.
set -euo pipefail

root="$(git rev-parse --show-toplevel)"
cd "${root}"

status="$(git status --porcelain)"
if ! grep -qE '\.(gd|tscn)$' <<<"${status}"; then
  exit 0
fi

log="$(mktemp)"
trap 'rm -f "${log}"' EXIT

if ! tools/hooks/godot-gate.sh --with-tests >"${log}" 2>&1; then
  {
    echo "stop-gate: the load gate or the tests failed; fix them before finishing."
    tail -n 40 "${log}"
  } >&2
  exit 2
fi
