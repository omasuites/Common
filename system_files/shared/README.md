# shared

Variant-agnostic defaults. A headless image copies this whole subtree.

- `etc/`: system defaults (sysctl, modprobe, nftables, profile.d, ...).
- `etc/skel/`: only defaults that every variant shares.
- `usr/share/`: ujust recipes, Brewfiles, Flatpak preinstalls, setup hooks, completions.
- `usr/lib/`: systemd units and presets, sysusers, tmpfiles, udev rules.

Must not reference anything in `../fristad/` or require a desktop session.
`scripts/check-shared-headless.sh` fails CI when a non-comment line here names a command that only
exists in `fristad/usr/bin`. `ujust` lives here; recipes that call desktop commands live in
`fristad/usr/share/fristad/just/`, and the generated justfile imports them optionally.
