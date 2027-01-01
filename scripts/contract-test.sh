#!/usr/bin/env bash
# Build the layer, then prove it matches system_files/ and the documented contract.
#  1. layer contents == git-tracked system_files (minus README/.gitkeep): nothing extra, nothing missing
#  2. modes and symlinks in the layer match git
#  3. a minimal consumer COPYs the documented paths and the expected files land at image paths
# Uses podman, or docker with CONTAINER_ENGINE=docker. Layer image name: $LAYER_IMAGE (default common-contract).
set -euo pipefail
cd "$(dirname "$0")/.."
CE=${CONTAINER_ENGINE:-podman}
LAYER=${LAYER_IMAGE:-localhost/common-contract}
fail=0
err() { echo "ERROR: $*" >&2; fail=1; }

# BuildKit ignores .containerignore and reads Containerfile.dockerignore instead, so the
# two must stay identical or CI would test a different layer than it publishes.
cmp -s .containerignore Containerfile.dockerignore || err ".containerignore and Containerfile.dockerignore differ"
# SKIP_BUILD=1: test an image that already exists (publish builds and loads it first).
[ "${SKIP_BUILD:-0}" = 1 ] || $CE build -q -t "$LAYER" . >/dev/null
tmp=$(mktemp -d); trap 'rm -rf "$tmp"; $CE rm -f contract-layer contract-consumer >/dev/null 2>&1 || true' EXIT

export_list() { # name image -> "<kind> path" lines; kind: f- file, fx executable, l symlink
  $CE rm -f "$1" >/dev/null 2>&1 || true
  $CE create --name "$1" "$2" /x >/dev/null
  $CE export "$1" >"$tmp/$1.tar"
  python3 - "$tmp/$1.tar" <<'PY'
import sys, tarfile
with tarfile.open(sys.argv[1]) as t:
    for m in t:
        if m.isdir(): continue
        kind = "l" if m.issym() else ("fx" if m.mode & 0o111 else "f-")
        print(kind, m.name)
PY
}

# Expected, from git index (NUL-separated so spaces in names are safe)
git ls-files -s -z system_files | python3 -c '
import sys
for rec in sys.stdin.buffer.read().split(b"\0"):
    if not rec: continue
    meta, path = rec.split(b"\t", 1)
    path = path.decode()
    if path.endswith("/.gitkeep") or path.endswith("/README.md"): continue
    mode = meta.split()[0]
    print("l" if mode == b"120000" else ("fx" if mode == b"100755" else "f-"), path)
' | LC_ALL=C sort >"$tmp/expected"

export_list contract-layer "$LAYER" | LC_ALL=C sort >"$tmp/actual"
if ! diff -u "$tmp/expected" "$tmp/actual" >"$tmp/d1"; then head -40 "$tmp/d1" >&2; err "layer contents/modes differ from git system_files"; fi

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
export_list contract-consumer localhost/common-consumer | LC_ALL=C sort >"$tmp/consumer"
sed -E 's# system_files/(shared|fristad)/# #' "$tmp/expected" | LC_ALL=C sort >"$tmp/expected-consumer"
if ! diff -u "$tmp/expected-consumer" "$tmp/consumer" >"$tmp/d2"; then cat "$tmp/d2" >&2; err "consumer image differs from documented paths"; fi

[ "$fail" -eq 0 ] && echo "contract OK"
exit "$fail"
