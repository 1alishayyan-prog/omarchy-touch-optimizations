import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons

PanelWindow {
  id: desktop
  required property var dock
  anchors.top: true
  anchors.left: true
  margins.top: Style.space(62)
  margins.left: Style.space(14)
  WlrLayershell.layer: WlrLayer.Bottom
  WlrLayershell.namespace: "omarchy-desktop-launchers"
  exclusiveZone: -1
  color: "transparent"
  implicitWidth: grid.width
  implicitHeight: grid.height

  readonly property int cellWidth: Style.space(100)
  readonly property int cellHeight: Style.space(88)
  readonly property int maxRows: Math.max(1, Math.floor((screen.height - margins.top - Style.space(22)) / cellHeight))
  readonly property int maxColumns: Math.max(1, Math.floor((screen.width - margins.left) / cellWidth))

  GridView {
    id: grid
    cellWidth: desktop.cellWidth
    cellHeight: desktop.cellHeight
    width: Math.min(desktop.maxColumns, Math.ceil(count / desktop.maxRows)) * cellWidth
    height: Math.min(desktop.maxRows, count) * cellHeight
    flow: GridView.FlowTopToBottom
    clip: true
    interactive: Math.ceil(count / desktop.maxRows) > desktop.maxColumns
    model: [null].concat(desktop.dock.desktopEntries)

    delegate: Item {
      id: shortcut
      required property var modelData
      width: grid.cellWidth
      height: grid.cellHeight
      readonly property string label: modelData ? modelData.name : desktop.dock.label("addApps")
      Accessible.name: label
      Accessible.role: Accessible.Button

      Rectangle {
        anchors.centerIn: parent
        width: Style.space(46)
        height: width
        anchors.verticalCenterOffset: -Style.space(12)
        radius: Style.space(12)
        color: Qt.rgba(Color.background.r, Color.background.g, Color.background.b, 0.8 + (tap.pressed ? 0.15 : 0))
        visible: !shortcut.modelData
        Text {
          anchors.centerIn: parent
          text: "+"
          color: Color.foreground
          font.pixelSize: Style.space(30)
        }
      }

      Image {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -Style.space(12)
        width: Style.space(42)
        height: width
        source: shortcut.modelData ? desktop.dock.appLibrary.iconSource(shortcut.modelData.icon) : ""
        fillMode: Image.PreserveAspectFit
        smooth: true
      }

      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Style.space(57)
        width: labelText.width + Style.space(10)
        height: labelText.height + Style.space(4)
        radius: Style.space(5)
        color: Qt.rgba(Color.background.r, Color.background.g, Color.background.b, 0.85)

        Text {
          id: labelText
          anchors.centerIn: parent
          width: Math.min(implicitWidth, shortcut.width - Style.space(16))
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: shortcut.label
          color: Color.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
        }
      }

      MouseArea {
        id: tap
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          if (shortcut.modelData) desktop.dock.launchEntry(shortcut.modelData)
          else desktop.dock.addDesktopApps()
        }
      }
    }
  }
}
