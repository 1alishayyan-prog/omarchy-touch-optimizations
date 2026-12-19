import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Ui

Item {
  id: root
  property bool opened: false
  property bool controlsExpanded: false
  property var recent: []
  readonly property string localBin: Quickshell.env("HOME") + "/.local/bin/"

  property var pasteStates: ({
    terminalDoubleTapPaste: true,
    terminalTwoFingerPaste: true,
    twoFingerPaste: false,
    longPressPaste: true,
    longPressDragCopy: true
  })

  readonly property var pasteModes: [
    { key: "terminalDoubleTapPaste", badge: "1F ×2",   title: "Double-Tap (Terminal)",   desc: "Double-tap inside terminals to paste" },
    { key: "terminalTwoFingerPaste", badge: "2F Term", title: "2-Finger Tap (Terminal)", desc: "2-finger tap inside terminals to paste" },
    { key: "twoFingerPaste",         badge: "2F All",  title: "2-Finger Tap (Global)",   desc: "Paste anywhere via Hyprgrass" },
    { key: "longPressPaste",         badge: "1F Hold", title: "Long-Press Hold",         desc: "Hold still to open Quick Paste menu" },
    { key: "longPressDragCopy",      badge: "1F Drag", title: "Long-Press + Drag Copy",  desc: "Drag to select text & auto-copy" }
  ]

  readonly property int activeModeCount: {
    var count = 0
    for (var i = 0; i < pasteModes.length; i++) {
      var k = pasteModes[i].key
      var fallback = (k !== "twoFingerPaste")
      var v = (pasteStates[k] !== undefined) ? pasteStates[k] : fallback
      if (v) count++
    }
    return count
  }

  function open(payload) {
    history.reload()
    gestureConfig.reload()
    root.opened = true
  }
  function close() { root.opened = false }
  function toggle() { if (root.opened) root.close(); else root.open() }

  function isModeOn(key) {
    var fallback = (key !== "twoFingerPaste")
    return (root.pasteStates[key] !== undefined) ? !!root.pasteStates[key] : fallback
  }

  function toggleMode(key) {
    var next = Object.assign({}, root.pasteStates)
    next[key] = !isModeOn(key)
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

  FileView {
    id: history
    path: Quickshell.env("HOME") + "/.local/state/omarchy/clipboard-history.json"
    onLoaded: {
      try {
        var entries = JSON.parse(text())
        var rows = []
        for (var index = 0; index < entries.length && rows.length < 5; index++) {
          var item = entries[index]
          if (!item) continue
          if (item.type === "text" && typeof item.text === "string" && item.text.trim() !== "") {
            rows.push({
              kind: "text",
              index: index,
              label: item.text.slice(0, 240).replace(/\s+/g, " "),
              path: "",
              mime: ""
            })
          } else if (item.type === "image" && typeof item.path === "string" && item.path !== "") {
            var mime = typeof item.mime === "string" && item.mime !== "" ? item.mime : "image/png"
            var ext = mime.indexOf("/") >= 0 ? mime.split("/")[1].toUpperCase() : "IMAGE"
            rows.push({
              kind: "image",
              index: index,
              label: strings.t("image") + " (" + ext + ")",
              path: item.path,
              mime: mime
            })
          }
        }
        root.recent = rows
      } catch (error) { root.recent = [] }
    }
    onLoadFailed: root.recent = []
  }

  OverlayWindow {
    shown: root.opened
    WlrLayershell.namespace: "omarchy-quick-paste"
    Rectangle {
      anchors.fill: parent
      color: Color.menu.scrim
      focus: true
      Keys.onEscapePressed: root.close()
      MouseArea { anchors.fill: parent; onClicked: root.close() }
      Rectangle {
        width: Math.min(parent.width - Style.space(24), Style.space(440))
        height: Math.min(parent.height - Style.space(48), choices.implicitHeight + Style.space(24))
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(Style.space(24), Math.round((parent.height - height) * 0.2))
        radius: Style.cornerRadius
        border.color: Color.menu.border
        color: Color.menu.background
        MouseArea { anchors.fill: parent }
        Flickable {
          anchors.fill: parent
          anchors.margins: Style.space(12)
          contentWidth: width
          contentHeight: choices.implicitHeight
          clip: true
          boundsBehavior: Flickable.StopAtBounds

          Column {
            id: choices
            width: parent.width
            spacing: Style.space(4)
            PasteRow {
              label: strings.t("paste")
              onSelected: {
                root.close()
                Util.execArgv(["bash", "-c", "sleep 0.18; hyprctl dispatch 'o.universal_paste' >/dev/null"])
              }
            }
            Repeater {
              model: root.recent
              delegate: PasteRow {
                required property var modelData
                label: modelData.label
                imagePath: modelData.kind === "image" ? modelData.path : ""
                onSelected: {
                  root.close()
                  if (modelData.kind === "image") {
                    Util.execArgv([
                      "bash", "-c",
                      "omarchy-clipboard-paste-file --copy-only \"$1\" \"$2\" && sleep 0.18 && hyprctl dispatch 'o.universal_paste' >/dev/null",
                      "_", modelData.mime, modelData.path
                    ])
                  } else {
                    Util.execArgv(["omarchy-clipboard-paste-text", "--universal", "--history-index", String(modelData.index)])
                  }
                }
              }
            }
            Text {
              visible: root.recent.length === 0
              text: strings.t("empty")
              textFormat: Text.PlainText
              color: Color.menu.text
              font.pixelSize: Style.font.body
            }
            PasteRow {
              label: strings.t("history")
              onSelected: {
                root.close()
                Util.execArgv(["omarchy-shell", "shell", "summon", "omarchy.clipboard"])
              }
            }

            // Divider
            Rectangle {
              width: parent.width
              height: 1
              color: Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, 0.14)
            }

            // Collapsible Touch Copy / Paste Controls header
            Rectangle {
              width: parent.width
              height: Style.space(44)
              radius: Style.cornerRadius
              color: headerTap.pressed
                ? Color.menu.selectedBackground
                : Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, 0.05)

              Row {
                anchors.left: parent.left
                anchors.leftMargin: Style.space(10)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(8)
                Text {
                  text: root.controlsExpanded ? "▾" : "▸"
                  color: Color.menu.text
                  font.family: Style.font.family
                  font.pixelSize: Style.font.body
                  anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                  text: strings.t("touchPasteTitle")
                  textFormat: Text.PlainText
                  color: Color.menu.text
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
                width: badgeCount.implicitWidth + Style.space(12)
                radius: height / 2
                color: Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, 0.12)
                Text {
                  id: badgeCount
                  anchors.centerIn: parent
                  text: root.activeModeCount + " / " + root.pasteModes.length
                  textFormat: Text.PlainText
                  color: Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, 0.85)
                  font.family: Style.font.family
                  font.pixelSize: Math.max(11, Style.font.body - 2)
                  font.bold: true
                }
              }

              TapHandler {
                id: headerTap
                gesturePolicy: TapHandler.DragThreshold
                onTapped: {
                  gestureConfig.reload()
                  root.controlsExpanded = !root.controlsExpanded
                }
              }
            }

            // Expandable toggle list
            Column {
              visible: root.controlsExpanded
              width: parent.width
              spacing: Style.space(5)

              Repeater {
                model: root.pasteModes
                delegate: Rectangle {
                  id: modeRow
                  required property var modelData
                  readonly property bool isOn: root.isModeOn(modelData.key)
                  width: parent.width
                  height: Style.space(50)
                  radius: Style.space(8)
                  color: modeTap.pressed
                    ? Color.menu.selectedBackground
                    : Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, isOn ? 0.08 : 0.02)
                  border.width: 1
                  border.color: Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, isOn ? 0.20 : 0.08)

                  Rectangle {
                    id: modeBadge
                    anchors.left: parent.left
                    anchors.leftMargin: Style.space(8)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Style.space(62)
                    height: Style.space(28)
                    radius: Style.space(6)
                    color: Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, modeRow.isOn ? 0.14 : 0.05)
                    Text {
                      anchors.centerIn: parent
                      text: modeRow.modelData.badge
                      textFormat: Text.PlainText
                      color: Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, modeRow.isOn ? 0.95 : 0.45)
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
                      color: Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, modeRow.isOn ? 0.95 : 0.5)
                      font.family: Style.font.family
                      font.pixelSize: Style.font.body - 1
                      font.bold: true
                    }
                    Text {
                      width: parent.width
                      text: modeRow.modelData.desc
                      textFormat: Text.PlainText
                      elide: Text.ElideRight
                      color: Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, modeRow.isOn ? 0.65 : 0.35)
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
                      ? Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, 0.85)
                      : Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, 0.18)

                    Rectangle {
                      width: Style.space(16)
                      height: Style.space(16)
                      radius: width / 2
                      anchors.verticalCenter: parent.verticalCenter
                      x: modeRow.isOn ? (parent.width - width - Style.space(3)) : Style.space(3)
                      color: modeRow.isOn ? Color.menu.background : Qt.rgba(Color.menu.text.r, Color.menu.text.g, Color.menu.text.b, 0.7)
                      Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }
                  }

                  TapHandler {
                    id: modeTap
                    gesturePolicy: TapHandler.DragThreshold
                    onTapped: root.toggleMode(modeRow.modelData.key)
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  component PasteRow: Rectangle {
    id: row
    required property string label
    property string imagePath: ""
    signal selected()
    width: parent.width
    height: Style.space(48)
    radius: Style.cornerRadius
    color: tap.pressed ? Color.menu.selectedBackground : "transparent"
    Row {
      anchors.fill: parent
      anchors.margins: Style.space(8)
      spacing: Style.space(10)
      Image {
        visible: row.imagePath !== ""
        source: row.imagePath !== "" ? "file://" + row.imagePath : ""
        width: Style.space(32)
        height: Style.space(32)
        fillMode: Image.PreserveAspectCrop
        clip: true
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        width: parent.width - (row.imagePath !== "" ? Style.space(42) : 0)
        anchors.verticalCenter: parent.verticalCenter
        text: row.label
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Color.menu.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
    }
    TapHandler {
      id: tap
      gesturePolicy: TapHandler.DragThreshold
      onTapped: row.selected()
    }
  }
}
