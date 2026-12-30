import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick

/**
 * Material 3 dialog button. See https://m3.material.io/components/dialogs/overview
 */
RippleButton {
    id: root

    property string buttonText
    property bool primary: false // the one main action of a dialog: inverted, always last
    readonly property bool lok: Appearance?.lok ?? false
    padding: lok ? 12 : 14
    implicitHeight: lok ? Appearance.control.form : 36
    implicitWidth: Math.max(lok ? 76 : 0, buttonTextWidget.implicitWidth + padding * 2)
    buttonRadius: Appearance?.rounding.full ?? 9999

    property color colEnabled: (lok && primary) ? Appearance.colors.colOnInvert : (Appearance?.colors.colAccent ?? "#65558F")
    property color colDisabled: Appearance?.m3colors.m3outline ?? "#8D8C96"
    colBackground: !lok ? ColorUtils.transparentize(Appearance.colors.colLayer3) : primary ? Appearance.colors.colInvert : Appearance.colors.colLayer3
    // lok: a hairline frame so the button reads as a control, not loose text
    borderWidth: (Appearance?.lok ?? false) ? 1 : 0
    borderColor: primary ? Appearance.colors.colInvert : (root.enabled && root.hovered) ? Appearance.colors.colLokLineHover : Appearance.colors.colLokDivider
    colBackgroundHover: !lok ? Appearance.colors.colLayer3Hover : primary ? Appearance.colors.colInvertHover : Appearance.colors.colLayer4
    colRipple: !lok ? Appearance.colors.colLayer3Active : primary ? Appearance.colors.colInvertHover : Appearance.colors.colPrimary
    property alias colText: buttonTextWidget.color

    contentItem: StyledText {
        id: buttonTextWidget
        anchors.fill: parent
        anchors.leftMargin: root.padding
        anchors.rightMargin: root.padding
        text: buttonText
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Appearance?.font.pixelSize.small ?? 12
        font.weight: (root.lok && root.primary) ? Font.DemiBold : Font.Normal
        color: root.enabled ? root.colEnabled : root.colDisabled

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }

}
