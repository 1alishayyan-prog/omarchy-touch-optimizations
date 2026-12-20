import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "thedrdeveloper.keyboard-toggle"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  property bool optionsOpen: false
  property bool pasteControlsExpanded: false
  readonly property string localBin: Quickshell.env("HOME") + "/.local/bin/"
  readonly property color fg: (root.bar && root.bar.barForeground) ? root.bar.barForeground : Commons.Color.foreground
  readonly property color bg: (root.bar && root.bar.barBackground) ? root.bar.barBackground : Commons.Color.background

  property var pasteStates: ({
    floatingKeyboardHandle: true,
    terminalDoubleTapPaste: true,
    terminalTwoFingerPaste: true,
    twoFingerPaste: false,
    longPressPaste: true,
    longPressDragCopy: true
  })

  readonly property bool floatingHandleEnabled: root.pasteStates.floatingKeyboardHandle !== false

  readonly property var pasteModes: [
    { key: "terminalDoubleTapPaste", badge: "1F ×2",   title: "Double-Tap (Terminal)",   desc: "Double-tap inside terminals to paste" },
    { key: "terminalTwoFingerPaste", badge: "2F Term", title: "2-Finger Tap (Terminal)", desc: "2-finger tap inside terminals to paste" },
    { key: "twoFingerPaste",         badge: "2F All",  title: "2-Finger Tap (Global)",   desc: "Paste anywhere via Hyprgrass" },
    { key: "longPressPaste",         badge: "1F Hold", title: "Long-Press Hold",         desc: "Hold still to open Quick Paste menu" },
    { key: "longPressDragCopy",      badge: "1F Drag", title: "Long-Press + Drag Copy",  desc: "Drag to select text & auto-copy" }
  ]

  readonly property int activePasteCount: {
    var count = 0
    for (var i = 0; i < pasteModes.length; i++) {
      if (isPasteModeOn(pasteModes[i].key)) count++
    }
    return count
  }

  function close() { optionsOpen = false }

  function isPasteModeOn(key) {
    var fallback = (key !== "twoFingerPaste")
    return (root.pasteStates[key] !== undefined) ? !!root.pasteStates[key] : fallback
  }

  function togglePasteMode(key) {
    var next = Object.assign({}, root.pasteStates)
    next[key] = !isPasteModeOn(key)
    root.pasteStates = next
    Util.execArgv([root.localBin + "omarchy-touch-gestures-set", "toggle", key])
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    id: gestureConfig
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/omarchy/touch-gestures.json"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      try {
        var parsed = JSON.parse(text())
        if (parsed && typeof parsed === "object") root.pasteStates = parsed
      } catch (e) {}
    }
  }

  function runOption(command) {
    optionsOpen = false
    Util.execArgv(command)
  }

  KeyboardHandle {
    screen: root.QsWindow.window ? root.QsWindow.window.screen : null
    enabled: root.floatingHandleEnabled
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰌌"
    tooltipText: strings.t("tooltip")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton || mouseButton === Qt.RightButton) {
        gestureConfig.reload()
        root.optionsOpen = !root.optionsOpen
      }
    }
  }

  PopupCard {
    id: options
    anchorItem: root
    owner: root
    bar: root.bar
    open: root.optionsOpen
    contentWidth: options.fittedContentWidth(Style.space(356))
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

      // Floating bottom-center toggle switch
      Rectangle {
        width: parent.width
        height: Style.space(42)
        radius: Style.space(10)
        color: handleRowTap.pressed
          ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.16)
          : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, root.floatingHandleEnabled ? 0.08 : 0.03)
        border.width: 1
        border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, root.floatingHandleEnabled ? 0.22 : 0.10)

        Row {
          anchors.left: parent.left
          anchors.leftMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(8)
          Text {
            text: "󰅃"
            color: root.fg
            font.family: Style.font.family
            font.pixelSize: Style.font.body + 1
            anchors.verticalCenter: parent.verticalCenter
          }
          Text {
            text: strings.t("floatingHandle")
            textFormat: Text.PlainText
            color: root.fg
            font.family: Style.font.family
            font.pixelSize: Style.font.body - 1
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
          }
        }

        Rectangle {
          anchors.right: parent.right
          anchors.rightMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(38)
          height: Style.space(22)
          radius: height / 2
          color: root.floatingHandleEnabled
            ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.85)
            : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18)

          Rectangle {
            width: Style.space(16)
            height: Style.space(16)
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.floatingHandleEnabled ? (parent.width - width - Style.space(3)) : Style.space(3)
            color: root.floatingHandleEnabled ? root.bg : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.7)
            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
          }
        }

        TapHandler {
          id: handleRowTap
          gesturePolicy: TapHandler.DragThreshold
          onTapped: root.togglePasteMode("floatingKeyboardHandle")
        }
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

      // Divider
      Rectangle {
        width: parent.width
        height: 1
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.14)
      }

      // Collapsible Touch Copy / Paste Controls header
      Rectangle {
        width: parent.width
        height: Style.space(42)
        radius: Style.space(10)
        color: pasteHeaderTap.pressed
          ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18)
          : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06)
        border.width: 1
        border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.16)

        Row {
          anchors.left: parent.left
          anchors.leftMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(8)
          Text {
            text: root.pasteControlsExpanded ? "▾" : "▸"
            color: root.fg
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            anchors.verticalCenter: parent.verticalCenter
          }
          Text {
            text: strings.t("touchPasteTitle")
            textFormat: Text.PlainText
            color: root.fg
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
          }
        }

        Rectangle {
          anchors.right: parent.right
          anchors.rightMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          height: Style.space(22)
          width: pasteCountLabel.implicitWidth + Style.space(12)
          radius: height / 2
          color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.12)
          Text {
            id: pasteCountLabel
            anchors.centerIn: parent
            text: root.activePasteCount + " / " + root.pasteModes.length
            textFormat: Text.PlainText
            color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.85)
            font.family: Style.font.family
            font.pixelSize: Math.max(11, Style.font.body - 2)
            font.bold: true
          }
        }

        TapHandler {
          id: pasteHeaderTap
          gesturePolicy: TapHandler.DragThreshold
          onTapped: {
            gestureConfig.reload()
            root.pasteControlsExpanded = !root.pasteControlsExpanded
          }
        }
      }

      // Expandable Touch Copy / Paste toggles
      Column {
        visible: root.pasteControlsExpanded
        width: parent.width
        spacing: Style.space(6)

        Repeater {
          model: root.pasteModes
          delegate: Rectangle {
            id: modeRow
            required property var modelData
            readonly property bool isOn: root.isPasteModeOn(modelData.key)
            width: parent.width
            height: Style.space(50)
            radius: Style.space(10)
            color: modeTap.pressed
              ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.16)
              : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, isOn ? 0.08 : 0.02)
            border.width: 1
            border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, isOn ? 0.20 : 0.08)

            Rectangle {
              id: modeBadge
              anchors.left: parent.left
              anchors.leftMargin: Style.space(8)
              anchors.verticalCenter: parent.verticalCenter
              width: Style.space(62)
              height: Style.space(28)
              radius: Style.space(7)
              color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, modeRow.isOn ? 0.14 : 0.05)
              Text {
                anchors.centerIn: parent
                text: modeRow.modelData.badge
                textFormat: Text.PlainText
                color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, modeRow.isOn ? 0.95 : 0.45)
                font.family: Style.font.family
                font.pixelSize: Math.max(10, Style.font.body - 3)
                font.bold: true
              }
            }

            Column {
              anchors.left: modeBadge.right
              anchors.leftMargin: Style.space(8)
              anchors.right: togglePill.left
              anchors.rightMargin: Style.space(8)
              anchors.verticalCenter: parent.verticalCenter
              spacing: 1
              Text {
                width: parent.width
                text: modeRow.modelData.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, modeRow.isOn ? 0.95 : 0.5)
                font.family: Style.font.family
                font.pixelSize: Style.font.body - 1
                font.bold: true
              }
              Text {
                width: parent.width
                text: modeRow.modelData.desc
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, modeRow.isOn ? 0.65 : 0.35)
                font.family: Style.font.family
                font.pixelSize: Math.max(10, Style.font.body - 3)
              }
            }

            Rectangle {
              id: togglePill
              anchors.right: parent.right
              anchors.rightMargin: Style.space(10)
              anchors.verticalCenter: parent.verticalCenter
              width: Style.space(38)
              height: Style.space(22)
              radius: height / 2
              color: modeRow.isOn
                ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.85)
                : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18)

              Rectangle {
                width: Style.space(16)
                height: Style.space(16)
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: modeRow.isOn ? (parent.width - width - Style.space(3)) : Style.space(3)
                color: modeRow.isOn ? root.bg : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.7)
                Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
              }
            }

            TapHandler {
              id: modeTap
              gesturePolicy: TapHandler.DragThreshold
              onTapped: root.togglePasteMode(modeRow.modelData.key)
            }
          }
        }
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
