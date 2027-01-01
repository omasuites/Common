#!/usr/bin/env bash
# Regenerate docs/triage/*.tsv from a Fristad checkout.
# Usage: scripts/triage-inventory.sh /path/to/Fristad
set -euo pipefail
src=${1:?usage: $0 <fristad-checkout>}
out="$(cd "$(dirname "$0")/.." && pwd)/docs/triage"
cd "$src"
commit=$(git rev-parse HEAD)
echo "$commit" >"$out/source-commit.txt"

# Non-default modes and symlinks (with targets).
git ls-files -s | LC_ALL=C sort -k4 | while read -r mode sha _ path; do
  case $mode in
    100755) printf 'exec\t%s\n' "$path" ;;
    120000) printf 'symlink\t%s\t%s\n' "$path" "$(git cat-file blob "$sha")" ;;
  esac
done >"$out/modes-symlinks.tsv"

# Binary assets with hashes and sizes.
git ls-files | grep -iE '\.(png|jpe?g|svg|gif|webp|ttf|otf|woff2?|ico|icns|mp4|webm|ogg|wav|mp3|pem|gz|zip|xz)$' | LC_ALL=C sort |
  while read -r p; do printf '%s\t%s\t%s\n' "$(sha256sum "$p" | cut -d' ' -f1)" "$(stat -c %s "$p")" "$p"; done >"$out/binary-assets.tsv"

# Per top-level directory: files, exec, symlinks, KiB.
git ls-files -s | python3 -c '
import sys, collections
c = collections.defaultdict(lambda: [0, 0, 0])
for line in sys.stdin:
    meta, path = line.rstrip("\n").split("\t", 1)
    mode = meta.split()[0]
    top = path.split("/", 1)[0] if "/" in path else "(root files)"
    c[top][0] += 1; c[top][1] += mode == "100755"; c[top][2] += mode == "120000"
for k in sorted(c): print(k, *c[k], sep="\t")
' >"$out/dirs.tsv"
echo "wrote inventory for $commit"
