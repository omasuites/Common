#!/usr/bin/env bash
# Blocking: every file in a usr/bin dir and every setup hook must be mode 100755
# in git. Reads the git index, so no chmod in CI can mask a wrong mode.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
while read -r mode _ _ path; do
  case "$path" in
    */.gitkeep|*/README.md) continue ;;
    system_files/*/usr/bin/*|system_files/*/usr/libexec/*|system_files/*/usr/share/fristad/hooks/*) ;;
    *) continue ;;
  esac
  if [ "$mode" != 100755 ] && [ "$mode" != 120000 ]; then
    echo "ERROR: $path has mode $mode, expected 100755" >&2; fail=1
  fi
done < <(git ls-files -s system_files)
[ "$fail" -eq 0 ] && echo "modes OK"
exit "$fail"
