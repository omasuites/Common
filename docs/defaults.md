# Defaults mechanism

How defaults in the layer reach a user's config, and how later changes reach existing users
without overwriting edits.

## Three paths

| Who | How |
|---|---|
| New user | `useradd` copies `/etc/skel` (from `fristad/etc/skel/.config/...`). Nothing else runs. |
| Existing user, new default | A versioned **setup hook** ships with the image update and runs once. |
| Anyone, reset to default | Pristine defaults live under `/usr/share/fristad/defaults/`. `config` there is a symlink to `/etc/skel/.config`, so there is one copy. |

A hook never overwrites a file the user edited. Re-applying is an explicit action that backs up first.

## Hooks

Files: `/usr/share/fristad/hooks/<scope>/NNNN-name.sh`, mode `100755` (CI enforces it).
The name is the version: four digits, run in sorted order, each applied once.

| Scope | Runs as | When | Unit |
|---|---|---|---|
| `system` | root | at boot, after `local-fs.target` | `fristad-system-hooks.service` |
| `user` | the user | at login (`default.target`) | `fristad-user-hooks.service` |
| `session` | the user | when the graphical session starts | `fristad-session-hooks.service` |

Why this split: `system` and `user` hooks need no session, so they run as early as they can and
a headless image gets them too. `session` is for work that needs a running session, such as
Flatpak preinstalls and brew setup. First-boot versus first-login is therefore decided by scope,
not by a separate mechanism.

### State and logging

- State: system `/var/lib/fristad/hooks/system/`, user and session `~/.local/state/fristad/hooks/<scope>/`.
- `applied/<id>` holds `status=ok|failed`, hook sha256, time, attempts. A hook with `status=ok` never runs again.
- `hooks.log` in the state dir, plus the journal (`journalctl -u fristad-system-hooks`, `journalctl --user -u fristad-user-hooks`).

### Failure behaviour

- The runner always exits 0 for `run`. A failing hook is logged and recorded, later hooks still run, login is never blocked.
- The system unit is not ordered before `systemd-user-sessions.service` for the same reason. A user hook can therefore run before a system hook has finished; hooks must not depend on each other across scopes.
- Each hook has a timeout (120 s). A failed hook is retried on the next run, up to 3 attempts, then skipped with a warning naming the re-apply command.

### Writing a hook

Source `$FRISTAD_HOOK_LIB` and use `fristad_install_default SRC DEST [OLD_SHA256...]`:

- DEST missing: installed. DEST equals SRC: nothing to do.
- DEST matches a listed old hash (the file was never edited): replaced.
- DEST differs: kept, and the log says where the new default is.
- With `FRISTAD_FORCE=1` (re-apply only): DEST is backed up under `$FRISTAD_HOOK_BACKUP_DIR`, then replaced.

Hooks must be idempotent. Environment: `FRISTAD_HOOK_ID`, `FRISTAD_HOOK_SCOPE`, `FRISTAD_DEFAULTS_DIR`,
`FRISTAD_HOOK_BACKUP_DIR`, `FRISTAD_FORCE`, `FRISTAD_HOOK_LIB`.

### Commands

```sh
ujust hooks                                  # list hooks and state
ujust hooks-reapply user 0001-name.sh        # re-run with backup
```

## Migrations decision

Fristad's old `migrations/*.sh` were one-time repairs for a mutable Arch install, tracked by markers
in `$HOME`. Under bootc an image update replaces `/usr` wholesale, so what remains is exactly what a
hook is: a versioned, idempotent change to `/etc` or `$HOME`. **Migrations are folded into hooks.**
There is no separate runner. The nine existing migration scripts are not imported, and the
commands that ran them are removed (`fristad-migrate`, `fristad-migrate-notify`, the
`fristad-update-user-notify` wrapper, the `ujust migrate` recipe, and the migration step in
`fristad-update` and `fristad-provision-user`). A change that still matters gets rewritten as a hook.

## What image build must do

Units carry `[Install]` sections and ship presets (`91-fristad-hooks.preset`). The image factory must run
`systemctl preset-all` and `systemctl --global preset-all` so they are enabled.

## Tests

- `tests/hooks-test.sh`: the runner against a temporary `$HOME`. Covers a fresh user, an unedited old
  default, an edited file, apply-once, failing and hanging hooks, the retry cap, and forced re-apply with backup.
- `tests/systemd-container-test.sh`: boots systemd in a pinned Arch container with the layer copied onto `/`,
  plus test fixtures (one default in skel and `/usr/share/fristad/defaults`, one system hook, one user hook).
  It checks, through the real units and presets:
  - the system hook unit runs as root at boot and records state;
  - a user created after boot gets the default and the desktop configs from skel;
  - user managers started through logind run the user hook unit; an existing user's unedited old default
    is updated, an edited file is kept and logged, state is owned by the user;
  - re-apply backs up and replaces; the session unit is enabled.
  Both run in CI and block.

## Not proven yet

The container test does not boot a kernel and has no graphical session, so `session` hooks and the
desktop are not exercised. The full acceptance proof (a booted image, fresh user via skel, existing user
via hook, edited file untouched, desktop up) still needs a VM built from a published Common digest. No real
default change ships as a hook yet; the first one should land with that proof.
