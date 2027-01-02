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
