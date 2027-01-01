import QtQuick
import QtQuick.Shapes

// Fristad's pixel F emblem (the mark in bin/fristad-theme-set-splash-icon's
// shutdown icon and the launcher icon) leading a pixel "RISTAD" wordmark,
// shaded into five horizontal bands from the theme's accent so the boot
// splash, the greetd login screen and the shutdown icon share one identity.
// On a 9px grid the 87x15-unit design is 783x135, centred in the 810x190 box
// the splash lays out, near the 800px width of Plymouth's logo.png.
Item {
  id: logo

  property color color

  width: 810
  height: 190

  // 15x15 Fristad F emblem at (0,0), then "RISTAD" in a 5x7 pixel face
  // doubled to 10x14 units, two units apart, ending at x=87.
  readonly property string fristadPath: "M0 0h1v1h-1Z M1 0h1v1h-1Z M2 0h1v1h-1Z M3 0h1v1h-1Z M4 0h1v1h-1Z M5 0h1v1h-1Z M6 0h1v1h-1Z M7 0h1v1h-1Z M8 0h1v1h-1Z M9 0h1v1h-1Z M10 0h1v1h-1Z M11 0h1v1h-1Z M12 0h1v1h-1Z M13 0h1v1h-1Z M14 0h1v1h-1Z M0 1h1v1h-1Z M7 1h1v1h-1Z M14 1h1v1h-1Z M0 2h1v1h-1Z M2 2h1v1h-1Z M3 2h1v1h-1Z M4 2h1v1h-1Z M5 2h1v1h-1Z M6 2h1v1h-1Z M7 2h1v1h-1Z M11 2h1v1h-1Z M12 2h1v1h-1Z M14 2h1v1h-1Z M0 3h1v1h-1Z M2 3h1v1h-1Z M12 3h1v1h-1Z M14 3h1v1h-1Z M0 4h1v1h-1Z M2 4h1v1h-1Z M12 4h1v1h-1Z M14 4h1v1h-1Z M0 5h1v1h-1Z M2 5h1v1h-1Z M12 5h1v1h-1Z M14 5h1v1h-1Z M0 6h1v1h-1Z M2 6h1v1h-1Z M12 6h1v1h-1Z M14 6h1v1h-1Z M0 7h1v1h-1Z M1 7h1v1h-1Z M2 7h1v1h-1Z M12 7h1v1h-1Z M14 7h1v1h-1Z M0 8h1v1h-1Z M2 8h1v1h-1Z M12 8h1v1h-1Z M14 8h1v1h-1Z M0 9h1v1h-1Z M2 9h1v1h-1Z M12 9h1v1h-1Z M14 9h1v1h-1Z M0 10h1v1h-1Z M2 10h1v1h-1Z M12 10h1v1h-1Z M14 10h1v1h-1Z M0 11h1v1h-1Z M2 11h1v1h-1Z M12 11h1v1h-1Z M14 11h1v1h-1Z M0 12h1v1h-1Z M2 12h1v1h-1Z M3 12h1v1h-1Z M4 12h1v1h-1Z M5 12h1v1h-1Z M6 12h1v1h-1Z M7 12h1v1h-1Z M8 12h1v1h-1Z M9 12h1v1h-1Z M10 12h1v1h-1Z M11 12h1v1h-1Z M12 12h1v1h-1Z M14 12h1v1h-1Z M0 13h1v1h-1Z M7 13h1v1h-1Z M14 13h1v1h-1Z M0 14h1v1h-1Z M1 14h1v1h-1Z M2 14h1v1h-1Z M3 14h1v1h-1Z M4 14h1v1h-1Z M5 14h1v1h-1Z M6 14h1v1h-1Z M7 14h1v1h-1Z M9 14h1v1h-1Z M10 14h1v1h-1Z M11 14h1v1h-1Z M12 14h1v1h-1Z M13 14h1v1h-1Z M14 14h1v1h-1Z M17 0h2v2h-2Z M19 0h2v2h-2Z M21 0h2v2h-2Z M23 0h2v2h-2Z M17 2h2v2h-2Z M25 2h2v2h-2Z M17 4h2v2h-2Z M25 4h2v2h-2Z M17 6h2v2h-2Z M19 6h2v2h-2Z M21 6h2v2h-2Z M23 6h2v2h-2Z M17 8h2v2h-2Z M23 8h2v2h-2Z M17 10h2v2h-2Z M25 10h2v2h-2Z M17 12h2v2h-2Z M25 12h2v2h-2Z M29 0h2v2h-2Z M31 0h2v2h-2Z M33 0h2v2h-2Z M35 0h2v2h-2Z M37 0h2v2h-2Z M33 2h2v2h-2Z M33 4h2v2h-2Z M33 6h2v2h-2Z M33 8h2v2h-2Z M33 10h2v2h-2Z M29 12h2v2h-2Z M31 12h2v2h-2Z M33 12h2v2h-2Z M35 12h2v2h-2Z M37 12h2v2h-2Z M43 0h2v2h-2Z M45 0h2v2h-2Z M47 0h2v2h-2Z M49 0h2v2h-2Z M41 2h2v2h-2Z M41 4h2v2h-2Z M43 6h2v2h-2Z M45 6h2v2h-2Z M47 6h2v2h-2Z M49 8h2v2h-2Z M49 10h2v2h-2Z M41 12h2v2h-2Z M43 12h2v2h-2Z M45 12h2v2h-2Z M47 12h2v2h-2Z M53 0h2v2h-2Z M55 0h2v2h-2Z M57 0h2v2h-2Z M59 0h2v2h-2Z M61 0h2v2h-2Z M57 2h2v2h-2Z M57 4h2v2h-2Z M57 6h2v2h-2Z M57 8h2v2h-2Z M57 10h2v2h-2Z M57 12h2v2h-2Z M67 0h2v2h-2Z M69 0h2v2h-2Z M71 0h2v2h-2Z M65 2h2v2h-2Z M73 2h2v2h-2Z M65 4h2v2h-2Z M73 4h2v2h-2Z M65 6h2v2h-2Z M67 6h2v2h-2Z M69 6h2v2h-2Z M71 6h2v2h-2Z M73 6h2v2h-2Z M65 8h2v2h-2Z M73 8h2v2h-2Z M65 10h2v2h-2Z M73 10h2v2h-2Z M65 12h2v2h-2Z M73 12h2v2h-2Z M77 0h2v2h-2Z M79 0h2v2h-2Z M81 0h2v2h-2Z M83 0h2v2h-2Z M77 2h2v2h-2Z M85 2h2v2h-2Z M77 4h2v2h-2Z M85 4h2v2h-2Z M77 6h2v2h-2Z M85 6h2v2h-2Z M77 8h2v2h-2Z M85 8h2v2h-2Z M77 10h2v2h-2Z M85 10h2v2h-2Z M77 12h2v2h-2Z M79 12h2v2h-2Z M81 12h2v2h-2Z M83 12h2v2h-2Z"

  // Same five-step lightness and saturation curve as fristad-theme-set-splash-icon,
  // mapped onto the 19-row band grid (rows 0..4, 5..6, 7..10, 11..13, 14..18).
  readonly property var bands: {
    const h = color.hslHue < 0 ? 0 : color.hslHue
    const l = color.hslLightness
    const s = color.hslSaturation
    const mid = Math.max(0.45, Math.min(0.72, l))
    return [
      { start: 0, end: 5, color: Qt.hsla(h, s, Math.min(0.92, mid + (1 - mid) * 0.62), 1) },
      { start: 5, end: 7, color: Qt.hsla(h, s, Math.min(0.84, mid + (1 - mid) * 0.30), 1) },
      { start: 7, end: 11, color: Qt.hsla(h, s, mid, 1) },
      { start: 11, end: 14, color: Qt.hsla(h, s * 0.65, Math.max(0.28, mid * 0.66), 1) },
      { start: 14, end: 19, color: Qt.hsla(h, s * 0.50, Math.max(0.18, mid * 0.38), 1) }
    ]
  }

  Repeater {
    model: logo.bands

    Item {
      required property var modelData

      x: 0
      y: logo.height * modelData.start / 19
      width: logo.width
      height: logo.height * modelData.end / 19 - y
      clip: true

      Shape {
        x: 10
        y: 25 - parent.y
        width: logo.width
        height: logo.height

        ShapePath {
          fillColor: modelData.color
          strokeColor: "transparent"
          fillRule: ShapePath.OddEvenFill
          scale: Qt.size(9, 9)

          PathSvg {
            path: logo.fristadPath
          }
        }
      }
    }
  }
}
