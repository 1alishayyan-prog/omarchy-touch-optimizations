import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "thedrdeveloper.gestures"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  property bool optionsOpen: false
  readonly property string localBin: Quickshell.env("HOME") + "/.local/bin/"
  readonly property color fg: (root.bar && root.bar.barForeground) ? root.bar.barForeground : Commons.Color.foreground
  readonly property color bg: (root.bar && root.bar.barBackground) ? root.bar.barBackground : Commons.Color.background

  property var states: ({
    edgeKeyboard: true,
    edgeDock: true,
    longPressTools: true,
    twoFingerSnap: true,
    twoFingerMinimize: true,
    twoFingerPaste: true,
    threeFingerClose: true,
    threeFingerLayout: true,
    threeFingerScroll: true,
    threeFingerPinch: true,
    fourFingerDesktop: true,
    fourFingerScreenshot: true
  })

  readonly property var gestureItems: [
    { key: "fourFingerDesktop",    badge: "4F ←/→", title: "Switch desktops",     desc: "Next / previous workspace" },
    { key: "fourFingerScreenshot", badge: "4F ↑/↓", title: "Screenshot",          desc: "Up = full · Down = select area" },
    { key: "threeFingerScroll",    badge: "3F ←/→", title: "Scroll / Switch",     desc: "Scroll windows or switch desktop" },
    { key: "threeFingerLayout",    badge: "3F ↑",   title: "Toggle layout",       desc: "Scrolling / floating mode" },
    { key: "threeFingerClose",     badge: "3F ↓",   title: "Close window",        desc: "Closes the touched window" },
    { key: "threeFingerPinch",     badge: "3F ⤢",   title: "Scratchpad",          desc: "Pinch out = park · in = retrieve" },
    { key: "twoFingerSnap",        badge: "2F ←/→", title: "Snap half",           desc: "Snap window left or right half" },
    { key: "twoFingerMinimize",    badge: "2F ↑/↓", title: "Minimize / Restore",  desc: "Up = minimize · Down = restore here" },
    { key: "twoFingerPaste",       badge: "2F Tap", title: "Quick paste",         desc: "Paste latest text or image" },
    { key: "longPressTools",       badge: "1F Hold",title: "Long-press tools",    desc: "Hold = paste menu · Drag = select" },
    { key: "edgeKeyboard",         badge: "⤒ Edge", title: "On-screen keyboard",  desc: "Swipe up anywhere on bottom edge" },
    { key: "edgeDock",             badge: "⤒ Mid",  title: "Reveal dock",         desc: "Bottom center (when keyboard swipe off)" }
  ]

  readonly property int activeCount: {
    var count = 0
    for (var i = 0; i < gestureItems.length; i++) {
      if (states[gestureItems[i].key] !== false) count++
    }
    return count
  }

  function close() { optionsOpen = false }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    id: stateFile
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/omarchy/touch-gestures.json"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      try {
        var parsed = JSON.parse(text())
        if (parsed && typeof parsed === "object") root.states = parsed
      } catch (e) {}
    }
  }

  function toggleGesture(key) {
    var next = Object.assign({}, root.states)
    next[key] = !(next[key] !== false)
    root.states = next
    Util.execArgv([root.localBin + "omarchy-touch-gestures-set", "toggle", key])
  }

  function resetGestures() {
    Util.execArgv([root.localBin + "omarchy-touch-gestures-set", "reset"])
  }

  function editConfig() {
    root.close()
    Util.execArgv(["omarchy-launch-editor", Quickshell.env("HOME") + "/.config/hypr/input.lua"])
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰟸"
    tooltipText: strings.t("tooltip")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton || mouseButton === Qt.RightButton) {
        stateFile.reload()
        root.optionsOpen = !root.optionsOpen
      }
    }
  }

  PopupCard {
    id: card
    anchorItem: root
    owner: root
    bar: root.bar
    open: root.optionsOpen
    contentWidth: card.fittedContentWidth(Style.space(360))
    contentHeight: card.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      // Header
      Item {
        width: parent.width
        height: Style.space(26)
        Row {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(8)
          Text {
            text: "󰟸"
            font.family: Style.font.family
            font.pixelSize: Style.font.body + 3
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
        Rectangle {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          height: Style.space(22)
          width: countLabel.implicitWidth + Style.space(14)
          radius: height / 2
          color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.10)
          Text {
            id: countLabel
            anchors.centerIn: parent
            text: root.activeCount + " / " + root.gestureItems.length
            textFormat: Text.PlainText
            color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.8)
            font.family: Style.font.family
            font.pixelSize: Math.max(11, Style.font.body - 2)
            font.bold: true
          }
        }
      }

      // Scrollable gesture list
      Flickable {
        id: listView
        width: parent.width
        height: Math.min(listColumn.implicitHeight, Style.space(420))
        contentWidth: width
        contentHeight: listColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
          id: listColumn
          width: listView.width
          spacing: Style.space(6)

          Repeater {
            model: root.gestureItems
            delegate: Rectangle {
              id: rowCard
              required property var modelData
              readonly property bool isOn: root.states[modelData.key] !== false
              width: listColumn.width
              height: Style.space(52)
              radius: Style.space(10)
              color: rowTap.pressed
                ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.16)
                : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, isOn ? 0.07 : 0.02)
              border.width: 1
              border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, isOn ? 0.18 : 0.08)

              // Gesture badge
              Rectangle {
                id: badgeBox
                anchors.left: parent.left
                anchors.leftMargin: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                width: Style.space(68)
                height: Style.space(30)
                radius: Style.space(7)
                color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, rowCard.isOn ? 0.12 : 0.05)
                Text {
                  anchors.centerIn: parent
                  text: rowCard.modelData.badge
                  textFormat: Text.PlainText
                  color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, rowCard.isOn ? 0.95 : 0.45)
                  font.family: Style.font.family
                  font.pixelSize: Math.max(10, Style.font.body - 3)
                  font.bold: true
                }
              }

              // Title + description
              Column {
                anchors.left: badgeBox.right
                anchors.leftMargin: Style.space(10)
                anchors.right: switchTrack.left
                anchors.rightMargin: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text {
                  width: parent.width
                  text: rowCard.modelData.title
                  textFormat: Text.PlainText
                  elide: Text.ElideRight
                  color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, rowCard.isOn ? 0.95 : 0.5)
                  font.family: Style.font.family
                  font.pixelSize: Style.font.body - 1
                  font.bold: true
                }
                Text {
                  width: parent.width
                  text: rowCard.modelData.desc
                  textFormat: Text.PlainText
                  elide: Text.ElideRight
                  color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, rowCard.isOn ? 0.65 : 0.35)
                  font.family: Style.font.family
                  font.pixelSize: Math.max(10, Style.font.body - 3)
                }
              }

              // Toggle switch pill
              Rectangle {
                id: switchTrack
                anchors.right: parent.right
                anchors.rightMargin: Style.space(10)
                anchors.verticalCenter: parent.verticalCenter
                width: Style.space(40)
                height: Style.space(22)
                radius: height / 2
                color: rowCard.isOn
                  ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.85)
                  : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18)

                Rectangle {
                  width: Style.space(16)
                  height: Style.space(16)
                  radius: width / 2
                  anchors.verticalCenter: parent.verticalCenter
                  x: rowCard.isOn ? (parent.width - width - Style.space(3)) : Style.space(3)
                  color: rowCard.isOn ? root.bg : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.7)
                  Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }
              }

              TapHandler {
                id: rowTap
                gesturePolicy: TapHandler.DragThreshold
                onTapped: root.toggleGesture(rowCard.modelData.key)
              }
            }
          }
        }
      }

      // Divider
      Rectangle {
        width: parent.width
        height: 1
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.14)
      }

      // Footer actions: Reset defaults | Edit config
      Row {
        width: parent.width
        spacing: Style.space(8)
        FooterButton {
          width: Math.floor((column.width - Style.space(8)) / 2)
          height: Style.space(42)
          icon: "󰑐"
          label: strings.t("reset")
          onTriggered: root.resetGestures()
        }
        FooterButton {
          width: Math.floor((column.width - Style.space(8)) / 2)
          height: Style.space(42)
          icon: "󰏫"
          label: strings.t("edit")
          onTriggered: root.editConfig()
        }
      }
    }
  }

  component FooterButton: Rectangle {
    id: btn
    required property string icon
    required property string label
    signal triggered()
    radius: Style.space(10)
    color: btnTap.pressed
      ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18)
      : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06)
    border.width: 1
    border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18)

    Row {
      anchors.centerIn: parent
      spacing: Style.space(6)
      Text {
        text: btn.icon
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        color: root.fg
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        text: btn.label
        textFormat: Text.PlainText
        color: root.fg
        font.family: Style.font.family
        font.pixelSize: Style.font.body - 1
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    TapHandler {
      id: btnTap
      gesturePolicy: TapHandler.DragThreshold
      onTapped: btn.triggered()
    }
  }
}
