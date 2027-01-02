# Commands that assume a mutable Arch install

On a bootc image `/usr` is read-only and replaced on update, pacman cannot install
packages at runtime, and the image factory owns the kernel, initramfs and bootloader.
These commands were copied from Fristad unchanged and will fail or do the wrong thing
there. Generated from `grep` over `system_files/fristad/usr/bin` for pacman, paru, yay,
makepkg, limine, mkinitcpio, snapper and pacman-key, plus callers of `fristad-pkg-*`.

Nothing here is changed yet: each group needs a decision on what the command means on bootc.

## Boot, kernel and snapshot stack

Limine/mkinitcpio/snapper and hibernation setup. On bootc: image factory and `bootc rollback`/`bootc switch`. Proposed: drop, or replace with thin wrappers over bootc.

- `fristad-boot-backend` (10 refs)
- `fristad-kernel` (10 refs)
- `fristad-restore` (11 refs)
- `fristad-backup` (12 refs)
- `fristad-snapshot` (12 refs)
- `fristad-boot-rebuild` (18 refs)
- `fristad-hibernation-available` (1 refs)
- `fristad-system-factory-reset-finish` (1 refs)
- `fristad-hibernation-remove` (2 refs)
- `fristad-update-boot-splash` (2 refs)
- `fristad-system-factory-reset` (34 refs)
- `fristad-boot-switch` (38 refs)
- `fristad-boot-sync` (3 refs)
- `fristad-hibernation-setup` (3 refs)
- `fristad-boot-cmdline` (4 refs)
- `fristad-boot-sync-initcpio` (7 refs)
- `fristad-refresh-limine` (7 refs)

## System package management and update

pacman/AUR install, update, keyring and channel. On bootc, `ujust update` is uupd (image + Flatpak + brew). Proposed: drop the pacman paths, map `fristad-update` and channel commands to bootc/uupd.

- `fristad-apply-pacman` (12 refs)
- `fristad-refresh-pacman` (12 refs)
- `fristad-update-health` (13 refs)
- `fristad-update-keyring` (16 refs)
- `fristad-pkg-missing` (1 refs)
- `fristad-pkg-present` (1 refs)
- `fristad-update-pkg-prune` (1 refs)
- `fristad-update-restart` (1 refs)
- `fristad-version-pkgs` (1 refs)
- `fristad-channel-current` (2 refs)
- `fristad-pkg-add-curated` (2 refs)
- `fristad-update` (2 refs)
- `fristad-pkg-aur-add` (3 refs)
- `fristad-pkg-drop` (3 refs)
- `fristad-update-aur-pkgs` (3 refs)
- `fristad-update-keyring-wkd-sync` (3 refs)
- `fristad-update-pacman-guard` (3 refs)
- `fristad-version-channel` (3 refs)
- `fristad-pkg-install` (4 refs)
- `fristad-pkg-remove` (4 refs)
- `fristad-reinstall-pkgs` (4 refs)
- `fristad-update-orphan-pkgs` (4 refs)
- `fristad-update-pacman` (5 refs)
- `fristad-update-system-pkgs` (5 refs)
- `fristad-channel-set` (6 refs)
- `fristad-pkg-add` (6 refs)
- `fristad-pkg-aur-install` (6 refs)
- `fristad-update-system-pkgs-when-conflicted` (9 refs)

## App install/remove commands that call pacman directly

Proposed: per app, Flatpak, brew, baked into the image, or a clear "not available on this image" message.

- `fristad-install-gaming-gpu-lib32` (1 refs)
- `fristad-install-gaming-retroarch` (1 refs)
- `fristad-install-gaming-steam` (1 refs)
- `fristad-remove-service-dropbox` (1 refs)
- `fristad-install-openclaw-cli` (2 refs)
- `fristad-remove-launcher-entry` (2 refs)
- `fristad-setup-gaming` (2 refs)
- `fristad-setup-security-fingerprint` (2 refs)
- `fristad-setup-security-fingerprint-enroll` (2 refs)
- `fristad-setup-security-passwordless-login` (2 refs)
- `fristad-install-gaming-xbox-controllers` (8 refs)

## Incidental mentions

One-off checks or messages (doctor, debug, provisioning). Review individually.

- `fristad-provision-hardware` (13 refs)
- `fristad-apply-gpu-memory` (1 refs)
- `fristad-camera-guard` (1 refs)
- `fristad-first-boot-wizard` (1 refs)
- `fristad-launch-versions` (1 refs)
- `fristad-models` (1 refs)
- `fristad-reinstall-configs` (1 refs)
- `fristad-sudo-passwordless` (1 refs)
- `fristad-update-flatpaks` (1 refs)
- `fristad-version` (1 refs)
- `fristad-provision-owner` (25 refs)
- `fristad-agent-account-add` (2 refs)
- `fristad-bug-report` (2 refs)
- `fristad-debug` (2 refs)
- `fristad-lifecycle-dispatch` (2 refs)
- `fristad-doctor` (30 refs)
- `fristad-theme-set-splash-colors` (3 refs)
- `fristad-realtime-repair` (4 refs)

## Callers of `fristad-pkg-*`

These install apps through `fristad-pkg-add`/`fristad-pkg-install` (pacman). Whatever `fristad-pkg-*` becomes on bootc decides how all of them behave:

`fristad-boot-switch` `fristad-default-editor` `fristad-device-gpu-hybrid` `fristad-install-ai-chatgpt` 
`fristad-install-ai-claude` `fristad-install-ai-cli` `fristad-install-and-launch` `fristad-install-app` 
`fristad-install-browser` `fristad-install-cli-basecamp` `fristad-install-cli-hey` `fristad-install-dev-env` 
`fristad-install-dictation-hex` `fristad-install-dictation-superwhisper` `fristad-install-dictation-voxtype` 
`fristad-install-editor-emacs` `fristad-install-editor-helix` `fristad-install-editor-vscode` 
`fristad-install-editor-zed` `fristad-install-font` `fristad-install-gaming-battlenet` 
`fristad-install-gaming-epic` `fristad-install-gaming-geforce-now` `fristad-install-gaming-gpu-lib32` 
`fristad-install-gaming-heroic` `fristad-install-gaming-lutris` `fristad-install-gaming-retroarch` 
`fristad-install-gaming-steam` `fristad-install-gaming-tools` `fristad-install-gaming-xbox-controllers` 
`fristad-install-hermes-cli` `fristad-install-openclaw-cli` `fristad-install-preinstalls` 
`fristad-install-service-1password` `fristad-install-service-dropbox` `fristad-install-service-nordvpn` 
`fristad-install-service-signal` `fristad-install-service-sunshine` `fristad-install-service-tailscale` 
`fristad-install-t3code-app` `fristad-install-terminal` `fristad-models` `fristad-pkg-add-curated` 
`fristad-setup-git` `fristad-setup-input` `fristad-setup-security-fido2` `fristad-setup-security-sshd` 
`fristad-update-firmware` `fristad-update-keyring` `fristad-windows-vm`
