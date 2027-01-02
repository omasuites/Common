#!/usr/bin/env bash
# Blocking: shared/ must work on a headless image that copies only shared/.
# Fails when a non-comment line in shared/ names a command that exists only in
# fristad/usr/bin (desktop subtree).
set -euo pipefail
cd "$(dirname "$0")/.."
S=system_files/shared F=system_files/fristad
fail=0
declare -A only_desktop=()
for f in "$F"/usr/bin/*; do
  b=${f##*/}; [ -e "$S/usr/bin/$b" ] || only_desktop[$b]=1
done
while IFS= read -r -d '' file; do
  grep -Iq . "$file" 2>/dev/null || continue     # skip binary and empty files
  n=0
  while IFS= read -r line; do
    n=$((n + 1))
    [[ $line =~ ^[[:space:]]*(#|//|\;) ]] && continue
    for w in $(grep -oE '\bfristad-[a-z0-9-]+' <<<"$line" | sort -u); do
      if [ -n "${only_desktop[$w]:-}" ]; then
        echo "ERROR: ${file#"$S"/}:$n uses desktop-only command $w" >&2; fail=1
      fi
    done
  done <"$file"
done < <(find "$S" -type f -print0)
[ "$fail" -eq 0 ] && echo "shared headless OK"
exit "$fail"
