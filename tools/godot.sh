#!/usr/bin/env bash
# Runs the Godot version pinned in .godot-version (ADR 0003).
# Every Godot call, local and CI, goes through this script.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
pin="$(tr -d '[:space:]' <"${root}/.godot-version")"
godot="${GODOT_BIN:-godot}"

found="$("${godot}" --version 2>/dev/null | head -n 1 || true)"
case "${found}" in
  "${pin}".stable*) ;;
  *)
    echo "godot.sh: expected ${pin}, found ${found:-nothing at ${godot}}" >&2
    exit 1
    ;;
esac

exec "${godot}" "$@"
