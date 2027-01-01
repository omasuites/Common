pragma Singleton
import QtQuick
import "BarConfig.js" as Logic

// Singleton front end for the bar.toml parser and layout rules. The pure logic
// lives in BarConfig.js so the shell and the Node tests share one source.
QtObject {
  id: root

  readonly property var styles: Logic.STYLES
  readonly property var visibilities: Logic.VISIBILITIES
  readonly property var widgetIds: Logic.WIDGET_IDS

  function defaults() { return Logic.defaults() }
  function parse(text) { return Logic.parse(text) }
  function layout(settings) { return Logic.layout(settings) }
  function normalizeStyle(value) { return Logic.normalizeStyle(value) }
  function normalizeVisibility(value) { return Logic.normalizeVisibility(value) }
  function isIslands(settings) { return Logic.isIslands(settings) }
  function widgetId(key) { return Logic.widgetId(key) }
  function widgetKeyForId(id) { return Logic.widgetKeyForId(id) }
  function primaryMonitorName(monitors, screens) { return Logic.primaryMonitorName(monitors, screens) }
}
