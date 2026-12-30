import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

RippleButton {
    Layout.fillHeight: true
    Layout.topMargin: Appearance.sizes.elevationMargin - Appearance.sizes.hyprlandGapsOut
    implicitWidth: Config.options.dock.iconSize + Config.options.dock.padding * 2
    buttonRadius: Appearance.rounding.normal
    padding: 0 // or the icon shrinks
}
