// Pure config logic for ~/.config/fristad/bar.toml. Shared by the QML shell
// loader and the Node tests; no Qt or Quickshell imports.
//
// The parser deliberately accepts a TOML subset (sections, key = value,
// booleans, integers, quoted strings, comments) and fails safe: a syntax error
// yields the full default config, and a bad value falls back to that key's
// default while the rest of the file still applies. Nothing here can throw on
// user input.

var DEFAULTS = {
  appearance: {
    style: "none",
    visibility: "always",
    primaryMonitorOnly: true
  },
  clock: {
    format: "dddd HH:mm",
    formatAlt: "d MMMM 'W'ww yyyy"
  },
  widgets: {
    menu: true,
    workspaces: true,
    "active-window": true,
    clock: true,
    media: true,
    "system-monitor": true,
    tray: true,
    network: true,
    bluetooth: true,
    audio: true,
    battery: true,
    notifications: true,
    power: true
  }
};

var STYLES = ["opaque", "glassy", "none", "floating-islands"];
var VISIBILITIES = ["always", "autohide"];

// Fixed opinionated widget set and order. Widget keys are bar.toml's names;
// ids are the built-in bar components. `battery` is fristad.power (the battery
// and power-profile panel) and `power` is fristad.power-menu (session actions).
var WIDGET_SECTIONS = {
  left: ["menu", "workspaces", "active-window"],
  center: ["clock"],
  right: ["media", "system-monitor", "tray", "network", "bluetooth", "audio", "battery", "notifications", "power"]
};

var WIDGET_IDS = {
  "menu": "fristad.menu",
  "workspaces": "fristad.workspaces",
  "active-window": "fristad.active-window",
  "clock": "fristad.clock",
  "media": "fristad.media",
  "system-monitor": "fristad.system-monitor",
  "tray": "fristad.tray",
  "network": "fristad.network",
  "bluetooth": "fristad.bluetooth",
  "audio": "fristad.audio",
  "battery": "fristad.power",
  "notifications": "fristad.notification-bell",
  "power": "fristad.power-menu"
};

var SECTION_KEYS = ["left", "centerBegin", "center", "centerEnd", "right", "tray"];

function defaults() {
  return JSON.parse(JSON.stringify(DEFAULTS));
}

function normalizeStyle(value) {
  var raw = String(value === undefined || value === null ? "" : value).trim().toLowerCase();
  if (raw === "islands" || raw === "floating") return "floating-islands";
  if (raw === "transparent") return "none";
  return STYLES.indexOf(raw) !== -1 ? raw : "";
}

function normalizeVisibility(value) {
  var raw = String(value === undefined || value === null ? "" : value).trim().toLowerCase();
  return VISIBILITIES.indexOf(raw) !== -1 ? raw : "";
}

function isIslands(settings) {
  return normalizeStyle(settings ? settings.appearance.style : "") === "floating-islands";
}

function widgetId(key) {
  return WIDGET_IDS[String(key || "")] || "";
}

function widgetKeyForId(id) {
  var canonical = String(id || "");
  for (var key in WIDGET_IDS) {
    if (WIDGET_IDS[key] === canonical) return key;
  }
  return "";
}

function entryForWidget(key, settings) {
  var id = widgetId(key);
  if (!id) return null;
  var entry = { id: id };
  if (key === "clock" && settings && settings.clock) {
    entry.format = settings.clock.format;
    entry.formatAlt = settings.clock.formatAlt;
  }
  return entry;
}

// Build the bar layout from the enabled widget switches, in the order of the
// layout diagram. The bar still uses shell.json for drag/drop and advanced
// customization; this is the default layout and the toggle filter.
function layout(settings) {
  var config = settings || defaults();
  var widgets = config.widgets || {};
  var out = {};
  for (var s = 0; s < SECTION_KEYS.length; s++) out[SECTION_KEYS[s]] = [];

  var sections = ["left", "center", "right"];
  for (var i = 0; i < sections.length; i++) {
    var section = sections[i];
    var keys = WIDGET_SECTIONS[section] || [];
    for (var j = 0; j < keys.length; j++) {
      var key = keys[j];
      if (widgets[key] !== true) continue;
      var entry = entryForWidget(key, config);
      if (entry) out[section].push(entry);
    }
  }
  return out;
}

function parseValue(raw) {
  var text = String(raw).trim();
  if (text === "true") return { ok: true, value: true };
  if (text === "false") return { ok: true, value: false };
  if (text === "") return { ok: false, error: "empty value" };
  if (text[0] === '"' || text[0] === "'") {
    var quote = text[0];
    var out = "";
    for (var i = 1; i < text.length; i++) {
      var c = text[i];
      if (quote === '"' && c === "\\") {
        i++;
        var esc = text[i];
        if (esc === "n") out += "\n";
        else if (esc === "t") out += "\t";
        else if (esc === '"' || esc === "\\") out += esc;
        else return { ok: false, error: "unknown escape" };
      } else if (c === quote) {
        if (text.slice(i + 1).trim() !== "") return { ok: false, error: "trailing text after string" };
        return { ok: true, value: out };
      } else {
        out += c;
      }
    }
    return { ok: false, error: "unterminated string" };
  }
  if (/^[+-]?\d+(\.\d+)?$/.test(text)) return { ok: true, value: Number(text) };
  if (/^[A-Za-z0-9_-]+$/.test(text)) return { ok: true, value: text };
  return { ok: false, error: "invalid value" };
}

function splitComment(line) {
  var quote = "";
  for (var i = 0; i < line.length; i++) {
    var c = line[i];
    if (quote) {
      if (quote === '"' && c === "\\") { i++; continue; }
      if (c === quote) quote = "";
    } else if (c === '"' || c === "'") {
      quote = c;
    } else if (c === "#") {
      return line.slice(0, i);
    }
  }
  return line;
}

function parse(text) {
  var errors = [];
  if (typeof text !== "string" || text.trim() === "") return { settings: defaults(), errors: errors };

  var raw = {};
  var section = "";
  var lines = text.replace(/\r\n/g, "\n").split("\n");
  for (var i = 0; i < lines.length; i++) {
    var line = splitComment(lines[i]).trim();
    if (line === "") continue;
    var header = /^\[([A-Za-z0-9_.-]+)\]$/.exec(line);
    if (header) {
      section = header[1];
      if (!raw[section]) raw[section] = {};
      continue;
    }
    if (!section) {
      errors.push("line " + (i + 1) + ": key outside a section");
      return { settings: defaults(), errors: errors };
    }
    var eq = line.indexOf("=");
    if (eq < 1) {
      errors.push("line " + (i + 1) + ": expected key = value");
      return { settings: defaults(), errors: errors };
    }
    var key = line.slice(0, eq).trim();
    if (!/^[A-Za-z0-9_-]+$/.test(key)) {
      errors.push("line " + (i + 1) + ": invalid key " + key);
      return { settings: defaults(), errors: errors };
    }
    var value = parseValue(line.slice(eq + 1));
    if (!value.ok) {
      errors.push("line " + (i + 1) + ": " + value.error);
      return { settings: defaults(), errors: errors };
    }
    if (Object.prototype.hasOwnProperty.call(raw[section], key)) {
      errors.push("line " + (i + 1) + ": duplicate key " + key);
      return { settings: defaults(), errors: errors };
    }
    raw[section][key] = value.value;
  }

  var settings = defaults();
  var appearance = raw.appearance || {};
  for (var aKey in appearance) {
    var aVal = appearance[aKey];
    if (aKey === "style") {
      var style = normalizeStyle(aVal);
      if (style) settings.appearance.style = style;
      else errors.push("appearance.style: unknown style");
    } else if (aKey === "visibility") {
      var visibility = normalizeVisibility(aVal);
      if (visibility) settings.appearance.visibility = visibility;
      else errors.push("appearance.visibility: expected always or autohide");
    } else if (aKey === "primary-monitor-only") {
      if (typeof aVal === "boolean") settings.appearance.primaryMonitorOnly = aVal;
      else errors.push("appearance.primary-monitor-only: expected boolean");
    } else {
      errors.push("appearance." + aKey + ": unknown key");
    }
  }

  var clock = raw.clock || {};
  for (var cKey in clock) {
    if (cKey === "format" || cKey === "format-alt") {
      if (typeof clock[cKey] === "string" && clock[cKey].trim() !== "") {
        settings.clock[cKey === "format" ? "format" : "formatAlt"] = clock[cKey];
      } else {
        errors.push("clock." + cKey + ": expected non-empty string");
      }
    } else {
      errors.push("clock." + cKey + ": unknown key");
    }
  }

  var widgets = raw.widgets || {};
  for (var wKey in widgets) {
    if (Object.prototype.hasOwnProperty.call(DEFAULTS.widgets, wKey)) {
      if (typeof widgets[wKey] === "boolean") settings.widgets[wKey] = widgets[wKey];
      else errors.push("widgets." + wKey + ": expected boolean");
    } else {
      errors.push("widgets." + wKey + ": unknown widget");
    }
  }

  return { settings: settings, errors: errors };
}

// Hyprland's primary monitor is the one marked primary, or the lowest-id
// connected output. Recomputed on monitor changes so hotplug and a new primary
// move the bar without a shell restart.
function primaryMonitorName(monitors, screens) {
  // QML list properties are not always JS Arrays, so check length/indexing.
  var list = monitors && typeof monitors.length === "number" ? monitors : [];
  var names = [];
  if (screens && typeof screens.length === "number") {
    for (var s = 0; s < screens.length; s++) {
      var name = screens[s] ? String(screens[s].name || "") : "";
      if (name) names.push(name);
    }
  }

  function inScreens(name) {
    return names.length === 0 || names.indexOf(name) !== -1;
  }

  for (var i = 0; i < list.length; i++) {
    var monitor = list[i] || {};
    var ipc = monitor.lastIpcObject || {};
    if ((monitor.primary === true || ipc.primary === true) && inScreens(String(monitor.name || ""))) {
      return String(monitor.name || "");
    }
  }

  var best = null;
  var bestId = Infinity;
  for (var j = 0; j < list.length; j++) {
    var candidate = list[j] || {};
    var candidateName = String(candidate.name || "");
    if (!candidateName || !inScreens(candidateName)) continue;
    var id = Number(candidate.id);
    if (!isFinite(id)) id = Infinity;
    if (id < bestId || (id === bestId && best === null)) {
      best = candidateName;
      bestId = id;
    }
  }
  return best || names[0] || "";
}

// QML's JS engine has no CommonJS `module`; Node tests do.
if (typeof module !== "undefined" && module.exports) module.exports = {
  DEFAULTS: DEFAULTS,
  STYLES: STYLES,
  VISIBILITIES: VISIBILITIES,
  WIDGET_SECTIONS: WIDGET_SECTIONS,
  WIDGET_IDS: WIDGET_IDS,
  SECTION_KEYS: SECTION_KEYS,
  defaults: defaults,
  normalizeStyle: normalizeStyle,
  normalizeVisibility: normalizeVisibility,
  isIslands: isIslands,
  widgetId: widgetId,
  widgetKeyForId: widgetKeyForId,
  entryForWidget: entryForWidget,
  layout: layout,
  parseValue: parseValue,
  splitComment: splitComment,
  parse: parse,
  primaryMonitorName: primaryMonitorName
};
