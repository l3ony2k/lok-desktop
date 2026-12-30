pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

WindowDialog {
    id: root
    property bool isSink: true
    backgroundHeight: 600

    WindowDialogTitle {
        text: root.isSink ? Translation.tr("Audio output") : Translation.tr("Audio input")
    }

    WindowDialogSeparator {
        // lok: edge to edge under the title, like the other dialogs
        readonly property real side: Appearance.lok ? -Appearance.roundingSpace.large + Appearance.sizes.hairline : 0
        Layout.topMargin: Appearance.lok ? -8 : -22
        Layout.leftMargin: side
        Layout.rightMargin: side
    }

    VolumeDialogContent {
        isSink: root.isSink
    }

    WindowDialogSeparator { visible: Appearance.lok }
    WindowDialogButtonRow {
        DialogButton {
            buttonText: Translation.tr("Details")
            onClicked: {
                Quickshell.execDetached(["bash", "-c", `${Config.options.apps.volumeMixer}`]);
                GlobalStates.sidebarRightOpen = false;
            }
        }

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
