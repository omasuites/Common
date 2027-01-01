import QtQuick
import qs.Commons

// First-party bar layout edits. shell.json's `bar.layout` is the only store of
// which widgets sit on the bar; there are no plugins, clones, or disabled
// plugin lists to reconcile.
QtObject {
  id: layout

  property var configProvider: null
  property var barConfigProvider: null
  property var configMutator: null
  property var components: null
  signal changed()

  function ensureConfigShape(config) {
    if (!Util.isPlainObject(config.bar)) config.bar = { layout: {} }
    if (!Util.isPlainObject(config.bar.layout)) config.bar.layout = {}
    var sections = Util.barSections
    for (var i = 0; i < sections.length; i++) {
      if (!Array.isArray(config.bar.layout[sections[i]])) config.bar.layout[sections[i]] = []
    }
  }

  function barEntryId(entry) {
    return Util.canonicalWidgetId(String(Util.isPlainObject(entry) ? entry.id : entry || ""))
  }

  function findBarLocation(config, id, section) {
    if (!Util.isPlainObject(config) || !Util.isPlainObject(config.bar)
        || !Util.isPlainObject(config.bar.layout)) return { found: false }
    var key = Util.canonicalWidgetId(String(id))
    var sections = Util.barSections
    for (var s = 0; s < sections.length; s++) {
      if (section && sections[s] !== section) continue
      var entries = config.bar.layout[sections[s]]
      if (!Array.isArray(entries)) continue
      for (var i = 0; i < entries.length; i++) {
        if (barEntryId(entries[i]) === key)
          return { found: true, section: sections[s], index: i }
      }
    }
    return { found: false }
  }

  // The bar renders barConfigProvider's layout when the user's shell.json has
  // no `bar` subtree at all, so widget presence follows that same effective bar.
  function inBar(id) {
    var bar = barConfigProvider ? barConfigProvider() : null
    return findBarLocation({ bar: bar }, id, "").found
  }

  // The tray section is drawn inside the tray, so the tray cannot go there.
  function isTray(id) {
    return Util.canonicalWidgetId(String(id || "")) === "fristad.tray"
  }

  function barTarget(config, placement, fallbackSection, id) {
    var target = placement || {}
    var section = Util.barSections.indexOf(String(target.section || "")) !== -1
      ? String(target.section) : fallbackSection
    var tray = isTray(id)
    var trayError = { error: "the tray cannot go in its own drawer" }
    if (tray && section === "tray") return trayError
    var relativeId = String(target.before || target.after || "")
    if (relativeId) {
      var relative = findBarLocation(config, relativeId, section && target.section ? section : "")
      if (!relative.found) return { error: "could not find target widget " + relativeId }
      if (tray && relative.section === "tray") return trayError
      return {
        section: relative.section,
        index: relative.index + (target.after ? 1 : 0)
      }
    }

    if (!Array.isArray(config.bar.layout[section])) config.bar.layout[section] = []
    if (target.index !== undefined && target.index !== null) {
      var requested = Math.max(0, Math.floor(Number(target.index)))
      return { section: section, index: Math.min(requested, config.bar.layout[section].length) }
    }

    // A section without an anchor (the tray's drawer, for one) takes a widget
    // put there at its end.
    var anchors = { left: "fristad.workspaces", centerEnd: "fristad.weather", right: "fristad.tray" }
    if (!anchors[section]) return { section: section, index: config.bar.layout[section].length }
    var anchor = findBarLocation(config, anchors[section], section)
    return {
      section: section,
      index: anchor.found ? anchor.index + 1 : config.bar.layout[section].length
    }
  }

  function moveBarEntry(config, id, placement) {
    var key = Util.canonicalWidgetId(String(id))
    var source
    if (placement.fromIndex !== undefined && placement.fromIndex !== null) {
      var fromSection = String(placement.fromSection || "")
      if (!fromSection) return "from-index requires from-section"
      var entries = config.bar.layout[fromSection]
      var fromIndex = Math.floor(Number(placement.fromIndex))
      if (!Array.isArray(entries) || fromIndex < 0 || fromIndex >= entries.length)
        return "no widget at " + fromSection + "[" + fromIndex + "]"
      if (barEntryId(entries[fromIndex]) !== key)
        return "widget at " + fromSection + "[" + fromIndex + "] is not " + key
      source = { found: true, section: fromSection, index: fromIndex }
    } else {
      source = findBarLocation(config, key, String(placement.fromSection || ""))
      if (!source.found) return "could not find widget " + key
    }

    var entry = config.bar.layout[source.section][source.index]
    config.bar.layout[source.section].splice(source.index, 1)
    var target = barTarget(config, placement, source.section, key)
    if (target.error) {
      config.bar.layout[source.section].splice(source.index, 0, entry)
      return target.error
    }
    config.bar.layout[target.section].splice(target.index, 0, entry)
    return ""
  }

  function mutate(mutator) {
    var error = ""
    if (!configMutator) return "shell config is not ready"
    configMutator(function(config) {
      ensureConfigShape(config)
      error = mutator(config) || ""
    })
    if (!error) changed()
    return error
  }

  function moveBarWidget(id, placement) {
    return mutate(function(config) {
      return moveBarEntry(config, id, placement || {})
    })
  }

  function putBarWidget(id, defaultSection, placement) {
    var key = Util.canonicalWidgetId(String(id || ""))
    if (!components || !components.isWidget(key)) return "unknown"
    if (inBar(key)) return ""

    var target = Util.isPlainObject(placement) ? Util.cloneJson(placement) : {}
    var relativeId = String(target.before || target.after || "")
    if (relativeId) {
      var config = configProvider ? configProvider() : null
      if (!findBarLocation(config, relativeId, String(target.section || "")).found) {
        delete target.before
        delete target.after
      }
    }

    return mutate(function(config) {
      var resolved = barTarget(config, target, defaultSection || "centerEnd", key)
      if (resolved.error) return resolved.error
      config.bar.layout[resolved.section].splice(resolved.index, 0, { id: key })
      return ""
    })
  }

  function removeBarWidget(id) {
    return mutate(function(config) {
      var location = findBarLocation(config, id, "")
      if (!location.found) return "could not find widget " + id
      config.bar.layout[location.section].splice(location.index, 1)
      return ""
    })
  }

  function setBarWidget(id, key, value, selector) {
    return mutate(function(config) {
      var location
      var requested = selector || {}
      var section = String(requested.fromSection || requested.section || "")
      var index = requested.fromIndex !== undefined && requested.fromIndex !== null
        ? requested.fromIndex : requested.index
      if (index !== undefined && index !== null) {
        if (!section) return "index requires section"
        var entries = config.bar.layout[section]
        var numericIndex = Math.floor(Number(index))
        if (!Array.isArray(entries) || numericIndex < 0 || numericIndex >= entries.length)
          return "no widget at " + section + "[" + numericIndex + "]"
        location = { found: true, section: section, index: numericIndex }
      } else {
        location = findBarLocation(config, id, section)
      }
      if (!location.found) return "could not find widget " + id
      if (barEntryId(config.bar.layout[location.section][location.index]) !== Util.canonicalWidgetId(String(id)))
        return "widget at " + location.section + "[" + location.index + "] is not " + id
      var entry = config.bar.layout[location.section][location.index]
      if (!Util.isPlainObject(entry)) return "widget entry must be an object"
      entry[String(key)] = value
      return ""
    })
  }
}
