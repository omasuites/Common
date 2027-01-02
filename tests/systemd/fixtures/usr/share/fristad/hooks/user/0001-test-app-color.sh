#!/usr/bin/env bash
# Test fixture: ship color=new to existing users without touching edits.
. "$FRISTAD_HOOK_LIB"
fristad_install_default "$FRISTAD_DEFAULTS_DIR/fristad-test/app.conf" "$HOME/.config/fristad-test/app.conf" 73448de0a9cfb428de593513cf909d63c8e460947230ffd5e4df0c057f349d3c
