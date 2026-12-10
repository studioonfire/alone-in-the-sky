#!/usr/bin/env bash
# Agent PostToolUse hook (ADR 0023): checks every .gd file an agent writes with
# the formatter and the lint hooks, and never rewrites it. Exit 2 sends the
# failure back to the agent on the edit that caused it.
# Reads both payloads: Claude Code sends tool_input.file_path, Codex sends the
# apply_patch text in tool_input.command, with paths relative to cwd.
set -euo pipefail

root="$(git rev-parse --show-toplevel)"
edited="$(jq -r '(.cwd // "") as $cwd | .tool_input
  | .file_path // ((.command // "") | split("\n")[]
      | capture("^\\*\\*\\* (Add File|Update File|Move to): (?<path>.+)").path)
  | if startswith("/") then . else $cwd + "/" + . end')"

cd "${root}"
files=()
while IFS= read -r file; do
  file="${file#"${root}"/}"
  [[ "${file}" != /* && "${file}" == *.gd && "${file}" != addons/* && -f "${file}" ]] || continue
  files+=("${file}")
done <<<"${edited}"

[[ ${#files[@]} -gt 0 ]] || exit 0

if ! output="$(prek run gdscript-formatter gdlint no-lint-suppressions no-direct-time \
  --files "${files[@]}" 2>&1)"; then
  {
    printf '%s\n' "${output}"
    printf 'fix formatting with: gdscript-formatter --safe %s\n' "${files[*]}"
  } >&2
  exit 2
fi
