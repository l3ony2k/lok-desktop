import qs.modules.common
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Controls

/**
 * Material 3 styled TextArea (filled style)
 * https://m3.material.io/components/text-fields/overview
 * Note: We don't use NativeRendering because it makes the small placeholder text look weird
 */
TextArea {
    id: root
    Material.theme: Material.System
    Material.accent: Appearance.m3colors.m3primary
    Material.primary: Appearance.m3colors.m3primary
    Material.background: Appearance.m3colors.m3surface
    Material.foreground: Appearance.m3colors.m3onSurface
    Material.containerStyle: Material.Filled
    renderType: Text.QtRendering

    selectedTextColor: Appearance.lok ? Appearance.colors.colOnInvert : Appearance.m3colors.m3onSecondaryContainer
    selectionColor: Appearance.lok ? Appearance.colors.colInvert : Appearance.colors.colSecondaryContainer
    placeholderTextColor: Appearance.m3colors.m3outline

    background: Rectangle {
        implicitHeight: 56
        color: Appearance.lok ? Appearance.colors.colLayer1 : Appearance.m3colors.m3surface
        // lok: an outlined field like the single-line one
        LokFrame { visible: Appearance.lok; z: 99; thickness: root.activeFocus ? 2 : 1; color: root.activeFocus ? Appearance.colors.colAccent : root.hovered ? Appearance.colors.colLokLineHover : Appearance.colors.colLokDivider }
        topLeftRadius: Appearance.lok ? 0 : 4
        topRightRadius: Appearance.lok ? 0 : 4
        Rectangle {
            visible: !Appearance.lok
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: 1
            color: root.focus ? Appearance.m3colors.m3primary : 
                root.hovered ? Appearance.m3colors.m3outline : Appearance.m3colors.m3outlineVariant

            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
        }
    }

    font {
        family: Appearance.font.family.main
        pixelSize: Appearance?.font.pixelSize.small ?? 15
        hintingPreference: Font.PreferFullHinting
        variableAxes: Appearance.font.variableAxes.main
    }
    wrapMode: TextEdit.Wrap
}
