# Install Homebrew for your user, with its small preinstall set
setup-brew:
  @fristad-setup-brew

# List the opt-in Homebrew bundles, or install one by name
install-bundle *bundle:
  @fristad-install-bundle {{bundle}}

# Install the default development toolchain (Node.js, Python, Go) with mise
setup-dev:
  @fristad-setup-dev
