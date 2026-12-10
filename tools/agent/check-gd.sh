#!/usr/bin/env bash
# Claude Code PostToolUse hook (ADR 0023): checks every .gd file the agent
# writes with the formatter and the lint hooks, and never rewrites it.
# Exit 2 sends the failure back to the agent on the edit that caused it.
set -euo pipefail

root="$(git rev-parse --show-toplevel)"
file="$(jq -r '.tool_input.file_path // empty')"

[[ -n "${file}" ]] || exit 0
[[ "${file}" == *.gd ]] || exit 0
file="${file#"${root}"/}"
[[ "${file}" != addons/* ]] || exit 0
[[ -f "${root}/${file}" ]] || exit 0

cd "${root}"
if ! output="$(prek run gdscript-formatter gdlint no-lint-suppressions no-direct-time \
  --files "${file}" 2>&1)"; then
  {
    printf '%s\n' "${output}"
    printf 'fix formatting with: gdscript-formatter --safe %s\n' "${file}"
  } >&2
  exit 2
fi
