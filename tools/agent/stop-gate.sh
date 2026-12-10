#!/usr/bin/env bash
# Agent Stop hook (ADR 0023): when anything but docs changed, the agent may
# finish only after the load gate and the tests pass. A tree that already passed
# is not run again.
set -euo pipefail

root="$(git rev-parse --show-toplevel)"
cd "${root}"

# Every untracked file by name: a new folder alone would hide what is in it.
status="$(git status --porcelain --untracked-files=all)"
if [[ -z "${status}" ]] || ! grep -qvE '\.md$' <<<"${status}"; then
  exit 0
fi

# Names the tree as it is: commit, changes and the content of untracked files.
tree_key() {
  {
    git rev-parse HEAD
    git status --porcelain --untracked-files=all
    git diff HEAD
    # Only regular files: git cannot hash a nested repository or a broken link.
    git ls-files --others --exclude-standard -z |
      while IFS= read -r -d '' file; do
        if [[ -f "${file}" ]]; then git hash-object -- "${file}"; fi
      done
  } | git hash-object --stdin
}
passed="$(git rev-parse --git-dir)/stop-gate.passed"
if [[ -f "${passed}" ]]; then
  now="$(tree_key)"
  [[ "$(<"${passed}")" != "${now}" ]] || exit 0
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
# Taken after the gate: the import may have created .uid files.
tree_key >"${passed}"
