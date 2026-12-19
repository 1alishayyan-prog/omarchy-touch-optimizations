import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "thedrdeveloper.screenshot-toggle"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  property bool optionsOpen: false
  property string pendingCommand: ""
  readonly property color fg: root.bar ? root.bar.barForeground : Commons.Color.foreground

  function close() { optionsOpen = false }

  function capture(cmd) {
    root.close()
    pendingCommand = cmd
    captureDelay.restart()
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Timer {
    id: captureDelay
    interval: Math.max(50, Style.duration(220))
    onTriggered: {
      if (root.bar && root.pendingCommand !== "") root.bar.run(root.pendingCommand)
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰄄"
    tooltipText: strings.t("tooltip")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton || mouseButton === Qt.RightButton)
        root.optionsOpen = !root.optionsOpen
    }
  }

  PopupCard {
    id: card
    anchorItem: root
    owner: root
    bar: root.bar
    open: root.optionsOpen
    contentWidth: card.fittedContentWidth(Style.space(304))
    contentHeight: card.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      // Header
      Row {
        width: parent.width
        spacing: Style.space(8)
        Text {
          text: "󰄄"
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

      // Section: Save & Copy
      Text {
        text: strings.t("saveCopySection")
        textFormat: Text.PlainText
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.65)
        font.family: Style.font.family
        font.pixelSize: Math.max(11, Style.font.body - 2)
        font.bold: true
      }

      Row {
        width: parent.width
        spacing: Style.space(8)
        CaptureTile {
          width: Math.floor((column.width - Style.space(8)) / 2)
          height: Style.space(52)
          icon: "󰩭"
          label: strings.t("region")
          prominent: true
          onTriggered: root.capture("omarchy capture screenshot region save copy")
        }
        CaptureTile {
          width: Math.floor((column.width - Style.space(8)) / 2)
          height: Style.space(52)
          icon: "󰹑"
          label: strings.t("fullscreen")
          prominent: true
          onTriggered: root.capture("omarchy capture screenshot fullscreen save copy")
        }
      }

      // Section: Clipboard only
      Text {
        text: strings.t("copyOnlySection")
        textFormat: Text.PlainText
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.65)
        font.family: Style.font.family
        font.pixelSize: Math.max(11, Style.font.body - 2)
        font.bold: true
      }

      Row {
        width: parent.width
        spacing: Style.space(8)
        CaptureTile {
          width: Math.floor((column.width - Style.space(8)) / 2)
          height: Style.space(46)
          icon: "󰅌"
          label: strings.t("copy_region")
          onTriggered: root.capture("omarchy capture screenshot region copy")
        }
        CaptureTile {
          width: Math.floor((column.width - Style.space(8)) / 2)
          height: Style.space(46)
          icon: "󰅌"
          label: strings.t("copy_fullscreen")
          onTriggered: root.capture("omarchy capture screenshot fullscreen copy")
        }
      }

      // Divider
      Rectangle {
        width: parent.width
        height: 1
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.14)
      }

      // OCR Text extraction
      CaptureTile {
        width: parent.width
        height: Style.space(46)
        icon: "󰊄"
        label: strings.t("copy_text")
        onTriggered: root.capture("omarchy capture text")
      }
    }
  }

  component CaptureTile: Rectangle {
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
      spacing: Style.space(7)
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
