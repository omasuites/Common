#!/usr/bin/env bash
# Test fixture: proves the system unit ran as root at boot.
echo "$(id -u) $FRISTAD_HOOK_SCOPE" > /var/lib/fristad-test-system-hook
