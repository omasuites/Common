import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// CPU, RAM and temperature readout. Reads /proc and hwmon directly through
// WatchedFile — no helper process — and only refreshes while the bar is on
// screen. A click opens btop.
BarWidget {
  id: root
  moduleName: "fristad.system-monitor"

  readonly property bool active: !!bar && root.visible && !vertical
    && !bar.barHidden && !root.underFullscreen && !bar.sessionLocked

  property real cpuPercent: -1
  property int ramPercent: -1
  property int tempCelsius: -1
  property var lastCpu: null

  readonly property string cpuText: cpuPercent < 0 ? "--%" : Math.round(cpuPercent) + "%"
  readonly property string ramText: ramPercent < 0 ? "--%" : ramPercent + "%"
  readonly property string tempText: tempCelsius < 0 ? "" : " · " + tempCelsius + "°C"
  readonly property string readout: "CPU " + cpuText + " · RAM " + ramText + tempText

  implicitWidth: active || !bar ? label.implicitWidth + Style.space(12) : 0
  implicitHeight: barSize

  function cpuSample(text) {
    var line = String(text || "").split("\n").filter(function(row) { return row.indexOf("cpu ") === 0 })[0] || ""
    var fields = line.trim().split(/\s+/)
    if (fields.length < 5) return null
    var total = 0
    for (var i = 1; i < fields.length; i++) total += Number(fields[i]) || 0
    // Fields 1-3 are user, nice, system; field 4 is idle; 5 is iowait.
    var idle = (Number(fields[4]) || 0) + (Number(fields[5]) || 0)
    if (total <= 0) return null
    return { total: total, idle: idle }
  }

  function memPercent(text) {
    var lines = String(text || "").split("\n")
    var total = -1
    var available = -1
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].indexOf("MemTotal:") === 0) total = Number((lines[i].match(/\d+/) || [0])[0]) || 0
      else if (lines[i].indexOf("MemAvailable:") === 0) available = Number((lines[i].match(/\d+/) || [0])[0]) || 0
    }
    if (total <= 0 || available < 0) return -1
    return Math.max(0, Math.min(100, Math.round((total - available) * 100 / total)))
  }

  function celsius(text) {
    var raw = Number(String(text || "").trim())
    if (!isFinite(raw) || raw < 1000 || raw > 150000) return -1
    return Math.round(raw / 1000)
  }

  function sample() {
    var now = cpuSample(statFile.text)
    if (now && lastCpu) {
      var totalDelta = now.total - lastCpu.total
      var idleDelta = now.idle - lastCpu.idle
      if (totalDelta > 0) cpuPercent = Math.max(0, Math.min(100, (totalDelta - idleDelta) * 100 / totalDelta))
    }
    if (now) lastCpu = now
    ramPercent = memPercent(memFile.text)
    tempCelsius = celsius(temp0.text)
    if (tempCelsius < 0) tempCelsius = celsius(temp1.text)
    if (tempCelsius < 0) tempCelsius = celsius(tempZone.text)
  }

  function refresh() { sample() }

  WatchedFile {
    id: statFile
    path: "/proc/stat"
  }

  WatchedFile {
    id: memFile
    path: "/proc/meminfo"
  }

  WatchedFile {
    id: temp0
    path: "/sys/class/hwmon/hwmon0/temp1_input"
  }

  WatchedFile {
    id: temp1
    path: "/sys/class/hwmon/hwmon1/temp1_input"
  }

  WatchedFile {
    id: tempZone
    path: "/sys/class/thermal/thermal_zone0/temp"
  }

  // One baseline sample, then a slow refresh only while the bar is visible.
  // No process is ever spawned, so an idle shell stays idle.
  Timer {
    interval: 3000
    repeat: true
    running: root.active
    onTriggered: root.sample()
  }

  onActiveChanged: if (active) sample()
  Component.onCompleted: sample()

  Text {
    id: label
    textFormat: Text.PlainText
    anchors.verticalCenter: parent.verticalCenter
    anchors.left: parent.left
    anchors.leftMargin: Style.space(6)
    text: root.readout
    color: root.bar ? root.bar.barForeground : Commons.Color.bar.text
    font.family: root.bar ? root.bar.fontFamily : Style.font.family
    font.pixelSize: Style.font.bodySmall
    opacity: 0.9
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: if (root.bar) root.bar.run("fristad-launch-or-focus-tui btop")
    onEntered: if (root.bar) root.bar.showTooltip(root, "System monitor — click for btop")
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }
}
