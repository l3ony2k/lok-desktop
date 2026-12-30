import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

MouseArea {
    id: root

    readonly property bool isLow: Pods.minBattery >= 0 && Pods.minBattery <= 20 && !Pods.anyBudCharging

    implicitWidth: icon.implicitWidth + 8
    implicitHeight: Appearance.sizes.barHeight

    hoverEnabled: !Config.options.bar.tooltips.clickToShow
    cursorShape: Pods.ready ? Appearance.clickCursor : Qt.ArrowCursor

    onClicked: {
        Pods.cycleMode();
    }

    MaterialSymbol {
        id: icon
        anchors.centerIn: parent
        iconSize: Appearance.font.pixelSize.larger
        color: root.isLow ? Appearance.m3colors.m3error : Appearance.colors.colSubtext
        text: "earbuds_2"
    }

    StyledPopup {
        hoverTarget: root

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 8

            StyledPopupHeaderRow {
                icon: "earbuds_2"
                label: Pods.deviceName
            }

            GridLayout {
                columns: 2
                rowSpacing: 5
                columnSpacing: 5
                uniformCellWidths: true
                Layout.fillWidth: true

                LokPopupCard {
                    symbol: Pods.leftCharging ? "battery_charging_full" : "battery_android_full"
                    title: Translation.tr("Left")
                    value: Pods.leftLevel >= 0 ? `${Pods.leftLevel}%` : "—"
                    dim: Pods.leftLevel < 0
                    detail: Pods.leftCharging ? Translation.tr("charging") : (Pods.current?.ear?.inEar ? Translation.tr("in ear") : Translation.tr("connected"))
                    fraction: Pods.leftLevel >= 0 ? Pods.leftLevel / 100 : -1
                    warn: Pods.leftLevel >= 0 && Pods.leftLevel <= 20 && !Pods.leftCharging
                }
                LokPopupCard {
                    symbol: Pods.rightCharging ? "battery_charging_full" : "battery_android_full"
                    title: Translation.tr("Right")
                    value: Pods.rightLevel >= 0 ? `${Pods.rightLevel}%` : "—"
                    dim: Pods.rightLevel < 0
                    detail: Pods.rightCharging ? Translation.tr("charging") : (Pods.current?.ear?.inEar ? Translation.tr("in ear") : Translation.tr("connected"))
                    fraction: Pods.rightLevel >= 0 ? Pods.rightLevel / 100 : -1
                    warn: Pods.rightLevel >= 0 && Pods.rightLevel <= 20 && !Pods.rightCharging
                }
                LokPopupCard {
                    symbol: Pods.caseCharging ? "battery_charging_full" : "battery_android_full"
                    title: Translation.tr("Case")
                    value: Pods.caseLevel >= 0 ? `${Pods.caseLevel}%` : "—"
                    dim: Pods.caseLevel < 0
                    detail: Pods.caseLevel < 0 ? Translation.tr("idle") : Pods.caseCharging ? Translation.tr("charging") : Translation.tr("last seen")
                    fraction: Pods.caseLevel >= 0 ? Pods.caseLevel / 100 : -1
                    warn: Pods.caseLevel >= 0 && Pods.caseLevel <= 20 && !Pods.caseCharging
                }
                LokPopupCard {
                    symbol: Pods.modeIcon(Pods.listeningMode)
                    title: Translation.tr("Mode")
                    value: Pods.modeLabel(Pods.listeningMode)
                    dim: Pods.listeningMode === "" || Pods.listeningMode === "off"
                    detail: Translation.tr("click to cycle")
                }
            }
        }
    }
}
