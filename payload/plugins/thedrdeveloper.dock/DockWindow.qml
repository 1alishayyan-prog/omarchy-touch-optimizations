import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons

PanelWindow {
  id: window
  property var dock: null
  required property string outputName
  readonly property bool expanded: dock ? dock.favoritesShown : true
  readonly property string edge: dock ? dock.position : "right"
  readonly property bool isVertical: edge === "left" || edge === "right"
  readonly property int slotSize: isVertical
    ? Math.min(Style.space(52), Math.floor((screen.height - Style.space(110)) / (dock.itemModel.count + 2)))
    : Math.min(Style.space(54), Math.floor((screen.width - Style.space(60)) / (dock.itemModel.count + 2)))
  readonly property int shelfWidth: isVertical
    ? (expanded ? (slotSize + Style.space(12)) : Style.space(40))
    : (expanded ? (contentGrid.implicitWidth + Style.space(16)) : Style.space(56))
  readonly property int shelfHeight: isVertical
    ? (expanded ? (contentGrid.implicitHeight + Style.space(16)) : Style.space(56))
    : (expanded ? (slotSize + Style.space(12)) : Style.space(38))

  visible: dock.visibility !== "off"
    && (!Hyprland.focusedMonitor || outputName === Hyprland.focusedMonitor.name)
  anchors.left: edge === "left"
  anchors.right: edge === "right"
  anchors.bottom: edge === "bottom"
  anchors.top: edge === "top"
  margins.left: edge === "left" ? Style.space(10) : 0
  margins.right: edge === "right" ? Style.space(10) : 0
  margins.bottom: edge === "bottom" ? Style.space(12) : 0
  margins.top: edge === "top" ? Style.space(10) : 0
  exclusiveZone: -1
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.namespace: "omarchy-dock"
  color: "transparent"
  implicitWidth: isVertical
    ? (shelfWidth + (removeKey ? (removeMenu.width + Style.space(10)) : 0))
    : Math.max(shelfWidth, removeKey ? removeMenu.width : 0)
  implicitHeight: isVertical
    ? Math.max(shelfHeight, removeKey ? (removeMenu.height + Style.space(8)) : 0)
    : (shelfHeight + (removeKey ? (removeMenu.height + Style.space(8)) : 0))
  property string removeKey: ""
  property real menuCenter: 0
  onVisibleChanged: if (!visible) removeKey = ""
  onExpandedChanged: if (!expanded) removeKey = ""
  onEdgeChanged: removeKey = ""
  mask: Region {
    item: shelf
    Region { item: removeMenu.visible ? removeMenu : null }
  }

  Rectangle {
    id: shelf
    x: window.edge === "right"
      ? (parent.width - width)
      : (window.edge === "left" ? 0 : Math.round((parent.width - width) / 2))
    y: window.edge === "bottom"
      ? (parent.height - height)
      : (window.edge === "top" ? 0 : Math.round((parent.height - height) / 2))
    width: window.shelfWidth
    height: window.shelfHeight
    radius: Style.space(16)
    color: Qt.rgba(Color.background.r, Color.background.g, Color.background.b, 0.7)
    border.color: Qt.rgba(Color.foreground.r, Color.foreground.g, Color.foreground.b, 0.16)
    border.width: 1

    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
  }

  Grid {
    id: contentGrid
    anchors.centerIn: shelf
    columns: window.isVertical ? 1 : 99
    spacing: Style.space(2)

    // Show / Hide toggle button
    Item {
      width: window.isVertical
        ? (window.expanded ? window.slotSize : window.shelfWidth)
        : (window.expanded ? Math.round(window.slotSize * 0.78) : window.shelfWidth)
      height: window.isVertical
        ? (window.expanded ? Math.round(window.slotSize * 0.78) : window.shelfHeight)
        : (window.expanded ? window.slotSize : window.shelfHeight)
      Accessible.name: window.expanded ? "Hide dock" : "Show dock"
      Accessible.role: Accessible.Button

      Text {
        anchors.centerIn: parent
        text: {
          if (window.edge === "left") return window.expanded ? "󰅁" : "󰅂"
          if (window.edge === "right") return window.expanded ? "󰅂" : "󰅁"
          return window.expanded ? "󰅀" : "󰅃"
        }
        font.family: Style.font.family
        font.pixelSize: Math.round(window.slotSize * 0.54)
        color: Color.foreground
        opacity: 0.7
      }
      TapHandler {
        gesturePolicy: TapHandler.DragThreshold
        onTapped: {
          window.removeKey = ""
          window.dock.favoritesShown = !window.dock.favoritesShown
        }
      }
    }

    // All Apps button
    Item {
      visible: window.expanded
      width: window.slotSize
      height: window.slotSize
      Accessible.name: window.dock.label("allApps")
      Accessible.role: Accessible.Button

      Text {
        anchors.centerIn: parent
        text: "󰀻"
        font.family: Style.font.family
        font.pixelSize: Math.round(window.slotSize * 0.62)
        color: Color.foreground
        opacity: 0.7
      }
      TapHandler {
        gesturePolicy: TapHandler.DragThreshold
        onTapped: {
          window.removeKey = ""
          window.dock.openApps()
        }
      }
    }

    // Favorite / running app icons
    Repeater {
      model: window.expanded ? window.dock.itemModel : null
      delegate: Item {
        required property string key
        width: window.slotSize
        height: window.slotSize
        readonly property var favorite: window.dock.itemFor(key)
        Accessible.role: Accessible.Button
        Accessible.name: {
          var entry = window.dock.entryFor(favorite)
          return entry ? entry.name : ""
        }
        Image {
          anchors.centerIn: parent
          width: Math.round(parent.width * 0.71)
          height: width
          fillMode: Image.PreserveAspectFit
          opacity: 0.7
          source: window.dock.iconFor(parent.favorite)
          smooth: true
        }
        TapHandler {
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          gesturePolicy: TapHandler.DragThreshold
          longPressThreshold: 0.28
          onLongPressed: {
            window.menuCenter = window.isVertical
              ? parent.mapToItem(window, 0, parent.height / 2).y
              : parent.mapToItem(window, parent.width / 2, 0).x
            window.removeKey = key
          }
          onTapped: function(point, button) {
            if (button === Qt.RightButton) {
              window.menuCenter = window.isVertical
                ? parent.mapToItem(window, 0, parent.height / 2).y
                : parent.mapToItem(window, parent.width / 2, 0).x
              window.removeKey = key
            } else if (window.removeKey) {
              window.removeKey = ""
            } else {
              window.dock.activate(parent.favorite)
            }
          }
        }
      }
    }
  }

  Rectangle {
    id: removeMenu
    visible: window.removeKey !== ""
    x: window.edge === "left"
      ? (shelf.width + Style.space(8))
      : (window.edge === "right" ? 0 : Math.max(0, Math.min(window.menuCenter - width / 2, parent.width - width)))
    y: window.isVertical
      ? Math.max(0, Math.min(window.menuCenter - height / 2, parent.height - height))
      : 0
    width: removeLabel.implicitWidth + Style.space(24)
    height: Style.space(46)
    radius: Style.space(10)
    color: Qt.rgba(Color.background.r, Color.background.g, Color.background.b, 0.9)
    border.color: Color.foreground
    border.width: 1

    Text {
      id: removeLabel
      anchors.centerIn: parent
      text: window.dock.label("unpinFavorite")
      color: Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    TapHandler {
      gesturePolicy: TapHandler.WithinBounds
      onTapped: {
        var key = window.removeKey
        window.removeKey = ""
        window.dock.setPinned(key, false)
      }
    }
  }
}
