import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Ui

Item {
  id: root
  property bool opened: false
  property var recent: []
  function open(payload) {
    history.reload()
    root.opened = true
  }
  function close() { root.opened = false }
  function toggle() { if (root.opened) root.close(); else root.open() }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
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
        width: Math.min(parent.width - Style.space(24), Style.space(420))
        height: choices.implicitHeight + Style.space(24)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(Style.space(24), Math.round((parent.height - height) * 0.25))
        radius: Style.cornerRadius
        border.color: Color.menu.border
        color: Color.menu.background
        MouseArea { anchors.fill: parent }
        Column {
          id: choices
          width: parent.width - Style.space(24)
          anchors.centerIn: parent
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
