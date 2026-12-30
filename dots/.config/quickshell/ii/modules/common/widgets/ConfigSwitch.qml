import qs.modules.common.widgets
import qs.modules.common
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

RippleButton {
    id: root
    property string buttonIcon
    property alias iconSize: iconWidget.iconSize
    // For a state owned elsewhere (a service, a daemon): the switch shows it and a click only calls the
    // instance's onClicked. With plain `checked: x` a click cuts the binding, so a failed action still reads "on".
    property var liveChecked: undefined
    Binding on checked { when: root.liveChecked !== undefined; value: Boolean(root.liveChecked) }

    Layout.fillWidth: true
    implicitHeight: Appearance.lok ? Math.max(Appearance.control.form, contentItem.implicitHeight + 6 * 2) : contentItem.implicitHeight + 8 * 2
    font.pixelSize: Appearance.font.pixelSize.small
    // lok: icon, label and switch sit on the content edges like every other dialog row;
    // the 10 px padding (hover fill) bleeds outwards instead of indenting the content
    Binding on leftPadding { when: Appearance.lok; value: 10 }
    Binding on rightPadding { when: Appearance.lok; value: 10 }
    Layout.leftMargin: Appearance.lok ? -10 : 0
    Layout.rightMargin: Appearance.lok ? -10 : 0
    
    onClicked: if (liveChecked === undefined) checked = !checked

    contentItem: RowLayout {
        spacing: 10
        OptionalMaterialSymbol {
            id: iconWidget
            icon: root.buttonIcon
            opacity: root.enabled ? 1 : 0.4
            iconSize: Appearance.font.pixelSize.larger
        }
        StyledText {
            id: labelWidget
            Layout.fillWidth: true
            text: root.text
            font.pixelSize: root.font.pixelSize
            wrapMode: Text.Wrap
            color: Appearance.colors.colOnSecondaryContainer
            opacity: root.enabled ? 1 : 0.4
        }
        StyledSwitch {
            id: switchWidget
            down: root.down
            Layout.fillWidth: false
            Layout.alignment: Qt.AlignVCenter
            checked: root.checked
            onClicked: {
                root.clicked();
                // The click flipped the switch itself and cut its binding: follow the row again
                checked = Qt.binding(() => root.checked);
            }
        }
    }
}

