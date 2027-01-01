# Update Fristad and system packages (the intended update path)
update *args:
  @fristad-known-issues --notice || true
  @fristad-update {{args}}
  @fristad-update-health --post-update || true

# Check whether Fristad or Arch updates are available
update-check:
  @fristad-update-available
