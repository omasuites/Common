#!/usr/bin/env bash
# Build the layer, then prove it matches system_files/ and the documented contract.
#  1. layer contents == git-tracked system_files (minus README/.gitkeep): nothing extra, nothing missing
#  2. modes and symlinks in the layer match git
#  3. a minimal consumer COPYs the documented paths and the expected files land at image paths
# Uses podman (or docker if DOCKER=docker). Layer image name: $LAYER_IMAGE (default common-contract).
set -euo pipefail
cd "$(dirname "$0")/.."
CE=${CONTAINER_ENGINE:-podman}
LAYER=${LAYER_IMAGE:-localhost/common-contract}
fail=0
err() { echo "ERROR: $*" >&2; fail=1; }

$CE build -q -t "$LAYER" . >/dev/null
tmp=$(mktemp -d); trap 'rm -rf "$tmp"; $CE rm -f contract-layer contract-consumer >/dev/null 2>&1 || true' EXIT

export_list() { # name image -> "<type><mode> path" lines for files and symlinks
  $CE rm -f "$1" >/dev/null 2>&1 || true
  $CE create --name "$1" "$2" /x >/dev/null
  $CE export "$1" | tar -tv --numeric-owner | awk '{print $1, $NF}' >"$tmp/$1.raw"
  python3 - "$tmp/$1.raw" <<'PY'
import sys
for line in open(sys.argv[1]):
    perm, path = line.rstrip("\n").split(" ", 1)
    if perm[0] == "d": continue
    print(("l" if perm[0] == "l" else "f" + ("x" if "x" in perm[1:4] else "-")), path.rstrip("/"))
PY
}

# Expected, from git index
{ git ls-files -s system_files | grep -vE '/(\.gitkeep|README\.md)$' || true; } | awk '{
  t = ($1==120000) ? "l" : ($1==100755 ? "fx" : "f-"); print t, $4 }' | sort >"$tmp/expected"

export_list contract-layer "$LAYER" | sort >"$tmp/actual"
if ! diff -u "$tmp/expected" "$tmp/actual" >"$tmp/d1"; then cat "$tmp/d1" >&2; err "layer contents/modes differ from git system_files"; fi

# Documented paths must exist in the layer as directories.
$CE export contract-layer | tar -t >"$tmp/layer-list"
grep -qx 'system_files/shared/' "$tmp/layer-list" || err "missing /system_files/shared in layer"
grep -qx 'system_files/fristad/' "$tmp/layer-list" || err "missing /system_files/fristad in layer"

# Consumer: copies both documented subtrees onto /
cat >"$tmp/Containerfile" <<CF
FROM scratch
COPY --from=$LAYER /system_files/shared/ /
COPY --from=$LAYER /system_files/fristad/ /
CF
$CE build -q -t localhost/common-consumer -f "$tmp/Containerfile" "$tmp" >/dev/null
export_list contract-consumer localhost/common-consumer | sort >"$tmp/consumer"
sed -E 's# system_files/(shared|fristad)/# #' "$tmp/expected" | sort >"$tmp/expected-consumer"
if ! diff -u "$tmp/expected-consumer" "$tmp/consumer" >"$tmp/d2"; then cat "$tmp/d2" >&2; err "consumer image differs from documented paths"; fi

[ "$fail" -eq 0 ] && echo "contract OK"
exit "$fail"
