#!/usr/bin/env bash
# Validate system_files/ placement rules. Exit 1 on any violation.
set -euo pipefail
cd "$(dirname "$0")/.."

root=system_files
fail=0
err() { echo "ERROR: $*" >&2; fail=1; }

[ -d "$root" ] || { echo "ERROR: $root missing" >&2; exit 1; }

# Only shared/ and fristad/ under system_files/ (plus the README).
for e in "$root"/* "$root"/.[!.]*; do
  [ -e "$e" ] || continue
  case "$(basename "$e")" in
    shared|fristad|README.md) ;;
    *) err "unexpected entry in $root: ${e#"$root"/}" ;;
  esac
done

for sub in shared fristad; do
  [ -d "$root/$sub" ] || { err "missing subtree $root/$sub"; continue; }
  [ -f "$root/$sub/README.md" ] || err "missing $root/$sub/README.md"
  # Only etc/ and usr/ at the subtree top level.
  for e in "$root/$sub"/* "$root/$sub"/.[!.]*; do
    [ -e "$e" ] || continue
    case "$(basename "$e")" in
      etc|usr|README.md) ;;
      *) err "stray top-level entry: ${e#"$root"/}" ;;
    esac
  done
done

# skel only under etc/skel: user-scoped paths anywhere else are stray.
while IFS= read -r -d '' p; do
  rel=${p#"$root"/}
  case "$rel" in
    */etc/skel/*) ;;
    *) err "user-scoped path outside etc/skel: $rel" ;;
  esac
done < <(find "$root" \( -path '*/home' -o -path '*/home/*' -o -path '*/root' -o -path '*/root/*' -o -name '.bashrc' -o -name '.profile' -o -name '.zshrc' \) -print0)

# Symlinks must resolve inside the tree (no dangling links in the layer).
while IFS= read -r -d '' l; do
  [ -e "$l" ] || err "dangling symlink: ${l#"$root"/} -> $(readlink "$l")"
done < <(find "$root" -type l -print0)

# Desktop-only content must not appear in shared/.
for bad in usr/bin/fristad-* usr/share/applications usr/share/icons usr/share/fristad/shell; do
  for m in "$root"/shared/$bad; do
    [ -e "$m" ] && err "desktop-only path in shared/: ${m#"$root"/}"
  done
done

# shared/ must not reference fristad/.
if [ -d "$root/shared" ] && grep -rIl --exclude=README.md 'system_files/fristad' "$root/shared" 2>/dev/null | grep -q .; then
  err "shared/ references system_files/fristad"
fi

[ "$fail" -eq 0 ] && echo "tree OK"
exit "$fail"
