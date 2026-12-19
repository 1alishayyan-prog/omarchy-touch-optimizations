import QtQuick

Column {
  id: keyboard
  required property color foreground
  property bool shifted: false
  property bool symbols: false
  spacing: 5
  signal typed(string value)
  signal backspace()
  signal enter()
  readonly property var rows: symbols ? ["`~-_=+[]{}", "\\|;:'\",.<>", "/?!@#$%&*", "€£¥_+-="]
    : (shifted ? ["!@#$%^&*()", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"] : ["1234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm"])

  Repeater {
    model: keyboard.rows
    delegate: Row {
      id: keyRow
      required property string modelData
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: keyboard.spacing
      Repeater {
        model: keyRow.modelData.split("")
        delegate: TouchKey {
          required property string modelData
          width: Math.floor((keyboard.width - 9 * keyboard.spacing) / 10)
          label: modelData
          onTapped: {
            keyboard.typed(modelData)
            keyboard.shifted = false
          }
        }
      }
    }
  }

  Row {
    width: parent.width
    spacing: keyboard.spacing
    Repeater {
      model: ["Shift", "Symbols", "Space", "Backspace", "Sign in"]
      delegate: TouchKey {
        required property string modelData
        width: Math.floor((keyboard.width - keyboard.spacing * 4) / 5)
        label: modelData === "Symbols" && keyboard.symbols ? "ABC" : modelData
        active: (modelData === "Shift" && keyboard.shifted) || (modelData === "Symbols" && keyboard.symbols)
        onTapped: {
          switch (modelData) {
          case "Shift": keyboard.symbols = false; keyboard.shifted = !keyboard.shifted; break
          case "Symbols": keyboard.symbols = !keyboard.symbols; break
          case "Space": keyboard.typed(" "); break
          case "Backspace": keyboard.backspace(); break
          case "Sign in": keyboard.enter(); break
          }
        }
      }
    }
  }

  component TouchKey: Rectangle {
    id: key
    required property string label
    property bool active: false
    signal tapped()
    Accessible.name: label
    Accessible.role: Accessible.Button
    height: Math.max(35, Math.min(53, Math.round(keyboard.width / 14)))
    radius: 6
    color: Qt.alpha(keyboard.foreground, tap.pressed || active ? 0.3 : 0.13)
    Text {
      anchors.centerIn: parent
      color: keyboard.foreground
      textFormat: Text.PlainText
      text: key.label
      font.pixelSize: Math.min(22, Math.max(12, key.width / Math.max(2.5, key.label.length * 0.6)))
    }
    TapHandler {
      id: tap
      gesturePolicy: TapHandler.DragThreshold
      onTapped: key.tapped()
    }
  }
}
