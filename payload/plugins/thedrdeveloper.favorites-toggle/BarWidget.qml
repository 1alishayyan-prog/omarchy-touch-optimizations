import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "thedrdeveloper.favorites-toggle"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  property bool optionsOpen: false
  property string currentPosition: "right"
  readonly property color fg: root.bar ? root.bar.barForeground : Commons.Color.foreground

  function close() { optionsOpen = false }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    id: shellConfig
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/omarchy/shell.json"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      try {
        var parsed = JSON.parse(text())
        var pos = parsed && parsed.dock && parsed.dock.position ? String(parsed.dock.position) : "bottom"
        root.currentPosition = pos
      } catch (e) {}
    }
  }

  function runAction(cmd) {
    optionsOpen = false
    Util.execArgv(cmd)
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰀻"
    tooltipText: strings.t("tooltip")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton || mouseButton === Qt.RightButton) {
        shellConfig.reload()
        root.optionsOpen = !root.optionsOpen
      }
    }
  }

  PopupCard {
    id: menu
    anchorItem: root
    owner: root
    bar: root.bar
    open: root.optionsOpen
    contentWidth: menu.fittedContentWidth(Style.space(292))
    contentHeight: menu.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      // Header
      Row {
        width: parent.width
        spacing: Style.space(8)
        Text {
          text: "󰀻"
          font.family: Style.font.family
          font.pixelSize: Style.font.body + 2
          color: root.fg
          anchors.verticalCenter: parent.verticalCenter
        }
        Text {
          text: strings.t("title")
          textFormat: Text.PlainText
          color: root.fg
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: true
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      // Show / Hide Dock primary button
      DockTile {
        width: parent.width
        height: Style.space(46)
        icon: "󰈈"
        label: strings.t("showHide")
        active: true
        onTriggered: root.runAction(["omarchy-shell", "omarchy.dock", "toggleFavorites"])
      }

      // Position section
      Text {
        text: strings.t("position")
        textFormat: Text.PlainText
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.65)
        font.family: Style.font.family
        font.pixelSize: Math.max(11, Style.font.body - 2)
        font.bold: true
      }

      Row {
        width: parent.width
        spacing: Style.space(8)

        Repeater {
          model: [
            { pos: "left", icon: "󰨑", label: strings.t("left") },
            { pos: "bottom", icon: "󰨐", label: strings.t("bottom") },
            { pos: "right", icon: "󰨒", label: strings.t("right") }
          ]
          delegate: DockTile {
            required property var modelData
            width: Math.floor((column.width - Style.space(16)) / 3)
            height: Style.space(46)
            icon: modelData.icon
            label: modelData.label
            active: root.currentPosition === modelData.pos
            onTriggered: {
              root.currentPosition = modelData.pos
              root.runAction(["omarchy-dock", "position", modelData.pos])
            }
          }
        }
      }
    }
  }

  component DockTile: Rectangle {
    id: tile
    required property string icon
    required property string label
    property bool active: false
    signal triggered()

    radius: Style.space(10)
    color: tap.pressed
      ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.20)
      : (active ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.12) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.04))
    border.width: 1
    border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, active ? 0.34 : 0.16)

    Row {
      anchors.centerIn: parent
      spacing: Style.space(6)
      Text {
        text: tile.icon
        font.family: Style.font.family
        font.pixelSize: Style.font.body + 1
        color: root.fg
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        text: tile.label
        textFormat: Text.PlainText
        color: root.fg
        font.family: Style.font.family
        font.pixelSize: Style.font.body - 1
        font.bold: tile.active
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    TapHandler {
      id: tap
      gesturePolicy: TapHandler.DragThreshold
      onTapped: tile.triggered()
    }
  }
}
