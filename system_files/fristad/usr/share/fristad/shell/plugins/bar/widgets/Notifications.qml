import QtQuick
import qs.Ui
import "../../panels/notifications" as NotificationPanel

// Notification bell: click opens the history panel with a do-not-disturb
// switch. The glyph changes while DND is on so the state is visible at rest.
BarWidget {
  id: root
  moduleName: "fristad.notification-bell"

  readonly property var notificationService: bar && bar.shell && typeof bar.shell.firstPartyServiceFor === "function"
    ? bar.shell.firstPartyServiceFor("fristad.notifications") : null
  readonly property bool dnd: notificationService ? notificationService.doNotDisturb === true : false
  readonly property int historyCount: notificationService && Array.isArray(notificationService.historyEntries)
    ? notificationService.historyEntries.length : 0

  property bool popupOpen: false
  readonly property bool opened: popupOpen
  readonly property bool acceptsUnderFullscreen: true

  function open() { popupOpen = true }
  function close() { popupOpen = false }
  function toggle() { popupOpen = !popupOpen }
  function closeForPopoutSwitch() { popupOpen = false }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.dnd ? "󰂛" : "󰂚"
    onPressed: function(b) {
      if (b === Qt.RightButton && root.notificationService)
        root.notificationService.setDoNotDisturb(!root.dnd)
      else root.toggle()
    }
  }

  Loader {
    id: panelLoader
    active: !!root.bar
    sourceComponent: notificationsPanel
    visible: false
  }

  Component {
    id: notificationsPanel

    NotificationPanel.Panel {
      bar: root.bar
      anchorItem: button
      owner: root
      open: root.popupOpen
    }
  }
}
