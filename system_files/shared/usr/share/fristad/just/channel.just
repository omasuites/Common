# Show the active Gems channel
channel:
  @fristad-channel-current

# Switch the Gems channel (stable or testing), taking a snapshot first
channel-set channel:
  @fristad-channel-set "{{channel}}"

# Use the stable Gems channel
channel-stable:
  @fristad-channel-set stable

# Use the testing Gems channel
channel-testing:
  @fristad-channel-set testing
