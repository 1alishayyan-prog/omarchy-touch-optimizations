import QtQuick
Item {
  id: logo
  property color color
  width: 810
  height: 190
  Text {
    anchors.fill: parent
    text: "TheDrDeveloper"
    color: logo.color
    font.bold: true
    font.pixelSize: Math.max(1, Math.floor(logo.width / 8.9))
    fontSizeMode: Text.Fit
    minimumPixelSize: 1
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
  }
}
