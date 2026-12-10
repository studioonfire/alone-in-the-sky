#!/usr/bin/env bash
# Fails unless project.godot's config/features names the major.minor of
# .godot-version, so the project and the engine pin never drift (ADR 0015).
set -euo pipefail

[[ -f project.godot ]] || exit 0

pin="$(tr -d '[:space:]' <.godot-version)"
minor="$(printf '%s' "${pin}" | cut -d. -f1-2)"
line="$(grep -E '^config/features=' project.godot || true)"

case "${line}" in
  *"\"${minor}\""*) ;;
  *)
    echo "godot-features: project.godot config/features must contain \"${minor}\" (.godot-version is ${pin}); found: ${line:-nothing}" >&2
    exit 1
    ;;
esac
