# Ensure the Flathub remote is configured for Flatpak apps
setup-flathub:
  @fristad-flatpak-ensure-flathub

# Install a curated app from Arch packages in a floating terminal
install-app name packages:
  @fristad-install-app "{{name}}" "{{packages}}"

# Install Arch packages by name
install-package *packages:
  @fristad-pkg-add {{packages}}

# Install AUR packages through the configured AUR helper
install-aur *packages:
  @fristad-pkg-aur-add {{packages}}

# Browse and install AUR packages interactively
browse-aur:
  @fristad-pkg-aur-install

# Install a supported browser
install-browser:
  @fristad-install-browser

# Install a Nerd Font package and switch the system to it
install-font name package family:
  @fristad-install-font "{{name}}" "{{package}}" "{{family}}"
