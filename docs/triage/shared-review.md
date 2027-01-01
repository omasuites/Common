# Review of security-sensitive and excluded shared content

Source: Fristad @ `source-commit.txt`. Reviewed while landing #6.

## Landed in `shared/`, reviewed

| File | Finding | Action |
|---|---|---|
| `etc/sudoers.d/fristad-sudo-*`, `fristad-passwd-tries` | `Defaults` only (timeout 10 min, no lecture, 10 tries). No grants. | landed |
| `etc/tmpfiles.d/fristad-nopasswd-sudo.conf` | Removes time-boxed `99-fristad-nopasswd-*` grants at boot. Tightens, never grants. | landed |
| `etc/nsswitch.conf` | Matches Arch defaults (systemd, resolve, mdns_minimal). Missing NSS modules resolve as UNAVAIL. | landed, stale pacman-conflict header removed (irrelevant to a COPY layer) |
| `etc/security/faillock.conf` | `deny = 10` (default 3). Weaker lockout, a deliberate usability choice. | landed, **owner to confirm** |
| `usr/lib/systemd/system-preset/90-fristad-bootc.preset` | Enables `uupd.timer` and `bootc-fetch-apply-updates.timer`. The latter applies updates unattended. | landed, **owner to confirm auto-apply default** |

## Landed in `fristad/` (depend on desktop commands or session)

`sudoers.d/fristad-{chromium-claude,dns,theme-browser,theme-splash,tzupdate}`: each grant names one `/usr/bin/fristad-*` helper (or `timedatectl set-timezone` with a regex) with exact or pattern-restricted arguments, no wildcards over free text. Checked: no shell, no unrestricted arguments. `pam.d/fristad-login`, `greetd-greeter`: include greetd's stack, use `pam_exec` with fixed commands. Plymouth, initcpio, mkinitcpio, limine, pipewire, xkb, cups, Hyprland-session units.

sudoers files need mode `0440` on the image. Git stores only 644/755, so the image factory must set it (or a tmpfiles `z` rule added later).

## Not landed

| File | Reason |
|---|---|
| `system_files/etc/containers/policy.json` | `insecureAcceptAnything` default. Would disable signature verification image-wide and contradicts the cosign consumption contract. The image factory owns policy; set keyless verification of this repo's workflow identity. |
| `system_files/usr/lib/prepare-root.conf` | composefs/bootc assembly config. Image factory. |

## Divergence from the plan (issue #6)

- Preinstalled Flatpaks in Fristad: Chrome, Gradia, Discord. The issue also names LocalSend; it is not in Fristad, so not added here. Heroic on gaming is not present either.
- Preinstalled Brewfile in Fristad: `yq`, `hyperfine`. The issue names herdr, pi, cliamp, playwright-cli. Not changed without an owner decision.
- Flathub and FlatPark remote setup lives in `bin/fristad-flatpak-ensure-*` scripts (#5), not as data here.
- nftables ruleset: none found in Fristad. Not added.
