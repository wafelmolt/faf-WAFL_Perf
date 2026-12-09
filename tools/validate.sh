#!/usr/bin/env bash
# mod_info consistency (integer version, uid = prefix + vN, author) for every mod.
set -euo pipefail
cd "$(dirname "$0")/.."
check() { # folder uid-prefix
  local F="mod/$1/mod_info.lua" V
  V=$(sed -n 's/^version = \([0-9]*\)$/\1/p' "$F")
  [ -n "$V" ] || { echo "$1: no integer version"; exit 1; }
  grep -Eq "^uid = \"$2$V\"$" "$F" || { echo "$1: uid != $2$V"; exit 1; }
  grep -q 'author = "Wafèlmolt"' "$F" || { echo "$1: author != Wafèlmolt"; exit 1; }
  echo "$1 v$V"
}
check WAFL_Perf 7c3e9a15-62f0-wafl-b4d8-2e61c9f0a7v
