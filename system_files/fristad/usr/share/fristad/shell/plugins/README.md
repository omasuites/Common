# Built-in shell components

These components ship with Fristad and are compiled into the shell. The static
table in [`../services/ShellComponents.qml`](../services/ShellComponents.qml)
names each component's id, kind, entry point, and bar-widget presentation
metadata. There are no manifest files and no user plugin directory.

Services are mounted at startup. Panels, overlays, and menus are loaded on
demand unless marked `keepLoaded`. Bar widgets are registered into the bar's
widget registry and compiled when placed in `bar.layout` in `shell.json`.

| Component | id | kind | entry point |
|---|---|---|---|
| Bar | `fristad.bar` | `bar` | `bar/Bar.qml` |
| Background | `fristad.background` | `service` | `background/Background.qml` |
| Dock | `fristad.dock` | `service` | `dock/Dock.qml` |
| Notifications | `fristad.notifications` | `service` | `notifications/Service.qml` |
| Lock screen | `fristad.lock` | `service` | `lock/Service.qml` |
| Polkit agent | `fristad.polkit` | `service` | `polkit/PolkitAgent.qml` |
| Idle | `fristad.idle` | `service` | `services/idle/Service.qml` |
| Media | `fristad.media` | `service`, `bar-widget` | `services/media/Service.qml`, `services/media/BarWidget.qml` |
| Battery | `fristad.battery` | `service` | `services/battery/Service.qml` |
| Night light | `fristad.nightlight` | `service` | `services/nightlight/Service.qml` |
| Remote session | `fristad.remote-session` | `service` | `services/remote-session/Service.qml` |
| System update | `fristad.system-update` | `service`, `bar-widget` | `services/system-update/Service.qml`, `services/system-update/BarWidget.qml` |
| Local models | `fristad.local-models` | `service` | `local-models/Models.qml` |
| Menu | `fristad.menu` | `menu`, `bar-widget` | `menu/Menu.qml`, `menu/BarWidget.qml` |
| Image picker | `fristad.image-picker` | `overlay` | `image-picker/ImagePicker.qml` |
| Emojis | `fristad.emojis` | `overlay` | `emojis/Emojis.qml` |
| Clipboard | `fristad.clipboard` | `overlay` | `clipboard/Clipboard.qml` |
| Reminders | `fristad.reminders` | `overlay` | `reminders/ReminderFlow.qml` |
| OSD | `fristad.osd` | `panel` | `osd/Osd.qml` |
| Fingerprint | `fristad.fingerprint` | `panel` | `panels/fingerprint/Panel.qml` |
| Speed test | `fristad.speedtest` | `panel` | `panels/speedtest/Panel.qml` |
| Disk speed test | `fristad.disk-speedtest` | `panel` | `panels/disk-speedtest/Panel.qml` |
| Wi-Fi QR | `fristad.wifiqr` | `panel` | `panels/wifiqr/Panel.qml` |
| Dev gallery | `fristad.dev-gallery` | `panel` | `dev-gallery/GalleryPanel.qml` |
| Agents | `fristad.agents` | `bar-widget` | `agents/Panel.qml` |
| Active window | `fristad.active-window` | `bar-widget` | `bar/widgets/ActiveWindow.qml` |
| Indicators | `fristad.indicators` | `bar-widget` | `bar/widgets/Indicators.qml` |
| Keyboard layout | `fristad.keyboard-layout` | `bar-widget` | `bar/widgets/KeyboardLayout.qml` |
| Microphone | `fristad.microphone` | `bar-widget` | `bar/widgets/Microphone.qml` |
| Spacer | `fristad.spacer` | `bar-widget` | `bar/widgets/Spacer.qml` |
| Tray | `fristad.tray` | `bar-widget` | `bar/widgets/Tray.qml` |
| Workspaces | `fristad.workspaces` | `bar-widget` | `bar/widgets/Workspaces.qml` |
| Audio | `fristad.audio` | `bar-widget` | `panels/audio/Panel.qml` |
| Bluetooth | `fristad.bluetooth` | `bar-widget` | `panels/bluetooth/Panel.qml` |
| Camera | `fristad.camera` | `bar-widget` | `panels/camera/Panel.qml` |
| Clock | `fristad.clock` | `bar-widget` | `panels/clock/BarWidget.qml` |
| Dropbox | `fristad.dropbox` | `bar-widget` | `panels/dropbox/Panel.qml` |
| Elsewhen | `fristad.elsewhen` | `bar-widget` | `panels/elsewhen/Panel.qml` |
| Display | `fristad.monitor` | `bar-widget` | `panels/monitor/Panel.qml` |
| Shure MV7+ | `fristad.mv7plus` | `bar-widget` | `panels/mv7plus/Panel.qml` |
| Network | `fristad.network` | `bar-widget` | `panels/network/Panel.qml` |
| Power | `fristad.power` | `bar-widget` | `panels/power/Panel.qml` |
| Tailscale | `fristad.tailscale` | `bar-widget` | `panels/tailscale/Panel.qml` |
| Weather | `fristad.weather` | `bar-widget` | `panels/weather/BarWidget.qml` |

## Bar

The built-in status bar is the only bar. Its layout lives in the top-level
`bar:` subtree of `~/.config/fristad/shell.json` (with the shell providing
[`config/fristad/shell.json`](../../config/fristad/shell.json) when the user has
no file). See [`bar/README.md`](bar/README.md) for the widget catalogue and
customization schema.

## Image picker

Fullscreen image-grid selector overlay used by `fristad-menu-images`
(wallpaper picker) and `fristad-theme-switcher` (theme picker).

- Shell-level summon: `fristad-shell shell summon fristad.image-picker '<jsonPayload>'`.
  The payload can carry `imageDirs`, `imageRows`, `selectedImage`,
  `selectionFile`, `doneFile`, `showLabels`, `filterable`.
- Direct IPC target: `fristad-shell image-selector open <imageDirs> <imageRowsB64> <selectedImage> <selectionFile> <doneFile> <showLabels> <filterable>`.

The selection round-trip is file-based: callers create a private temp directory
for `selection_file` and `done_file`, pass the paths, and poll `done_file` for
existence. The component writes the chosen path into `selection_file` and
touches `done_file` when done. `cancel` clears it without writing a selection.

## Lock screen

Session-lock surface using Quickshell's native `WlSessionLock` and two separate
PAM services: `fristad-lock-password` for password auth and, only when
fingerprints are enrolled, `fristad-lock-fingerprint` for fingerprint auth.

## Fingerprint

Full-screen fingerprint setup summoned by
`fristad-setup-security-fingerprint`.

## Polkit agent

Theme-aware authentication dialog using Quickshell's native
`Quickshell.Services.Polkit.PolkitAgent` backend inside `fristad-shell`.

## Dock

App dock shown on floating workspaces, hidden on tiled ones and behind a
fullscreen window. `fristad-shell fristad.dock apps` toggles its grid of every
app. Settings live in the `dock:` subtree of `shell.json`.

## Menu

Quickshell-powered command menu, summoned through
`fristad-shell shell summon fristad.menu ...`. The menu definition lives in
`default/fristad/fristad-menu.jsonc` and user extensions in
`~/.config/fristad/extensions/fristad-menu.jsonc`. The shell watches both files
for changes, evaluates `when:` / `checked:` bash expressions in one batched
subprocess, and executes the selected `action:` via `Quickshell.execDetached`.
