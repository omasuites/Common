# Show the current bootc deployment, image and rollback target
bootc-status:
  fristad-update-lock run bash {{justfile_directory()}}/scripts/bootc-track.sh status

# Switch variant/channel, e.g. `ujust bootc-switch fristad-nvidia-gaming testing`
bootc-switch variant="fristad" channel="stable":
  fristad-update-lock run bash {{justfile_directory()}}/scripts/bootc-track.sh switch {{variant}} {{channel}}

# Update everything: uupd when present, else bootc+Flatpak, else mutable track
update-all:
  fristad-update-lock run bash {{justfile_directory()}}/scripts/bootc-track.sh update-all

# Menu badge check: exit 0 = newer image ready, 1 = up to date, 2 = unknown
check-image-badge:
  fristad-update-lock run bash {{justfile_directory()}}/scripts/bootc-track.sh badge
