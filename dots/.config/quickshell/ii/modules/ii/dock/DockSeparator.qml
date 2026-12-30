import qs.modules.common
import QtQuick
import QtQuick.Layouts

Rectangle {
    // Centred on the dock's visible part when it sits in the row; the one between the apps is centred by its parent
    Layout.topMargin: Appearance.sizes.elevationMargin
    Layout.bottomMargin: Appearance.sizes.hyprlandGapsOut
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: 1
    implicitHeight: Math.round(Config.options.dock.iconSize * 0.7)
    color: Appearance.colors.colOutlineVariant
}
