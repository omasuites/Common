---
name: fristad
description: >
  REQUIRED for end-user customization of an Fristad desktop, and when editing ANY file in ~/.config/
  (hypr, fristad, alacritty, foot, kitty, ghostty). Triggers: Hyprland, keybindings, monitors, window
  rules, gaps, borders, blur, opacity, animations, workspaces, the bar, dock and widgets, themes, fonts,
  backgrounds, terminal config, default apps (browser, terminal, editor), web apps, installing software,
  environment variables, keyboard layouts, language, power profiles, night light, idle, lock screen,
  screenshots, screen recording, reminders, and user-facing fristad commands. Not for Fristad source
  development (`fristad dev link`). Making a new theme, shell plugin, or app follows
  fristad-make-theme, fristad-make-plugin, or fristad-make-app instead, and
  reporting a bug or contributing upstream follows fristad-contribute.
---

# Fristad Skill

Manage [Fristad](https://github.com/HuntedRaven7/Fristad) Linux systems - a beautiful, fun, agentic Arch Linux distribution with Hyprland.

This skill is for end-user customization on installed systems.
It is not for contributing to Fristad source code.

## Topic Guides

Deeper instructions for common areas live next to this file. Read the
matching guide before starting:

- [`hyprland.md`](hyprland.md) - keybindings, monitors, window look and feel, keyboard and touchpad, window rules
- [`shell.md`](shell.md) - the Fristad shell: bar layout, dock, built-in widgets, idle behavior
- [`theming.md`](theming.md) - switching and tweaking themes, backgrounds, fonts, icons, and the boot screen
- [`apps.md`](apps.md) - default apps, web app and TUI launchers, installing and removing software
- [`system.md`](system.md) - environment variables, toggles, language, power, network, audio, security, updates
- [`hooks.md`](hooks.md) - automation hooks that run on system events
- [`capture.md`](capture.md) - screenshots, screen recordings, OCR and QR capture, and file sharing

Making something new has a skill of its own: `fristad-make-theme`, `fristad-make-plugin`, and `fristad-make-app`. Reporting a bug or contributing a fix upstream follows `fristad-contribute`.

## Critical Safety Rules

For privileged commands, follow the Privilege Escalation rules below: `sudo` when a terminal is available for the password prompt, `pkexec` with a reason for its dialog when it is not. Do not wrap commands that already manage privilege elevation themselves.

**For end-user customization tasks, NEVER modify anything in `/usr/share/fristad/`** - but READING is safe and encouraged.

This directory is owned by the fristad package. Any local changes will be
overwritten on the next `fristad update`.

```
/usr/share/fristad/     # READ-ONLY - NEVER EDIT (reading is OK)
├── bin/                    # Command source (packaged binaries are on PATH)
├── config/                 # Default config templates
├── themes/                 # Stock themes
├── default/                # System defaults
├── shell/                  # Fristad shell source and defaults
├── migrations/             # Update migrations
└── install/                # Installation scripts
```

**Reading `/usr/share/fristad/` is SAFE and useful** - do it freely to:
- Understand how fristad commands work: `fristad theme set --help` or `cat $(which fristad-theme-set)`
- See default configs before customizing: `cat "$FRISTAD_PATH/config/fristad/shell.json"`
- Check stock theme files to copy for customization
- Reference default hyprland settings: `cat /usr/share/fristad/default/hypr/*`

**Always use these safe locations instead:**
- `~/.config/` - User configuration (safe to edit)
- `~/.config/fristad/themes/<custom-name>/` - Custom themes
- `~/.config/fristad/hooks/` - Custom automation hooks

If the request is to develop Fristad itself, this skill is out of scope. Follow repository development instructions instead of this skill.

## Privilege Escalation

For an interactive script or command run in a visible terminal, use `sudo` for
privileged work. Fristad may grant passwordless `sudo` access to particular
commands, and the terminal is the appropriate place to request a password
when one is needed.

Use `pkexec` only when the caller cannot interact with a terminal or cannot
enter a password there, such as a command launched by an agent or a graphical
background process. Do not replace `sudo` with `pkexec` merely because a
command changes system state.

The one exception is installing an app Fristad curates (a coding agent, an
_Install > CLI_ tool, `gh`, an AI desktop app): use `fristad-pkg-add-curated`,
from a terminal or not. Its polkit action is what lets the machine's own
session install without a password while SSH still asks, which `sudo` can't
tell apart.

When you run `pkexec` yourself, give the password dialog a reason. Without one, the dialog shows who is asking (when it can tell) and the command, shortened once the command gets long. That tells the person what will run, but not why. Set the reason directly before `pkexec`, in the same shell command, using one array for both:

```bash
cmd=(install -d -m 0755 /etc/myapp)
fristad-shell -q fristad.polkit expect "${cmd[*]}" "Claude needs a system configuration directory for MyApp"
pkexec "${cmd[@]}"
```

The reason appears only on a prompt whose command line matches the one you gave it. That is the command after `pkexec`, with each argument joined by single spaces. A bare program name also matches the full path pkexec finds for it. Keep `pkexec`'s own options out of the array (`pkexec --user postgres "${cmd[@]}"`), because they are not part of the command line. The array keeps the two in step. Typing the command twice may not match, because globs, `$` and quoting expand differently inside a string. If they don't match, nothing fails: the dialog just has no reason. The reason replaces the line that names who is asking, and it is shown on a single line, so name yourself and keep it short. Your command still appears on its own line beneath the reason, so don't repeat it. A reason is used once, by the next matching prompt within a minute, and only the latest one is kept. Give each `pkexec` its own reason, and run them one at a time.

## System Architecture

Fristad is built on:

| Component | Purpose | Config Location |
|-----------|---------|-----------------|
| **Arch Linux** | Base OS | `/etc/`, `~/.config/` |
| **Hyprland** | Wayland compositor/WM | `~/.config/hypr/` |
| **Fristad shell** | Bar, dock, notifications, panels, OSD (Quickshell) | `~/.config/fristad/shell.json` |
| **Launcher/menus** | Quickshell menu | `~/.config/fristad/extensions/fristad-menu.jsonc` |
| **foot** (default), Alacritty, Kitty, Ghostty | Terminals | `~/.config/<terminal>/` |
| **UWSM** | Session and its environment | `~/.config/uwsm/env.d/` |

The default apps are foot, Google Chrome, Plain (editor), Folio (files), and Omaview (images, video, music); [`apps.md`](apps.md) has the full list and how to change each.

## Command Discovery

Fristad ships a single `fristad` CLI that dispatches to all `fristad-*` binaries via `fristad <group> <action>`. Always prefer this form — it is self-documenting and stable. The underlying `fristad-*` binaries still exist on `PATH` and remain safe to read for source. The one exception is diagnostics: run `fristad-debug --no-sudo --print` directly. On a package install it lives outside the directory the `fristad` router searches, so `fristad debug` can fail there with "Unknown Fristad command".

```bash
# List every documented command and its summary (--all includes hidden commands)
fristad commands

# Show the commands inside a group
fristad theme --help
fristad refresh --help
fristad restart --help

# Show help for a specific command (does not execute it)
fristad theme set --help

# Machine-readable listing (binary, route, summary, args, aliases)
fristad commands --json

# Read a command's source to understand it
cat $(which fristad-theme-set)
```

### Command Groups

Run `fristad --help` for the full list. The most common groups:

| Group | Purpose | Example |
|-------|---------|---------|
| `fristad default` | Default browser, terminal, editor, dictation, agent | `fristad default browser firefox` |
| `fristad refresh` | Reset config to defaults (backs up first) | `fristad refresh shell` |
| `fristad restart` | Restart a service/app | `fristad restart shell` |
| `fristad toggle` | Toggle feature on/off | `fristad toggle idle` |
| `fristad theme` | Theme and background | `fristad theme set <name>` |
| `fristad font` / `icons` | Monospace font, app icon set | `fristad font set <name>` |
| `fristad bar` / `dock` | Bar and dock layout | `fristad bar position bottom` |
| `fristad hyprland` | Windows, monitors, layouts | `fristad hyprland monitor scaling --monitor DP-1 1.5` |
| `fristad display` | Text scaling everywhere | `fristad display text size 14` |
| `fristad device` | Touchpad, touchscreen, keyboard top row | `fristad device touchpad off` |
| `fristad plugin` | Manage/clone shell plugins | `fristad plugin clone fristad.clock` |
| `fristad hook` | Install automation hooks | `fristad hook install theme-set <script>` |
| `fristad install` / `remove` | Curated software installers | `fristad install browser firefox` |
| `fristad pkg` | Package management | `fristad pkg add <pkg>` |
| `fristad webapp` / `tui` | Launchers for web apps and terminal apps | `fristad webapp install` |
| `fristad launch` | Launch apps | `fristad launch browser` |
| `fristad capture` | Screenshots, recordings, OCR, QR | `fristad capture screenshot` |
| `fristad language` / `region` | Display language, date and number formats | `fristad language da` |
| `fristad powerprofiles` | Power profile per power source | `fristad powerprofiles set battery power-saver` |
| `fristad setup` | Interactive setup wizards | `fristad setup security fingerprint` |
| `fristad agent` | Coding agents, accounts, local models | `fristad agent account list` |
| `fristad reminder` | Desktop notification reminders | `fristad reminder 15 "Pickup Jack"` |
| `fristad update` / `snapshot` | System updates and snapshots | `fristad update` |

## Configuration Locations

Hyprland config lives in `~/.config/hypr/` — see [`hyprland.md`](hyprland.md).
The Fristad shell (bar, notifications, plugins, idle) is configured in
`~/.config/fristad/shell.json` — see [`shell.md`](shell.md).

### Terminals

```
~/.config/alacritty/alacritty.toml
~/.config/foot/foot.ini
~/.config/kitty/kitty.conf
~/.config/ghostty/config
```

**Command:** `fristad restart terminal`

### Other Configs

| App | Location |
|-----|----------|
| btop | `~/.config/btop/btop.conf` |
| fastfetch | `/etc/fastfetch/config.jsonc` default; `~/.config/fastfetch/config.jsonc` user override |
| lazygit | `~/.config/lazygit/config.yml` |
| starship | `~/.config/starship.toml` |
| git | `~/.config/git/config` (name and email: `fristad setup git`) |
| tmux | `~/.config/tmux/tmux.conf` (`fristad restart tmux`) |
| Shell aliases and exports | `~/.bashrc` |
| Desktop environment variables | `~/.config/uwsm/env.d/` (see [`system.md`](system.md)) |
| Which app opens a file type | `~/.config/mimeapps.list` (see [`apps.md`](apps.md)) |

## Safe Customization Patterns

### Edit User Config Directly

For simple changes, edit files in `~/.config/`:

```bash
# 1. Read current config
cat ~/.config/hypr/bindings.lua

# 2. Backup before changes
cp ~/.config/hypr/bindings.lua ~/.config/hypr/bindings.lua.bak.$(date +%s)

# 3. Make changes with Edit tool

# 4. Apply changes
# - Hyprland: auto-reloads on save, but MUST validate with `hyprctl reload` and `hyprctl configerrors`
# - Fristad shell: shell.json and user plugin code under ~/.config/fristad/plugins/ hot-reload on save
# - Menus/launcher: ~/.config/fristad/extensions/fristad-menu.jsonc hot-reloads on save
# - Terminals: apply with `fristad restart terminal` (reloads running terminals; foot picks changes up in new windows)
```

### Reset to Defaults -- ALWAYS SEEK USER CONFIRMATION BEFORE RUNNING

When customizations go wrong:

```bash
# Reset specific config (creates backup automatically)
fristad refresh shell
fristad refresh hyprland

# The refresh command:
# 1. Backs up current config with timestamp
# 2. Copies default from $FRISTAD_PATH/config/
# 3. Restarts the component where the refresh needs it (e.g. `refresh shell`)
```

## System Commands

```bash
fristad update                  # Full system update
fristad version                 # Show Fristad version
fristad-debug --no-sudo --print # Debug info (ALWAYS use these flags)
fristad system lock             # Lock screen
fristad system shutdown         # Shutdown
fristad system reboot           # Reboot
fristad system logout           # Log out
fristad system firmware         # Reboot into the BIOS/UEFI setup
```

**IMPORTANT:** Always run `fristad-debug` with `--no-sudo --print` flags to avoid interactive sudo prompts that will hang the terminal.

## Troubleshooting

```bash
# Get debug information (ALWAYS use these flags to avoid interactive prompts)
fristad-debug --no-sudo --print

# Reset specific config to defaults
fristad refresh <app>

# Refresh specific config file
# config-file path is relative to ~/.config/
# eg. `fristad refresh config hypr/hyprland.lua` will refresh ~/.config/hypr/hyprland.lua
fristad refresh config <config-file>

# Reset every Fristad config in $HOME to defaults (destructive)
fristad reinstall configs

# Reinstall all Fristad packages and reset every config (nuclear option;
# interactive, needs sudo and a visible terminal, offers a reboot)
fristad reinstall
```

Both reinstalls wipe customizations: confirm with the user before running either.

## Decision Framework

When user requests system changes:

1. **Is it a stock fristad command?** Use it directly
2. **Is it a config edit?** Edit in `~/.config/`, never `/usr/share/fristad/`
3. **Is it a theme customization?** Follow [`theming.md`](theming.md); overlay or fork into `~/.config/fristad/themes/`, never edit a stock theme
4. **Is it automation?** Follow [`hooks.md`](hooks.md); use `fristad hook install` and the hook `.d` directories
5. **Is it a package install?** Prefer a curated `fristad install ...` when one exists, else `fristad pkg add <pkgs...>` (or `fristad pkg aur add <pkgs...>` for AUR-only packages); see [`apps.md`](apps.md)
6. **Is it which app opens something?** Use `fristad default ...` or `xdg-mime`; see [`apps.md`](apps.md)
7. **Is it an environment variable?** `~/.bashrc` for terminals, `~/.config/uwsm/env.d/` for the desktop; see [`system.md`](system.md)
8. **Is it built-in shell/plugin code?** Follow [`shell.md`](shell.md); clone it with `fristad plugin clone`, never edit the packaged copy
9. **Unsure if command exists?** Run `fristad commands` (or `fristad <group> --help` for one group)

### Reminder Requests

When the user asks to set a reminder, use `fristad reminder <minutes> [message]` directly. Convert natural language durations to minutes and title-case short reminder labels when appropriate.

```bash
fristad reminder 15 "Pickup Jack"
fristad reminder 60 "Check laundry"
fristad reminder show
fristad reminder clear
```

## Out of Scope

This skill intentionally does not cover Fristad source development. Do not use this skill for:
- Editing files in `/usr/share/fristad/` (`bin/`, `config/`, `default/`, `shell/`, `themes/`, `migrations/`, etc.)
- Creating or editing migrations
- Running `fristad dev ...` commands

## Example Requests

- "Change my theme to catppuccin" -> `fristad theme set catppuccin`
- "Add a keybinding for Super+E to open file manager" -> Check existing bindings first, then use `o.rebind` to replace one or `o.bind` to add one in `~/.config/hypr/bindings.lua`
- "Configure my external monitor" -> `fristad hyprland monitor scaling|resolution|rotate --monitor <name> ...`; edit `~/.config/hypr/monitors.lua` only for the extras in hyprland.md (disabled outputs, 10-bit, VRR, unlisted modes)
- "Make the window gaps smaller" -> Edit `~/.config/hypr/looknfeel.lua` (`fristad hyprland window gaps toggle` turns them off entirely)
- "Make windows square" -> `fristad hyprland corners sharp`
- "Turn on night light" -> `fristad toggle nightlight` (for a schedule, see `system.md`: hyprsunset must also be started from `autostart.lua`)
- "Make Firefox my default browser" -> `fristad default browser firefox` (installs it first if it's missing)
- "Use Ghostty instead of foot" -> `fristad install terminal ghostty` (installs it and makes it the default)
- "Open PDFs in another app" -> `xdg-mime default <app>.desktop application/pdf`
- "Add YouTube as an app" -> `fristad webapp install "YouTube" https://youtube.com <icon-url>`
- "Show a 12-hour clock" -> `fristad bar set fristad.clock format "h:mm AP"`
- "Move the bar to the bottom" -> `fristad bar position bottom`
- "Keep my laptop awake" -> `fristad toggle idle stay-awake`
- "Add a Danish keyboard layout" -> `kb_layout = "us,dk"` in `~/.config/hypr/input.lua` (or `fristad setup keyboard`)
- "Set an environment variable for all apps" -> A file in `~/.config/uwsm/env.d/`, applied at next login
- "Make text bigger everywhere" -> `fristad display text size <9-20>`
- "Set a reminder to pickup jack in 15 minutes" -> `fristad reminder 15 "Pickup Jack"`
- "Show my reminders" -> `fristad reminder show`
- "Clear all reminders" -> `fristad reminder clear`
- "Customize the catppuccin theme colors" -> Overlay: put an edited `colors.toml` in `~/.config/fristad/themes/catppuccin/`, then re-apply the theme (see `theming.md`)
- "Run a script every time I change themes" -> Install it with `fristad hook install theme-set <script>`
- "Change how workspace labels are rendered" -> Clone `fristad.workspaces`, which switches the bar to `<username>.workspaces`, then edit the clone
- "Lock after ten minutes" -> Set `idle.lock` to `600` in `~/.config/fristad/shell.json`
- "Reset shell/bar to defaults" -> `fristad refresh shell`
- "Record my screen" -> `fristad screenrecord --fullscreen`, then `fristad screenrecord --stop-recording` (see `capture.md`)
- "Report this bug to Fristad" -> Follow the fristad-contribute skill
