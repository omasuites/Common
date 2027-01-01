# fristad

Desktop-only content. Copied by the desktop image in addition to `shared/`.

- `etc/skel/.config/`: desktop user defaults (hypr, ghostty, ...), applied to new users.
- `usr/bin/fristad-*`: desktop commands. Must be executable (`100755`) in git.
- `usr/share/fristad/`: Quickshell shell, pristine defaults, theme data.
- `usr/share/applications/`: `.desktop` entries.
- `usr/share/icons/`: icon assets.

Anything a headless image needs belongs in `../shared/` instead.
