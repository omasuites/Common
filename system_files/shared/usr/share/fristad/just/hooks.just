# List setup hooks and whether they have been applied
hooks:
  @for s in system user session; do echo "== $s"; /usr/libexec/fristad/hook-runner list $s; done

# Re-apply one user or session hook by id, backing up any file it replaces
hooks-reapply scope id:
  @/usr/libexec/fristad/hook-runner reapply {{scope}} {{id}}
