import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

DialogListItem {
    id: root
    required property var device
    readonly property bool trying: BluetoothStatus.phase !== "" && BluetoothStatus.attemptDevice === root.device
    readonly property bool failed: !trying && (root.device?.address ?? "") !== "" && BluetoothStatus.failedAddress === root.device?.address
    property bool expanded: trying || failed // stays open when the row is rebuilt after pairing
    pointingHandCursor: !expanded

    onClicked: expanded = !expanded
    altAction: () => expanded = !expanded
    
    component ActionButton: DialogButton {
        colBackground: Appearance.colors.colPrimary
        colBackgroundHover: Appearance.colors.colPrimaryHover
        colRipple: Appearance.colors.colPrimaryActive
        colText: Appearance.colors.colOnPrimary
    }

    contentItem: ColumnLayout {
        anchors {
            fill: parent
            topMargin: root.verticalPadding
            leftMargin: root.horizontalPadding
            rightMargin: root.horizontalPadding
        }
        spacing: 0

        RowLayout {
            // Name
            spacing: 10

            MaterialSymbol {
                iconSize: Appearance.font.pixelSize.larger
                text: Icons.getBluetoothDeviceMaterialSymbol(root.device?.icon || "")
                color: Appearance.colors.colOnSurfaceVariant
            }

            ColumnLayout {
                spacing: 2
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    color: Appearance.colors.colOnSurfaceVariant
                    elide: Text.ElideRight
                    text: root.device?.name || Translation.tr("Unknown device")
                    textFormat: Text.PlainText
                }
                StyledText {
                    visible: text.length > 0
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: root.failed ? Appearance.colors.colError : Appearance.colors.colSubtext
                    elide: Text.ElideRight
                    text: {
                        if (root.trying) return BluetoothStatus.phase === "pair" ? Translation.tr("Pairing…") : Translation.tr("Connecting…");
                        if (root.failed) return BluetoothStatus.failedText;
                        if (!root.device?.paired) return "";
                        let statusText = root.device?.connected ? Translation.tr("Connected") : Translation.tr("Paired");
                        if (!root.device?.batteryAvailable) return statusText;
                        statusText += ` • ${Math.round(root.device?.battery * 100)}%`;
                        return statusText;
                    }
                }
            }

            MaterialSymbol {
                text: "keyboard_arrow_down"
                iconSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colOnLayer3
                rotation: root.expanded ? 180 : 0
                Behavior on rotation {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
            }
        }

        RowLayout {
            visible: root.expanded
            Layout.topMargin: 8
            Item {
                Layout.fillWidth: true
            }
            ActionButton {
                visible: (root.device?.paired ?? false) && !root.trying
                colBackground: Appearance.colors.colError
                colBackgroundHover: Appearance.colors.colErrorHover
                colRipple: Appearance.colors.colErrorActive
                colText: Appearance.colors.colOnError
                buttonText: Translation.tr("Forget")
                onClicked: root.device?.forget()
            }
            ActionButton {
                // A device never paired gets one button: trust, pair and connect in one go
                buttonText: root.trying ? Translation.tr("Cancel")
                    : root.device?.connected ? Translation.tr("Disconnect")
                    : root.device?.paired ? Translation.tr("Connect") : Translation.tr("Pair")

                onClicked: {
                    if (!root.device) return;
                    if (root.trying) {
                        if (BluetoothStatus.phase === "connect") root.device.disconnect();
                        BluetoothStatus.cancelAttempt();
                    } else if (root.device.connected) root.device.disconnect();
                    else if (root.device.paired) BluetoothStatus.connectDevice(root.device);
                    else BluetoothStatus.pairAndConnect(root.device);
                }
            }
        }
        Item {
            Layout.fillHeight: true
        }
    }
}
