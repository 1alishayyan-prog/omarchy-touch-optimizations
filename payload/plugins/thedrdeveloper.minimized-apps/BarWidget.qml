import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "thedrdeveloper.minimized-apps"
  visible: !vertical && appGroups.length > 0
  readonly property real slotExtent: Style.bar.iconSlot
  implicitWidth: visible
    ? appGroups.length * slotExtent + Math.max(0, appGroups.length - 1) * Style.space(2)
    : 0
  implicitHeight: barSize

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  property string openGroup: ""
  function close() { openGroup = "" }

  readonly property var appGroups: {
    var toplevels = Hyprland.toplevels.values
    var result = []
    for (var i = 0; i < toplevels.length; i++) {
      var top = toplevels[i]
      var wayland = top.wayland
      if (!wayland || !wayland.appId || !top.workspace || top.workspace.name !== "special:minimized") continue
      var appId = String(wayland.appId).toLowerCase()
      var group = result.find(function(item) { return item.appId === appId })
      if (!group) {
        group = { appId: appId, windows: [] }
        result.push(group)
      }
      var address = String(top.address || "")
      if (address.indexOf("0x") !== 0) address = "0x" + address
      group.windows.push({ address: address, title: String(top.title || wayland.title || appId) })
    }
    return result
  }

  function iconSource(appId) {
    var entry = DesktopEntries.heuristicLookup(appId)
    var icon = entry && entry.icon ? String(entry.icon) : appId
    var source = Quickshell.iconPath(icon, true)
    if (!source) source = Quickshell.iconPath(appId, true)
    if (!source) source = Quickshell.iconPath("application-x-executable", true)
    return source
  }

  function restore(window) {
    var address = window.address
    if (!/^0x[0-9a-f]+$/i.test(address)) return
    root.close()
    Util.execDetached(Quickshell.env("HOME") + "/.local/bin/touch-window-shelf restore " + address)
  }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Style.space(2)

    Repeater {
      model: root.appGroups

      delegate: BarIconButton {
        required property var modelData
        bar: root.bar
        fixedWidth: root.slotExtent
        fixedHeight: root.barSize
        tooltipText: strings.t("restore")
        iconComponent: Component {
          Item {
            Image {
              id: appIcon
              anchors.fill: parent
              source: root.iconSource(modelData.appId)
              sourceSize: Qt.size(root.slotExtent, root.slotExtent)
              fillMode: Image.PreserveAspectFit
              smooth: true
            }
            Text {
              anchors.centerIn: parent
              visible: appIcon.status !== Image.Ready
              textFormat: Text.PlainText
              text: String(modelData.appId || "?").slice(0, 1).toUpperCase()
              color: root.bar ? root.bar.barForeground : "white"
              font.pixelSize: Math.round(Style.bar.iconSize * 0.7)
              font.bold: true
            }
          }
        }
        id: appButton
        PopupCard {
          anchorItem: appButton
          bar: root.bar
          owner: root
          open: root.openGroup === modelData.appId
          contentWidth: fittedContentWidth(Style.space(330))
          contentHeight: fittedContentHeight(picker.implicitHeight)
          Column {
            id: picker
            width: parent.width
            Repeater {
              model: appButton.modelData.windows
              delegate: Item {
                required property var modelData
                width: picker.width
                height: Style.space(40)
                Text {
                  anchors.fill: parent
                  anchors.margins: Style.space(8)
                  textFormat: Text.PlainText
                  text: modelData.title
                  elide: Text.ElideRight
                  verticalAlignment: Text.AlignVCenter
                  color: root.bar.barForeground
                }
                MouseArea {
                  anchors.fill: parent
                  onClicked: root.restore(modelData)
                }
              }
            }
          }
        }
        onPressed: function(mouseButton) {
          if (mouseButton !== Qt.LeftButton) return
          if (modelData.windows.length === 1) root.restore(modelData.windows[0])
          else root.openGroup = root.openGroup === modelData.appId ? "" : modelData.appId
        }
      }
    }
  }
}
