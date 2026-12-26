import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root
    clip: true

    property bool shown: true
    property alias icon: shapeWidget.text
    property alias title: widgetNameText.text
    property alias description: widgetDescriptionText.text
    property alias shape: shapeWidget.shape
    property alias descriptionHorizontalAlignment: widgetDescriptionText.horizontalAlignment

    opacity: shown ? 1 : 0
    visible: opacity > 0
    anchors {
        fill: parent
        topMargin: -30 * (1 - opacity)
        bottomMargin: 30 * (1 - opacity)
    }

    Behavior on opacity {
        animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
    }

    ColumnLayout {
        anchors.centerIn: parent
        // lok: the icon has no shape behind it, so only the ink is seen, and the glyph box and the
        // text's line box both carry more space above the ink than below. Measured on "Nothing":
        // ink 10 device px (7.5 logical at 1.333) below the centre; lift it so the ink is centred.
        anchors.verticalCenterOffset: (Appearance.lok && shapeWidget.visible) ? (root.height < 120 ? -3 : -7.5) : 0
        spacing: root.height < 90 ? 2 : 5

        MaterialShapeWrappedMaterialSymbol {
            id: shapeWidget
            visible: root.height >= 60
            Layout.alignment: Qt.AlignHCenter
            padding: root.height < 110 ? 4 : 12
            iconSize: root.height < 120 ? Math.max(24, Math.round(root.height * 0.42)) : 56
            // lok: an empty state is quiet: no shape behind the icon, icon in the text's colour
            color: Appearance.lok ? "transparent" : Appearance.colors.colSecondaryContainer
            colSymbol: Appearance.lok ? Appearance.m3colors.m3outline : Appearance.colors.colOnSecondaryContainer
            rotation: -30 * (1 - root.opacity)
        }
        StyledText {
            id: widgetNameText
            visible: title !== ""
            Layout.alignment: Qt.AlignHCenter
            font {
                family: Appearance.font.family.title
                pixelSize: Appearance.font.pixelSize.larger
                variableAxes: Appearance.font.variableAxes.title
            }
            color: Appearance.m3colors.m3outline
            horizontalAlignment: Text.AlignHCenter
        }
        StyledText {
            id: widgetDescriptionText
            visible: description !== ""
            Layout.fillWidth: true
            font.pixelSize: Appearance.font.pixelSize.small
            color: Appearance.m3colors.m3outline
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.Wrap
        }
    }
}
