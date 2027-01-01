#!/usr/bin/env bash
# Size report per subtree (KiB). If scripts/size-budget.txt exists, lines of
# "<subtree> <max-KiB>" are enforced (exit 1 when exceeded). No budget file = report only.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
for sub in shared fristad; do
  kb=$(du -sk "system_files/$sub" | cut -f1)
  echo "$sub ${kb}KiB"
  if [ -f scripts/size-budget.txt ]; then
    max=$(awk -v s="$sub" '$1==s{print $2}' scripts/size-budget.txt)
    if [ -n "$max" ] && [ "$kb" -gt "$max" ]; then echo "ERROR: $sub ${kb}KiB exceeds budget ${max}KiB" >&2; fail=1; fi
  fi
done
exit "$fail"
