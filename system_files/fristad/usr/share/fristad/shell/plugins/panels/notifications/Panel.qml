import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Bar popup for the notification bell: recent missed notifications from the
// notification service's persisted history, plus a do-not-disturb switch.
// Owned by bar/widgets/Notifications.qml; themed entirely from shell.toml.
PopupCard {
  id: root

  property int maxRows: 8

  readonly property var notificationService: bar && bar.shell && typeof bar.shell.firstPartyServiceFor === "function"
    ? bar.shell.firstPartyServiceFor("fristad.notifications") : null
  readonly property bool dnd: notificationService ? notificationService.doNotDisturb === true : false
  readonly property var historyEntries: notificationService && Array.isArray(notificationService.historyEntries)
    ? notificationService.historyEntries : []
  readonly property var recent: historyEntries.slice(0, maxRows)

  contentWidth: fittedContentWidth(Style.space(340))
  contentHeight: fittedContentHeight(column.implicitHeight)

  Column {
    id: column
    anchors.fill: parent
    spacing: Style.space(8)

    Text {
      textFormat: Text.PlainText
      text: "Notifications"
      color: root.bar ? root.bar.barForeground : Commons.Color.foreground
      font.family: root.bar ? root.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.title
      font.bold: true
    }

    Toggle {
      id: dndToggle
      width: parent.width
      label: "Do not disturb"
      description: dnd ? "Notifications are silenced" : "Notifications are shown"
      checked: root.dnd
      foreground: root.bar ? root.bar.barForeground : Commons.Color.foreground
      onClicked: if (root.notificationService) root.notificationService.setDoNotDisturb(!root.dnd)
    }

    PanelSeparator {
      visible: root.recent.length > 0
      foreground: root.bar ? root.bar.barForeground : Commons.Color.foreground
    }

    Repeater {
      model: root.recent

      Column {
        id: entryRow
        required property var modelData
        readonly property var entry: modelData

        width: parent.width
        spacing: Style.space(2)

        Text {
          textFormat: Text.PlainText
          text: entryRow.entry && entryRow.entry.app ? entryRow.entry.app : "Notification"
          color: root.bar ? Qt.darker(root.bar.barForeground, 1.35) : Commons.Color.foreground
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.caption
          elide: Text.ElideRight
          width: parent.width
        }

        Text {
          textFormat: Text.PlainText
          text: entryRow.entry && entryRow.entry.summary ? entryRow.entry.summary : ""
          color: root.bar ? root.bar.barForeground : Commons.Color.foreground
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.bodySmall
          font.bold: true
          elide: Text.ElideRight
          width: parent.width
        }

        Text {
          textFormat: Text.PlainText
          text: entryRow.entry && entryRow.entry.body ? String(entryRow.entry.body).replace(/\s+/g, " ") : ""
          color: root.bar ? Qt.darker(root.bar.barForeground, 1.35) : Commons.Color.foreground
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.caption
          elide: Text.ElideRight
          width: parent.width
          visible: text !== ""
        }
      }
    }

    Text {
      textFormat: Text.PlainText
      text: "No recent notifications"
      color: root.bar ? Qt.darker(root.bar.barForeground, 1.3) : Commons.Color.foreground
      font.family: root.bar ? root.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.bodySmall
      visible: root.recent.length === 0
    }
  }
}
