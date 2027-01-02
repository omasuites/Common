# Desktop content landed in `fristad/` (issue #5)

Source: Fristad @ `source-commit.txt`, copied from a git checkout.

| Fristad | Common (`system_files/fristad/`) | Notes |
|---|---|---|
| `bin/` (659 of 676) | `usr/bin/` | All `100755`. `usr/share/fristad/bin` is a symlink to `../../bin` because scripts call `$FRISTAD_PATH/bin/...`. |
| `shell/` | `usr/share/fristad/shell/` | Quickshell bar/shell, unchanged. |
| `themes/` | `usr/share/fristad/themes/` | 25 bundled themes, Tokyo Night stays the default. **No wallpapers.** |
| `icons/` | `usr/share/fristad/icons/` | arcade, original, papercraft sets with CREDITS. |
| `applications/` | `usr/share/fristad/applications/` and first-party entries also in `usr/share/applications/` | Web-app entries (Netflix, Spotify, ...) stay as pristine templates only. |
| `assets/` | `usr/share/fristad/assets/` | Fristad logo and mark (own identity). |
| `default/{plymouth,splash,themed,fonts,applications}` | `usr/share/fristad/default/...` | Plymouth/greetd branding, theme templates, fonts. The rest of `default/` is left for the defaults mechanism (#4). |

## Not copied, with reason

- `themes/*/backgrounds/` and `themes/wallpapers/` (about 15 MB): owner decision, Common ships no wallpapers for now. Own wallpapers are added later. `fristad-theme-bg-next` handles an empty directory by showing a notification, and user backgrounds in `~/.config/fristad/backgrounds/<theme>/` still work.
- `bin/fristad-migrate`, `fristad-migrate-notify`, `fristad-update-user-notify`: migrations are folded into hooks (see `docs/defaults.md`).
- `bin/fristad-dev-*` (13 commands): they expect a Fristad repo checkout (`rename-omarchy-to-fristad.sh`, `scripts/`) that does not exist on an installed system.

## Gates

- Exec bit on every `usr/bin` file: passes (blocking, read from git index).
- Rename/branding gate: passes with 6 allowlisted files, each with a reason in `scripts/branding-allow.txt` (license attribution for Omarchy v4.6.3 icon templates, one nominative comment, the third-party VS Code extension id `Bjarne.hackerman-omarchy`).
- Secret gate: the generic assignment pattern now requires a literal value; it flagged variable assignments in 6 scripts before.
- `bash -n` over every shell command and `py_compile` over Python commands: pass.
- shellcheck, shfmt and qmllint were not installed locally, so those were not run here. CI runs them as warn + issue.
- Size: `fristad` 20 MiB, `shared` 0.4 MiB. `scripts/size-budget.txt` is set just above those numbers as the first ratchet.

## Not verified

Acceptance needs a desktop booted from an image that consumes this layer, with a screenshot per CI run. No such image exists yet (image factory), so the desktop is untested.

## System and hardware defaults from `default/`

Landed under `usr/share/fristad/default/{systemd,udev,polkit,wireplumber,alsa,audio,camera,v4l2-relayd}`,
unchanged. That is the path `bin/` scripts read (`$FRISTAD_PATH/default/...`), and Fristad's hardware
setup copies a file into `/etc` or `/usr/lib` only when the matching hardware is present. Shipping them
straight into `/usr/lib` would apply a Framework udev rule or a laptop lid-wake sleep hook to every machine.

Active by default, as symlinks to the single copy:
- `usr/share/polkit-1/actions/*.policy` (2 files)
- `usr/lib/systemd/system/plocate-updatedb.service.d/10-fristad.conf`

Not landed, image factory owns boot:
- `default/{boot,initcpio,limine,libalpm,pacman,snapper}` (initramfs, bootloader, pacman hooks, snapshots).
- Units that tie to them: `fristad-boot-sync.service`, `fristad-boot-confirm.service`, user `fristad-boot-notify.service`.
- From `etc/`: `initcpio/`, `mkinitcpio.conf.d/`, `limine-entry-tool.d/`, and `fristad-shutdown-ramfs.timer` (needs mkinitcpio). The Plymouth splash needs an initramfs hook; the factory must provide it.
- `fristad-migrate-notify.service` (migrations are hooks now).

Skipped because the source link is already broken in Fristad: three `default/alsa/ucm2/conf.d/*` symlinks whose
`ucm2/Qualcomm/...` targets do not exist there (`glymur/COMPAL-QualcommGlymur-V0.04-NY4P9.conf`,
`x1e80100/HP-HPEliteBookUltraG1q14inchNotebookAIPC-ConfigID-8CBE.conf`, `x1e80100/X1E80100-HP-ELITEBOOK-ULTRA-G1Q.conf`).
`validate-tree.sh` now fails on dangling symlinks.

Copied but unclassified, so **inactive** until decided: `default/systemd/{faster-shutdown.conf,timesyncd.conf.d,zram-generator.conf.d,user@.service.d,user/app.slice.d}`.
Fristad's install scripts do not reference them, so it is unknown whether they should be always on.
