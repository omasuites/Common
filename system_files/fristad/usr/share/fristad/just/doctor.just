# Check system health (pacman, Gems, Flatpak, paru, config, services, snapshots, disk)
doctor:
  @fristad-doctor

# Apply safe fixes for issues reported by doctor
fix-doctor:
  @fristad-doctor --fix
