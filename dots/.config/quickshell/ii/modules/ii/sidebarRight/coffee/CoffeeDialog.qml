import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Awake: what the computer does when you walk away (Auto / Awake / Screen on) and for how long.
// The dialog keeps its height in every mode, so nothing moves under the pointer. See services/Idle.qml.
WindowDialog {
    id: root

    component Segment: DialogButton {
        property bool selected: false
        Layout.fillWidth: true
        Layout.preferredWidth: 1 // equal segments
        colBackground: selected ? Appearance.colors.colInvert : ColorUtils.transparentize(Appearance.colors.colLayer3)
        colBackgroundHover: selected ? Appearance.colors.colInvertHover
            : (Appearance.lok ? Appearance.colors.colLokDialogHover : Appearance.colors.colLayer3Hover)
        colText: selected ? Appearance.colors.colOnInvert : Appearance.colors.colAccent
        borderColor: (Appearance.lok && selected) ? Appearance.colors.colInvert : Appearance.colors.colLokFrame
    }

    WindowDialogTitle {
        text: Translation.tr("Awake")
    }

    WindowDialogSeparator {}

    WindowDialogSectionHeader {
        text: Translation.tr("When I walk away")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: [["auto", Translation.tr("Auto")], ["awake", Translation.tr("Awake")], ["screen", Translation.tr("Screen on")]]
            Segment {
                required property var modelData
                selected: Idle.mode === modelData[0]
                buttonText: modelData[1]
                onClicked: Idle.setMode(modelData[0])
            }
        }
    }

    WindowDialogParagraph {
        id: effectParagraph
        Layout.fillWidth: true
        Layout.minimumHeight: effectMetrics.lineSpacing * 5
        verticalAlignment: Text.AlignTop
        text: Idle.effectText + " " + Idle.lidText
        FontMetrics {
            id: effectMetrics
            font: effectParagraph.font
        }
    }

    WindowDialogSeparator {}

    WindowDialogSectionHeader {
        text: !Idle.inhibit ? Translation.tr("Stay awake for")
            : Idle.until > 0 ? Translation.tr("Back to Auto in %1").arg(Idle.remainingText) : Translation.tr("No time limit")
    }

    GridLayout { // in Auto, picking a duration starts Awake
        Layout.fillWidth: true
        columns: 3
        rowSpacing: 4
        columnSpacing: 4

        Repeater {
            model: [[1, "1 h"], [2, "2 h"], [4, "4 h"], [8, "8 h"], [12, "12 h"], [0, "∞"]]
            Segment {
                required property var modelData
                selected: Idle.inhibit && Idle.hours === modelData[0]
                buttonText: modelData[1]
                onClicked: Idle.start(modelData[0])
            }
        }
    }

    WindowDialogSeparator { // footer divider like the other dialogs
        visible: Appearance.lok
    }
    WindowDialogButtonRow {
        Item {
            Layout.fillWidth: true
        }

        DialogButton {
            primary: true
            buttonText: Translation.tr("Done")
            onClicked: root.dismiss()
        }
    }
}
