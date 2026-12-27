import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// The connected screens as they are now, and the way into nwg-displays, which arranges them and
// writes ~/.config/hypr/monitors.lua (2026-12-27).
ContentPage {
    forceWidth: true

    ContentSection {
        icon: "monitor"
        title: Translation.tr("Displays")

        Repeater {
            model: HyprlandData.monitors
            RowLayout {
                id: screenRow
                required property var modelData
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 12
                MaterialSymbol {
                    text: screenRow.modelData.name.startsWith("eDP") ? "laptop_windows" : "monitor"
                    iconSize: Appearance.font.pixelSize.hugeass
                    color: Appearance.colors.colOnLayer1
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: screenRow.modelData.name.startsWith("eDP") ? Translation.tr("Built-in display")
                            : `${screenRow.modelData.make} ${screenRow.modelData.model}`.trim() || screenRow.modelData.name
                    }
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        text: Translation.tr("%1 · %2 × %3 · %4 Hz · scale %5").arg(screenRow.modelData.name)
                            .arg(screenRow.modelData.width).arg(screenRow.modelData.height)
                            .arg(Math.round(screenRow.modelData.refreshRate)).arg(+screenRow.modelData.scale.toFixed(2))
                    }
                }
            }
        }

        RippleButtonWithIcon {
            Layout.fillWidth: true
            materialIcon: "tune"
            mainText: Translation.tr("Arrange displays…")
            onClicked: Quickshell.execDetached(["env", "XDG_CURRENT_DESKTOP=Hyprland", "nwg-displays"])
            StyledToolTip {
                text: Translation.tr("Position, resolution, refresh rate, scale, rotation, mirroring.\nA change goes back by itself unless you keep it.")
            }
        }
    }
}
