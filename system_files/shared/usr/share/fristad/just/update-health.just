# Check post-update health and offer a Snapper rollback if something broke
update-health *args:
  @fristad-update-health {{args}}
