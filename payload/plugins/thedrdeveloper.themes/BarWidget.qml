import QtQuick
import qs.Commons
import qs.Ui
BarWidget {
  id: root
  moduleName: "thedrdeveloper.themes"
  implicitWidth: Math.max(Style.space(42), button.implicitWidth)
  implicitHeight: button.implicitHeight
  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰸌"
    tooltipText: strings.t("title")
    onPressed: function(b) { if (b === Qt.LeftButton) Util.execArgv(["omarchy-shell", "shell", "summon", "omarchy.image-picker", "{\"source\":\"themes\"}"]) }
  }
}
