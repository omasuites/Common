#!/usr/bin/env bash
# Parse every recipe with just and print the ujust catalogue, as an image with both
# subtrees (full) and with shared/ only (headless) would see it. Fails on parse errors,
# duplicate recipe names, or a headless catalogue that cannot load.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v just >/dev/null || { echo "ERROR: just not installed" >&2; exit 1; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
list() { # root
  local j=$1/usr/share/fristad/ujust/justfile
  sed "s#'/usr/share/fristad/just/#'$1/usr/share/fristad/just/#" system_files/shared/usr/share/fristad/ujust/justfile >"$tmp/jf"
  just --justfile "$tmp/jf" --list --unsorted
}
mkdir -p "$tmp/full" "$tmp/headless"
cp -a system_files/shared/. "$tmp/full/"; cp -a system_files/fristad/. "$tmp/full/"
cp -a system_files/shared/. "$tmp/headless/"
echo "## ujust catalogue (desktop image)"; echo '```'; list "$tmp/full"; echo '```'
echo "## ujust catalogue (headless, shared/ only)"; echo '```'; list "$tmp/headless"; echo '```'
