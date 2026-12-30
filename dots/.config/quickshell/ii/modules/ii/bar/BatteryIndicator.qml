import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower

MouseArea {
    id: root
    property bool borderless: Config.options.bar.borderless
    readonly property var chargeState: Battery.chargeState
    readonly property bool isCharging: Battery.isCharging
    readonly property bool isPluggedIn: Battery.isPluggedIn
    readonly property bool isPluggedOrFull: isPluggedIn || chargeState == UPowerDeviceState.FullyCharged
    readonly property real percentage: Battery.percentage
    readonly property bool isLow: percentage <= Config.options.battery.low / 100

    implicitWidth: Appearance.lok ? lokBattery.implicitWidth : batteryProgress.implicitWidth
    implicitHeight: Appearance.sizes.barHeight

    hoverEnabled: !Config.options.bar.tooltips.clickToShow

    // lok: battery and power mode are one item. The glyph is the power profile and a
    // click cycles it; the text is the charge.
    cursorShape: Appearance.lok ? Appearance.clickCursor : Qt.ArrowCursor
    onClicked: {
        if (!Appearance.lok) return;
        if (PowerProfiles.hasPerformanceProfile) {
            switch (PowerProfiles.profile) {
                case PowerProfile.PowerSaver: PowerProfiles.profile = PowerProfile.Balanced; break;
                case PowerProfile.Balanced: PowerProfiles.profile = PowerProfile.Performance; break;
                case PowerProfile.Performance: PowerProfiles.profile = PowerProfile.PowerSaver; break;
            }
        } else {
            PowerProfiles.profile = PowerProfiles.profile == PowerProfile.Balanced ? PowerProfile.PowerSaver : PowerProfile.Balanced;
        }
    }

    RowLayout { // lok: quiet text until it matters
        id: lokBattery
        visible: Appearance.lok
        anchors.centerIn: parent
        spacing: 4
        readonly property color tint: (root.isLow && !root.isCharging) ? Appearance.m3colors.m3error : Appearance.colors.colOnLayer1
        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: profileIcon.implicitWidth
            implicitHeight: profileIcon.implicitHeight

            MaterialSymbol {
                id: profileIcon
                anchors.centerIn: parent
                iconSize: Appearance.font.pixelSize.larger
                color: (root.isLow && !root.isCharging) ? lokBattery.tint : Appearance.colors.colSubtext
                text: switch (PowerProfiles.profile) {
                    case PowerProfile.PowerSaver: return "energy_savings_leaf";
                    case PowerProfile.Performance: return "speed";
                    default: return Icons.getBatteryIcon(Math.round(root.percentage * 100));
                }
            }

            Rectangle { // corner charging badge with bar-coloured cutout
                visible: root.isPluggedOrFull
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: -2
                anchors.bottomMargin: -2
                width: 11
                height: 11
                radius: width / 2
                color: Appearance.colors.colLokBar

                StyledText {
                    anchors.centerIn: parent
                    renderType: Text.NativeRendering
                    font {
                        family: Appearance.lok ? Appearance.font.family.iconLok : Appearance.font.family.iconMaterial
                        pixelSize: Appearance.lok ? 10 : 11
                        hintingPreference: Font.PreferNoHinting
                        variableAxes: Appearance.lok ? ({}) : ({ "FILL": 1, "opsz": 20 })
                    }
                    color: profileIcon.color
                    text: Appearance.lok ? "bolt_filled" : "bolt"
                }
            }
        }
        StyledText {
            Layout.alignment: Qt.AlignVCenter
            font.pixelSize: Appearance.font.pixelSize.small
            color: lokBattery.tint
            text: Math.round(root.percentage * 100) + "%"
        }
    }

    ClippedProgressBar {
        id: batteryProgress
        visible: !Appearance.lok
        anchors.centerIn: parent
        value: percentage
        highlightColor: (isLow && !isCharging) ? Appearance.m3colors.m3error : Appearance.colors.colOnSecondaryContainer

        Item {
            anchors.centerIn: parent
            width: batteryProgress.valueBarWidth
            height: batteryProgress.valueBarHeight

            RowLayout {
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    bottom: parent.bottom
                    bottomMargin: (parent.height - height) / 2
                }
                spacing: 0

                MaterialSymbol {
                    id: boltIcon
                    Layout.alignment: Qt.AlignVCenter
                    font.hintingPreference: Font.PreferFullHinting
                    Layout.leftMargin: -2
                    Layout.rightMargin: -2
                    fill: 1
                    text: "bolt"
                    iconSize: Appearance.font.pixelSize.smaller
                    visible: isCharging && percentage < 1 // TODO: animation
                }
                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    font.pixelSize: batteryProgress.font.pixelSize
                    font.weight: batteryProgress.font.weight
                    font.family: Appearance.font.family.numbers
                    text: batteryProgress.text
                }
            }
        }
    }

    BatteryPopup {
        id: batteryPopup
        hoverTarget: root
    }
}
