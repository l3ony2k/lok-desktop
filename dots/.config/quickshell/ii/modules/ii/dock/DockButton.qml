import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

RippleButton {
    Layout.fillHeight: true
    Layout.topMargin: Appearance.sizes.elevationMargin - Appearance.sizes.hyprlandGapsOut
    implicitWidth: Config.options.dock.iconSize + 14 // 7 px around the icon, see Dock.qml
    buttonRadius: Appearance.rounding.normal
}
