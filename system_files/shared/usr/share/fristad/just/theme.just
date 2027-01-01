# Pick a bundled or installed theme interactively
pick-theme:
  @fristad-theme-switcher

# Apply a theme by name
set-theme name:
  @fristad-theme-set "{{name}}"

# List available themes
list-themes:
  @fristad-theme-list

# Install an extra theme from a git repository
install-theme url:
  @fristad-theme-install "{{url}}"

# Update extra themes installed from git
update-themes:
  @fristad-theme-update
