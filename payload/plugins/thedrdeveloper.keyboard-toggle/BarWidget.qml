import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "thedrdeveloper.keyboard-toggle"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  property bool optionsOpen: false
  readonly property string localBin: Quickshell.env("HOME") + "/.local/bin/"
  readonly property color fg: root.bar ? root.bar.barForeground : Commons.Color.foreground
  function close() { optionsOpen = false }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function runOption(command) {
    optionsOpen = false
    Util.execArgv(command)
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰌌"
    tooltipText: strings.t("tooltip")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton || mouseButton === Qt.RightButton)
        root.optionsOpen = !root.optionsOpen
    }
  }

  PopupCard {
    id: options
    anchorItem: root
    owner: root
    bar: root.bar
    open: root.optionsOpen
    contentWidth: options.fittedContentWidth(Style.space(312))
    contentHeight: options.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      // Header
      Row {
        width: parent.width
        spacing: Style.space(8)
        Text {
          text: "󰌌"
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

      // Primary Show / Hide button
      MenuTile {
        width: parent.width
        height: Style.space(48)
        icon: "󰌌"
        label: strings.t("showHide")
        prominent: true
        onTriggered: root.runOption([root.localBin + "toggle-onscreen-keyboard"])
      }

      // Section label
      Text {
        text: strings.t("layout")
        textFormat: Text.PlainText
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.65)
        font.family: Style.font.family
        font.pixelSize: Math.max(11, Style.font.body - 2)
        font.bold: true
      }

      // 2x2 Layout grid
      Grid {
        width: parent.width
        columns: 2
        columnSpacing: Style.space(8)
        rowSpacing: Style.space(8)

        Repeater {
          model: [
            { icon: "󰊓", label: strings.t("full"), command: [root.localBin + "set-onscreen-keyboard-mode", "full"] },
            { icon: "󰞓", label: strings.t("float"), command: [root.localBin + "set-onscreen-keyboard-mode", "float-left"] },
            { icon: "󰞔", label: strings.t("right"), command: [root.localBin + "set-onscreen-keyboard-mode", "float-right"] },
            { icon: "󰞕", label: strings.t("above"), command: [root.localBin + "set-onscreen-keyboard-mode", "above"] }
          ]
          delegate: MenuTile {
            required property var modelData
            width: Math.floor((column.width - Style.space(8)) / 2)
            height: Style.space(46)
            icon: modelData.icon
            label: modelData.label
            onTriggered: root.runOption(modelData.command)
          }
        }
      }

      // Divider
      Rectangle {
        width: parent.width
        height: 1
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.14)
      }

      // Quick Clipboard action
      MenuTile {
        width: parent.width
        height: Style.space(44)
        icon: "󰅌"
        label: strings.t("clipboard")
        onTriggered: root.runOption(["omarchy-shell", "shell", "summon", "thedrdeveloper.quick-paste"])
      }
    }
  }

  component MenuTile: Rectangle {
    id: tile
    required property string icon
    required property string label
    property bool prominent: false
    signal triggered()

    radius: Style.space(10)
    color: tap.pressed
      ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18)
      : (prominent ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.10) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.04))
    border.width: 1
    border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, prominent ? 0.30 : 0.16)

    Row {
      anchors.centerIn: parent
      spacing: Style.space(8)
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
        font.pixelSize: Style.font.body
        font.bold: tile.prominent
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
