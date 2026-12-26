import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

QuickToggleModel {
    name: Translation.tr("Awake")

    toggled: Idle.inhibit
    icon: "coffee"
    statusText: Idle.mode === "screen" ? Translation.tr("Screen on · %1").arg(Idle.remainingText) : Idle.mode === "awake" ? Idle.remainingText : Translation.tr("Auto")
    hasMenu: true
    mainAction: () => {
        Idle.toggleInhibit()
    }
    tooltipText: Translation.tr("Awake: %1").arg(statusText) + "\n" + (Idle.inhibit ? Translation.tr("Click: back to Auto") : Translation.tr("Click: awake for 1 h")) + "\n" + Translation.tr("Right-click: screen, duration")
}
