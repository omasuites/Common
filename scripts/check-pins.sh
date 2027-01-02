#!/usr/bin/env bash
# Blocking: everything CI installs or runs from outside this repo must be pinned,
# so Renovate can manage it (renovate.json).
#  - every `uses:` of a remote action (workflows and local composite actions) is pinned to a 40-hex commit SHA with a `# vX.Y.Z` comment
#  - no `@latest`, `:latest` or `@main/@master` refs in workflows, Containerfiles or scripts
#  - every FROM image other than scratch is pinned by tag or digest
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
err() { echo "ERROR: $*" >&2; fail=1; }

shopt -s nullglob
wf=(.github/workflows/*.yml .github/workflows/*.yaml .github/actions/*/action.yml .github/actions/*/action.yaml)
for f in "${wf[@]}"; do
  while IFS= read -r line; do
    n=${line%%:*}; body=${line#*:}
    ref=$(sed -E 's/^[[:space:]-]*uses:[[:space:]]*//' <<<"$body")
    case "$ref" in ./*|docker://*) continue ;; esac
    [[ $ref =~ @[0-9a-f]{40}[[:space:]]+#[[:space:]]*v?[0-9] ]] || err "$f:$n action not pinned to a SHA with a version comment: $ref"
  done < <(grep -nE '^[[:space:]-]*uses:' "$f" || true)
done

mapfile -t cfs < <(git ls-files '*Containerfile*' '*Dockerfile*' | grep -vE '\.dockerignore$')
files=("${wf[@]}" "${cfs[@]}" scripts/*.sh tests/*.sh)
if grep -nE '@latest\b|:latest\b|@(main|master)\b' -- "${files[@]}" 2>/dev/null | grep -v 'check-pins.sh' | grep -v 'refs/heads/main' | grep . >&2; then
  err "floating ref (@latest, :latest, @main) in the lines above"
fi

for f in "${cfs[@]}"; do
  [ -f "$f" ] || continue
  while IFS= read -r img; do
    [ "$img" = scratch ] && continue
    [[ $img == \$* ]] && continue   # FROM ${ARG}: a stage fed by --build-arg, checked at its source
    [[ $img == *@sha256:* || $img == *:[!l]* ]] || err "$f: FROM $img is not pinned by tag or digest"
  done < <(sed -nE 's/^FROM[[:space:]]+(--platform=[^[:space:]]+[[:space:]]+)?([^[:space:]]+).*/\2/p' "$f")
done

[ "$fail" -eq 0 ] && echo "pins OK"
exit "$fail"
