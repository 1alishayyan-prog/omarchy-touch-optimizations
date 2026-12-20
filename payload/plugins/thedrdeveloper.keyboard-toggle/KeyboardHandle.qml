import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons

PanelWindow {
  id: window

  property bool enabled: true
  readonly property string localBin: Quickshell.env("HOME") + "/.local/bin/"

  readonly property int pillWidth: Style.space(66)
  readonly property int pillHeight: Style.space(26)
  readonly property int restMargin: Style.space(8)
  readonly property int keyboardGap: Style.space(6)

  property bool keyboardOpen: false
  property int keyboardBottomOffset: 0
  readonly property int targetBottomOffset: (keyboardOpen && keyboardBottomOffset > 0)
    ? (keyboardBottomOffset + keyboardGap)
    : restMargin

  visible: enabled
    && !!screen
    && (!Hyprland.focusedMonitor || screen.name === Hyprland.focusedMonitor.name)

  anchors.bottom: true
  margins.bottom: 0
  exclusiveZone: -1
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  WlrLayershell.namespace: "omarchy-keyboard-handle"
  color: "transparent"

  implicitWidth: pillWidth + Style.space(8)
  implicitHeight: screen ? Math.max(Style.space(120), Math.round(screen.height * 0.7)) : 560

  mask: Region {
    item: pill
  }

  function probeLayers() {
    if (!window.enabled || !window.screen) return
    if (layersProc.running) {
      retryTimer.restart()
      return
    }
    layersProc.running = true
  }

  Component.onCompleted: probeLayers()
  onEnabledChanged: if (enabled) probeLayers()
  onScreenChanged: if (enabled && screen) probeLayers()

  Timer {
    id: retryTimer
    interval: 75
    repeat: false
    onTriggered: window.probeLayers()
  }

  Process {
    id: layersProc
    command: ["hyprctl", "-j", "layers"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          var monName = window.screen ? window.screen.name : ""
          var mon = monName && data[monName] ? data[monName] : null
          var found = null
          if (mon && mon.levels) {
            var levelKeys = Object.keys(mon.levels)
            for (var i = 0; i < levelKeys.length && !found; i++) {
              var arr = mon.levels[levelKeys[i]]
              if (!Array.isArray(arr)) continue
              for (var j = 0; j < arr.length; j++) {
                if (arr[j] && arr[j].namespace === "wvkbd") {
                  found = arr[j]
                  break
                }
              }
            }
          }
          if (found) {
            window.keyboardOpen = true
            var sh = window.screen ? window.screen.height : 0
            // Lift above the keyboard when it sits on the bottom half
            // (Full, Float Left, Float Right). In Above (top) mode, stay at bottom.
            if (sh > 0 && (found.y + found.h) >= sh * 0.55) {
              window.keyboardBottomOffset = Math.max(0, Math.round(sh - found.y))
            } else {
              window.keyboardBottomOffset = 0
            }
          } else {
            window.keyboardOpen = false
            window.keyboardBottomOffset = 0
          }
        } catch (e) {}
      }
    }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!event || !window.enabled) return
      var name = String(event.name || "")
      var data = String(event.data || "")
      if (name === "openlayer" && data === "wvkbd") {
        window.keyboardOpen = true
        window.probeLayers()
        retryTimer.restart()
      } else if (name === "closelayer" && data === "wvkbd") {
        window.keyboardOpen = false
        window.keyboardBottomOffset = 0
      } else if (name === "configreloaded" || name === "focusedmon" || name === "focusedmonv2") {
        window.probeLayers()
      }
    }
  }

  Rectangle {
    id: pill
    anchors.horizontalCenter: parent.horizontalCenter
    width: window.pillWidth
    height: window.pillHeight
    y: Math.max(Style.space(4), parent.height - height - window.targetBottomOffset)
    radius: height / 2
    scale: pillTap.pressed ? 0.93 : 1.0

    color: pillTap.pressed
      ? Qt.rgba(Color.foreground.r, Color.foreground.g, Color.foreground.b, 0.28)
      : Qt.rgba(Color.background.r, Color.background.g, Color.background.b, 0.78)
    border.width: 1
    border.color: Qt.rgba(Color.foreground.r, Color.foreground.g, Color.foreground.b, window.keyboardOpen ? 0.36 : 0.22)

    Behavior on y {
      NumberAnimation {
        duration: 200
        easing.type: Easing.OutCubic
      }
    }
    Behavior on scale {
      NumberAnimation {
        duration: 80
        easing.type: Easing.OutCubic
      }
    }

    Row {
      anchors.centerIn: parent
      spacing: Style.space(5)

      Text {
        text: "󰌌"
        font.family: Style.font.family
        font.pixelSize: Math.max(12, Style.font.body)
        color: Color.foreground
        opacity: 0.9
        anchors.verticalCenter: parent.verticalCenter
      }

      Text {
        text: window.keyboardOpen ? "󰅀" : "󰅃"
        font.family: Style.font.family
        font.pixelSize: Math.max(11, Style.font.body - 1)
        color: Color.foreground
        opacity: 0.85
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    TapHandler {
      id: pillTap
      gesturePolicy: TapHandler.DragThreshold
      onTapped: Util.execArgv([window.localBin + "toggle-onscreen-keyboard"])
    }
  }
}
