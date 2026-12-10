#!/usr/bin/env bash
# Inspects the APK before CI ships it (ADR 0017).
#   check-apk.sh <apk> <expected-package> <expected-version-code>
set -euo pipefail

apk="${1:?usage: check-apk.sh <apk> <package> <version-code>}"
package="${2:?missing the expected package}"
code="${3:?missing the expected version code}"
aapt2="${ANDROID_HOME:?ANDROID_HOME is not set}/build-tools/36.1.0/aapt2"
min_sdk=24
target_sdk=36
max_mib=60

badging="$("${aapt2}" dump badging "${apk}")"
failed=0

fail() {
  echo "check-apk: $1" >&2
  failed=1
}

# Fails unless one line of the badging starts with the given text.
expect() {
  local line
  while IFS= read -r line; do
    if [[ "${line}" == "$1"* ]]; then
      return 0
    fi
  done <<<"${badging}"
  line="$(grep -E "^${1%%[:=]*}" <<<"${badging}" || true)"
  fail "expected ${1}, found ${line:-no such line}"
}

expect "package: name='${package}' versionCode='${code}' "
expect "minSdkVersion:'${min_sdk}'"
expect "targetSdkVersion:'${target_sdk}'"

permissions="$(grep -E '^uses-permission' <<<"${badging}" || true)"
if [[ "${permissions}" != "uses-permission: name='android.permission.VIBRATE'" ]]; then
  fail "the only permission must be VIBRATE, found: ${permissions:-none}"
fi

files="$(unzip -Z1 "${apk}")"
leaked="$(grep -E '/tests/|gdUnit4' <<<"${files}" || true)"
if [[ -n "${leaked}" ]]; then
  fail "test files in the APK:"
  head -n 10 <<<"${leaked}" >&2
fi

bytes="$(wc -c <"${apk}")"
echo "APK size: $((bytes / 1048576)) MiB"
if ((bytes > max_mib * 1048576)); then
  fail "the APK is over ${max_mib} MiB"
fi

exit "${failed}"
