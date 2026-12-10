#!/usr/bin/env bash
# When gdscript-formatter is installed locally, fails if its version differs
# from the release pinned in .pre-commit-config.yaml (ADR 0012). Silent when
# the binary is absent, as in CI, where prek builds the pinned release itself.
set -euo pipefail

command -v gdscript-formatter >/dev/null 2>&1 || exit 0

pinned="$(grep -A1 'GDQuest/GDScript-formatter' .pre-commit-config.yaml \
  | sed -n 's/.*rev: [0-9a-f]* *# \(.*\)$/\1/p')"
local_version="$(gdscript-formatter --version | awk '{print $NF}')"

if [[ -z "${pinned}" ]]; then
  echo "formatter-version: no tag comment after the formatter rev in .pre-commit-config.yaml" >&2
  exit 1
fi
if [[ "${local_version}" != "${pinned}" ]]; then
  echo "formatter-version: local gdscript-formatter is ${local_version}, the pin is ${pinned}" >&2
  exit 1
fi
