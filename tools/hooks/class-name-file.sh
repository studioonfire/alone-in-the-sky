#!/usr/bin/env bash
# Fails when a script's file name is not its class_name in snake_case
# (GDScript style guide: "class_name YAMLParser" lives in yaml_parser.gd).
set -euo pipefail

status=0
for file in "$@"; do
  # An optional annotation (@abstract, @tool) may come before class_name.
  class="$(sed -nE 's/^(@[a-z_]+[[:space:]]+)*class_name[[:space:]]+([A-Za-z0-9_]+).*/\2/p' "${file}" | head -n 1)"
  [[ -z "${class}" ]] && continue
  expected="$(sed -E 's/([A-Z]+)([A-Z][a-z])/\1_\2/g; s/([a-z0-9])([A-Z])/\1_\2/g' <<<"${class}" \
    | tr '[:upper:]' '[:lower:]').gd"
  if [[ "$(basename "${file}")" != "${expected}" ]]; then
    echo "class-name-file: ${file} declares ${class}; rename it to ${expected}" >&2
    status=1
  fi
done
exit "${status}"
