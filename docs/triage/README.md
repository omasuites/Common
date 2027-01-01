# Fresh-copy triage from Fristad `main`

Source: `github.com/HuntedRaven7/Fristad` at commit in `source-commit.txt`.
Method: copy fresh from a git checkout (no history), so modes and symlinks come from
git itself. After the copy, Common is the source of truth for the copied content.

Generated inventories (rerun `scripts/triage-inventory.sh <checkout>`):

| File | Content |
|---|---|
| `dirs.tsv` | top-level dir, files, exec-bit files, symlinks |
| `modes-symlinks.tsv` | every `100755` file and every symlink with its target |
| `binary-assets.tsv` | sha256, size, path of every image/font/cert/archive |

## Disposition of every top-level entry

Status: **todo** = to be copied by the named issue, **excluded** = not Common, **decide** = blocked on an owner decision.

| Fristad path | Files | Disposition | Destination / owner | Status |
|---|---:|---|---|---|
| `etc/` | 106 | Split by who needs it. Server-safe (sysctl, modprobe, sysusers, tmpfiles, udev, NetworkManager, journald/oomd/resolved, containers, mise, profile.d, nsswitch, security, pam.d, sudoers.d) to `shared/etc/`. Desktop-only (plymouth, greetd, cups, pipewire/wireplumber, xkb, kitty, fastfetch, initcpio, mkinitcpio, limine, intel_lpmd, Hyprland/session units) to `fristad/etc/`. Security-sensitive files reviewed first, see below. | #6 | todo |
| `system_files/` | 9 | `shared/` as is (already FHS). Brewfiles, Flatpak preinstall, presets, mise tools, containers policy. `usr/lib/prepare-root.conf` is image assembly, goes to the image factory. | #6 | todo |
| `ujust.d/` | 15 | `shared/usr/share/fristad/just/` | #6 | todo |
| `completions/` | 3 | `shared/usr/share/...` (bash, zsh, fish). `basecamp` is a real CLI installer entry, not branding. | #6 | todo |
| `config/` | 52 | `fristad/etc/skel/.config/`. Files that must not be user-editable defaults go to `fristad/usr/share/fristad/config/`. | #4, #5 | todo |
| `default/` | 379 | Largest judgment area. Per subdir: `bash`, `bashrc`, `environment.d`, `fontconfig`, `gtk`, `hypr`, `uwsm`, `xcompose`, `xdg-terminal-exec` are user defaults (skel + pristine copy in `/usr/share/fristad/`); `systemd`, `udev`, `polkit`, `plymouth`, `wireplumber`, `alsa`, `audio`, `camera`, `v4l2-relayd` are system defaults; `boot`, `initcpio`, `limine`, `libalpm`, `pacman`, `snapper` are image-build/boot (image factory); `themed` is theme templates; `fonts`, `splash` are assets. 7 symlinks in `default/alsa/ucm2/`. | #4, #5, #6 | todo |
| `bin/` | 676 | `fristad/usr/bin/`. All 676 are `100755`; must stay so. Commands that only make sense on a mutable Arch install (`fristad-pkg-*`, `fristad-update-pacman*`, `fristad-reinstall*`, `fristad-dev-*`) are reviewed before landing. | #5 | todo |
| `shell/` | 277 | `fristad/usr/share/fristad/shell/` (Quickshell). 9 exec files. | #5 | todo |
| `themes/` | 201 | `fristad/usr/share/fristad/themes/`. 33 MB, 5 largest are 1.5-2 MB each. Wallpapers: source undecided, nothing imported. | #5 | decide |
| `icons/` | 337 | `fristad/usr/share/icons/` or `.../fristad/icons/`. Size budget measured first. | #5 | todo |
| `applications/` | 66 | `fristad/usr/share/applications/`. Cut `oma-` apps, review web-app entries. | #5 | todo |
| `assets/` | 12 | Logos/marks, `fristad/usr/share/fristad/`. Policy: no Omarchy logos. | #5 | todo |
| `migrations/` | 10 | Pending the migrations-vs-hooks decision in #4. Not copied. | #4 | decide |
| `install/` | 106 | Split per script: running-system config becomes hooks (#4); package lists go to the image factory; installer steps go to the installer repo. | #4 | todo |
| `agents/` | 10 | Agent instruction files. Swept for personal content first. Not copied by default; `fristad-agent-*` commands are in `bin/`. | #5 | decide |
| `common/` | 1 | Old in-repo `Containerfile`; superseded by this repo's. | n/a | excluded |
| `build_files/`, `images/` | 5, 5 | Image assembly. | image factory | excluded |
| `setup/` | 18 | Installer. | installer repo | excluded |
| `scripts/`, `test/`, `.github/`, `justfile`, `renovate.json` | 24, 423, 47 | Fristad repo tooling and tests. | stays in Fristad | excluded |
| `docs/`, `plans/`, `README.md`, `AGENTS.md`, `CONTRIBUTING.md` | 41, 7 | Fristad documentation. Relevant pages (`common-layer.md`, `file-layout.md`, `migrations.md`) inform this repo's docs. | stays in Fristad | excluded |
| `LICENSE`, `NOTICE` | 2 | Copied verbatim as `LICENSE-MIT` and `NOTICE`. | repo root and `shared/usr/share/licenses/fristad-common/` | done |

## Sweep results (Fristad @ source commit)

Secrets and PII:
- Private keys, GitHub/AWS/Slack/API tokens: none found.
- Credential-like filenames: one, `default/boot/fristad-secure-boot-ca.pem`. It is a **certificate**, not a key, and its subject is the Omacom Foundation / Omarchy CA. It is upstream identity, so it is **not copied**. The owner decides whether Fristad needs its own CA (image factory concern).
- Email/host references: `edward.tarxz.zip` (Gems repo URL, maintainer address pattern in `bin/fristad-update-aur-pkgs`), `git@github.com`, example addresses. Public package-repo endpoints, not secrets. Left to the owner to confirm as acceptable in a public GHCR layer.
- Home paths (`/home/<user>`): none.

Upstream branding (`omarchy`, `oma-`), files with hits by area: `bin` 9, `default` 8, `themes` 26, `icons` 4, `completions` 3 (all `basecamp`, legitimate), `install` 1. Each one is resolved or allowlisted with a reason when its area lands; `scripts/check-policy.sh` blocks until then. `themes/` hits are mostly attribution in `CREDITS.md` files and need review against the asset policy.

## Security-sensitive `etc/` files (reviewed before landing in #6)

`etc/sudoers.d/*` (8), `etc/pam.d/*` (2), `etc/nsswitch.conf`, `etc/security/faillock.conf`, `etc/tmpfiles.d/fristad-nopasswd-sudo.conf`, `etc/systemd/system/user@.service.d`, `etc/gnupg/dirmngr.conf`, `etc/docker/daemon.json`. They get a line-by-line review with a note per file in the #6 PR, and `nopasswd`-style files are default-off unless the owner opts in (`docs/passwordless-sudo.md` in Fristad describes current behaviour).

## Exec bits, symlinks, binaries

- 890 files are `100755`, 7 are symlinks (all `default/alsa/ucm2/conf.d/*`). Full list in `modes-symlinks.tsv`.
- 230 binary assets (173 png, 57 svg, 1 ttf) plus one pem, with hashes in `binary-assets.tsv`. Nothing is silently dropped: every entry either lands with its hash unchanged or is listed as excluded in the PR that handles its area.
- Copies are made from a git checkout (`git archive`/`cp -a`), never a download zip, so modes and symlinks survive. CI does not chmod anything.

## License

Fristad is an MIT hardfork of Omarchy v4.6.3 (copyright David Heinemeier Hansson). Copied content carries that notice: `LICENSE-MIT` and `NOTICE` are at the repo root of Common and in the layer at `shared/usr/share/licenses/fristad-common/`, and `scripts/branding-allow.txt` lists the files where a nominative mention is required.
