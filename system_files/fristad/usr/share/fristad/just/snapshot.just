# Create a bootable pre-update Snapper snapshot
create-snapshot:
  @fristad-snapshot create

# List bootable Snapper snapshots
list-snapshots:
  @fristad-snapshot list

# Boot into a specific Snapper snapshot
boot-snapshot number:
  @fristad-snapshot boot "{{number}}"

# Restore a Snapper snapshot (interactive if no number is given)
restore-snapshot *args:
  @fristad-snapshot restore {{args}}
