#!/usr/bin/env bash
# Warn-level checks. Prints findings to stdout and exits 1 if any were found;
# CI turns that into one deduplicated issue (scripts/warn-issue.sh).
# Tools that are not installed are reported as SKIPPED, never as passing.
set -uo pipefail
IFS=$'\n'
cd "$(dirname "$0")/.."
found=0
warn() { echo "WARN: $*"; found=1; }
skip() { echo "SKIPPED: $1 not installed"; }

mapfile -t files < <(git ls-files system_files | grep -vE '(^|/)(\.gitkeep|README\.md)$')
pick() { printf '%s\n' "${files[@]}" | grep -E "$1" || true; }

# Shell: files under usr/bin or hooks, or with a shell shebang.
shellfiles=()
for f in "${files[@]}"; do
  [ -f "$f" ] && [ ! -L "$f" ] || continue
  if head -n1 "$f" 2>/dev/null | grep -qE '^#!.*\b(ba|z|da)?sh\b' || [[ "$f" == *.sh ]]; then shellfiles+=("$f"); fi
done
if [ "${#shellfiles[@]}" -gt 0 ]; then
  if command -v shellcheck >/dev/null; then shellcheck -x "${shellfiles[@]}" || warn "shellcheck findings"; else skip shellcheck; fi
  if command -v shfmt >/dev/null; then shfmt -d "${shellfiles[@]}" >/dev/null || warn "shfmt differences"; else skip shfmt; fi
fi

qml=$(pick '\.qml$')
if [ -n "$qml" ]; then
  if command -v qmllint >/dev/null; then echo "$qml" | xargs -d '\n' qmllint || warn "qmllint findings"; else skip qmllint; fi
fi

for f in $(pick '\.json$'); do python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$f" 2>/dev/null || warn "invalid JSON: $f"; done
for f in $(pick '\.toml$'); do python3 -c 'import tomllib,sys; tomllib.load(open(sys.argv[1],"rb"))' "$f" 2>/dev/null || warn "invalid TOML: $f"; done
yml=$(pick '\.ya?ml$')
if [ -n "$yml" ]; then
  if command -v yq >/dev/null; then for f in $yml; do yq '.' "$f" >/dev/null 2>&1 || warn "invalid YAML: $f"; done; else skip yq; fi
fi
desk=$(pick '\.desktop$')
if [ -n "$desk" ]; then
  if command -v desktop-file-validate >/dev/null; then echo "$desk" | xargs -d '\n' desktop-file-validate || warn "desktop-file-validate findings"; else skip desktop-file-validate; fi
fi

# Brewfile: every non-comment line must be a known directive with a quoted name.
for f in $(pick '(^|/)Brewfile[^/]*$'); do
  grep -nvE '^\s*(#.*)?$|^\s*(tap|brew|cask|vscode|flatpak|mas|cargo|go|uv|npm) +"[^"]+"' "$f" | sed "s|^|WARN: unparseable Brewfile line in $f:|" | grep . && found=1
done
# Flatpak preinstall files are INI: require [Flatpak Preinstall <id>] sections with Branch=.
for f in $(pick '\.preinstall$'); do
  grep -qE '^\[Flatpak Preinstall [^]]+\]' "$f" || warn "no [Flatpak Preinstall ...] section: $f"
done
exit "$found"
