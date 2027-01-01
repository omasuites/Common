//@ pragma FristadLoadPatch
import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

import qs.Commons
import qs.Commons as Commons

import "services"

ShellRoot {
  id: shell

  // The shell's built-in components. Everything below — services, panels,
  // overlays, menus and bar widgets — is compiled into this checkout; there is
  // no plugin discovery, manifest, or third-party code path.
  property ShellComponents components: ShellComponents { shellPath: shell.shellPath }
  property BarLayout barLayout: BarLayout {
    configProvider: function() { return shell.shellConfig }
    barConfigProvider: function() { return shell.effectiveBarConfig() }
    configMutator: function(mutate) { shell.mutateShellConfig(mutate) }
    components: shell.components
    onChanged: shell.syncWidgets()
  }
  property BarWidgetRegistry barWidgetRegistry: BarWidgetRegistry { }
  property AppLibrary appLibrary: AppLibrary { shell: shell }
  property BrightnessKeys brightnessKeys: BrightnessKeys { host: shell }
  property BackgroundIntro bootIntro: BackgroundIntro { host: shell }
  property BackgroundSwitch backgroundSwitch: BackgroundSwitch { intro: shell.bootIntro }
  property ShutdownCover shutdownCover: ShutdownCover { }

  property string home: Quickshell.env("HOME")
  // FRISTAD_PATH is provided by the uwsm session environment and is the single
  // source of truth for this checkout.
  property string fristadPath: Quickshell.env("FRISTAD_PATH")
  readonly property string shellPath: fristadPath + "/shell"
  readonly property string defaultsPath: fristadPath + "/config/fristad/shell.json"
  readonly property string userConfigPath: home + "/.config/fristad/shell.json"
  readonly property string defaultBarTomlPath: fristadPath + "/config/fristad/bar.toml"
  readonly property string userBarTomlPath: home + "/.config/fristad/bar.toml"
  // Parsed bar.toml, always a complete settings object: an absent, empty, or
  // invalid file yields the built-in defaults rather than breaking the shell.
  // Bound synchronously to WatchedFile.text so the first bar layout is already
  // the configured one, with no startup widget churn.
  property var barTomlSettings: {
    var userText = userBarTomlFile.text
    var text = userText.trim() ? userText : defaultBarTomlFile.text
    var parsed = BarConfig.parse(text)
    for (var i = 0; i < parsed.errors.length; i++)
      console.warn("bar.toml: " + parsed.errors[i] + "; falling back to defaults where needed")
    return parsed.settings
  }

  // Bundled fallback so the shell can start even when the default shell.json is
  // missing or unreadable. The bar config here mirrors the on-disk defaults
  // closely enough to render a usable bar; not authoritative.
  readonly property var builtinShellConfig: ({
    version: 1,
    idle: {
      screensaver: 150,
      lock: 300
    },
    bar: {
      position: "top",
      background: "none",
      layout: {
        left: [{ id: "fristad.menu" }, { id: "fristad.workspaces" }],
        centerBegin: [{ id: "fristad.indicators" }],
        center: [{ id: "fristad.clock", format: "dddd HH:mm" }],
        centerEnd: [],
        right: [{ id: "fristad.audio" }]
      }
    }
  })

  property var defaultsConfig: builtinShellConfig
  property var shellConfig: builtinShellConfig
  // shell.json has text the shell could not use; persisting would replace it with defaults.
  property bool userConfigUnreadable: false
  property bool sessionLocked: false
  property string _sessionLockPublisherId: ""

  onShellConfigChanged: shell.syncWidgets()

  function applyShellConfig() {
    // Decide which source is canonical: a valid user shell.json overrides
    // defaults entirely; otherwise fall back to defaults. We do not deep-merge.
    var defaults = Util.isPlainObject(defaultsConfig) ? defaultsConfig : builtinShellConfig
    var user = null
    var userText = userConfigFile.text() || ""
    if (userText.trim()) {
      try {
        var parsed = JSON.parse(userText)
        if (Util.isPlainObject(parsed) && parsed.version === 1) user = parsed
        else if (Util.isPlainObject(parsed)) console.warn("shell.json missing version: 1, using defaults")
      } catch (e) {
        console.warn("shell.json parse failed, using defaults:", e)
      }
    }
    userConfigUnreadable = !!userText.trim() && !user
    shellConfig = user || defaults
  }

  function loadDefaults(raw) {
    var text = String(raw || "").trim()
    if (!text) {
      defaultsConfig = builtinShellConfig
      applyShellConfig()
      return
    }
    try {
      var parsed = JSON.parse(text)
      if (Util.isPlainObject(parsed) && parsed.version === 1) defaultsConfig = parsed
      else defaultsConfig = builtinShellConfig
    } catch (e) {
      console.warn("default shell.json parse failed, using builtin:", e)
      defaultsConfig = builtinShellConfig
    }
    applyShellConfig()
  }

  function persistShellConfig(nextConfig) {
    var payload = JSON.parse(JSON.stringify(nextConfig))
    payload.version = 1
    shellConfig = payload
    if (userConfigUnreadable) {
      console.warn("shell.json is unreadable, not overwriting it; fix it to save bar changes")
      return
    }
    userConfigFile.setText(JSON.stringify(payload, null, 2) + "\n")
  }

  function mutateShellConfig(mutator) {
    var copy = JSON.parse(JSON.stringify(shellConfig || builtinShellConfig))
    mutator(copy)
    persistShellConfig(copy)
  }

  // bar.toml is the authoritative widget set and clock format. A user's own
  // shell.json can still arrange widgets by hand, but disabled widget toggles
  // always win and the updates indicator is never shown (issue #37).
  function effectiveBarConfig() {
    var config = shellConfig
    var bar = config && Util.isPlainObject(config.bar) ? config.bar : builtinShellConfig.bar
    var result = {}
    for (var key in bar) result[key] = bar[key]

    var settings = barTomlSettings
    var userCustom = shellConfig !== defaultsConfig
    var layout
    if (userCustom && Util.isPlainObject(bar.layout)) {
      layout = {}
      var sections = Util.barSections
      for (var s = 0; s < sections.length; s++) {
        var section = sections[s]
        var entries = Array.isArray(bar.layout[section]) ? bar.layout[section] : []
        var kept = []
        for (var i = 0; i < entries.length; i++) {
          var entry = entries[i]
          var id = Util.canonicalWidgetId(String(Util.isPlainObject(entry) ? entry.id : entry || ""))
          if (id === "fristad.system-update") continue
          var widgetKey = BarConfig.widgetKeyForId(id)
          if (widgetKey && settings.widgets[widgetKey] === false) continue
          var copy = entry
          if (id === "fristad.clock" && Util.isPlainObject(entry) && entry.format === undefined) {
            copy = JSON.parse(JSON.stringify(entry))
            copy.format = settings.clock.format
            copy.formatAlt = settings.clock.formatAlt
          }
          kept.push(copy)
        }
        layout[section] = kept
      }
    } else {
      layout = BarConfig.layout(settings)
    }
    result.layout = layout
    return result
  }

  readonly property var barConfig: effectiveBarConfig()
  onBarConfigChanged: {
    if (bar && "barConfig" in bar) bar.barConfig = shell.barConfig
  }
  onBarTomlSettingsChanged: {
    if (bar && "barSettings" in bar) bar.barSettings = shell.barTomlSettings
  }

  // Synchronous reads with WatchedFile avoid the startup race between two
  // async FileViews when a user has their own bar.toml.
  WatchedFile {
    id: defaultBarTomlFile
    path: shell.defaultBarTomlPath
  }

  WatchedFile {
    id: userBarTomlFile
    path: shell.userBarTomlPath
  }

  // FileView can't watch a file that doesn't exist yet; watch the directory so
  // creating or removing ~/.config/fristad/bar.toml takes effect at once.
  FileView {
    path: shell.home + "/.config/fristad"
    watchChanges: true
    printErrors: false
    onFileChanged: userBarTomlFile.reread()
  }

  FileView {
    id: defaultsFile
    path: shell.defaultsPath
    watchChanges: true
    printErrors: false
    onLoaded: shell.loadDefaults(text())
    onLoadFailed: function(error) {
      console.warn("default shell.json load failed: " + error + " path=" + shell.defaultsPath)
      shell.loadDefaults("")
    }
    onFileChanged: reload()
  }

  FileView {
    id: userConfigFile
    path: shell.userConfigPath
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: shell.applyShellConfig()
    onLoadFailed: function(error) { shell.applyShellConfig() }
    onFileChanged: reload()
  }

  Loader {
    id: barLoader
    onLoaded: shell.bar = item
    onActiveChanged: if (!active) shell.bar = null
  }

  // Create the bar with its settings already applied: style changes after the
  // bar surfaces map (notably floating islands' exclusion mode) do not always
  // re-commit to Hyprland, so bar.toml must be resolved before creation.
  function loadBar() {
    barLoader.setSource(Qt.resolvedUrl("plugins/bar/Bar.qml"), {
      fristadPath: shell.fristadPath,
      barWidgetRegistry: shell.barWidgetRegistry,
      barConfig: shell.barConfig,
      barSettings: shell.barTomlSettings,
      shell: shell
    })
  }

  property var bar: null
  readonly property string defaultBarId: "fristad.bar"
  readonly property string activeBarId: shell.defaultBarId

  // The display panel is not part of the settled default bar, but its
  // SUPER+CTRL+D shortcut and fristad.monitor IPC target still need to work.
  // Keep a detached instance when it isn't placed on the bar.
  Loader {
    id: detachedMonitorPanel
    active: !shell.barLayout.inBar("fristad.monitor")
    source: shell.components.url("fristad.monitor", "barWidget")
    onLoaded: {
      item.bar = Qt.binding(function() { return shell.bar })
      item.moduleName = "fristad.monitor"
      item.settings = ({})
    }
  }

  // ------------------------------------------------------------- services

  Item {
    id: serviceHost
    visible: false
  }

  property var services: ({})
  property var panelLoaders: ({})
  property var openPanelIds: ({})
  property var pendingPayloads: ({})
  property var widgetComponents: ({})

  function firstPartyServiceFor(pluginId) {
    return services[String(pluginId || "")] || null
  }

  function serviceFor(pluginId) {
    return firstPartyServiceFor(pluginId)
  }

  function startServices() {
    var ids = components.ids("service")
    for (var i = 0; i < ids.length; i++) {
      var id = ids[i]
      var url = components.url(id, "service")
      if (!url) continue
      var comp = Qt.createComponent(url, Component.PreferSynchronous)
      if (comp.status !== Component.Ready) {
        console.warn("built-in service " + id + " failed to load: " + comp.errorString())
        comp.destroy()
        continue
      }
      var props = { shell: shell, fristadPath: shell.fristadPath }
      if (id === "fristad.lock") {
        props.publishSessionLocked = function(locked) {
          shell._sessionLockPublisherId = id
          shell.sessionLocked = !!locked
        }
      }
      var inst = comp.createObject(id === "fristad.lock" || id === "fristad.polkit" ? null : serviceHost, props)
      comp.destroy()
      if (!inst) {
        console.warn("built-in service " + id + " could not be instantiated")
        continue
      }
      var next = ({})
      for (var existing in services) next[existing] = services[existing]
      next[id] = inst
      services = next
    }
  }

  // ------------------------------------------------------- on-demand panels

  // Components that carry both a bar-widget entry and a menu, overlay or panel
  // surface (fristad.menu, fristad.media, fristad.system-update) are owned by
  // the on-demand panel loader, not by bar.summonBarWidget.
  function isBarWidgetPanel(id) {
    return components.isWidget(id)
      && !components.isKind(id, "panel")
      && !components.isKind(id, "overlay")
      && !components.isKind(id, "menu")
  }

  function summon(pluginId, payloadJson) {
    var id = Util.canonicalWidgetId(String(pluginId || ""))
    if (!components.components[id]) {
      console.warn("summon: unknown component", id)
      return false
    }
    if (id === "fristad.menu") {
      var dock = firstPartyServiceFor("fristad.dock")
      if (dock && typeof dock.closeApps === "function") dock.closeApps()
    }
    if (isBarWidgetPanel(id)) {
      var summoned = shell.bar && typeof shell.bar.summonBarWidget === "function"
        && shell.bar.summonBarWidget(id)
      if (!summoned && id === "fristad.monitor" && detachedMonitorPanel.item) {
        detachedMonitorPanel.item.open()
        return true
      }
      if (!summoned) console.warn("summon: no live bar widget for:", id)
      return summoned === true
    }
    var next = ({})
    for (var k in openPanelIds) next[k] = openPanelIds[k]
    next[id] = true
    openPanelIds = next

    var pending = ({})
    for (var p in pendingPayloads) pending[p] = pendingPayloads[p].slice()
    var queue = pending[id] || []
    queue.push(payloadJson || "")
    pending[id] = queue
    pendingPayloads = pending

    deliverIfLoaded(id)
    return true
  }

  function hide(pluginId) {
    var id = Util.canonicalWidgetId(String(pluginId || ""))
    if (isBarWidgetPanel(id)) {
      var hidden = shell.bar && typeof shell.bar.hideBarWidget === "function"
        && shell.bar.hideBarWidget(id)
      if (!hidden && id === "fristad.monitor" && detachedMonitorPanel.item) {
        detachedMonitorPanel.item.close()
        return true
      }
      if (!hidden) console.warn("hide: no live bar widget for:", id)
      return hidden === true
    }
    delete pendingPayloads[id]
    invokeIfLoaded(id, "close", null)
    if (!openPanelIds[id]) return true
    var next = ({})
    for (var k in openPanelIds) if (k !== id) next[k] = openPanelIds[k]
    openPanelIds = next
    return true
  }

  function hideAll() {
    var ids = Object.keys(openPanelIds)
    for (var i = 0; i < ids.length; i++) shell.hide(ids[i])

    if (shell.bar && typeof shell.bar.closePopouts === "function") {
      shell.bar.closePopouts()
    } else if (shell.bar) {
      var widgetIds = components.ids("bar-widget")
      for (var j = 0; j < widgetIds.length; j++) {
        var id = widgetIds[j]
        if (!isBarWidgetPanel(id)) continue
        var widgets = typeof shell.bar.moduleWidgets === "function" ? shell.bar.moduleWidgets(id) : []
        if (!widgets.length) {
          try {
            if (shell.isPluginOpen(id)) shell.hide(id)
          } catch (error) {
            console.warn("bar widget " + id + " close() threw:", error)
          }
          continue
        }
        for (var k = 0; k < widgets.length; k++) {
          var widget = widgets[k]
          try {
            if (widget && widget.opened !== false && typeof widget.close === "function") widget.close()
          } catch (error) {
            console.warn("bar widget " + id + " close() threw:", error)
          }
        }
      }
    }
    var dock = firstPartyServiceFor("fristad.dock")
    if (dock && typeof dock.closeApps === "function") dock.closeApps()
  }

  function isPluginOpen(pluginId) {
    var id = Util.canonicalWidgetId(String(pluginId || ""))
    if (isBarWidgetPanel(id)) {
      return shell.bar && typeof shell.bar.isBarWidgetOpen === "function"
        ? shell.bar.isBarWidgetOpen(id)
        : false
    }
    var loader = panelLoaders[id]
    if (loader && loader.item && loader.item.opened !== undefined)
      return loader.item.opened === true
    return openPanelIds[id] === true
  }

  function toggle(pluginId, payloadJson) {
    var id = Util.canonicalWidgetId(String(pluginId || ""))
    return isPluginOpen(id) ? hide(id) : summon(id, payloadJson)
  }

  function registerPanelLoader(pluginId, loader) {
    var next = ({})
    for (var k in panelLoaders) next[k] = panelLoaders[k]
    next[pluginId] = loader
    panelLoaders = next
    deliverIfLoaded(pluginId)
  }

  function unregisterPanelLoader(pluginId) {
    if (!panelLoaders[pluginId]) return
    var next = ({})
    for (var k in panelLoaders) if (k !== pluginId) next[k] = panelLoaders[k]
    panelLoaders = next
  }

  function deliverIfLoaded(pluginId) {
    var loader = panelLoaders[pluginId]
    if (!loader || !loader.item) return
    var queue = pendingPayloads[pluginId]
    if (!Array.isArray(queue) || queue.length === 0) return
    if (typeof loader.item.open === "function") {
      for (var i = 0; i < queue.length; i++) {
        try { loader.item.open(queue[i]) } catch (e) {
          console.warn("panel " + pluginId + " open() threw:", e)
        }
      }
    }
    var next = ({})
    for (var k in pendingPayloads) if (k !== pluginId) next[k] = pendingPayloads[k].slice()
    pendingPayloads = next
  }

  function invokeIfLoaded(pluginId, method, arg) {
    var loader = panelLoaders[pluginId]
    if (!loader || !loader.item) return
    if (typeof loader.item[method] !== "function") return
    try { loader.item[method](arg) } catch (e) {
      console.warn("panel " + pluginId + " " + method + "() threw:", e)
    }
  }

  function callIfLoaded(pluginId, method, arg) {
    var loader = panelLoaders[pluginId]
    if (!loader || !loader.item) return "unknown"
    if (typeof loader.item[method] !== "function") return "unknown"
    try {
      var result = loader.item[method](arg)
      return result === undefined || result === null ? "ok" : String(result)
    } catch (e) {
      console.warn("panel " + pluginId + " " + method + "() threw:", e)
      return "error"
    }
  }

  function panelKindFor(id) {
    if (components.isKind(id, "panel")) return "panel"
    if (components.isKind(id, "overlay")) return "overlay"
    if (components.isKind(id, "menu")) return "menu"
    return ""
  }

  ListModel { id: panelEntryModel }

  function initPanels() {
    var ids = components.ids()
    for (var i = 0; i < ids.length; i++) {
      var id = ids[i]
      var kind = panelKindFor(id)
      if (!kind) continue
      panelEntryModel.append({
        componentId: id,
        keepLoaded: components.keepLoaded(id),
        sourceUrl: components.url(id, kind)
      })
    }
  }

  Instantiator {
    model: panelEntryModel
    active: true

    delegate: QtObject {
      id: panelEntry
      required property string componentId
      required property bool keepLoaded
      required property string sourceUrl

      property Loader panelLoader: Loader {
        source: panelEntry.sourceUrl
        active: panelEntry.sourceUrl !== "" && (panelEntry.keepLoaded || shell.openPanelIds[panelEntry.componentId] === true)
        asynchronous: true
        onLoaded: {
          if (!item) return
          if ("fristadPath" in item) item.fristadPath = shell.fristadPath
          if ("shell" in item) item.shell = shell
          var service = shell.firstPartyServiceFor(panelEntry.componentId)
          if ("service" in item && service) item.service = service
          shell.registerPanelLoader(panelEntry.componentId, this)
        }
        onStatusChanged: {
          if (status === Loader.Error) {
            var detail = sourceComponent && typeof sourceComponent.errorString === "function"
              ? sourceComponent.errorString() : ""
            console.warn("panel " + panelEntry.componentId + " failed to load:", detail)
            shell.hide(panelEntry.componentId)
          }
        }
        Component.onDestruction: shell.unregisterPanelLoader(panelEntry.componentId)
      }
    }
  }

  // ---------------------------------------------------------- bar widgets

  function widgetMetadata(id) {
    var meta = components.widgetMetadata(id)
    if (!meta) return null
    var copy = JSON.parse(JSON.stringify(meta))
    copy.displayName = copy.displayName || components.components[id].name
    copy.description = copy.description || components.components[id].name
    copy.category = copy.category || "Status"
    copy.pluginId = id
    copy.firstParty = true
    copy.source = "built-in"
    return copy
  }

  function syncWidgets() {
    var ids = components.ids("bar-widget")
    var widgets = shell.barWidgetRegistry.widgets || ({})
    for (var i = 0; i < ids.length; i++) {
      var id = ids[i]
      var meta = widgetMetadata(id)
      var placed = shell.barLayout.inBar(id)
      var existing = widgetComponents[id]
      var url = components.url(id, "barWidget")
      if (!url) continue

      if (!placed) {
        if (existing && existing.component) existing.component.destroy()
        if (existing) {
          var without = ({})
          for (var k in widgetComponents) if (k !== id) without[k] = widgetComponents[k]
          widgetComponents = without
        }
        if (!widgets[id] || widgets[id].component !== null)
          shell.barWidgetRegistry.register(id, null, meta)
        continue
      }
      if (existing) {
        if (existing.url === url && shell.barWidgetRegistry.has(id))
          shell.barWidgetRegistry.register(id, existing.component, meta)
        continue
      }
      loadWidget(id, url, meta)
    }
  }

  function setWidgetComponent(id, entry) {
    var next = ({})
    for (var k in widgetComponents) if (k !== id) next[k] = widgetComponents[k]
    if (entry) next[id] = entry
    widgetComponents = next
  }

  function loadWidget(id, url, meta) {
    var token = { url: url, component: null }
    setWidgetComponent(id, token)
    var comp = Qt.createComponent(url, Component.Asynchronous)
    function finalize() {
      if (comp.status === Component.Loading) return
      if (widgetComponents[id] !== token || !shell.barLayout.inBar(id)) {
        if (widgetComponents[id] === token) shell.setWidgetComponent(id, null)
        comp.destroy()
        return
      }
      if (comp.status === Component.Ready) {
        shell.barWidgetRegistry.register(id, comp, meta)
        shell.setWidgetComponent(id, { url: url, component: comp })
      } else if (comp.status === Component.Error) {
        console.warn("bar widget " + id + " failed: " + comp.errorString())
        shell.setWidgetComponent(id, null)
        comp.destroy()
      }
    }
    if (comp.status === Component.Loading) comp.statusChanged.connect(finalize)
    else finalize()
  }

  // ------------------------------------------------------ global shortcuts

  // Bindings that open a menu route or panel, or step the volume, dispatch
  // these through Hyprland, so a keypress reaches the shell without spawning
  // an IPC client or script. The list is shared with default/hypr/helpers.lua.
  function parseShortcuts(raw) {
    var entries = []
    var lines = String(raw || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var match = /^([A-Za-z]+)\s+(\S+)\s*$/.exec(lines[i])
      if (match && ["menu", "panel", "panelAt", "audio", "brightness", "ipc"].indexOf(match[1]) !== -1)
        entries.push({ kind: match[1], target: match[2], name: match[1] + "." + match[2] })
    }
    return entries
  }

  readonly property var ipcShortcutServices: ({ media: "fristad.media", notifications: "fristad.notifications" })

  function runShortcut(entry) {
    if (entry.kind === "menu") {
      shell.toggle("fristad.menu", JSON.stringify({ menu: entry.target }))
    } else if (entry.kind === "ipc") {
      var dot = entry.target.lastIndexOf(".")
      var target = entry.target.slice(0, dot)
      var method = entry.target.slice(dot + 1)
      var service = shell.serviceFor(shell.ipcShortcutServices[target] || "")
      if (service && service.runShortcut(method)) {
        if (target === "notifications" && method === "toggleDnd")
          IpcRegistry.call("fristad.indicators", "refresh", [])
        return
      }
      if (IpcRegistry.call(target, method, []).ran) return
      Util.execArgv(["fristad-shell", target, method])
    } else if (entry.kind === "panelAt") {
      var colon = entry.target.indexOf(":")
      var section = colon >= 0 ? entry.target.slice(0, colon) : "right"
      var index = colon >= 0 ? entry.target.slice(colon + 1) : entry.target
      var id = shell.bar && typeof shell.bar.panelWidgetIdAt === "function"
        ? shell.bar.panelWidgetIdAt(section, index)
        : ""
      if (id) shell.toggle(id, "{}")
    } else if (entry.kind === "brightness") {
      if (!shell.brightnessKeys.handle(entry.target))
        Util.execArgv(["fristad-brightness-display", entry.target === "raise" ? "+5%" : "5%-"])
    } else if (entry.kind === "audio") {
      var media = shell.serviceFor("fristad.media")
      if (!media || !media.handleVolumeKey(entry.target))
        Util.execArgv(["fristad-audio-output-volume", entry.target])
    } else {
      shell.toggle(entry.target, "{}")
    }
  }

  FileView {
    id: shortcutsFile
    path: shell.fristadPath + "/default/fristad/shortcuts"
    watchChanges: true
    onFileChanged: reload()
  }

  // qmllint disable unresolved-type required
  Variants {
    model: shell.parseShortcuts(shortcutsFile.text())

    GlobalShortcut {
      required property var modelData

      appid: "fristad"
      name: modelData.name
      description: modelData.kind === "audio" || modelData.kind === "brightness" ? (modelData.kind === "audio" ? "Volume " : "Brightness ") + modelData.target : (modelData.kind === "ipc" ? "Run " + modelData.target : "Toggle the " + modelData.target + " " + modelData.kind)
      onPressed: shell.runShortcut(modelData)
    }
  }
  // qmllint enable unresolved-type required

  // ------------------------------------------------------------ IPC socket

  readonly property string ipcSocketPath: Quickshell.env("XDG_RUNTIME_DIR") + "/fristad-shell-"
    + Qt.md5(shell.fristadPath + "/shell\n" + Quickshell.env("WAYLAND_DISPLAY")).slice(0, 16) + ".sock"

  SocketServer {
    active: shell.fristadPath !== ""
    path: shell.ipcSocketPath

    handler: Socket {
      id: connection

      parser: SplitParser {
        splitMarker: "\u001e"
        onRead: function(data) {
          var fields = String(data).split("\u001f")
          var result = fields.length >= 2 ? IpcRegistry.call(fields[0], fields[1], fields.slice(2)) : { ran: false }
          connection.write(result.ran ? "OK\u001f" + result.output + "\u001e" : "SKIP\u001e")
          connection.flush()
          connection.connected = false
        }
      }
    }
  }

  // --------------------------------------------------- image selector IPC

  function imagePickerItem() {
    var loader = panelLoaders["fristad.image-picker"]
    return loader && loader.item ? loader.item : null
  }

  ShellIpc {
    target: "image-selector"

    function open(imageDirs: string,
                  imageRowsB64: string,
                  selectedImage: string,
                  selectionFile: string,
                  doneFile: string,
                  showLabels: string,
                  filterable: string): string {
      var payload = JSON.stringify({
        imageDirs: imageDirs,
        imageRows: Util.decodeBase64(imageRowsB64),
        selectedImage: selectedImage,
        selectionFile: selectionFile,
        doneFile: doneFile,
        showLabels: showLabels,
        filterable: filterable
      })
      return shell.summon("fristad.image-picker", payload) ? "ok" : "unknown"
    }

    function preload(imageRowsB64: string,
                     selectedImage: string,
                     showLabels: string,
                     filterable: string): string {
      var picker = shell.imagePickerItem()
      if (picker && typeof picker.preloadRows === "function") {
        picker.preloadRows(Util.decodeBase64(imageRowsB64), selectedImage,
                           showLabels, filterable)
      }
      return "ok"
    }

    function cancel(doneFile: string): string {
      var picker = shell.imagePickerItem()
      if (picker && typeof picker.closeSelector === "function") {
        picker.closeSelector(doneFile || "")
      } else {
        shell.hide("fristad.image-picker")
      }
      return "ok"
    }

    function ping(): string {
      return "ok"
    }
  }

  // ---------------------------------------------------------- shell IPC

  ShellIpc {
    target: "shell"

    function prepareThemeIntro(fromPath: string, token: string, colorsB64: string, shellB64: string): void {
      shell.bootIntro.prepareTheme(fromPath, token, colorsB64, shellB64)
    }

    function playThemeIntro(token: string, stillPath: string, introPath: string, prepared: string): string {
      return shell.backgroundSwitch.play(token, stillPath, introPath, prepared)
    }

    function switchBackground(path: string, introPath: string): string {
      return shell.backgroundSwitch.switchTo(path, introPath)
    }

    function selectedBackground(): string {
      return shell.backgroundSwitch.selected()
    }

    function themeIntroBusy(): string {
      return shell.backgroundSwitch.busy ? "pending" : "ready"
    }

    function themeIntroStatus(token: string): string {
      return shell.bootIntro.themeStatus(token)
    }

    function themeIntroCoverStatus(token: string): string {
      return shell.bootIntro.themeCoverStatus(token)
    }

    function showShutdownCover(): string {
      return shell.shutdownCover.show()
    }

    function hideShutdownCover(): void {
      shell.shutdownCover.hide()
    }

    function ping(): string {
      return "ok"
    }

    function desktopReady(): bool {
      return shell.bootIntro.desktopReady && !shell.bootIntro.cover && (typeof shell.bar.drawn !== "function" || shell.bar.drawn())
    }

    function applyTheme(colorsB64: string, shellB64: string): string {
      if (shell.bootIntro) shell.bootIntro.cancelTheme()
      var background = shell.firstPartyServiceFor("fristad.background")
      if (background && typeof background.setPendingTheme === "function" && typeof background.applyPendingTheme === "function") {
        background.setPendingTheme(colorsB64, shellB64)
        background.applyPendingTheme()
        return "ok"
      }
      var colorsRaw = ""
      var shellRaw = ""
      try { colorsRaw = Qt.atob(String(colorsB64 || "")) } catch (e) { colorsRaw = "" }
      try { shellRaw = Qt.atob(String(shellB64 || "")) } catch (e2) { shellRaw = "" }
      Commons.Color.loadColors(colorsRaw)
      Commons.Color.loadShell(shellRaw)
      Style.scheduleRefresh()
      return "ok"
    }

    function cycleInput(direction: string): string {
      return Commons.InputMethodState.cycle(direction === "back") ? "ok" : "not running"
    }

    function reloadConfig(): string {
      userConfigFile.reload()
      return "ok"
    }

    function toggleBarTransparency(): string {
      if (shell.bar && typeof shell.bar.cycleBackground === "function") {
        shell.bar.cycleBackground()
        return "ok"
      }
      return "no-bar"
    }

    function putBarWidget(id: string, placementJson: string): string {
      try {
        return shell.barLayout.putBarWidget(id, shell.components.defaultSection(id), JSON.parse(placementJson || "{}"))
      } catch (e) {
        return "invalid placement: " + e
      }
    }

    function moveBarWidget(id: string, placementJson: string): string {
      try {
        return shell.barLayout.moveBarWidget(id, JSON.parse(placementJson || "{}"))
      } catch (e) {
        return "invalid placement: " + e
      }
    }

    function removeBarWidget(id: string): string {
      return shell.barLayout.removeBarWidget(id)
    }

    function setBarWidget(id: string, key: string, valueJson: string, selectorJson: string): string {
      try {
        var value = JSON.parse(valueJson)
        var selector = JSON.parse(selectorJson || "{}")
        return shell.barLayout.setBarWidget(id, key, value, selector)
      } catch (e) {
        return "invalid widget setting: " + e
      }
    }

    function listShellConfig(): string {
      return JSON.stringify(shell.shellConfig || {})
    }

    function debugBarGeometry(): string {
      return JSON.stringify(shell.bar && shell.bar.debugBarGeometry ? shell.bar.debugBarGeometry() : [])
    }

    function debugBarWidgetSpans(): string {
      return shell.bar && shell.bar.widgetSpans ? shell.bar.widgetSpans() : ""
    }

    function summon(id: string, payloadJson: string): string {
      return shell.summon(id, payloadJson) ? "ok" : "unknown"
    }

    function hide(id: string): void {
      shell.hide(id)
    }

    function hideAll(): void {
      shell.hideAll()
    }

    function toggle(id: string, payloadJson: string): void {
      shell.toggle(id, payloadJson)
    }

    function togglePanelAt(section: string, index: string): string {
      var id = shell.bar && typeof shell.bar.panelWidgetIdAt === "function"
        ? shell.bar.panelWidgetIdAt(section, index)
        : ""
      if (!id) return "unknown"
      shell.toggle(id, "{}")
      return id
    }

    function call(id: string, method: string, arg: string): string {
      return shell.callIfLoaded(id, method, arg)
    }
  }

  Component.onCompleted: {
    console.log("fristad-shell paths",
      "fristadPath=" + shell.fristadPath,
      "shellDir=" + Quickshell.shellDir,
      "defaultsPath=" + shell.defaultsPath,
      "userConfigPath=" + shell.userConfigPath)
    shell.startServices()
    shell.initPanels()
    shell.loadBar()
    shell.syncWidgets()
  }
}
