# shared

Variant-agnostic defaults. A headless image copies this whole subtree.

- `etc/`: system defaults (sysctl, modprobe, nftables, profile.d, ...).
- `etc/skel/`: only defaults that every variant shares.
- `usr/share/`: ujust recipes, Brewfiles, Flatpak preinstalls, setup hooks, completions.
- `usr/lib/`: systemd units and presets, sysusers, tmpfiles, udev rules.

Must not reference anything in `../fristad/` or require a desktop session.
