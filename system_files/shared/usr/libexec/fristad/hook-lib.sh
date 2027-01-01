# Helpers for setup hooks. Source with: . "$FRISTAD_HOOK_LIB"
# Rule: a hook never overwrites a file the user has edited.

fristad_log() { echo "[$FRISTAD_HOOK_ID] $*"; }

fristad_sha256() { sha256sum "$1" | cut -d' ' -f1; }

# fristad_install_default SRC DEST [OLD_SHA256...]
#   SRC          new default, normally under $FRISTAD_DEFAULTS_DIR
#   DEST         the user's (or system) file
#   OLD_SHA256   hashes of earlier shipped defaults; DEST matching one is pristine
# DEST missing                      -> installed
# DEST identical to SRC             -> nothing to do
# DEST matches an OLD_SHA256        -> replaced (user never edited it)
# DEST differs, FRISTAD_FORCE=1     -> backed up to $FRISTAD_HOOK_BACKUP_DIR, then replaced
# DEST differs otherwise            -> kept, a note says where the new default is
fristad_install_default() {
  local src=$1 dest=$2; shift 2
  [ -f "$src" ] || { fristad_log "missing default $src"; return 1; }
  local tmp
  _install() { mkdir -p "$(dirname "$dest")" && tmp=$(mktemp "$dest.fristad-XXXXXX") && cp -p "$src" "$tmp" && mv -f "$tmp" "$dest"; }
  if [ ! -e "$dest" ]; then _install && fristad_log "installed $dest"; return; fi
  local cur old; cur=$(fristad_sha256 "$dest")
  if [ "$cur" = "$(fristad_sha256 "$src")" ]; then fristad_log "current $dest"; return 0; fi
  for old in "$@"; do
    if [ "$cur" = "$old" ]; then _install && fristad_log "updated $dest (was an unedited older default)"; return; fi
  done
  if [ "${FRISTAD_FORCE:-0}" = 1 ]; then
    mkdir -p "$FRISTAD_HOOK_BACKUP_DIR$(dirname "$dest")" && cp -p "$dest" "$FRISTAD_HOOK_BACKUP_DIR$dest" || return 1
    _install && fristad_log "replaced $dest (backup in $FRISTAD_HOOK_BACKUP_DIR)"; return
  fi
  fristad_log "kept $dest: you edited it. New default: $src"
  return 0
}
