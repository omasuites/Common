import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Session power button: opens a small themed menu with lock, suspend, reboot,
// and shutdown actions. The battery indicator is fristad.power.
BarWidget {
  id: root
  moduleName: "fristad.power-menu"

  property bool popupOpen: false
  readonly property bool opened: popupOpen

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
    text: ""
    onPressed: function(b) { if (b !== Qt.MiddleButton) root.toggle() }
  }

  Loader {
    active: !!root.bar
    sourceComponent: powerPopup
  }

  Component {
    id: powerPopup

    PopupCard {
      anchorItem: button
      bar: root.bar
      owner: root
      open: root.popupOpen
      contentWidth: fittedContentWidth(Style.space(220))
      contentHeight: fittedContentHeight(actions.implicitHeight)

      Column {
        id: actions
        anchors.fill: parent
        spacing: Style.space(4)

        Text {
          textFormat: Text.PlainText
          text: "Power"
          color: root.bar ? root.bar.barForeground : Commons.Color.foreground
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.title
          font.bold: true
        }

        Button {
          width: parent.width
          leftAlign: true
          iconText: "󰌋"
          text: "Lock"
          foreground: root.bar ? root.bar.barForeground : Commons.Color.foreground
          onClicked: { root.close(); if (root.bar) root.bar.run("fristad-system-lock") }
        }

        Button {
          width: parent.width
          leftAlign: true
          iconText: "󰒲"
          text: "Suspend"
          foreground: root.bar ? root.bar.barForeground : Commons.Color.foreground
          onClicked: { root.close(); if (root.bar) root.bar.run("systemctl suspend") }
        }

        Button {
          width: parent.width
          leftAlign: true
          iconText: "󰜉"
          text: "Reboot"
          foreground: root.bar ? root.bar.barForeground : Commons.Color.foreground
          onClicked: { root.close(); if (root.bar) root.bar.run("fristad-system reboot") }
        }

        Button {
          width: parent.width
          leftAlign: true
          iconText: "󰐥"
          text: "Shutdown"
          foreground: root.bar ? root.bar.barForeground : Commons.Color.foreground
          onClicked: { root.close(); if (root.bar) root.bar.run("fristad-system shutdown") }
        }
      }
    }
  }
}
